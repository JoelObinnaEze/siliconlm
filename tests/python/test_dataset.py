from collections import Counter

from siliconlm.config import PROFILES
from siliconlm.dataset import diagnostic_splits, grammar, make_splits, read_split, write_dataset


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
