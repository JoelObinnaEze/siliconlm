import argparse
import json
import random
from pathlib import Path

import torch
from torch.nn import functional as F

from .compiler.export import SCHEMA_VERSION, load_checkpoint
from .config import PROFILES
from .dataset import read_split
from .integer_ref import IntegerModel
from .model import Transformer


def minibatches(examples, size, rng=None, *, completion_only=False, encode=str.encode):
    indices = list(range(len(examples)))
    if rng is not None:
        rng.shuffle(indices)
    for start in range(0, len(indices), size):
        batch = [examples[i] for i in indices[start:start+size]]
        seqs = [encode(example.prompt + example.completion) for example in batch]
        length = max(map(len, seqs)) - 1
        inputs = torch.zeros((len(seqs), length), dtype=torch.long)
        targets = torch.full_like(inputs, -100)
        for i, (example, seq) in enumerate(zip(batch, seqs, strict=True)):
            inputs[i, :len(seq)-1] = torch.tensor(list(seq[:-1]))
            first_target = len(example.prompt)-1 if completion_only else 0
            targets[i, first_target:len(seq)-1] = torch.tensor(list(seq[first_target+1:]))
        yield inputs, targets


def run_epoch(model, examples, batch_size, optimizer=None, rng=None, *, completion_only=False):
    model.train(optimizer is not None)
    total_loss = count = correct = 0
    for inputs, targets in minibatches(examples, batch_size, rng, completion_only=completion_only,
                                       encode=model.profile.encode):
        with torch.set_grad_enabled(optimizer is not None):
            logits = model(inputs)
            loss = F.cross_entropy(logits.flatten(0, 1), targets.flatten())
        if optimizer is not None:
            optimizer.zero_grad()
            loss.backward()
            torch.nn.utils.clip_grad_norm_(model.parameters(), 1.0, error_if_nonfinite=True)
            optimizer.step()
            if model.binary:
                model.clamp_scales()
        valid = targets != -100
        items = int(valid.sum())
        total_loss += float(loss.detach()) * items
        correct += int(((logits.argmax(-1) == targets) & valid).sum())
        count += items
    return dict(loss=total_loss / count, teacher_forced_accuracy=correct / count)


def save_checkpoint(path, profile, model, mode, metadata):
    temporary = path.with_suffix(".tmp")
    torch.save(dict(version=SCHEMA_VERSION, architecture=profile.architecture(), mode=mode,
                    tensors=model.state_dict(), metadata=metadata), temporary)
    temporary.replace(path)


def fit(model, args, train, validation, metadata):
    mode = "binary" if model.binary else "float"
    rate = args.binary_lr if model.binary else args.float_lr
    optimizer = torch.optim.AdamW(model.parameters(), lr=rate)
    rng = random.Random(args.seed)
    best, stale = float("inf"), 0
    output = args.output / f"{mode}.pt"
    candidate = args.output / "candidate.pt"
    history = []
    with (args.output / f"{mode}.jsonl").open("w", encoding="utf-8", newline="\n") as log:
        for epoch in range(1, args.epochs + 1):
            row = dict(epoch=epoch, train=run_epoch(model, train, args.batch_size, optimizer, rng,
                                                   completion_only=args.completion_only),
                       validation=run_epoch(model, validation, args.batch_size,
                                            completion_only=args.completion_only))
            if model.binary:
                save_checkpoint(candidate, model.profile, model, mode, metadata)
                reference = IntegerModel(model.profile, load_checkpoint(candidate, model.profile))
                checked = validation[:args.exact_validation]
                encode = model.profile.encode
                expected = [(encode(e.prompt), encode(e.completion)) for e in checked]
                matches = sum(reference.generate(prompt, len(target)) == target for prompt, target in expected)
                row["deployment_validation"] = dict(matches=matches, count=len(checked))
            history.append(row)
            log.write(json.dumps(row, sort_keys=True) + "\n")
            log.flush()
            print(mode, json.dumps(row, sort_keys=True), flush=True)
            loss = row["validation"]["loss"]
            if loss < best:
                best, stale = loss, 0
                save_checkpoint(output, model.profile, model, mode, metadata | {"best_epoch": epoch})
            else:
                stale += 1
                if stale >= args.patience:
                    break
    if model.binary:
        candidate.unlink()
    model.load_state_dict(torch.load(output, weights_only=True, map_location="cpu")["tensors"])
    return history


def main():
    parser = argparse.ArgumentParser(description="Train float and binary transformers on CPU")
    parser.add_argument("--profile", choices=PROFILES, default="nano64")
    parser.add_argument("--data", type=Path, default=Path("data"))
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--seed", type=int, default=42)
    parser.add_argument("--epochs", type=int, default=20)
    parser.add_argument("--patience", type=int, default=5)
    parser.add_argument("--batch-size", type=int, default=64)
    parser.add_argument("--threads", type=int, default=4)
    parser.add_argument("--exact-validation", type=int, default=32)
    parser.add_argument("--float-lr", type=float, default=3e-4)
    parser.add_argument("--binary-lr", type=float, default=1e-4)
    parser.add_argument("--completion-only", action="store_true",
                        help="Keep prompt bytes as context and mask their prediction loss")
    args = parser.parse_args()
    if min(args.epochs, args.patience, args.batch_size, args.threads, args.exact_validation) < 1:
        parser.error("epoch, patience, batch, thread and exact validation limits must be positive")
    args.output.mkdir(parents=True, exist_ok=True)
    torch.manual_seed(args.seed)
    torch.set_num_threads(args.threads)
    torch.use_deterministic_algorithms(True)
    profile = PROFILES[args.profile]
    train = read_split(args.data, "train")
    validation = read_split(args.data, "validation")
    metadata = {key: value for key, value in vars(args).items() if key not in ("data", "output")}
    metadata |= {"dataset": json.loads((args.data / "metadata.json").read_bytes()),
                 "torch": str(torch.__version__)}
    (args.output / "training.json").write_bytes(json.dumps(metadata, indent=2, sort_keys=True).encode() + b"\n")
    model = Transformer(profile)
    fit(model, args, train, validation, metadata)
    model.init_binary_scales()
    fit(model, args, train, validation, metadata)


if __name__ == "__main__":
    main()
