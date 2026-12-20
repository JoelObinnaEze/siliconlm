"""Score a frozen export and optionally verify the same requests over UART."""
import argparse
import json
from hashlib import sha256
from pathlib import Path

from siliconlm.benchmark import validate_traffic
from siliconlm.compiler.export import load_artifacts
from siliconlm.dataset import read_split
from siliconlm.host.protocol import (
    ERROR, LOAD_SIGNS, RESET_CONTEXT, VERIFY_SIGNS, Device, Frame, read_frame,
)
from siliconlm.host.transport import SerialTransport, SimTransport
from siliconlm.integer_ref import IntegerModel


def check_transport(transport, manifest, engine, requests):
    device = Device(transport)
    profile = engine.profile
    info = device.info(manifest["model_id"], "hardwired", profile.name, manifest["build_id"])
    assert info.provisioning_ready

    def run(prompt, count):
        result = device.generate(prompt, count, info, activity=True)
        validate_traffic(manifest, result["counters"])
        assert result["output_hex"] == engine.generate(prompt, count).hex(), result
        return result

    device.acknowledge(RESET_CONTEXT)
    smoke = requests[0]
    before = run(smoke["prompt_bytes"], smoke["count"])
    rejected = []
    for opcode, payload in ((LOAD_SIGNS, b"\0\0\0\0\x10\0" + b"\xa5"*16),
                            (VERIFY_SIGNS, manifest["sign_crc32"].to_bytes(4, "little"))):
        packet = Frame(opcode, 0x4000+opcode, payload)
        transport.write(packet.encode())
        reply = read_frame(transport, 5)
        assert reply.opcode == ERROR and reply.request_id == packet.request_id and reply.payload[0] == 4, reply
        rejected.append(dict(opcode=opcode, request_id=reply.request_id, payload_hex=reply.payload.hex()))
    after = run(smoke["prompt_bytes"], smoke["count"])
    assert before["counters"] == after["counters"] and info == device.info()
    device.acknowledge(RESET_CONTEXT)
    context = profile.context
    boundary = run((smoke["prompt_bytes"] * context)[:context-1], 1)
    records = [run(row["prompt_bytes"], row["count"]) for row in requests]
    return dict(rejected=rejected, before_rejection=before, after_rejection=after, boundary=boundary), records


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--model", type=Path, required=True)
    parser.add_argument("--data", type=Path, default=Path("data/v2-normal"))
    parser.add_argument("--output", type=Path, required=True)
    transport = parser.add_mutually_exclusive_group()
    transport.add_argument("--port")
    transport.add_argument("--simulate", type=Path)
    args = parser.parse_args()
    manifest, weights = load_artifacts(args.model)
    engine = IntegerModel.from_manifest(manifest, weights)
    profile = engine.profile
    requests, hashes = [], {}
    for split in ("test", "extrapolation"):
        hashes[split] = sha256((args.data / f"{split}.jsonl").read_bytes()).hexdigest()
        for example in read_split(args.data, split):
            prompt, expected = profile.encode(example.prompt), profile.encode(example.completion)
            result = engine.generate(prompt, len(expected))
            requests.append(dict(split=split, prompt=example.prompt, prompt_bytes=prompt,
                                 count=len(expected), expected=example.completion, matched=result == expected,
                                 output=bytes(profile.display_byte(b) for b in result).decode()))
    evidence = dict(model_id=manifest["model_id"], build_id=manifest["build_id"], dataset=hashes,
                    source="integer", kv_cache=manifest.get("kv_cache", {"key_bits": 8, "value_bits": 8}))
    if args.port or args.simulate:
        link = SerialTransport(args.port, 115200, 5) if args.port else SimTransport(args.simulate)
        with link as stream:
            evidence["protocol"], records = check_transport(stream, manifest, engine, requests)
        evidence.update(source="board" if args.port else "rtl-sim", integer_matches=len(records))
        for row, record in zip(requests, records, strict=True):
            row["transport"] = record
    evidence["scores"] = {split: dict(matches=sum(row["matched"] for row in requests if row["split"] == split),
                                     count=sum(row["split"] == split for row in requests))
                          for split in hashes}
    for row in requests:
        row["prompt_hex"] = row.pop("prompt_bytes").hex()
    evidence["requests"] = requests
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(evidence, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    print(evidence["scores"])


if __name__ == "__main__":
    main()
