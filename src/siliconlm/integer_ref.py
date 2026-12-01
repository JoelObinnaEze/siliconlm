from math import isqrt

import numpy as np

from .quantization import attention_multiplier, exp_lut


def rdiv(n: int, d: int) -> int:
    if d <= 0:
        raise ValueError("denominator must be positive")
    return (abs(n) + d // 2) // d * (-1 if n < 0 else 1)


def sat8(n: int) -> int:
    return max(-128, min(127, n))


def binary_dot(x, bits, scale):
    acc = sum(int(v) if bit else -int(v) for v, bit in zip(x, bits, strict=True))
    return sat8(rdiv(acc * int(scale), 65536))


def rmsnorm(x, gains):
    n = len(x)
    energy = sum(int(v) ** 2 for v in x)
    root = isqrt(((energy + n) << 16) // n)
    return [sat8(rdiv(int(v) * int(g) * 16, root)) for v, g in zip(x, gains, strict=True)]


def attention(q, keys, values, pos, head_dim, multiplier, table, trace=None):
    if not 0 <= pos < min(len(keys), len(values)):
        raise ValueError("position is outside the populated cache")
    result, heads = [], []
    for offset in range(0, len(q), head_dim):
        channels = range(offset, offset + head_dim)
        scores = [
            rdiv(sum(int(q[i]) * int(keys[t][i]) for i in channels) * multiplier, 2**20)
            for t in range(pos + 1)
        ]
        maximum = max(scores)
        weights = [table[maximum - s] if maximum - s < len(table) else 0 for s in scores]
        denominator = sum(weights)
        result.extend(sat8(rdiv(sum(w * int(values[t][i]) for t, w in enumerate(weights)),
                                denominator)) for i in channels)
        if trace is not None:
            heads.append({"scores": scores, "weights": weights, "denominator": denominator})
    if trace is not None:
        trace["heads"] = heads
    return result


class IntegerModel:
    def __init__(self, profile, tensors):
        self.profile = profile
        self.embedding = tensors["embedding"].astype(np.int32)
        self.position = tensors["position"].astype(np.int32)
        self.norm = tensors["norm"]
        self.matrices = {
            (l, m): (
                tensors[f"layers.{l}.{m}.weight"].astype(np.int32) * 2 - 1,
                tensors[f"layers.{l}.{m}.scale"].astype(np.int64),
            )
            for l in range(profile.layers) for m in profile.shapes()
        }
        shape = (profile.layers, profile.context, profile.dim)
        self.keys = np.empty(shape, dtype=np.int8)
        self.values = np.empty(shape, dtype=np.int8)
        self.multiplier = attention_multiplier(profile.head_dim)
        self.table = exp_lut()
        self.reset()

    def reset(self):
        self.pos = 0

    def linear(self, layer, name, x):
        signs, scales = self.matrices[layer, name]
        products = (signs @ np.asarray(x, dtype=np.int32)) * scales
        result = ((np.abs(products) + 32768) >> 16) * np.sign(products)
        return np.clip(result, -128, 127).tolist()

    def step(self, token, emit_logits=True, trace=None):
        p = self.pos
        if p >= self.profile.context or not 0 <= token < self.profile.vocab:
            raise ValueError("invalid byte or context exhausted")
        x = np.clip(self.embedding[token] + self.position[p], -128, 127).tolist()
        if trace is not None:
            trace.update(position=p, token=token, embedding=x, layers=[])
        for l in range(self.profile.layers):
            z = rmsnorm(x, self.norm[2 * l])
            q, k, v = (self.linear(l, name, z) for name in ("q", "k", "v"))
            self.keys[l, p] = k
            self.values[l, p] = v
            layer = {} if trace is not None else None
            a = attention(q, self.keys[l], self.values[l], p, self.profile.head_dim,
                          self.multiplier, self.table, layer)
            o = self.linear(l, "o", a)
            residual = [sat8(u + v) for u, v in zip(x, o, strict=True)]
            f = rmsnorm(residual, self.norm[2 * l + 1])
            up = self.linear(l, "up", f)
            h = [max(0, y) for y in up]
            down = self.linear(l, "down", h)
            x = [sat8(u + v) for u, v in zip(residual, down, strict=True)]
            if layer is not None:
                layer.update(norm_attn=z, q=q, k=k, v=v, attention=a, o=o,
                             residual_attn=residual, norm_ffn=f, up=up, relu=h,
                             down=down, residual_ffn=x)
                trace["layers"].append(layer)
        self.pos += 1
        if not emit_logits:
            return None
        x = rmsnorm(x, self.norm[-1])
        logits = self.embedding @ np.asarray(x, dtype=np.int32)
        token = int(logits.argmax())
        if trace is not None:
            trace.update(norm_final=x, logits=logits.tolist(), winner=token)
        return token

    def generate(self, prompt, count, traces=None):
        if not prompt or count < 1 or len(prompt) + count > self.profile.context:
            raise ValueError("require nonempty prompt and continuation within context")
        self.reset()

        def step(token, emit):
            trace = {} if traces is not None else None
            result = self.step(token, emit, trace)
            if traces is not None:
                traces.append(trace)
            return result

        for token in prompt[:-1]:
            step(token, False)
        token = step(prompt[-1], True)
        output = bytearray([token])
        for _ in range(count - 1):
            token = step(token, True)
            output.append(token)
        return bytes(output)
