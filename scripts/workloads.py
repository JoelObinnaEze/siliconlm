import json
from pathlib import Path

from siliconlm.dataset import make_splits

out = Path("tests/fixtures/workloads.jsonl")
counts = {}
with out.open("w", encoding="utf-8", newline="\n") as file:
    for item in make_splits(42)["test"]:
        index = counts.get(item.task, 0) + 1
        counts[item.task] = index
        if index <= 4:
            row = dict(id=f"{item.task.lower()}-{index}", prompt_hex=item.prompt.encode().hex(),
                       generate_len=len(item.completion), task_expected_hex=item.completion.encode().hex())
            file.write(json.dumps(row, sort_keys=True) + "\n")
    for p in (4, 16, 32, 48):
        prompt = (b"UP:0123456789" * 5)[:p-1] + b">"
        for g in (1, 8, 16):
            if p + g <= 64:
                file.write(json.dumps(dict(id=f"context-{p}-{g}", prompt_hex=prompt.hex(),
                                          generate_len=g), sort_keys=True) + "\n")
    for p, g in ((1, 63), (63, 1)):
        prompt = (b"\x00\xffSL" * 16)[:p]
        file.write(json.dumps(dict(id=f"boundary-{p}-{g}", prompt_hex=prompt.hex(),
                                  generate_len=g), sort_keys=True) + "\n")
