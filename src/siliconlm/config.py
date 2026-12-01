from dataclasses import asdict, dataclass

MATRICES = ("q", "k", "v", "o", "up", "down")
ARITHMETIC_VERSION = 1


@dataclass(frozen=True)
class Profile:
    name: str
    layers: int
    dim: int
    heads: int
    hidden: int
    context: int
    vocab: int = 256

    @property
    def head_dim(self):
        return self.dim // self.heads

    def shapes(self):
        sizes = [(self.dim, self.dim)] * 4 + [
            (self.hidden, self.dim), (self.dim, self.hidden),
        ]
        return dict(zip(MATRICES, sizes, strict=True))

    def tensors(self):
        for layer in range(self.layers):
            for name, (rows, cols) in self.shapes().items():
                prefix = f"layers.{layer}.{name}"
                yield f"{prefix}.weight", (rows, cols), "sign"
                yield f"{prefix}.scale", (rows,), "u16"
        yield "embedding", (self.vocab, self.dim), "i8"
        yield "position", (self.context, self.dim), "i8"
        yield "norm", (2 * self.layers + 1, self.dim), "i16"

    def counts(self):
        return {
            "binary": self.layers * sum(r * c for r, c in self.shapes().values()),
            "embedding": self.vocab * self.dim,
            "position": self.context * self.dim,
            "norm": (2 * self.layers + 1) * self.dim,
            "scale": self.layers * sum(r for r, _ in self.shapes().values()),
        }

    def architecture(self):
        return asdict(self) | {"head_dim": self.head_dim}


PROFILES = {
    "micro16": Profile("micro16", 1, 16, 2, 32, 32),
    "nano64": Profile("nano64", 2, 64, 4, 128, 64),
}
