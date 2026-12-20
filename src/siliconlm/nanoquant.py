"""CPU NanoQuant adaptation for the single-block diagnostic model."""
import argparse
import copy
import json
import random
from hashlib import sha256
from pathlib import Path

import torch
from torch import nn
from torch.nn import functional as F

from .compiler.export import load_checkpoint
from .compiler.packing import pack
from .config import MATRICES, PROFILES
from .dataset import read_split
from .integer_ref import IntegerModel
from .model import Transformer, fake_quant, ste
from .train import minibatches


def signs(x):
    return torch.where(x >= 0, 1., -1.)


def diagonal(x):
    second = x.square().mean(0)
    return (0.8 * second + 0.2 * second.mean()).clamp_min(1e-16).sqrt()


def initialize(weight, x, grad, rank):
    d_in, d_out = diagonal(x), diagonal(grad)
    target = d_out[:, None] * weight * d_in
    norm = target.square().mean().sqrt().clamp_min(1e-12)
    target = target / norm
    left, singular, right = torch.linalg.svd(target, full_matrices=False)
    u, v = left[:, :rank] * singular[:rank].sqrt(), right[:rank].T * singular[:rank].sqrt()
    penalty, ridge = 1., .01
    eye = torch.eye(rank)

    def proxy(a):
        return signs(a) * a.abs().mean(1, keepdim=True)

    zu, zv = proxy(u), proxy(v)
    du, dv = torch.zeros_like(u), torch.zeros_like(v)
    for _ in range(32):
        u = torch.linalg.solve(v.T @ v + (penalty+ridge)*eye, v.T @ target.T + penalty*(zu-du).T).T
        v = torch.linalg.solve(u.T @ u + (penalty+ridge)*eye, u.T @ target + penalty*(zv-dv).T).T
        zu, zv = proxy(u + du), proxy(v + dv)
        du, dv = du + u - zu, dv + v - zv
    u, v = (u + du) / d_out[:, None], (v + dv) / d_in[:, None]
    u, v = u * norm.sqrt(), v * norm.sqrt()
    balance = (v.norm() / u.norm().clamp_min(1e-12)).sqrt()
    u, v = u * balance, v / balance
    return u, v, v.abs().mean(1), u.abs().mean(1)


class FactorLinear(nn.Module):
    def __init__(self, initial, bits=16):
        super().__init__()
        for name, data in zip(("u", "v", "s_in", "s_out"), initial, strict=True):
            self.register_parameter(name, nn.Parameter(data.clone()))
        self.bits = bits

    def forward(self, x, binary):
        sin, sout = self.s_in, self.s_out
        if binary:
            sin, sout = (fake_quant(s, 1 << self.bits, 0, (1 << self.bits)-1) for s in (sin, sout))
        pre = x * sin
        if binary:
            pre = fake_quant(pre, 4096, -32768, 32767)
        first = pre @ ste(self.v, signs(self.v))
        output = first @ ste(self.u, signs(self.u)).T * sout
        return fake_quant(output, 16, -128, 127) if binary else output

    def export(self, bits):
        factor = 1 << bits
        return dict(rank=self.u.shape[1], scale_bits=bits,
                    u=(self.u >= 0).int().tolist(), v=(self.v >= 0).int().tolist(),
                    s_in=(fake_quant(self.s_in, factor, 0, factor-1)*factor).int().tolist(),
                    s_out=(fake_quant(self.s_out, factor, 0, factor-1)*factor).int().tolist())


def read_model(profile, path, binary):
    model = Transformer(profile, binary)
    model.load_state_dict(torch.load(path, map_location="cpu", weights_only=True)["tensors"])
    return model


def calibrate(teacher, x, targets):
    stats, handles = {}, []
    mask = targets != -100
    for name, linear in teacher.layers[0].items():
        def hook(module, args, output, name=name):
            entry = [args[0].detach()[mask]]
            output.register_hook(lambda grad: entry.append(grad.detach()[mask]))
            stats[name] = entry
        handles.append(linear.register_forward_hook(hook))
    logits = teacher(x)
    F.cross_entropy(logits.flatten(0, 1), targets.flatten(), reduction="sum").backward()
    for handle in handles:
        handle.remove()
    with torch.no_grad():
        block_in = teacher.embedding[x] + teacher.position[:x.shape[1]]
        block_out = teacher.block(block_in, 0, teacher.layers[0])
    return stats, block_out, logits.detach()


def reconstruct(base, initialized, x, mask, target, logits, steps=24):
    model = copy.deepcopy(base).requires_grad_(False)
    for name, initial in initialized.items():
        model.layers[0][name] = FactorLinear(initial)
    opt = torch.optim.Adam(list(p for p in model.parameters() if p.requires_grad), lr=.003)
    with torch.no_grad():
        embedding = model.activate(model.embedding)
        position = model.activate(model.position)
        block_in = model.activate(embedding[x] + position[:x.shape[1]])
    for _ in range(steps):
        opt.zero_grad()
        block = model.block(block_in, 0, model.layers[0])
        F.mse_loss(block[mask], target[mask]).backward()
        opt.step()
        clamp(model, initialized)
    for name in initialized:
        model.layers[0][name].u.requires_grad_(False)
        model.layers[0][name].v.requires_grad_(False)
    for _ in range(steps):
        opt.zero_grad()
        predictions = model(x)[mask] / 2
        F.kl_div(predictions.log_softmax(-1), (logits[mask]/2).softmax(-1), reduction="batchmean").backward()
        opt.step()
        clamp(model, initialized)
    return model


