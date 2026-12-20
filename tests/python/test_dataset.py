from collections import Counter

from siliconlm.config import PROFILES
from siliconlm.dataset import diagnostic_splits, grammar, make_splits, read_split, write_dataset
from siliconlm.telemetry import prompt, triage


def test_splits_are_bounded_disjoint_and_reproducible(tmp_path):
    splits = make_splits(42)
    assert splits == make_splits(42)
    samples = list(grammar())
    assert len({e.prompt for e in samples}) == len(samples)
    assert Counter(e for examples in splits.values() for e in examples) == Counter(samples)
    owners = {}
    for split, items in splits.items():
        for item in items:
            assert (item.prompt + item.completion).isascii()
            assert len(item.prompt + item.completion) <= PROFILES["micro16"].context
            assert owners.setdefault((item.task, item.instance), split) == split
    metadata = write_dataset(tmp_path, 42)
    assert metadata == write_dataset(tmp_path, 42)
    assert read_split(tmp_path, "test") == splits["test"]


def test_diagnostics_hold_out_entire_locations_and_change_the_learned_policy():
    p = PROFILES["hardwired8"]
    normal = diagnostic_splits(42)
    safe = diagnostic_splits(42, safe=True)
    assert normal == diagnostic_splits(42)
    assert [len(normal[key]) for key in ("train", "validation", "test", "extrapolation")] == [320, 40, 40, 40]
    owners = {}
    for split, rows in normal.items():
        for a, b in zip(rows, safe[split], strict=True):
            assert a.prompt == b.prompt
            assert owners.setdefault(a.instance, split) == split
            assert len(p.encode(a.prompt + a.completion)) <= p.context
            assert len(p.encode(b.prompt + b.completion)) <= p.context
    assert any(a.completion != b.completion for a, b in zip(normal["test"], safe["test"], strict=True))
    assert bytes(map(p.display_byte, p.encode("BUS:A0>SCAN"))) == b"BUS:A0>SCAN"


def test_diagnostic_augmentation_preserves_eval_bytes_and_train_ownership(tmp_path):
    baseline = tmp_path / "baseline"
    augmented = tmp_path / "augmented"
    original = write_dataset(baseline, 42, "diagnostics")
    experiment = write_dataset(augmented, 42, "diagnostics", augment_diagnostic_lengths=True)
    assert experiment == write_dataset(augmented, 42, "diagnostics", augment_diagnostic_lengths=True)
    for split in ("validation", "test", "extrapolation"):
        assert (baseline / f"{split}.jsonl").read_bytes() == (augmented / f"{split}.jsonl").read_bytes()
        assert original["splits"][split] == experiment["splits"][split]
    train = read_split(baseline, "train")
    mixed = read_split(augmented, "train")
    assert mixed[:len(train)] == train
    labels = {(row.task, row.instance): row.completion for row in train}
    assert len({row.prompt for row in mixed}) == len(mixed) == 960
    for row in mixed[len(train):]:
        assert len(row.instance) in (3, 5)
        owner = row.instance[0] + row.instance[2]
        assert row.completion == labels[row.task, owner]
        assert len(row.prompt + row.completion) <= PROFILES["hardwired32"].context


def test_telemetry_split_has_disjoint_relative_patterns(tmp_path):
    assert prompt([20, 25, 33, 38]) == prompt([70, 75, 83, 88]) == "T:P05P08P05>"
    profile = PROFILES["hardwired64"]
    metadata = write_dataset(tmp_path, 42, "telemetry")
    assert metadata == write_dataset(tmp_path, 42, "telemetry")
    seen = set()
    for split, size in zip(("train", "validation", "test", "extrapolation"), (768, 160, 192, 192), strict=True):
        rows = read_split(tmp_path, split)
        assert len(rows) == size and len({row.prompt for row in rows}) == size
        assert set(seen).isdisjoint(row.prompt for row in rows)
        seen.update(row.prompt for row in rows)
        for row in rows:
            readings = [int(v) for v in row.instance.split(":")]
            assert row.prompt == prompt(readings) and row.completion == triage(readings)
            assert len(profile.encode(row.prompt + row.completion)) == profile.context
            assert all(v >= 70 for v in readings) if split == "extrapolation" else all(v < 70 for v in readings)
