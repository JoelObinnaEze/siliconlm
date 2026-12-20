"""Encode a four-sample telemetry window for the SiliconLM trend checkpoint."""
import argparse
import itertools
import random
from collections import Counter


LABELS = ("RISE", "DROP", "HOLD", "TEST")


def triage(readings):
    slopes = [b-a for a, b in zip(readings, readings[1:])]
    if min(slopes) >= 5:
        return "RISE"
    if max(slopes) <= -5:
        return "DROP"
    if max(readings) - min(readings) <= 4:
        return "HOLD"
    return "TEST"


def prompt(readings):
    if len(readings) != 4 or any(type(value) is not int or not 0 <= value <= 99 for value in readings):
        raise ValueError("need four integer readings from 0 through 99")
    changes = [b-a for a, b in zip(readings, readings[1:])]
    return "T:" + "".join(f"{'P' if d >= 0 else 'N'}{abs(d):02d}" for d in changes) + ">"


def splits(seed, *, raw=False):
    # Import here because dataset.write_dataset calls this generator.
    from .dataset import Example, SPLITS

    rng = random.Random(seed)
    owners = set()
    result = {}
    if raw:
        sizes = (240, 40, 80, 80)
    else:
        sizes = (192, 40, 48, 48)
        holds = sorted({tuple(v[i+1]-v[i] for i in range(3))
                        for v in itertools.product(range(5), repeat=4)})
        rng.shuffle(holds)
    for split, size in zip(SPLITS, sizes, strict=True):
        rows, accepted, counts = [], set(), Counter()
        domain = range(70, 100) if split == "extrapolation" else range(10, 70)
        for category in LABELS:
            while counts[category] < size:
                if category == "HOLD":
                    if raw:
                        start = rng.randrange(domain.start, domain.stop-4)
                        values = tuple(start + rng.randrange(5) for _ in range(3))
                    else:
                        offsets = list(itertools.accumulate(holds.pop(), initial=0))
                        start = rng.randrange(domain.start-min(offsets), domain.stop-max(offsets))
                        values = tuple(start + offset for offset in offsets)
                else:
                    values = tuple(rng.choices(domain, k=3 if raw else 4))
                instance = ":".join(f"{value:02d}" for value in values)
                encoded = f"T:{instance}>" if raw else prompt(values)
                group = tuple(sorted(values)) if raw else encoded
                if values in accepted or group in owners or triage(values) != category:
                    continue
                rows.append(Example(category, instance, encoded, category))
                counts[category] += 1
                accepted.add(values)
                if not raw:
                    owners.add(group)
        if raw:
            owners.update(tuple(sorted(values)) for values in accepted)
        rng.shuffle(rows)
        result[split] = rows
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("readings", nargs=4, type=int)
    args = parser.parse_args()
    try:
        print(prompt(args.readings))
    except ValueError as error:
        parser.error(str(error))


if __name__ == "__main__":
    main()
