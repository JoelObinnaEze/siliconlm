import argparse
import json
from pathlib import Path

from siliconlm.config import PROFILES
from siliconlm.dataset import read_split


def main():
    parser = argparse.ArgumentParser(description="Export diagnostic model workloads")
    parser.add_argument("--data", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--split", choices=("test", "extrapolation", "benchmark"), default="test")
    args = parser.parse_args()
    profile = PROFILES["hardwired8"]
    split = "test" if args.split == "benchmark" else args.split
    rows = []
    for example in read_split(args.data, split):
        prompt = profile.encode(example.prompt)
        completion = profile.encode(example.completion)
        rows.append(dict(id=f"{example.task.lower()}-{example.instance}", prompt_hex=prompt.hex(),
                         generate_len=len(completion), task_expected_hex=completion.hex()))
    if args.split == "benchmark":
        for p in (1, 4, 8, 12, 15):
            prompt = (profile.encode("BUS:A0>123456789") * 2)[:p]
            for g in (1, 4, 8, 15):
                if p + g <= profile.context:
                    rows.append(dict(id=f"context-{p}-{g}", prompt_hex=prompt.hex(), generate_len=g))
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text("".join(json.dumps(row, sort_keys=True) + "\n" for row in rows),
                           encoding="utf-8", newline="\n")


if __name__ == "__main__":
    main()
