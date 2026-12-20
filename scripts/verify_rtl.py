import argparse
import json
import math
import random
import subprocess
import zlib
from pathlib import Path

from siliconlm.benchmark import validate_traffic
from siliconlm.compiler.export import BACKENDS, compile_model, fixture, load_artifacts, load_checkpoint
from siliconlm.compiler.fixed_codegen import FIXED_STRATEGIES
from siliconlm.compiler.fixed_codegen import fixed_tile
from siliconlm.compiler.packing import mem_text, pack
from siliconlm.config import MATRICES, PROFILES
from siliconlm.host.protocol import ACTIVITY_COUNTERS, COUNTERS
from siliconlm.integer_ref import IntegerModel, binary_dot, rdiv

ROOT = Path(__file__).resolve().parents[1]


def sources(*dirs):
    return [str(path) for directory in dirs for path in sorted((ROOT / directory).glob("*.sv"))]


def run(args, cwd, name, timeout=600):
    print("+", " ".join(map(str, args)), flush=True)
    try:
        done = subprocess.run(args, cwd=cwd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                              text=True, errors="replace", timeout=timeout)
    except subprocess.TimeoutExpired as error:
        partial = (error.stdout or b"").decode("utf-8", errors="replace")
        (cwd / name).write_text(partial + f"\nTimed out after {timeout} seconds\n", encoding="utf-8")
        raise
    (cwd / name).write_text(done.stdout, encoding="utf-8")
    if done.returncode:
        print(done.stdout, end="")
        raise SystemExit(done.returncode)
    return done.stdout


def verilate(cwd, top, rtl, *extra):
    binary = cwd / f"obj_{top}" / f"V{top}"
    run(["verilator", "--binary", "--assert", "--timing", "--trace-vcd", "-j", "4", "--top-module", top,
         "--Mdir", str(binary.parent), f"-I{ROOT / 'rtl/common'}", f"-I{cwd}",
         *extra, *rtl], cwd, f"{top}-compile.log")
    return binary


def run_tb(binary, cwd, name, *args, timeout=30):
    try:
        return run([str(binary), *args], cwd, name, timeout=timeout)
    except (SystemExit, subprocess.TimeoutExpired):
        try:
            run([str(binary), *args, f"+WAVE={cwd / (binary.name + '.vcd')}"],
                cwd, f"{name}.wave", timeout=timeout)
        except (SystemExit, subprocess.TimeoutExpired):
            pass
        raise


def write_micro_vectors(cwd, seed):
    cwd.mkdir(parents=True, exist_ok=True)
    rng = random.Random(seed)
    profile = PROFILES["micro16"]
    tensors = fixture(profile, seed)
    signs = tensors["layers.0.q.weight"]
    scales = tensors["layers.0.q.scale"]
    (cwd / "micro_fixed.sv").write_text(fixed_tile(dict(enumerate(signs)), 16, "micro_fixed"),
                                       encoding="utf-8")
    groups = {row * 2 + word: signs[row, word*8:word*8+8] for row in range(16) for word in range(2)}
    (cwd / "micro_fixed_8.sv").write_text(fixed_tile(groups, 8, "micro_fixed_8"), encoding="utf-8")
    packed = pack(signs, "sign")
    (cwd / "micro_signs.mem").write_text(mem_text(packed, 8), encoding="utf-8")
    (cwd / "micro_signs.bin").write_bytes(packed)
    (cwd / "micro_params.svh").write_text(f"`define MICRO_SIGN_CRC 32'h{zlib.crc32(packed):08x}\n",
                                          encoding="utf-8")
    (cwd / "model_params.svh").write_text("`define MODEL_SIGN_BYTES 32\n`define MODEL_SIGN_CRC 32'h0\n",
                                          encoding="utf-8")
    (cwd / "micro_scales.mem").write_text(mem_text(scales, 16), encoding="utf-8")
    vectors = [[0] * 16, [127] * 16, [-128] * 16, [-128, 127] * 8,
               *[[rng.randrange(-128, 128) for _ in range(16)] for _ in range(28)]]
    with (cwd / "micro_vectors.txt").open("w", encoding="utf-8") as file:
        for x in vectors:
            y = [binary_dot(x, row, scale) for row, scale in zip(signs, scales, strict=True)]
            file.write(" ".join(bytes(v & 255 for v in reversed(row)).hex() for row in (x, y)) + "\n")
    roots = [0, 1, 2, 255, 256, 65535, 65536, 1073807360, 2147483647]
    roots.extend(rng.randrange(2**31) for _ in range(64))
    divisions = [(0, 1), (-1, 2), (1, 2), (7, 4), (-7, 4), (-2**31, 1), (-33554432, 262144)]
    divisions.extend((rng.randrange(-(2**30), 2**30), rng.randrange(1, 262145)) for _ in range(128))
    lines = [f"1 {s} 0 {math.isqrt(s)}" for s in roots]
    lines.extend(f"0 {n} {d} {rdiv(n, d)}" for n, d in divisions)
    (cwd / "math_vectors.txt").write_text("\n".join(lines) + "\n", encoding="utf-8")


