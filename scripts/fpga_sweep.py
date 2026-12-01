import argparse
import json
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from hashlib import sha256
from pathlib import Path

from siliconlm.compiler.export import compile_model, load_checkpoint
from siliconlm.config import PROFILES

VARIANTS = {
    "external": ("external", "direct", False, 115200),
    "resident": ("resident", "direct", False, 115200),
    "hybrid": ("hybrid", "direct", False, 115200),
    "direct": ("hardwired", "direct", False, 115200),
    "shared": ("hardwired", "shared", False, 115200),
    "partition": ("hardwired", "partition", False, 115200),
    "constants": ("hardwired", "shared", True, 115200),
    "tiled": ("hardwired", "tiled", True, 115200),
    "fast-uart": ("hardwired", "shared", True, 460800),
}


def export(args):
    profile = PROFILES[args.profile]
    tensors = load_checkpoint(args.checkpoint, profile)
    provenance = {"kind": "trained", "checkpoint_sha256": sha256(args.checkpoint.read_bytes()).hexdigest()}
    runs = {}
    for name, (backend, strategy, constants, baud) in VARIANTS.items():
        model = compile_model(profile, tensors, backend, args.build / "generated", provenance=provenance,
                              fixed_strategy=strategy, constant_parameters=constants, dense_lanes=args.dense_lanes)
        runs[name] = dict(model_dir=model.as_posix(), profile=profile.name, backend=backend, baud=baud)
    return runs


def route(args):
    runs = json.loads(args.index.read_bytes())
    names = args.variant or list(runs)

    def one(name):
        design = runs[name]
        argv = [sys.executable, "scripts/build_fpga.py", "bitstream", "--build", str(args.build),
                "--seed", str(args.seed)]
        for field, value in design.items():
            argv.extend(("--" + field.replace("_", "-"), str(value)))
        output = subprocess.run(argv, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        log = args.index.parent / f"{name}.log"
        log.write_text(output.stdout, encoding="utf-8")
        if output.returncode:
            return name, {"status": "FAIL", "log": log.as_posix()}
        path = Path(output.stdout.splitlines()[-1])
        return name, {"status": "PASS", "fpga": path.as_posix(), "log": log.as_posix(),
                      "timing": json.loads((path / "timing.json").read_bytes())["fmax"]}

    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        return dict(pool.map(one, names))


def main():
    parser = argparse.ArgumentParser(description="Export or route the matched FPGA design space")
    parser.add_argument("--index", type=Path, required=True)
    parser.add_argument("--build", type=Path, default=Path("build"))
    sub = parser.add_subparsers(dest="phase", required=True)
    emit = sub.add_parser("export")
    emit.add_argument("--profile", choices=[p.name for p in PROFILES.values() if p.alphabet], default="hardwired8")
    emit.add_argument("--checkpoint", type=Path, required=True)
    emit.add_argument("--dense-lanes", type=int, choices=(1, 2, 4, 8), default=1)
    run = sub.add_parser("route")
    run.add_argument("--variant", choices=VARIANTS, action="append")
    run.add_argument("--seed", type=int, default=42)
    run.add_argument("--jobs", type=int, default=2)
    args = parser.parse_args()
    if args.phase == "route" and args.jobs < 1:
        parser.error("--jobs must be positive")
    result = export(args) if args.phase == "export" else route(args)
    path = args.index if args.phase == "export" else args.index.with_suffix(".routes.json")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(result, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    print(path)
    if args.phase == "route" and any(run["status"] != "PASS" for run in result.values()):
        sys.exit(1)


if __name__ == "__main__":
    main()
