import argparse
import math
import random
import subprocess
from pathlib import Path

from siliconlm.compiler.export import compile_model, fixture
from siliconlm.compiler.fixed_codegen import fixed_tile
from siliconlm.compiler.packing import mem_text, pack
from siliconlm.config import PROFILES
from siliconlm.integer_ref import binary_dot, rdiv

ROOT = Path(__file__).resolve().parents[1]


def sources(*dirs):
    return [str(path) for directory in dirs for path in sorted((ROOT / directory).glob("*.sv"))]


def run(args, cwd, name, timeout=600):
    print("+", " ".join(map(str, args)), flush=True)
    done = subprocess.run(args, cwd=cwd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                          text=True, errors="replace", timeout=timeout)
    (cwd / name).write_text(done.stdout, encoding="utf-8")
    if done.returncode:
        print(done.stdout, end="")
        raise SystemExit(done.returncode)
    return done.stdout


def verilate(cwd, top, rtl, *extra):
    binary = cwd / f"obj_{top}" / f"V{top}"
    run(["verilator", "--binary", "--assert", "--timing", "-j", "4", "--top-module", top,
         "--Mdir", str(binary.parent), f"-I{ROOT / 'rtl/common'}", f"-I{cwd}",
         *extra, *rtl], cwd, f"{top}-compile.log")
    return binary


def write_micro_vectors(cwd, seed):
    cwd.mkdir(parents=True, exist_ok=True)
    rng = random.Random(seed)
    profile = PROFILES["micro16"]
    tensors = fixture(profile, seed)
    signs = tensors["layers.0.q.weight"]
    scales = tensors["layers.0.q.scale"]
    (cwd / "micro_fixed.sv").write_text(fixed_tile(dict(enumerate(signs)), 16, "micro_fixed"),
                                       encoding="utf-8")
    (cwd / "micro_signs.mem").write_text(mem_text(pack(signs, "sign"), 8), encoding="utf-8")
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
    rtl = sources("rtl/compute", "rtl/memory", "rtl/micro")
    # The storage probe is a separate synthesis top with different memory dimensions.
    rtl = [name for name in rtl if not name.endswith("/storage_probe.sv")]
    rtl += [str(cwd / "micro_fixed.sv"), str(ROOT / "tests/rtl/primitive_tb.sv")]
    binary = verilate(cwd, "primitive_tb", rtl)
    print(run([str(binary)], cwd, "primitive_tb.log", timeout=30), end="")


def storage_probe(build, seed):
    profile = PROFILES["nano64"]
    cwd = compile_model(profile, fixture(profile, seed), "resident", build / "generated")
    rtl = sources("rtl/compute", "rtl/memory")
    script = f"read_slang -D SYNTHESIS -I{cwd} --top storage_probe " + " ".join(rtl)
    script += "; synth_gowin -top storage_probe -family gw2a -json storage_probe.json; check -assert; stat"
    output = run(["yosys", "-Q", "-m", "slang", "-p", script], cwd, "storage_probe.log")
    print(output[output.rfind("=== storage_probe ==="):])


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("test", choices=("micro", "storage-probe"))
    parser.add_argument("--build", type=Path, default=ROOT / "build")
    parser.add_argument("--seed", type=int, default=42)
    args = parser.parse_args()
    {"micro": micro, "storage-probe": storage_probe}[args.test](args.build.resolve(), args.seed)


if __name__ == "__main__":
    main()
