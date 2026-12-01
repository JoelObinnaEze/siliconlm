import itertools
import json
import random
from collections import Counter
from dataclasses import asdict, dataclass
from hashlib import sha256

VERSION = 1
SPLITS = ("train", "validation", "test", "extrapolation")


@dataclass(frozen=True)
class Example:
    task: str
    instance: str
    prompt: str
    completion: str


def grammar():
    for task, direction in (("UP", 1), ("DN", -1)):
        for start in range(10):
            for length in range(3, 11):
                sequence = "".join(str((start + direction * i) % 10) for i in range(length + 6))
                yield Example(task, str(start), f"{task}:{sequence[:length]}>", sequence[length:])
    for task, alphabet, size, repeats in (
        ("ALT", "ABCDEFGHIJ", 2, (2, 3, 4)),
        ("REP", "abcdefgh", 3, (2, 3)),
        ("CPY", "abcdefgh", 3, (1,)),
    ):
        for symbols in itertools.product(alphabet, repeat=size):
            if len(set(symbols)) != size:
                continue
            motif = "".join(symbols)
            for repeat in repeats:
                yield Example(task, motif, f"{task}:{motif * repeat}>", motif * (6 // size))


def make_splits(seed):
    groups = {}
    for example in grammar():
        groups.setdefault(example.task, {}).setdefault(example.instance, []).append(example)
    rng = random.Random(seed)
    splits = {name: [] for name in SPLITS}
    for task, group in groups.items():
        keys = sorted(group)
        if task in ("REP", "CPY"):
            for key in list(keys):
                if key.endswith("h"):
                    splits["extrapolation"].extend(group[key])
                    keys.remove(key)
        rng.shuffle(keys)
        held_out = max(1, len(keys) // 10)
        boundaries = (keys[2 * held_out:], keys[:held_out], keys[held_out:2 * held_out])
        for name, group_keys in zip(SPLITS, boundaries):
            for key in group_keys:
                splits[name].extend(group[key])
    for examples in splits.values():
        rng.shuffle(examples)
    return splits


def serialize(examples):
    return "".join(json.dumps(asdict(item), sort_keys=True, separators=(",", ":")) + "\n"
                   for item in examples).encode()


def write_dataset(output, seed):
    splits = make_splits(seed)
    output.mkdir(parents=True, exist_ok=True)
    details = {}
    for name, examples in splits.items():
        data = serialize(examples)
        (output / f"{name}.jsonl").write_bytes(data)
        details[name] = dict(sha256=sha256(data).hexdigest(), count=len(examples),
                             tasks=dict(Counter(e.task for e in examples)),
                             total_lengths=dict(Counter(len(e.prompt + e.completion) for e in examples)))
    metadata = dict(seed=seed, version=VERSION, splits=details,
                    sha256=sha256(b"".join(serialize(splits[name]) for name in SPLITS)).hexdigest())
    (output / "metadata.json").write_bytes(json.dumps(metadata, indent=2, sort_keys=True).encode() + b"\n")
    return metadata


def read_split(directory, name):
    raw = (directory / f"{name}.jsonl").read_bytes()
    metadata = json.loads((directory / "metadata.json").read_bytes())
    if metadata["version"] != VERSION or sha256(raw).hexdigest() != metadata["splits"][name]["sha256"]:
        raise ValueError(f"incompatible or corrupt dataset split {name}")
    return [Example(**json.loads(line)) for line in raw.splitlines()]
