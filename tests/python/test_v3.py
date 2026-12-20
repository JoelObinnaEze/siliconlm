import json

import numpy as np
import pytest

from siliconlm.compiler.export import compile_model, fixture, load_artifacts
from siliconlm.config import PROFILES
from siliconlm.factors import FactoredProjection, rounded_shift
from siliconlm.integer_ref import IntegerModel, rdiv, sat8
from siliconlm.quantization import cache_codes


def test_cache_formats_and_identity(tmp_path):
    values = list(range(-128, 128))
    assert cache_codes(values, 8).tolist() == values
    assert cache_codes(values, 4).tolist() == [max(-8, min(7, rdiv(v, 16))) for v in values]
    profile = PROFILES["hardwired8"]
    weights = fixture(profile, 42)
    baseline = compile_model(profile, weights, "resident", tmp_path)
    key4 = compile_model(profile, weights, "resident", tmp_path, key_bits=4)
    value4 = compile_model(profile, weights, "resident", tmp_path, value_bits=4)
    manifests = [load_artifacts(path)[0] for path in (baseline, key4, value4)]
    assert len({m["model_id"] for m in manifests}) == 1
    assert len({m["build_id"] for m in manifests}) == 3
    assert "kv_cache" not in manifests[0]
    assert manifests[1]["kv_cache"] == dict(key_bits=4, value_bits=8)
    assert manifests[2]["kv_cache"] == dict(key_bits=8, value_bits=4)
    assert (baseline / "signs.bin").read_bytes() == (key4 / "signs.bin").read_bytes()
    for path in (key4, value4):
        stored, weights = load_artifacts(path)
        golden = json.loads((path / "golden_vectors.jsonl").read_bytes())
        engine = IntegerModel.from_manifest(stored, weights)
        assert engine.generate(bytes.fromhex(golden["prompt"]), golden["count"]).hex() == golden["output"]
    saved = key4 / "model_manifest.json"
    stale = json.loads(saved.read_bytes())
    stale["kv_cache"]["key_bits"] = 8
    saved.write_text(json.dumps(stale))
    with pytest.raises(ValueError, match="build ID hash mismatch"):
        load_artifacts(key4)


@pytest.mark.parametrize("bits", [8, 12, 16])
def test_factor_integer_boundaries(bits):
    u = [[int((i+r)%3 == 0) for r in range(8)] for i in range(64)]
    v = [[int((i+r)%4 >= 2) for r in range(8)] for i in range(64)]
    sin = [0, 1, 1 << (bits-1), (1 << bits)-1]*16
    sout = list(reversed(sin))
    spec = dict(u=u, v=v, s_in=sin, s_out=sout, scale_bits=bits, rank=8)
    projection = FactoredProjection(spec)
    vec = [-128, 127, -1, 1, 0, -8, 8, 103]*8
    pre = [rdiv(x*s, 1 << (bits-8)) for x, s in zip(vec, sin, strict=True)]
    first = [sum(x*(2*v[i][r]-1) for i, x in enumerate(pre)) for r in range(8)]
    second = [sum(x*(2*s-1) for s, x in zip(row, first, strict=True)) for row in u]
    trace = {}
    assert projection(vec, trace) == [sat8(rdiv(x*s, 1 << (bits+8))) for x, s in zip(second, sout, strict=True)]
    assert trace == dict(pre=pre, first=first, second=second)
    np.testing.assert_array_equal(rounded_shift(np.arange(-12, 13), 3), [rdiv(i, 8) for i in range(-12, 13)])


def test_factor_export_round_trip(tmp_path):
    profile = PROFILES["hardwired64"]
    weights = fixture(profile, 42)
    spec = dict(rank=8, scale_bits=12, u=[[1]*8]*64, v=[[0]*8]*64, s_in=[321]*64, s_out=[33]*64)
    options = dict(fixed_strategy="tiled2", constant_parameters=True, factors={"q": spec}, value_bits=4)
    path = compile_model(profile, weights, "hardwired", tmp_path, **options)
    manifest, deployed = load_artifacts(path)
    assert deployed["factors"] == {"q": spec}
    assert manifest["parameter_storage"]["rom_nonbinary"] == 0
    assert len((path / "factors.bin").read_bytes()) == (8*128 + 12*128)//8
    assert list(manifest["memories"]) == ["exp_lut.mem"]
    repeat = compile_model(profile, weights, "hardwired", tmp_path / "repeat", **options)
    assert {p.name: p.read_bytes() for p in path.iterdir()} == {p.name: p.read_bytes() for p in repeat.iterdir()}
