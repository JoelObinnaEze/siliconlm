import json
from hashlib import sha256
from pathlib import Path

import numpy as np
import pytest

from siliconlm.compiler.export import compile_model, fixture, load_artifacts
from siliconlm.config import PROFILES
from siliconlm.integer_ref import IntegerModel
from siliconlm.quantization import quantize


@pytest.mark.parametrize("profile", PROFILES.values(), ids=PROFILES.keys())
def test_round_trip_and_model_identity(tmp_path, profile):
    tensors = fixture(profile, 42)
    manifests = {}
    for backend in ("resident", "hybrid", "external"):
        path = compile_model(profile, tensors, backend, tmp_path)
        manifest, unpacked = load_artifacts(path)
        manifests[backend] = manifest
        for key in tensors:
            np.testing.assert_array_equal(tensors[key], unpacked[key])
        assert (path / "signs.bin").stat().st_size == profile.counts()["binary"] // 8
        assert manifest["payload_sha256"] == {
            name: sha256((path / name).read_bytes()).hexdigest()
            for name in manifest["payload_sha256"]
        }
        golden = json.loads((path / "golden_vectors.jsonl").read_text().splitlines()[0])
        traces = []
        result = IntegerModel(profile, unpacked).generate(bytes.fromhex(golden["prompt"]), 3, traces)
        assert result.hex() == golden["output"]
        assert traces == golden["steps"]
        previous = {file.name: file.read_bytes() for file in path.iterdir()}
        compile_model(profile, tensors, backend, tmp_path)
        assert previous == {file.name: file.read_bytes() for file in path.iterdir()}
    assert len({m["model_id"] for m in manifests.values()}) == 1
    assert len({m["build_id"] for m in manifests.values()}) == 3
    assert manifests["hybrid"]["specialized_signs"] == 4 * profile.dim
    assert manifests["hybrid"]["memories"]["signs.mem"]["depth"] == (
        manifests["resident"]["memories"]["signs.mem"]["depth"] - profile.dim // 2
    )


def test_compiler_rejects_malformed_tensors(tmp_path):
    profile = PROFILES["micro16"]
    tensors = fixture(profile, 42)
    embedding = tensors["embedding"]
    with pytest.raises(ValueError, match="shape"):
        compile_model(profile, tensors | {"embedding": embedding[:-1]}, "resident", tmp_path)
    with pytest.raises(ValueError, match="range"):
        compile_model(profile, tensors | {"embedding": embedding.astype(int) + 300}, "resident", tmp_path)
    path = compile_model(profile, tensors, "resident", tmp_path)
    (path / "signs.bin").write_bytes(b"bad")
    with pytest.raises(ValueError, match="hash"):
        load_artifacts(path)


def test_ties_and_new_requests_use_only_current_cache():
    profile = PROFILES["micro16"]
    tensors = fixture(profile, 42)
    model = IntegerModel(profile, tensors)
    expected = model.generate(b"\x00\xff", 3)
    model.generate(bytes(range(31)), 1)
    assert model.generate(b"\x00\xff", 3) == expected
    model = IntegerModel(profile, tensors | {"embedding": np.zeros_like(tensors["embedding"])})
    assert model.generate(b"A", 2) == b"\0\0"


def test_committed_golden_fixture(tmp_path):
    folder = Path(__file__).parents[1] / "fixtures"
    profile = PROFILES["micro16"]
    generated = compile_model(profile, fixture(profile, 42), "resident", tmp_path)
    assert (generated / "golden_vectors.jsonl").read_bytes() == (folder / "micro16-seed42.jsonl").read_bytes()


def test_export_quantization_rejects_nonfinite_and_invalid_scales():
    with pytest.raises(ValueError, match="nonfinite"):
        quantize([float("nan")], "sign")
    with pytest.raises(ValueError, match="scale"):
        quantize([1.0], "u16")
    assert quantize([-1 / 32, 0, 1 / 32, -9, 9], "i8").tolist() == [-1, 0, 1, -128, 127]


@pytest.mark.parametrize("backend", ["resident", "hybrid", "external"])
def test_lane_configuration_repackages_memories_and_preserves_model_id(tmp_path, backend):
    profile = PROFILES["micro16"]
    tensors = fixture(profile, 42)
    baseline = compile_model(profile, tensors, backend, tmp_path)
    tuned = compile_model(profile, tensors, backend, tmp_path, binary_lanes=16, dense_lanes=4)
    original, _ = load_artifacts(baseline)
    manifest, decoded = load_artifacts(tuned)
    assert manifest["model_id"] == original["model_id"]
    assert manifest["build_id"] != original["build_id"]
    assert manifest["hardware"] == {"binary_lanes": 16, "dense_lanes": 4}
    assert tuned.parent == baseline
    assert (tuned / "signs.bin").read_bytes() == (baseline / "signs.bin").read_bytes()
    np.testing.assert_array_equal(tensors["embedding"], decoded["embedding"])

    for name, word_bytes in (("signs", 1 if backend == "external" else 2), ("embedding", 4)):
        raw = bytes.fromhex((baseline / f"{name}.mem").read_text())
        words = (tuned / f"{name}.mem").read_text().splitlines()
        assert manifest["memories"][f"{name}.mem"]["word_bits"] == word_bytes * 8
        assert b"".join(int(word, 16).to_bytes(word_bytes, "little") for word in words) == raw


def test_invalid_lane_counts_are_rejected(tmp_path):
    profile = PROFILES["micro16"]
    for invalid in ({"binary_lanes": 3}, {"dense_lanes": 16}):
        with pytest.raises(ValueError, match="lane"):
            compile_model(profile, fixture(profile, 42), "resident", tmp_path, **invalid)
