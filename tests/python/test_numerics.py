import math

import pytest

from siliconlm.config import PROFILES
from siliconlm.integer_ref import attention, binary_dot, rmsnorm, rdiv, sat8
from siliconlm.quantization import attention_multiplier, exp_lut


def test_signed_rounding_and_saturation():
    assert [rdiv(x, 4) for x in range(-6, 7)] == [-2, -1, -1, -1, -1, 0, 0, 0, 1, 1, 1, 1, 2]
    assert [sat8(x) for x in (-256, -128, 0, 127, 256)] == [-128, -128, 0, 127, 127]
    with pytest.raises(ValueError):
        rdiv(4, 0)


def test_binary_dot_negates_at_full_width():
    for x in range(-128, 128):
        assert binary_dot([x], [0], 32768) == sat8(rdiv(-x, 2))
        assert binary_dot([x], [1], 0) == 0
    assert binary_dot([-128] * 128, [0] * 128, 65535) == 127
    assert binary_dot([-128] * 128, [1] * 128, 65535) == -128


def test_exact_norm_floor_and_gains():
    assert rmsnorm([0] * 16, [-32768] * 16) == [0] * 16
    assert rmsnorm([1, -1, 1, -1], [256, 256, 0, -256]) == [11, -11, 0, 11]
    root = math.isqrt((128**2 + 1) << 16)
    assert rmsnorm([-128] * 64, [-32768, 1] * 32) == [
        127, rdiv(-128 * 16, root)
    ] * 32


def test_attention_causality_and_signed_half_tie():
    table = exp_lut()
    assert len(table) == 129 and (table[0], table[-1]) == (4096, 1)
    assert (attention_multiplier(16), attention_multiplier(8)) == (16384, 23170)
    trace = {}
    keys = [[0] * 8] * 2 + [[127] * 8]
    values = [[-1] * 8, [0] * 8, [127] * 8]
    assert attention([127] * 8, keys, values, 1, 8, 23170, table, trace) == [-1] * 8
    assert trace["heads"][0]["denominator"] == 8192
    assert attention([0] * 8, keys, values, 0, 8, 23170, table) == [-1] * 8


def test_attention_full_context_and_cutoff():
    keys = [[127] * 16] + [[-128] * 16] * 63
    values = [[-128] * 16] + [[127] * 16] * 63
    assert attention([127] * 16, keys, values, 63, 16, 16384, exp_lut()) == [-128] * 16
    trace = {}
    assert attention([0] * 16, keys, [[7] * 16] * 64, 63, 16, 16384, exp_lut(), trace) == [7] * 16
    assert trace["heads"][0]["denominator"] == 262144


@pytest.mark.parametrize("profile,expected", [
    ("nano64", (65536, 16384, 4096, 320, 896)),
    ("micro16", (2048, 4096, 512, 48, 112)),
])
def test_parameter_audit(profile, expected):
    assert tuple(PROFILES[profile].counts().values()) == expected