@torch.no_grad()
def clamp(model, names):
    for name in names:
        for scale in (model.layers[0][name].s_in, model.layers[0][name].s_out):
            scale.clamp_(0., 65535/65536)


def scores(profile, tensors, factors, cases):
    engine = IntegerModel(profile, tensors, factors=factors)
    exact, loss, failures = 0, 0., []
    for row in cases:
        prompt, expected = profile.encode(row.prompt), profile.encode(row.completion)
        trace = []
        out = engine.generate(prompt, len(expected), trace)
        exact += out == expected
        if out != expected:
            failures.append(dict(prompt=row.prompt, expected=row.completion,
                                 actual=bytes(profile.display_byte(b) for b in out).decode()))
        for step, token in zip(trace[len(prompt)-1:], expected, strict=True):
            logits = torch.tensor(step["logits"], dtype=torch.float32) / 256
            loss += float(-logits.log_softmax(0)[token])
    return dict(exact=exact, count=len(cases), mean_ce=loss/sum(len(row.completion) for row in cases),
                failures=failures)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--data", type=Path, required=True)
    parser.add_argument("--checkpoints", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    torch.manual_seed(42)
    torch.set_num_threads(1)
    torch.use_deterministic_algorithms(True)
    profile = PROFILES["hardwired64"]
    teacher = read_model(profile, args.checkpoints / "float.pt", False)
    base = read_model(profile, args.checkpoints / "binary.pt", True)
    tensors = load_checkpoint(args.checkpoints / "binary.pt", profile)
    digest = sha256(b"".join(pack(tensors[name], kind) for name, _, kind in profile.tensors())).hexdigest()
    train = read_split(args.data, "train")
    validation = read_split(args.data, "validation")
    indices = random.Random(42).sample(range(len(train)), 192)
    x, targets = next(minibatches([train[i] for i in indices], len(indices), encode=profile.encode))
    stats, block_out, logits = calibrate(teacher, x, targets)
    controls, initial = [], {}

    def run(label, ranks, steps=24):
        model = reconstruct(base, {m: initial[m, rank] for m, rank in ranks.items()},
                            x, targets != -100, block_out, logits, steps)
        rows = []
        for bits in (8, 12, 16):
            factors = {m: model.layers[0][m].export(bits) for m in ranks}
            quality = scores(profile, tensors, factors, validation)
            sign_bits = sum(sum(profile.shapes()[m]) * r for m, r in ranks.items())
            scale_bits = sum(sum(profile.shapes()[m]) * bits for m in ranks)
            row = dict(label=label, ranks=ranks, bits=bits, refinement_steps=steps, validation=quality,
                       factor_sign_bits=sign_bits, scale_bits=scale_bits)
            print(json.dumps(row, sort_keys=True), flush=True)
            (args.output / f"{label}-q{bits}.json").write_text(json.dumps(
                dict(profile=profile.name, base_digest=digest, projections=factors),
                separators=(",", ":"), sort_keys=True) + "\n", encoding="utf-8")
            rows.append(row)
        return sorted(rows, key=lambda row: (-row["validation"]["exact"], row["validation"]["mean_ce"]))

    for m in MATRICES:
        for rank in (8, 16, 24, 32):
            initial[m, rank] = initialize(teacher.layers[0][m].weight.detach(), *stats[m], rank)
            controls.extend(run(f"{m}{rank}", {m: rank}))

    def best_rank(name):
        rows = [row for row in controls if name in row["ranks"]]
        return min(rows, key=lambda row: (-row["validation"]["exact"], row["ranks"][name],
                                          row["validation"]["mean_ce"]))["ranks"][name]

    ranks = {m: best_rank(m) for m in MATRICES}
    best = sorted(controls, key=lambda row: (-row["validation"]["exact"], row["validation"]["mean_ce"]))
    pair = sorted(ranks, key=lambda m: next(i for i, row in enumerate(best) if m in row["ranks"]))[:2]
    controls.extend(run("pair", {m: ranks[m] for m in pair}))
    controls.extend(run("all", ranks))
    controls.extend(run("all16", {m: max(16, rank) for m, rank in ranks.items()}))
    controls.extend(run("all-tuned", ranks, steps=96))
    controls.extend(run("keep-q", {m: ranks[m] for m in ranks if m != "q"}, steps=96))
    (args.output / "sweep.json").write_text(json.dumps(dict(
        upstream="bd1802a31a5eea936a7925eff0004eff696f2b91", calibration_indices=indices,
        calibration_sha256=sha256((args.data / "train.jsonl").read_bytes()).hexdigest(),
        teacher_sha256=sha256((args.checkpoints / "float.pt").read_bytes()).hexdigest(),
        base_digest=digest, trials=controls), indent=2, sort_keys=True) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
