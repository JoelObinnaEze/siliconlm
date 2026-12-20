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


def diagnostic_splits(seed, *, safe=False):
    actions = {"ADC": "TEST", "BUS": "HOLD" if safe else "SCAN", "PIN": "READ", "CLK": "SYNC"}
    locations = [f"{bank}{index}" for bank in "ABCDEHIKLN" for index in range(10)]
    rng = random.Random(seed)
    rng.shuffle(locations)
    address_groups = (locations[:80], locations[80:90], locations[90:],
                      [f"{bank}0{index:02d}" for bank, index in zip("ABCDEHIKLN", range(10), strict=True)])
    splits = {}
    for name, addresses in zip(SPLITS, address_groups, strict=True):
        rows = [Example(task, address, f"{task}:{address}>", action)
                for address in addresses for task, action in actions.items()]
        rng.shuffle(rows)
        splits[name] = rows
    return splits


def serialize(examples):
    return "".join(json.dumps(asdict(item), sort_keys=True, separators=(",", ":")) + "\n"
                   for item in examples).encode()


def write_dataset(output, seed, task="sequences", *, augment_diagnostic_lengths=False):
    if task == "sequences":
        if augment_diagnostic_lengths:
            raise ValueError("length augmentation requires a diagnostic dataset")
        splits = make_splits(seed)
    elif task in ("diagnostics", "diagnostics-safe"):
        splits = diagnostic_splits(seed, safe=task == "diagnostics-safe")
    elif task in ("telemetry", "telemetry-raw"):
        if augment_diagnostic_lengths:
            raise ValueError("length augmentation requires a diagnostic dataset")
        from .telemetry import splits as telemetry_splits

        splits = telemetry_splits(seed, raw=task == "telemetry-raw")
    else:
        raise ValueError(f"unknown dataset task {task}")
    if augment_diagnostic_lengths:
        rng = random.Random(seed)
        locations = sorted({row.instance for row in splits["train"]})
        variants = {}
        for bank, digit in locations:
            prefix, tail = rng.randrange(10), rng.randrange(100)
            short = f"{bank}{prefix}{digit}"
            variants[bank + digit] = (short, f"{short}{tail:02d}")
        extra = [Example(row.task, address, f"{row.task}:{address}>", row.completion)
                 for row in splits["train"] for address in variants[row.instance]]
        splits["train"].extend(extra)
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
    if task != "sequences":
        metadata["task"] = task
    if augment_diagnostic_lengths:
        metadata["train_augmented_address_lengths"] = [3, 5]
    (output / "metadata.json").write_bytes(json.dumps(metadata, indent=2, sort_keys=True).encode() + b"\n")
    return metadata


def read_split(directory, name):
    raw = (directory / f"{name}.jsonl").read_bytes()
    metadata = json.loads((directory / "metadata.json").read_bytes())
    if metadata["version"] != VERSION or sha256(raw).hexdigest() != metadata["splits"][name]["sha256"]:
        raise ValueError(f"incompatible or corrupt dataset split {name}")
    return [Example(**json.loads(line)) for line in raw.splitlines()]
