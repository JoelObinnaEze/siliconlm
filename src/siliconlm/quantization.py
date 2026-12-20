from decimal import Decimal, ROUND_HALF_UP, localcontext
from functools import lru_cache

import numpy as np


def cache_codes(values, bits):
    """Map signed Q4 integers to the cache format, using ties-away rounding."""
    values = np.asarray(values, dtype=np.int16)
    if bits not in (4, 8):
        raise ValueError("cache width must be 4 or 8 bits")
    if bits == 8:
        return values.astype(np.int8)
    return ((np.clip((np.abs(values) + 8) >> 4, 0, 8) * np.sign(values))
            .clip(-8, 7).astype(np.int8))


def round_away(values):
    return np.copysign(np.floor(np.abs(values) + 0.5), values)


def quantize(values, kind):
    values = np.asarray(values, dtype=np.float64)
    if not np.isfinite(values).all():
        raise ValueError("nonfinite tensor")
    if kind == "sign":
        return (values >= 0).astype(np.uint8)
    if kind == "u16" and ((values < 0).any() or (values > 65535 / 65536).any()):
        raise ValueError("scale outside unsigned Q16 range")
    factor, low, high, dtype = {
        "i8": (16, -128, 127, "i1"),
        "i16": (256, -32768, 32767, "<i2"),
        "u16": (65536, 0, 65535, "<u2"),
    }[kind]
    clipped = np.clip(values, low / factor, high / factor)
    return np.clip(round_away(clipped * factor), low, high).astype(dtype)


@lru_cache
def exp_lut():
    with localcontext() as ctx:
        ctx.prec = 50
        return tuple(int((4096 * (-Decimal(d) / 16).exp()).to_integral_value(
            rounding=ROUND_HALF_UP
        )) for d in range(129))


@lru_cache
def attention_multiplier(head_dim):
    with localcontext() as ctx:
        ctx.prec = 50
        value = Decimal(2**20) / (16 * Decimal(head_dim).sqrt())
        return int(value.to_integral_value(rounding=ROUND_HALF_UP))
