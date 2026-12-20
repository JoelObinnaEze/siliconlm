import argparse
from hashlib import sha256
from pathlib import Path

from ..config import PROFILES
from ..factors import load_factors
from .export import BACKENDS, compile_model, fixture, load_checkpoint
from .fixed_codegen import FIXED_STRATEGIES


def main():
    parser = argparse.ArgumentParser(description="Compile a trained checkpoint or CI fixture")
    parser.add_argument("--profile", choices=PROFILES, required=True)
    parser.add_argument("--backend", choices=BACKENDS, required=True)
    source = parser.add_mutually_exclusive_group(required=True)
    source.add_argument("--checkpoint", type=Path)
    source.add_argument("--fixture-seed", type=int)
    parser.add_argument("--output", type=Path, default=Path("build/generated"))
    parser.add_argument("--specialize", action="append", metavar="LAYER:MATRIX:ROW")
    parser.add_argument("--binary-lanes", type=int, choices=(1, 2, 4, 8, 16), default=8)
    parser.add_argument("--dense-lanes", type=int, choices=(1, 2, 4, 8), default=1)
    parser.add_argument("--fixed-strategy", choices=FIXED_STRATEGIES, default="direct")
    parser.add_argument("--constant-parameters", action="store_true")
    parser.add_argument("--key-bits", type=int, choices=(4, 8), default=8)
    parser.add_argument("--value-bits", type=int, choices=(4, 8), default=8)
    parser.add_argument("--factors", type=Path)
    parser.add_argument("--systolic-prefill", action="store_true")
    args = parser.parse_args()
    profile = PROFILES[args.profile]
    try:
        rows = None
        if args.specialize is not None:
            rows = [(int(l), m, int(r)) for l, m, r in (v.split(":") for v in args.specialize)]
        if args.checkpoint is None:
            tensors = fixture(profile, args.fixture_seed)
            origin = {"kind": "test-fixture", "seed": args.fixture_seed}
        else:
            tensors = load_checkpoint(args.checkpoint, profile)
            origin = {"kind": "trained", "checkpoint_sha256": sha256(args.checkpoint.read_bytes()).hexdigest()}
        print(compile_model(profile, tensors, args.backend, args.output, rows, origin,
                            binary_lanes=args.binary_lanes, dense_lanes=args.dense_lanes,
                            fixed_strategy=args.fixed_strategy, constant_parameters=args.constant_parameters,
                            key_bits=args.key_bits, value_bits=args.value_bits,
                            factors=load_factors(args.factors, profile, tensors) if args.factors else None,
                            systolic_prefill=args.systolic_prefill).as_posix())
    except (OSError, ValueError) as error:
        parser.error(str(error))


if __name__ == "__main__":
    main()
