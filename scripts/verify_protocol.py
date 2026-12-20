import argparse
import json
import struct
from pathlib import Path

from siliconlm.compiler.export import compile_model, fixture, load_artifacts
from siliconlm.config import PROFILES
from siliconlm.host.protocol import (
    DONE, ERROR, GENERATE, GET_INFO, LOAD_SIGNS, RESET_CONTEXT, TOKEN, VERIFY_SIGNS,
    Device, Frame, crc16, read_frame,
)
from siliconlm.host.transport import SimTransport
from siliconlm.integer_ref import IntegerModel
from verify_rtl import ROOT, run, run_tb, sources, verilate


def build_transport(cwd):
    binary = cwd / "obj_protocol" / "Vsim_protocol_top"
    rtl = [name for name in sources("rtl/compute", "rtl/memory", "rtl/model", "rtl/control", "rtl/io")
           if not name.endswith("/storage_probe.sv")]
    manifest = json.loads((cwd / "model_manifest.json").read_bytes())
    if "systolic_prefill" in manifest:
        rtl.extend(str(ROOT / "rtl/experiment" / f"{name}.sv")
                   for name in ("projection_bench", "projection_compare"))
    run(["verilator", "--cc", "--exe", "--build", "--assert", "-j", "4",
         "--top-module", "sim_protocol_top", "--Mdir", str(binary.parent),
         f"-I{ROOT / 'rtl/common'}", f"-I{ROOT / 'rtl/io'}", f"-I{cwd}", *rtl,
         *sources("sim"),
         str(cwd / "fixed_tile.sv"), str(ROOT / "sim/protocol_main.cpp")], cwd, "protocol_compile.log")
    return binary


def malformed_frame(opcode, payload=b"", version=1, size=None, request_id=40):
    body = struct.pack("<BBHH", version, opcode, request_id, len(payload) if size is None else size) + payload
    return b"SL" + body + struct.pack("<H", crc16(body))


def test_protocol(binary, manifest, tensors, profile):
    with SimTransport(binary) as transport:
        device = Device(transport)
        info = device.info(manifest["model_id"], "resident", profile.name, manifest["build_id"])
        assert info.provisioning_ready
        device.acknowledge(RESET_CONTEXT)

        def error(packet, code):
            transport.write(packet)
            result = read_frame(transport, 5)
            assert result.opcode == ERROR and result.request_id == 40
            assert result.payload[0] == code, result

        error(malformed_frame(GET_INFO, version=2), 1)
        error(malformed_frame(GET_INFO, size=1025), 2)
        encoded = malformed_frame(GET_INFO)
        error(encoded[:-1] + bytes([encoded[-1] ^ 1]), 3)
        error(malformed_frame(0x45), 4)
        error(malformed_frame(LOAD_SIGNS), 4)
        error(malformed_frame(GENERATE, b"\0" * 4), 7)
        error(malformed_frame(GENERATE, b"\1\0\1\0"), 2)
        error(malformed_frame(GET_INFO)[:-2], 8)
        transport.write(b"noiseS")
        assert device.info() == info

        prompt = b"\0SL\xff"
        engine = IntegerModel.from_manifest(manifest, tensors)
        expected = engine.generate(prompt, 3)
        response = device.generate(prompt, 3, info)
        assert response["output_hex"] == expected.hex()
        assert response["counters"]["sign_rom_reads"] == 6 * manifest["memories"]["signs.mem"]["depth"]

        transport.write(Frame(GENERATE, 41, b"\1\0\1\0A").encode())
        transport.write(Frame(GET_INFO, 42).encode())
        assert read_frame(transport, 5) == Frame(ERROR, 42, b"\5\0\0")
        assert read_frame(transport, 5) == Frame(TOKEN, 41, b"\0\0" + engine.generate(b"A", 1))
        final = read_frame(transport, 5)
        assert final.opcode == DONE and final.request_id == 41 and len(final.payload) == 98
        assert device.info() == info
    print("RTL framing passed INFO, generation, backpressure, malformed packets, timeout, busy and resync")


