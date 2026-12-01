import argparse
import json
import struct
from pathlib import Path

from siliconlm.benchmark import validate_traffic
from siliconlm.config import PROFILES
from siliconlm.host.protocol import DONE, GENERATE, LOAD_SIGNS, VERIFY_SIGNS, Device, ProtocolError
from siliconlm.host.transport import SerialTransport, SimTransport


def reject(action, error):
    try:
        action()
    except ProtocolError as actual:
        if f"responded {error} " in str(actual):
            return
        raise
    raise AssertionError(f"expected {error}")


def main():
    parser = argparse.ArgumentParser(description="Check the hardwired UART model has no upload operation")
    medium = parser.add_mutually_exclusive_group(required=True)
    medium.add_argument("--port")
    medium.add_argument("--simulate", type=Path)
    parser.add_argument("--model-dir", type=Path, required=True)
    parser.add_argument("--prompt", default="BUS:A0>")
    parser.add_argument("--baud", type=int, default=115200)
    parser.add_argument("--output", type=Path)
    args = parser.parse_args()
    manifest = json.loads((args.model_dir / "model_manifest.json").read_bytes())
    profile = PROFILES[manifest["architecture"]["name"]]
    prompt = profile.encode(args.prompt)
    transport = SerialTransport(args.port, args.baud, 5) if args.port else SimTransport(args.simulate)
    with transport:
        device = Device(transport)
        info = device.info(manifest["model_id"], "hardwired", profile.name, manifest["build_id"])
        activity = bool(manifest.get("activity_version"))
        before = device.generate(prompt, 4, info, activity=activity)
        reject(lambda: device.acknowledge(LOAD_SIGNS, struct.pack("<IH", 0, 16) + b"\xff"*16), "BAD_OPCODE")
        reject(lambda: device.acknowledge(VERIFY_SIGNS, bytes(4)), "BAD_OPCODE")
        if profile.vocab < 256:
            device.send(GENERATE, struct.pack("<HH", 2, 1) + b"\xff\x00")
            reject(lambda: device.receive(DONE), "BAD_RANGE")
        after = device.generate(prompt, 4, info, activity=activity)
    assert before["output_hex"] == after["output_hex"]
    assert before["counters"] == after["counters"]
    validate_traffic(manifest, after["counters"])
    result = dict(model_id=manifest["model_id"], build_id=manifest["build_id"], prompt=args.prompt,
                  output=bytes(profile.display_byte(token) for token in bytes.fromhex(after["output_hex"])).decode(),
                  load_signs="BAD_OPCODE", verify_signs="BAD_OPCODE", counters=after["counters"],
                  measurement_kind="board" if args.port else "rtl-sim")
    text = json.dumps(result, sort_keys=True, indent=2) + "\n"
    if args.output:
        args.output.write_text(text, encoding="utf-8", newline="\n")
    print(text, end="")


if __name__ == "__main__":
    main()
