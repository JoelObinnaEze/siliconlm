import json
from hashlib import sha256

import numpy as np


def load_factors(path, profile, tensors):
    artifact = json.loads(path.read_bytes())
    if artifact.get("profile") != profile.name:
        raise ValueError("factor profile mismatch")
    from .compiler.packing import pack

    expected = sha256(b"".join(pack(tensors[name], kind)
                              for name, _, kind in profile.tensors())).hexdigest()
    if artifact.get("base_digest") != expected:
        raise ValueError("factors belong to a different binary checkpoint")
    return validate_factors(profile, artifact["projections"])


def validate_factors(profile, factors):
    if not factors or profile.layers != 1 or profile.name != "hardwired64":
        raise ValueError("factor export requires a nonempty hardwired64 factor map")
    result = {}
    for name, factor in sorted(factors.items()):
        outputs, inputs = profile.shapes()[name]
        rank, bits = factor["rank"], factor["scale_bits"]
        if rank not in (8, 16, 24, 32) or bits not in (8, 12, 16):
            raise ValueError(f"{name}: unsupported factor rank or scale width")
        result[name] = {"rank": rank, "scale_bits": bits}
        for key, shape, limit in (("u", (outputs, rank), 1), ("v", (inputs, rank), 1),
                                  ("s_in", (inputs,), (1 << bits)-1),
                                  ("s_out", (outputs,), (1 << bits)-1)):
            data = np.asarray(factor[key])
            if data.shape != shape or data.dtype.kind not in "iu" or np.any(data < 0) or np.any(data > limit):
                raise ValueError(f"{name}: invalid {key}")
            result[name][key] = data.astype(int).tolist()
    return result


def rounded_shift(x, shift):
    if shift == 0:
        return x
    return np.sign(x) * ((np.abs(x) + (1 << (shift-1))) >> shift)


class FactoredProjection:
    def __init__(self, factor):
        self.u = np.asarray(factor["u"], dtype=np.int64) * 2 - 1
        self.vt = np.asarray(factor["v"], dtype=np.int64).T * 2 - 1
        self.s_in = np.asarray(factor["s_in"], dtype=np.int64)
        self.s_out = np.asarray(factor["s_out"], dtype=np.int64)
        self.bits = factor["scale_bits"]

    def __call__(self, x, trace=None):
        pre = rounded_shift(self.s_in * x, self.bits - 8)
        first = self.vt @ pre
        second = self.u @ first
        output = np.clip(rounded_shift(second * self.s_out, self.bits + 8), -128, 127)
        if trace is not None:
            trace.update(pre=pre.tolist(), first=first.tolist(), second=second.tolist())
        return output.tolist()