def test_uart(cwd):
    cwd.mkdir(parents=True, exist_ok=True)
    rtl = sources("rtl/io") + [str(ROOT / f"rtl/board/tangnano20k/{name}.sv")
                               for name in ("reset_sync", "uart_sanity")]
    binary = verilate(cwd, "uart_tb", rtl + [str(ROOT / "tests/rtl/uart_tb.sv")],
                      f"-I{ROOT / 'rtl/io'}")
    print(run_tb(binary, cwd, "uart_tb.log"), end="")


def test_external(cwd, binary, manifest, tensors, profile):
    packed = (cwd / "signs.bin").read_bytes()
    expected_crc = struct.pack("<I", manifest["sign_crc32"])
    with SimTransport(binary) as transport:
        device = Device(transport)
        info = device.info(manifest["model_id"], "external", profile.name, manifest["build_id"])
        assert not info.provisioning_ready

        def error(opcode, payload, code):
            transport.write(Frame(opcode, 40, payload).encode())
            result = read_frame(transport, 5)
            assert result.opcode == ERROR and result.request_id == 40 and result.payload[0] == code, result

        error(GENERATE, b"\1\0\1\0A", 6)
        error(LOAD_SIGNS, struct.pack("<IH", 1, 16) + packed[:16], 7)
        error(LOAD_SIGNS, struct.pack("<IH", len(packed), 16) + packed[:16], 7)
        error(VERIFY_SIGNS, expected_crc, 10)
        device.provision(packed, info)
        info = device.info()
        assert info.provisioning_ready
        before = transport.bus_stats()
        assert before[2] == len(packed) // 16 and before[3] > 0
        prompt = b"\0SL\xff"
        expected = IntegerModel.from_manifest(manifest, tensors).generate(prompt, 3)
        response = device.generate(prompt, 3, info)
        assert response["output_hex"] == expected.hex()
        after = transport.bus_stats()
        assert response["counters"]["sign_rom_reads"] == 0
        assert response["counters"]["external_read_transactions"] == after[0] - before[0] == 6 * len(packed) // 16
        assert response["counters"]["external_read_bytes"] == 4 * (after[1] - before[1]) == 6 * len(packed)
        assert response["counters"]["external_write_bytes"] == 0 and after[2] == before[2]
        assert after[3] > before[3]
        device.acknowledge(LOAD_SIGNS, struct.pack("<IH", 0, 16) + bytes(16))
        assert not device.info().provisioning_ready
        error(VERIFY_SIGNS, expected_crc, 10)
        device.provision(packed, device.info())
        assert device.info().provisioning_ready
        transport.reset()
        assert not device.info().provisioning_ready
    print("External RTL verified SDRAM initialization, burst timing, refresh, CRC readback, traffic and generation")


def main():
    parser = argparse.ArgumentParser(description="Build and check the SiliconLM byte protocol in RTL")
    parser.add_argument("--build", type=Path, default=ROOT / "build")
    parser.add_argument("--model-dir", type=Path)
    parser.add_argument("--seed", type=int, default=42)
    parser.add_argument("--test", action="store_true")
    parser.add_argument("--external", action="store_true")
    args = parser.parse_args()
    if args.model_dir:
        cwd = args.model_dir.resolve()
    else:
        profile = PROFILES["micro16"]
        cwd = compile_model(profile, fixture(profile, args.seed), "external" if args.external else "resident",
                            args.build.resolve() / "generated")
    manifest, tensors = load_artifacts(cwd)
    binary = build_transport(cwd)
    if args.test:
        profile = PROFILES[manifest["architecture"]["name"]]
        if manifest["backend"] == "external":
            test_external(cwd, binary, manifest, tensors, profile)
        else:
            test_protocol(binary, manifest, tensors, profile)
            test_uart(args.build.resolve() / "uart")
    print(binary)


if __name__ == "__main__":
    main()
