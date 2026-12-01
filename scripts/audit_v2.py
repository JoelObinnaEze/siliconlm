"""Independently replay the archived D8 benchmark and check a trained tiled export."""

import argparse
from collections import Counter
from itertools import product
import json
import math
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

from siliconlm.compiler.export import load_artifacts
from siliconlm.config import PROFILES
from siliconlm.integer_ref import IntegerModel


def audit_board(normal, results):
    manifest, tensors = load_artifacts(normal)
    engine = IntegerModel(PROFILES["hardwired8"], tensors)
    seen = {}
    image_counts = {}
    workload_ids = None
    for report in sorted(results.glob("bench-*-board.json")):
        archive = json.loads(report.read_bytes())
        meta = archive["metadata"]
        rows = archive["runs"]
        assert meta["measurement_kind"] == "board" and meta["model_id"] == manifest["model_id"]
        assert (meta["workloads"], meta["warmups"], meta["repetitions"], meta["failed"]) == (53, 3, 10, 0)
        assert len(rows) == 530
        keys = Counter((r["prompt_id"], r["run_index"]) for r in rows)
        ids = {key[0] for key in keys}
        assert keys == Counter(product(ids, range(10))) and len(ids) == 53
        if workload_ids is None:
            workload_ids = ids
        assert workload_ids == ids
        for r in rows:
            prompt = bytes.fromhex(r["prompt_hex"])
            p, g = len(prompt), r["generate_len"]
            n = p + g - 1
            assert r["transformer_steps"] == n and r["output_projections"] == g
            case = r["prompt_id"]
            if case not in seen:
                seen[case] = (prompt, g, engine.generate(prompt, g).hex())
            assert seen[case] == (prompt, g, r["expected_hex"])
            assert r["expected_hex"] == r["output_hex"] and r["exact_match"]
            assert r["build_id"] == meta["build_id"] and r["clock_hz"] == meta["clock_hz"] == 27_000_000
            assert math.isclose(r["core_tokens_per_s"], g * 27_000_000 / r["core_cycles"])
            assert math.isclose(r["wall_tokens_per_s"], g / r["wall_time_s"])
            assert 0 < r["first_token_wall_s"] <= r["wall_time_s"]
            assert r["first_token_cycles"] + r["decode_cycles"] == r["core_cycles"]
            assert r["prefill_cycles"] + 32 * 17 == r["first_token_cycles"]
            assert r["compute_cycles"] + r["control_cycles"] + r["memory_wait_cycles"] == r["core_cycles"]
            assert 0 < r["activation_access_cycles"] <= r["compute_cycles"]
            assert r["kv_writes"] == 16 * n and r["kv_reads"] == sum(16 * step for step in range(1, n + 1))
            assert (r["specialized_rows"], r["specialized_terms"], r["sign_rom_reads"]) == {
                "resident": (0, 0, 64 * n), "external": (0, 0, 0),
                "hybrid": (4 * n, 32 * n, 60 * n), "hardwired": (56 * n, 512 * n, 0),
            }[r["backend"]]
            reads = 64 * n if r["backend"] == "external" else 0
            assert r["external_read_bytes"] == reads and r["external_read_transactions"] * 16 == reads
            assert r["external_write_transactions"] == r["external_write_bytes"] == 0
            issues = (8 * 4 + 56) * n + (32 * 8 + 8) * g
            expected = (0, issues) if meta["hardware"].get("constant_parameters") else (issues, 0)
            assert (r["nonbinary_rom_reads"], r["constant_selector_issues"]) == expected
        image_counts[report.name] = len(rows)
    assert len(image_counts) == 9 and len(seen) == 53
    return {"measured_exact": sum(image_counts.values()), "workloads": len(seen), "images": image_counts}