def micro(build, seed):
    cwd = build / "micro-kernel"
    write_micro_vectors(cwd, seed)
    rtl = sources("rtl/compute", "rtl/memory")
    rtl = [name for name in rtl if not name.endswith("/storage_probe.sv")]
    rtl.append(str(ROOT / "rtl/micro/micro_kernel.sv"))
    rtl += [str(cwd / name) for name in ("micro_fixed.sv", "micro_fixed_8.sv")]
    rtl += [str(ROOT / name) for name in ("sim/sdram_model.sv", "tests/rtl/external_fixture.sv", "tests/rtl/primitive_tb.sv")]
    binary = verilate(cwd, "primitive_tb", rtl)
    print(run_tb(binary, cwd, "primitive_tb.log"), end="")


def storage_probe(build, seed):
    profile = PROFILES["nano64"]
    cwd = compile_model(profile, fixture(profile, seed), "resident", build / "generated")
    rtl = sources("rtl/compute", "rtl/memory")
    script = f"read_slang -D SYNTHESIS -I{cwd} --top storage_probe " + " ".join(rtl)
    script += "; synth_gowin -top storage_probe -family gw2a -json storage_probe.json; check -assert; stat"
    output = run(["yosys", "-Q", "-m", "slang", "-p", script], cwd, "storage_probe.log")
    print(output[output.rfind("=== storage_probe ==="):])


def trace_map(steps, context):
    result = {}
    for step in steps:
        pos = step["position"]

        def add(layer, stage, values, start=0):
            for index, value in enumerate(values, start):
                result[pos, layer, stage, index] = value

        add(-1, "embedding", step["embedding"])
        if "logits" in step:
            for stage in ("norm_final", "logits"):
                add(-1, stage, step[stage])
            add(-1, "winner", [step["winner"]])
        for layer, fields in enumerate(step["layers"]):
            for stage, values in fields.items():
                if stage == "factors":
                    for matrix, stages in values.items():
                        for part, data in stages.items():
                            add(layer, f"factor_{MATRICES.index(matrix)}_{part}", data)
                elif stage != "heads":
                    add(layer, stage, values)
            for head, fields in enumerate(fields["heads"]):
                add(layer, "score", fields["scores"], head * context)
                add(layer, "weight", fields["weights"], head * context)
                add(layer, "denominator", [fields["denominator"]], head)
    return result


