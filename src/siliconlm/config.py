from dataclasses import asdict, dataclass

MATRICES = ("q", "k", "v", "o", "up", "down")
ARITHMETIC_VERSION = 1
BACKENDS = ("external", "resident", "hybrid", "hardwired")
DIAGNOSTIC_ALPHABET = "0123456789ABCDEHIKLNOPRSTUVXYZ:>"


@dataclass(frozen=True)
class Profile:
    name: str
    layers: int
    dim: int
    heads: int
    hidden: int
    context: int
    vocab: int = 256
    alphabet: str = ""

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
        shape = asdict(self)
        if not self.alphabet:
            del shape["alphabet"]
        return shape | {"head_dim": self.head_dim}

    def encode(self, text):
        if not self.alphabet:
            return text.encode()
        try:
            return bytes(self.alphabet.index(symbol) for symbol in text)
        except ValueError as error:
            raise ValueError(f"text contains a symbol outside the {self.name} alphabet") from error

    def display_byte(self, token):
        return ord(self.alphabet[token]) if self.alphabet else token


PROFILES = {
    "micro16": Profile("micro16", 1, 16, 2, 32, 32),
    "nano64": Profile("nano64", 2, 64, 4, 128, 64),
    "hardwired8": Profile("hardwired8", 1, 8, 1, 16, 16, len(DIAGNOSTIC_ALPHABET), DIAGNOSTIC_ALPHABET),
    "hardwired16": Profile("hardwired16", 1, 16, 2, 32, 16, len(DIAGNOSTIC_ALPHABET), DIAGNOSTIC_ALPHABET),
    "hardwired32": Profile("hardwired32", 1, 32, 4, 64, 16, len(DIAGNOSTIC_ALPHABET), DIAGNOSTIC_ALPHABET),
    "hardwired32h2": Profile("hardwired32h2", 1, 32, 2, 64, 16, len(DIAGNOSTIC_ALPHABET), DIAGNOSTIC_ALPHABET),
    "hardwired64": Profile("hardwired64", 1, 64, 8, 128, 16, len(DIAGNOSTIC_ALPHABET), DIAGNOSTIC_ALPHABET),
}
