from collections import Counter

from siliconlm.config import PROFILES
from siliconlm.dataset import grammar, make_splits, read_split, write_dataset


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
