import argparse
import json
import math
from collections import Counter, defaultdict
from pathlib import Path

from .compiler.export import load_checkpoint
from .config import PROFILES
from .dataset import read_split
from .integer_ref import IntegerModel


def integer_logits(engine, inputs):
    engine.reset()
    for token in inputs:
        trace = {}
        engine.step(token, True, trace)
        yield [v / 256 for v in trace["logits"]]


def evaluate_quality(examples, logits=None, generate=None, *, encode=str.encode, completion_only=False):
    samples = defaultdict(Counter)
    entropy = 0.0
    predictions = correct = 0
    failures = []
    for example in examples:
        prompt = encode(example.prompt)
        expected = encode(example.completion)
        seq = prompt + expected
        if logits is not None:
            for index, (row, target) in enumerate(zip(logits(seq[:-1]), seq[1:], strict=True)):
                if completion_only and index < len(prompt) - 1:
                    continue
                winner = max(range(len(row)), key=row.__getitem__)
                peak = row[winner]
                entropy += peak - row[target] + math.log(sum(math.exp(v - peak) for v in row))
                predictions += 1
                correct += winner == target
        actual = generate(prompt, len(expected))
        matches = sum(a == b for a, b in zip(actual, expected, strict=True))
        for field in (example.task, "all"):
            samples[field].update(examples=1, bytes=len(expected), matches=matches,
                                  exact=int(expected == actual))
        if actual != expected and len(failures) < 8:
            failures.append(dict(prompt=example.prompt, expected=expected.hex(), actual=actual.hex()))
    return {
        "loss": entropy / predictions if predictions else None,
        "byte_perplexity": math.exp(entropy / predictions) if predictions else None,
        "teacher_forced_accuracy": correct / predictions if predictions else None,
        "continuation": {
            name: dict(counts) | {"exact_match": counts["exact"] / counts["examples"],
                                  "byte_accuracy": counts["matches"] / counts["bytes"]}
            for name, counts in sorted(samples.items())
        },
        "failures": failures,
    }


def ngram(train, order=4, *, encode=str.encode):
    counts = defaultdict(Counter)
    for example in train:
        seq = encode(example.prompt + example.completion)
        for j, token in enumerate(seq):
            for size in range(min(j, order) + 1):
                counts[seq[j-size:j]][token] += 1

    def generate(prompt, count):
        seq = bytearray(prompt)
        for _ in range(count):
            for size in range(min(len(seq), order), -1, -1):
                distribution = counts[bytes(seq[len(seq) - size:])]
                if distribution:
                    seq.append(min(distribution, key=lambda t: (-distribution[t], t)))
                    break
        return bytes(seq[len(prompt):])

    return generate


def torch_inference(checkpoint, profile):
    import torch

    from .model import Transformer

    state = torch.load(checkpoint, weights_only=True, map_location="cpu")
    model = Transformer(profile, state["mode"] == "binary")
    model.load_state_dict(state["tensors"])
    model.eval()

    @torch.inference_mode()
    def logits(seq):
        tokens = torch.tensor([list(seq)], dtype=torch.long)
        return model(tokens)[0].tolist()

    @torch.inference_mode()
    def generate(prompt, count):
        seq = list(prompt)
        for _ in range(count):
            seq.append(int(model(torch.tensor([seq]))[0, -1].argmax()))
        return bytes(seq[len(prompt):])

    return logits, generate


def main():
    import torch

    parser = argparse.ArgumentParser(description="Measure float, QAT, deployment and n-gram quality")
    parser.add_argument("--profile", choices=PROFILES, default="nano64")
    parser.add_argument("--data", type=Path, default=Path("data"))
    parser.add_argument("--checkpoints", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--limit", type=int, default=0)
    args = parser.parse_args()
    torch.set_num_threads(1)
    profile = PROFILES[args.profile]
    data = {name: read_split(args.data, name)
            for name in ("train", "validation", "test", "extrapolation")}
    train = data["train"]
    result = {"profile": profile.name, "limit_per_split": args.limit or None, "models": {}}
    engine = IntegerModel(profile, load_checkpoint(args.checkpoints / "binary.pt", profile))
    modes = {
        "float": torch_inference(args.checkpoints / "float.pt", profile),
        "binary": torch_inference(args.checkpoints / "binary.pt", profile),
        "integer": (lambda seq: integer_logits(engine, seq), engine.generate),
        "unigram": (None, ngram(train, 0, encode=profile.encode)),
        "4gram": (None, ngram(train, encode=profile.encode)),
    }
    for name, (logits, generate) in modes.items():
        result["models"][name] = {}
        for split, examples in data.items():
            if args.limit:
                examples = examples[:args.limit]
            quality = evaluate_quality(examples, logits, generate, encode=profile.encode,
                                       completion_only=bool(profile.alphabet))
            result["models"][name][split] = quality
            print(name, split, quality["continuation"]["all"], flush=True)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_bytes(json.dumps(result, indent=2, sort_keys=True).encode() + b"\n")


if __name__ == "__main__":
    main()
