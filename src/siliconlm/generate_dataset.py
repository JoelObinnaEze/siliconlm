import argparse
import json
from pathlib import Path

from .dataset import write_dataset


def main():
    parser = argparse.ArgumentParser(description="Generate deterministic ASCII sequence splits")
    parser.add_argument("--seed", type=int, default=42)
    parser.add_argument("--output", type=Path, default=Path("data"))
    parser.add_argument("--task", choices=("sequences", "diagnostics", "diagnostics-safe"), default="sequences")
    args = parser.parse_args()
    print(json.dumps(write_dataset(args.output, args.seed, args.task), sort_keys=True))


if __name__ == "__main__":
    main()
