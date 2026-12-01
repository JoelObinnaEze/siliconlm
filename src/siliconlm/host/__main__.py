import argparse
import json
import sys
from datetime import datetime
from pathlib import Path
from zoneinfo import ZoneInfo

from ..config import BACKENDS, PROFILES
from .protocol import Device, ProtocolError
from .transport import SerialTransport, SimTransport


def escape_byte(byte):
    if byte == 92:
        return "\\\\"
    return chr(byte) if 32 <= byte < 127 else f"\\x{byte:02x}"


def record(output, value):
    text = json.dumps(value, indent=2, sort_keys=True) + "\n"
    if output is not None:
        output.parent.mkdir(parents=True, exist_ok=True)
        output.write_text(text, encoding="utf-8")


def main():
    parser = argparse.ArgumentParser(description="Communicate with SiliconLM over UART or Verilated RTL")
    transport = parser.add_mutually_exclusive_group(required=True)
    transport.add_argument("--port")
    transport.add_argument("--simulate", type=Path, metavar="VERILATED_BINARY")
    parser.add_argument("--baud", type=int, default=115200)
    parser.add_argument("--timeout", type=float, default=10)
    parser.add_argument("--expected-model")
    parser.add_argument("--expected-build")
    parser.add_argument("--expected-profile", choices=PROFILES)
    parser.add_argument("--expected-backend", choices=BACKENDS)
    parser.add_argument("--port-alias", default="tangnano20k")
    parser.add_argument("--json", type=Path, dest="json_output")
    sub = parser.add_subparsers(dest="command", required=True)
    sub.add_parser("info")
    provision = sub.add_parser("provision")
    provision.add_argument("model_dir", type=Path)
    generate = sub.add_parser("generate")
    raw = generate.add_mutually_exclusive_group(required=True)
    raw.add_argument("--prompt")
    raw.add_argument("--hex", dest="hex_prompt")
    generate.add_argument("--count", type=int, required=True)
    generate.add_argument("--activity", action="store_true", help="Read counters from an instrumented v2 image")
    for name in ("selftest", "benchmark"):
        action = sub.add_parser(name)
        action.add_argument("--model-dir", type=Path, required=True)
        action.add_argument("--workloads", type=Path, required=True)
        if name == "benchmark":
            action.add_argument("--warmups", type=int, default=3)
            action.add_argument("--repetitions", type=int, default=10)
            action.add_argument("--timing", type=Path)
            action.add_argument("--output", type=Path, default=Path("results/benchmark"))
    args = parser.parse_args()
    if args.timeout <= 0 or args.baud <= 0:
        parser.error("timeout and baud rate must be positive")
    try:
        manifest = None
        if args.command in ("provision", "selftest", "benchmark"):
            manifest = json.loads((args.model_dir / "model_manifest.json").read_bytes())
        medium = SimTransport(args.simulate) if args.simulate else SerialTransport(args.port, args.baud, args.timeout)
        with medium:
            device = Device(medium, args.timeout)
            if manifest:
                device.info(manifest["model_id"], manifest["backend"], manifest["architecture"]["name"],
                            manifest["build_id"])
            info = device.info(args.expected_model, args.expected_backend, args.expected_profile, args.expected_build)
            print(f"{info.profile} {info.backend} model {info.model_id_prefix} build {info.build_id_prefix}",
                  file=sys.stderr)
            if args.command == "info":
                result = vars(info)
                print(json.dumps(result, indent=2))
            elif args.command == "provision":
                from ..compiler.export import load_artifacts

                load_artifacts(args.model_dir)
                device.provision((args.model_dir / "signs.bin").read_bytes(), info)
                result = vars(device.info(info.model_id_prefix, info.backend))
                if not result["provisioning_ready"]:
                    raise ProtocolError("device did not set provisioning readiness")
                print("Sign image verified")
            elif args.command == "generate":
                profile = PROFILES[info.profile]
                prompt = profile.encode(args.prompt) if args.prompt is not None else bytes.fromhex(args.hex_prompt)
                result = device.generate(prompt, args.count, info,
                                         lambda b: print(escape_byte(profile.display_byte(b)), end="", flush=True),
                                         activity=args.activity)
                print()
                print(json.dumps(result["counters"], sort_keys=True, indent=2))
            else:
                from ..benchmark import measure

                result = measure(args, device, info)
            try:
                stamp = datetime.now(ZoneInfo("America/Edmonton")).isoformat()
            except KeyError:
                stamp = datetime.now().astimezone().isoformat()
            if not isinstance(result, dict):
                raise RuntimeError("unexpected result format")
            result.update(measurement_kind="rtl-sim" if args.simulate else "board",
                          timestamp=stamp, port_alias=args.port_alias if args.port else None)
            record(args.json_output, result)
    except (OSError, ValueError, RuntimeError) as error:
        parser.exit(1, f"{error}\n")


if __name__ == "__main__":
    main()
