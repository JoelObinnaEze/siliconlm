import numpy as np


DTYPES = {"sign": "u1", "i8": "i1", "i16": "<i2", "u16": "<u2"}
LIMITS = {"sign": (0, 1), "i8": (-128, 127), "i16": (-32768, 32767), "u16": (0, 65535)}


def pack(values, kind):
    if kind == "sign":
        return np.packbits(values, axis=-1, bitorder="little").tobytes()
    return values.astype(DTYPES[kind], copy=False).tobytes()


def unpack(data, shape, kind):
    if kind == "sign":
        words = np.frombuffer(data, dtype=np.uint8).reshape(shape[0], shape[1] // 8)
        return np.unpackbits(words, axis=-1, bitorder="little")
    return np.frombuffer(data, dtype=DTYPES[kind]).reshape(shape).copy()


def mem_text(values, bits):
    mask = (1 << bits) - 1
    return "".join(f"{int(v) & mask:0{(bits + 3) // 4}x}\n" for v in values)