def audit_tiled(model):
    manifest, _ = load_artifacts(model)
    assert manifest["backend"] == "hardwired" and manifest["hardware"]["fixed_strategy"] == "tiled"
    assert set(manifest["memories"]) == {"exp_lut.mem"}
    raw = (model / "signs.bin").read_bytes()
    corners = list(product((-128, 127), repeat=4))
    basis = [tuple(int(axis == lane) for axis in range(4)) for lane in range(4)]
    vectors = []
    parts = 0
    for row in manifest["specialized_rows"]:
        tensor = manifest["tensors"][f"layers.{row['layer']}.{row['matrix']}.weight"]
        width = row["coefficients"]
        offset = tensor["offset"] + row["row"] * (width // 8)
        for part in range(width // 4):
            packed = raw[offset + part // 2] >> (4 * (part % 2))
            signs = [1 if (packed >> lane) & 1 else -1 for lane in range(4)]
            for activation in corners + basis:
                word = sum((value & 255) << (8 * lane) for lane, value in enumerate(activation))
                expected = sum(sign * value for sign, value in zip(signs, activation, strict=True))
                vectors.append(f"{word:08x} {row['scale_row']:04x} {part:02x} {expected}\n")
            parts += 1
    assert parts * 4 == manifest["counts"]["binary"]
    with TemporaryDirectory(prefix="siliconlm-tile-") as path:
        path = Path(path)
        (path / "vectors.txt").write_text("".join(vectors), encoding="ascii")
        (path / "audit.sv").write_text('''module tile_audit;
    reg [31:0] x;
    reg [15:0] row;
    reg [7:0] part;
    wire hit;
    wire signed [31:0] sum;
    integer file, status, expected, count = 0;
    fixed_tile dut (.*);
    initial begin
        file = $fopen("vectors.txt", "r");
        if (file == 0) $fatal(1, "cannot open vectors");
        do begin
            status = $fscanf(file, "%h %h %h %d", x, row, part, expected);
            if (status == 4) begin
                #1;
                if (!hit || sum !== expected) $fatal(1, "row %d part %d x %h", row, part, x);
                count++;
            end
        end while (status == 4);
        $display("Checked %0d tiled vectors", count);
        $finish;
    end
endmodule
''', encoding="ascii")
        subprocess.run(["verilator", "--binary", "--timing", "--top-module", "tile_audit", "-j", "4",
                        str(model.resolve() / "fixed_tile.sv"), "audit.sv"], cwd=path, check=True,
                       stdout=subprocess.DEVNULL)
        checked = subprocess.check_output([str(path / "obj_dir/Vtile_audit")], cwd=path, text=True)
        assert f"Checked {len(vectors)} tiled vectors" in checked
    return {"model_id": manifest["model_id"], "parts": parts, "vectors": len(vectors)}


def audit_memory(model, premap):
    top = json.loads(premap.read_bytes())["modules"]["tangnano20k"]
    assert set(top["ports"]) == {"clk", "reset_button", "uart_rx_pin", "uart_tx_pin", "led"}
    initialized = []
    dynamic = []
    for name, cell in top["cells"].items():
        if cell["type"] != "$mem_v2":
            continue
        params = cell["parameters"]
        width = int(params["WIDTH"], 2)
        size = int(params["SIZE"], 2)
        contents = params["INIT"]
        assert len(contents) == width * size
        if set(contents) == {"x"}:
            dynamic.append(name)
        else:
            packed = int(contents, 2)
            actual = [(packed >> (i * width)) & ((1 << width) - 1) for i in range(size)]
            expected = [int(text, 16) for text in (model / "exp_lut.mem").read_text().splitlines()]
            assert name.endswith(".attn.exponential.contents") and actual == expected
            initialized.append(name)
    assert len(initialized) == 1 and len(dynamic) == 10
    return {"initialized_algorithmic": initialized, "uninitialized_runtime": sorted(dynamic),
            "physical_ports": sorted(top["ports"])}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--normal-d8", type=Path, required=True)
    parser.add_argument("--tiled", type=Path, nargs="+", required=True)
    parser.add_argument("--premap", type=Path, nargs="+", help="one pre-map netlist per tiled export")
    parser.add_argument("--results", type=Path, default=Path("results/v2"))
    args = parser.parse_args()
    report = {"board": audit_board(args.normal_d8, args.results), "tiled": [audit_tiled(m) for m in args.tiled]}
    if args.premap:
        for item, model, netlist in zip(report["tiled"], args.tiled, args.premap, strict=True):
            item["memory"] = audit_memory(model, netlist)
    print(json.dumps(report, indent=2, sort_keys=True))