def check_traces(path, expected, profile, model_id):
    cases = -2  # The reset-abort test emits a partial trace before the first complete request.
    with path.open(encoding="utf-8") as file:
        outstanding = {}
        for line in file:
            if line == "request\n":
                if cases >= 0 and outstanding:
                    raise AssertionError(f"case {cases}: missing trace at {next(iter(outstanding))}")
                cases += 1
                if cases >= 0:
                    outstanding = trace_map(expected[cases], profile.context)
            elif cases >= 0:
                pos, layer, stage, index, val = line.split()
                key = int(pos), int(layer), stage, int(index)
                target = outstanding.pop(key, None)
                if target != int(val):
                    raise AssertionError(f"{profile.name} {model_id} case {cases} "
                                         f"trace {key}: expected {target}, actual {val}")
        if outstanding or cases + 1 != len(expected):
            raise AssertionError(f"missing trace entries or cases: {path}")


def core(build, seed, profile, backend, checkpoint, full=False, artifact=None, edge=False,
         binary_lanes=8, dense_lanes=1, fixed_strategy="direct", constant_parameters=False, activity_trace=False,
         workloads=()):
    provenance = {"kind": "test-fixture", "seed": seed}
    tensors = fixture(profile, seed) if checkpoint is None else load_checkpoint(checkpoint, profile)
    if edge:
        tensors["embedding"][:] = [-128, 127] * (profile.dim // 2)
        tensors["position"][:] = [-128, 127] * (profile.dim // 2)
        tensors["norm"][:, ::2] = -32768
        tensors["norm"][:, 1::2] = 0
        for name, values in tensors.items():
            if name.endswith(".scale"):
                values[:] = 65535
    if checkpoint is not None:
        from hashlib import sha256

        provenance = {"kind": "trained", "checkpoint_sha256": sha256(checkpoint.read_bytes()).hexdigest()}
    cwd = artifact.resolve() if artifact is not None else compile_model(
        profile, tensors, backend, build / "generated", provenance=provenance,
        binary_lanes=binary_lanes, dense_lanes=dense_lanes, fixed_strategy=fixed_strategy,
        constant_parameters=constant_parameters,
    )
    manifest, tensors = load_artifacts(cwd)
    if manifest["backend"] != backend or manifest["architecture"]["name"] != profile.name:
        raise ValueError("artifact does not match requested core")
    engine = IntegerModel.from_manifest(manifest, tensors)
    rng = random.Random(seed)
    prompt = bytes((0, 65 % profile.vocab, profile.vocab - 1))
    cases = [(prompt, 3), (prompt[1:2], 1), (prompt, 3)]
    if full:
        long_prompt = bytes(token % profile.vocab for token in rng.randbytes(profile.context - 1))
        short_prompt = bytes(token % profile.vocab for token in rng.randbytes(profile.context - 4))
        cases += [(long_prompt, 1), (prompt[-1:], profile.context - 1), (short_prompt, 4), (prompt, 3)]
    for path in workloads:
        for line in path.read_bytes().splitlines():
            workload = json.loads(line)
            cases.append((bytes.fromhex(workload["prompt_hex"]), workload["generate_len"]))
    traces = []
    with (cwd / "core_vectors.txt").open("w", encoding="utf-8") as file:
        for prompt, count in cases:
            steps = []
            expected = engine.generate(prompt, count, steps)
            traces.append(steps)
            file.write(f"{len(prompt)} {count} " + " ".join(f"{b:02x}" for b in prompt + expected) + "\n")
    rtl = [name for name in sources("rtl/compute", "rtl/memory", "rtl/model", "rtl/control")
           if not name.endswith("/storage_probe.sv")]
    if "systolic_prefill" in manifest:
        rtl.extend(str(ROOT / "rtl/experiment" / f"{name}.sv")
                   for name in ("projection_bench", "projection_compare"))
    rtl += [str(cwd / "fixed_tile.sv"), str(ROOT / "tests/rtl/core_tb.sv")]
    rtl += [str(ROOT / name) for name in ("sim/sdram_model.sv", "tests/rtl/external_fixture.sv")]
    binary = verilate(cwd, "core_tb", rtl, "-DSIM_TRACE")
    trace_path = cwd / "rtl_trace.txt"
    waveform = (f"+WAVE={cwd / 'request_activity.vcd'}",) if activity_trace else ()
    log = run_tb(binary, cwd, "core_tb.log", f"+TRACE={trace_path}",
                 f"+STAGE_CYCLES={cwd / 'stage_cycles.txt'}", *waveform, timeout=240)
    check_traces(trace_path, traces, profile, manifest["model_id"])
    stats = [list(map(int, line.split()[1:])) for line in log.splitlines() if line.startswith("COUNTERS ")]
    activity = [list(map(int, line.split()[1:])) for line in log.splitlines() if line.startswith("ACTIVITY ")]
    if manifest.get("activity_version"):
        assert len(activity) == len(stats)
    for index, (row, (prompt, count)) in enumerate(zip(stats, cases, strict=True)):
        _, total, first, decode, stall, steps, projections = row[:7]
        assert total == first + decode and stall == 3 * count
        assert steps == len(prompt) + count - 1 and projections == count
        counters = dict(zip(COUNTERS, row[1:], strict=True))
        if activity:
            counters.update(zip(ACTIVITY_COUNTERS, activity[index], strict=True))
        validate_traffic(manifest, counters)
    print(log, end="")
    print(f"Exact every-stage, logit, and byte parity: {profile.name}/{backend} {manifest['model_id']}")
    return stats


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("test", choices=("micro", "storage-probe", "core", "compare"))
    parser.add_argument("--build", type=Path, default=ROOT / "build")
    parser.add_argument("--seed", type=int, default=42)
    parser.add_argument("--profile", choices=PROFILES, default="micro16")
    parser.add_argument("--backend", choices=BACKENDS, default="resident")
    parser.add_argument("--checkpoint", type=Path)
    parser.add_argument("--model-dir", type=Path)
    parser.add_argument("--full", action="store_true")
    parser.add_argument("--edge", action="store_true")
    parser.add_argument("--binary-lanes", type=int, choices=(1, 2, 4, 8, 16), default=8)
    parser.add_argument("--dense-lanes", type=int, choices=(1, 2, 4, 8), default=1)
    parser.add_argument("--fixed-strategy", choices=FIXED_STRATEGIES, default="direct")
    parser.add_argument("--constant-parameters", action="store_true")
    parser.add_argument("--activity-trace", action="store_true", help="Save the full request waveform as a VCD")
    parser.add_argument("--workloads", type=Path, action="append", default=[])
    args = parser.parse_args()
    if args.edge and (args.checkpoint or args.model_dir):
        parser.error("edge numerics use a generated fixture")
    build = args.build.resolve()
    if args.test == "micro":
        micro(build, args.seed)
    elif args.test == "storage-probe":
        storage_probe(build, args.seed)
    else:
        hardware = dict(binary_lanes=args.binary_lanes, dense_lanes=args.dense_lanes)
        compared = BACKENDS if PROFILES[args.profile].alphabet else BACKENDS[:-1]
        for backend in compared if args.test == "compare" else (args.backend,):
            artifact = args.model_dir
            if artifact and args.test == "compare":
                artifact = artifact / backend
                if (args.binary_lanes, args.dense_lanes) != (8, 1):
                    matches = [path.parent for path in artifact.glob("*/model_manifest.json")
                               if json.loads(path.read_bytes()).get("hardware") == hardware]
                    if len(matches) != 1:
                        parser.error(f"expected one {backend} export for {hardware} under {artifact}, "
                                     f"found {len(matches)}")
                    artifact = matches[0]
            core(build, args.seed, PROFILES[args.profile], backend, args.checkpoint, args.full,
                 artifact, args.edge, args.binary_lanes, args.dense_lanes,
                 args.fixed_strategy if backend == "hardwired" else "direct",
                 args.constant_parameters and backend == "hardwired", args.activity_trace, args.workloads)


if __name__ == "__main__":
    main()
