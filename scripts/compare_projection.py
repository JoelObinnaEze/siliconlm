"""Run equal-interface, full D64 Q projection simulation and FPGA routing."""
import argparse
import json
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np

from build_fpga import BOARD, route, synthesize
from siliconlm.compiler.export import load_artifacts
from siliconlm.compiler.projection_codegen import projection_sources
from siliconlm.dataset import read_split
from siliconlm.factors import FactoredProjection
from siliconlm.integer_ref import IntegerModel, rdiv, sat8
from verify_rtl import ROOT, run

SIZES = (1, 2, 3, 4, 5, 8, 12, 16)


def vectors(model, cases):
    rows = []
    for row in cases:
        trace = []
        model.generate(model.profile.encode(row.prompt), 1, trace)
        rows.extend(step["layers"][0]["norm_attn"] for step in trace)
        if len(rows) >= 16:
            return rows[:16]
    raise ValueError("need sixteen pre-Q vectors")


def measure(args):
    manifest, weights = load_artifacts(args.model)
    model = IntegerModel.from_manifest(manifest, weights)
    q, scales = weights["layers.0.q.weight"], weights["layers.0.q.scale"]
    factor = weights.get("factors", {}).get("q")
    rank = factor["rank"] if factor else 0
    args.output.mkdir(parents=True, exist_ok=True)
    source = args.output / "projection_constants.sv"
    source.write_text(projection_sources(q, scales, factor), encoding="ascii")
    real = vectors(model, read_split(args.data, "train"))
    stimuli = [(n, 0, real[:n]) for n in SIZES] + [
        (3, 1, [[0]*64, [-128]*64, [127]*64]),
        (5, 1, [[-128, 127]*32, *real[:4]]),
    ]
    cases = []
    for count, stall, rows in stimuli:
        if factor:
            projection = FactoredProjection(factor)
            acc, values = [], []
            for row in rows:
                trace = {}
                values.append(projection(row, trace))
                acc.append(trace["second"])
        else:
            acc = np.asarray(rows, dtype=int) @ (q.astype(int)*2-1).T
            values = [[sat8(rdiv(int(value)*int(scale), 65536)) for value, scale in zip(row, scales, strict=True)]
                      for row in acc]
        cases.append(f"{count} {stall}\n" + "\n".join(
            f"{sample} {a} {y}" for sample, a, y in zip(
            np.ravel(rows), np.ravel(acc), np.ravel(values), strict=True)) + "\n")
    def run_variant(systolic):
        path = args.output / ("systolic" if systolic else "parallel")
        path.mkdir(exist_ok=True)
        (path / "vectors.txt").write_text("".join(cases), encoding="ascii")
        rtl = [str(ROOT / "rtl/experiment" / name) for name in ("projection_bench.sv", "projection_compare.sv")]
        rtl.append(str(source.resolve()))
        tb = str(ROOT / "tests/rtl/projection_bench_tb.sv")
        run(["verilator", "--binary", "--assert", "--timing", "-j", "4",
             "--top-module", "projection_bench_tb", f"-GSYSTOLIC={systolic}", f"-GRANK={rank}",
             f"-I{ROOT/'rtl/common'}", *rtl, tb], path, "compile.log")
        output = run([str((path / "obj_dir/Vprojection_bench_tb").resolve())], path, "sim.log", timeout=120)
        measurements = []
        labels = ("tokens", "stall_test", "cycles", "staging", "clear", "compute", "writeback", "intermediate", "stalls")
        for line in output.splitlines():
            if line.startswith("PROJECTION "):
                row = dict(zip(labels, map(int, line.split()[1:]), strict=True))
                if systolic:
                    ops = row["tokens"]*64*(2*rank if rank else 64)
                    row.update(valid_accumulations=ops, overall_utilization=ops/(16*row["cycles"]),
                               compute_utilization=ops/(16*row["compute"]))
                measurements.append(row)
        assert len(measurements) == len(stimuli)
        (path / "cycles.json").write_text(json.dumps(measurements, indent=2) + "\n", encoding="ascii")
        if not args.sim_only:
            rtl.append(str(ROOT / "rtl/experiment/projection_route.sv"))
            synthesize(path.resolve(), "projection_route", rtl, 27000000, (("SYSTOLIC", systolic), ("RANK", rank)))
            cells = json.loads((path / "synth.json").read_bytes())["modules"]["projection_route"]["cells"]
            (path / "primitives.json").write_text(json.dumps(Counter(c["type"] for c in cells.values()),
                                                            sort_keys=True, indent=2) + "\n")
            (path / "timing.sdc").write_text("create_clock -name clk_27m -period 37.037 [get_ports {clk}]\n")
            route(path.resolve(), BOARD / "tangnano20k.cst", 27, args.seed)

    (args.output / "experiment.json").write_text(json.dumps(dict(
        model_id=manifest["model_id"], build_id=manifest["build_id"], rank=rank,
        scale_bits=factor["scale_bits"] if factor else 16, route_seed=args.seed, clock_mhz=27
    ), indent=2) + "\n", encoding="ascii")
    with ThreadPoolExecutor(max_workers=2) as pool:
        list(pool.map(run_variant, (0, 1)))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--model", type=Path, required=True)
    parser.add_argument("--data", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--seed", type=int, default=42)
    parser.add_argument("--sim-only", action="store_true")
    measure(parser.parse_args())


if __name__ == "__main__":
    main()
