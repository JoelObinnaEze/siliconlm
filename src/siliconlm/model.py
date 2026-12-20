import math

import torch
from torch import nn
from torch.nn import functional as F

from .config import MATRICES


def ste(original, rounded):
    return original + (rounded - original).detach()


def fake_quant(x, factor, lo, hi):
    y = x.clamp(lo / factor, hi / factor) * factor
    rounded = y.sign() * (y.abs() + 0.5).floor() / factor
    return ste(y / factor, rounded)


class Linear(nn.Module):
    def __init__(self, inputs, outputs):
        super().__init__()
        self.weight = nn.Parameter(torch.empty(outputs, inputs))
        nn.init.normal_(self.weight, std=0.5 / math.sqrt(inputs))
        self.scale = nn.Parameter(self.weight.detach().abs().mean(dim=1))

    def forward(self, x, binary):
        if not binary:
            return F.linear(x, self.weight)
        signs = torch.where(self.weight >= 0, 1.0, -1.0)
        scales = fake_quant(self.scale, 65536, 0, 65535)
        return fake_quant(F.linear(x, ste(self.weight, signs) * scales[:, None]), 16, -128, 127)


class Transformer(nn.Module):
    def __init__(self, profile, binary=False):
        super().__init__()
        self.profile, self.binary = profile, binary
        d = profile.dim
        self.embedding = nn.Parameter(torch.empty(profile.vocab, d))
        self.position = nn.Parameter(torch.empty(profile.context, d))
        nn.init.normal_(self.embedding, std=0.32)
        nn.init.normal_(self.position, std=0.16)
        self.norm = nn.Parameter(torch.ones(2 * profile.layers + 1, d))
        self.layers = nn.ModuleList(nn.ModuleDict({
            m: Linear(cols, rows) for m, (rows, cols) in profile.shapes().items()
        }) for _ in range(profile.layers))

    def activate(self, x):
        return fake_quant(x, 16, -128, 127) if self.binary else x

    def normalize(self, x, index):
        gain = self.norm[index]
        root = (x.square().mean(-1, keepdim=True) + 1 / 256).sqrt()
        if self.binary:
            gain = fake_quant(gain, 256, -32768, 32767)
            root = ste(root, (root * 4096).floor() / 4096)
        return self.activate(x / root * gain)

    def attend(self, q, k, v):
        h, dh = self.profile.heads, self.profile.head_dim
        batch, length, _ = q.shape
        q, k, v = (t.reshape(batch, length, h, dh).transpose(1, 2) for t in (q, k, v))
        score = q @ k.transpose(-1, -2) / math.sqrt(dh)
        causal = torch.ones(length, length, device=score.device, dtype=torch.bool).tril()
        if self.binary:
            score = fake_quant(score, 16, -(2**31), 2**31 - 1)
        score = score.masked_fill(~causal, -torch.inf)
        if self.binary:
            gap = score - score.amax(-1, keepdim=True)
            weight = fake_quant(gap.exp(), 4096, 0, 4096).masked_fill(gap < -8, 0)
            probability = weight / weight.sum(-1, keepdim=True)
        else:
            probability = score.softmax(-1)
        return self.activate((probability @ v).transpose(1, 2).reshape(batch, length, h * dh))

    def forward(self, tokens):
        embedding = self.activate(self.embedding)
        position = self.activate(self.position)
        x = self.activate(embedding[tokens] + position[:tokens.shape[1]])
        for index, layer in enumerate(self.layers):
            x = self.block(x, index, layer)
        return self.normalize(x, -1) @ embedding.T

    def block(self, x, index, layer):
        z = self.normalize(x, index * 2)
        q, k, v = (layer[m](z, self.binary) for m in MATRICES[:3])
        x = self.activate(x + layer["o"](self.attend(q, k, v), self.binary))
        z = self.normalize(x, index * 2 + 1)
        h = layer["up"](z, self.binary).relu()
        return self.activate(x + layer["down"](h, self.binary))

    @torch.no_grad()
    def init_binary_scales(self):
        self.binary = True
        for layer in self.layers:
            for matrix in layer.values():
                matrix.scale.copy_(matrix.weight.abs().mean(dim=1))
        self.clamp_scales()

    @torch.no_grad()
    def clamp_scales(self):
        for layer in self.layers:
            for matrix in layer.values():
                matrix.scale.clamp_(0.0, 65535 / 65536)
