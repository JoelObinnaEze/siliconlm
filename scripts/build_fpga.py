import argparse
import hashlib
import json
import shutil
import subprocess
from pathlib import Path

from siliconlm.compiler.export import BACKENDS, compile_model, fixture, load_artifacts, load_checkpoint
from siliconlm.compiler.fixed_codegen import FIXED_STRATEGIES
from siliconlm.config import PROFILES
from verify_rtl import ROOT, run, sources, write_micro_vectors

BOARD = ROOT / "rtl/board/tangnano20k"
DEVICE = "GW2AR-LV18QN88C8/I7"
FAMILY = "GW2A-18C"


def program(cwd, programmer):
    if Path(programmer).stem.lower() == "programmer_cli":
        run([programmer, "--device", "GW2AR-18C", "--cable-index", "1", "--channel", "0",
             "--operation_index", "2", "--fsFile", str(cwd / "siliconlm.fs"),
             "--output", str(cwd / "program.log")], cwd, "program-stdout.log", timeout=60)
        output = (cwd / "program-stdout.log").read_text(encoding="utf-8")
        if 'Operation "SRAM Program"' not in output or "Finished." not in output:
            raise ValueError("Gowin Programmer did not report SRAM programming success")
    else:
        run([programmer, "-b", "tangnano20k", "-m", "siliconlm.fs"], cwd, "program.log", timeout=60)


def model_artifact(args):
    if args.model_dir:
        source = args.model_dir.resolve()
        manifest, _ = load_artifacts(source)
        if manifest["architecture"]["name"] != args.profile or manifest["backend"] != args.backend:
            raise ValueError("artifact does not match PROFILE and BACKEND")
        return source, manifest
    profile = PROFILES[args.profile]
    if args.checkpoint:
        tensors = load_checkpoint(args.checkpoint, profile)
        origin = {"kind": "trained", "checkpoint_sha256": hashlib.sha256(args.checkpoint.read_bytes()).hexdigest()}
    else:
        tensors = fixture(profile, args.seed)
        origin = {"kind": "test-fixture", "seed": args.seed}
    source = compile_model(profile, tensors, args.backend, args.build.resolve() / "generated", provenance=origin,
                           binary_lanes=args.binary_lanes, dense_lanes=args.dense_lanes,
                           fixed_strategy=args.fixed_strategy, constant_parameters=args.constant_parameters)
    return source, json.loads((source / "model_manifest.json").read_bytes())


def synthesize(cwd, top, rtl, clock_hz, parameters=(), parameter_storage=None, strict_storage=False):
    config = " ".join(f"-G {name}={value}" for name, value in (("CLOCK_HZ", clock_hz), *parameters))
    cmd = (f"read_slang -D SYNTHESIS -I{cwd} -I{ROOT / 'rtl/common'} -I{ROOT / 'rtl/io'} "
           f"--top {top} {config} " + " ".join(rtl))
    if parameter_storage is not None:
        cmd += ("; design -save elaborated; proc; memory_collect; write_json premap.json;"
                " design -load elaborated")
    cmd += f"; synth_gowin -top {top} -family gw2a -json synth.json; check -assert; stat"
    run(["yosys", "-Q", "-m", "slang", "-p", cmd], cwd, "yosys.log")
    netlist = json.loads((cwd / "synth.json").read_text())["modules"][top]
    bad = [name for name, cell in netlist["cells"].items()
           if "LATCH" in cell["type"].upper() or cell["type"].startswith("$")]
    if bad:
        raise ValueError(f"unmapped cells or latches: {bad[:10]}")
    if top == "tangnano20k" and set(netlist["ports"]) != {
            "clk", "reset_button", "uart_rx_pin", "uart_tx_pin", "led"}:
        raise ValueError("resident netlist has unexpected physical ports")
    if parameter_storage is not None:
        cells = json.loads((cwd / "premap.json").read_bytes())["modules"][top]["cells"]
        memories = {name: {f.lower(): int(cell["parameters"][f], 2) for f in ("WIDTH", "SIZE")}
                    for name, cell in cells.items() if cell["type"] == "$mem_v2"}
        memory_tags = (".embedding.", ".positions.", ".gains.", ".scales.")
        learned = {name: fields for name, fields in memories.items() if any(tag in name for tag in memory_tags)}
        if any("weight" in name and ".attn." not in name for name in memories):
            raise ValueError("hardwired build unexpectedly contains a sign store")
        if bool(learned) != bool(parameter_storage["rom_nonbinary"]):
            raise ValueError(f"elaborated learned memories do not match manifest: {learned}")
        summary = dict(all_memories=memories, learned_memories=learned)
        if strict_storage:
            initialized = {}
            for name in memories:
                init = cells[name]["parameters"]["INIT"]
                written = int(cells[name]["parameters"]["WR_PORTS"], 2) > 0
                if any(bit in "01" for bit in init):
                    if not name.endswith(".attn.exponential.contents"):
                        raise ValueError(f"unexpected initialized memory: {name}")
                    initialized[name] = "algorithmic exp_lut.mem"
                elif not written:
                    raise ValueError(f"unexpected read-only memory: {name}")
            physical = {name: cell["type"] for name, cell in netlist["cells"].items()
                        if cell["type"].startswith(("RAM", "ROM", "SP", "DP", "SDP"))
                        or cell["type"] == "pROM"}
            summary.update(initialized_memories=initialized, physical_memory_cells=physical)
        (cwd / "memory-audit.json").write_text(json.dumps(summary, indent=2, sort_keys=True) + "\n",
                                                encoding="utf-8", newline="\n")


def route(cwd, cst, clock_mhz, seed):
    run(["nextpnr-himbaechel", "--device", DEVICE, "--vopt", f"family={FAMILY}",
         "--vopt", f"cst={cst}", "--sdc", "timing.sdc", "--freq", str(clock_mhz),
         "--seed", str(seed), "--json", "synth.json", "--write", "route.json",
         "--report", "timing.json"], cwd, "nextpnr.log")


def gowin_build(cwd, top, rtl, cst, args, parameters):
    # Keep the sources in one preprocessing unit for SYNTHESIS and the shared headers.
    combined = "`define SYNTHESIS\n"
    combined += "\n".join(Path(name).read_text(encoding="utf-8") for name in rtl)
    (cwd / "combined.sv").write_text(combined, encoding="utf-8")
    for header_dir in (ROOT / "rtl/common", ROOT / "rtl/io"):
        for header in header_dir.glob("*.svh"):
            shutil.copyfile(header, cwd / header.name)
    if args.clock != 27 or parameters:
        raise ValueError("Gowin fallback is configured for the default 27 MHz model top")
    shutil.copyfile(cst, cwd / "ports.cst")
    (cwd / "timing.sdc").write_text("create_clock -name clk_27m -period 37.037 [get_ports {clk}]\n")
    command = "\n".join([
        f"set_device -device_version C {DEVICE}",
        "add_file combined.sv", "add_file ports.cst", "add_file timing.sdc",
        "set_option -verilog_std sysv2017", "set_option -include_path .",
        "set_option -output_base_name siliconlm", f"set_option -top_module {top}",
        "run syn" if args.step == "synth" else "run all", "exit",
    ])
    (cwd / "build.tcl").write_text(command + "\n")
    output = run([args.gowin, "build.tcl"], cwd, "gowin.log")
    if "ERROR " in output:
        raise ValueError("Gowin reported errors; inspect gowin.log")
    if args.step != "synth":
        candidates = list(cwd.glob("**/siliconlm.fs"))
        candidates = [p for p in candidates if p.parent != cwd]
        if len(candidates) != 1:
            raise ValueError("Gowin bitstream was not generated")
        shutil.copyfile(candidates[0], cwd / "siliconlm.fs")


def build(args):
    clock_hz = round(args.clock * 1_000_000)
    if args.clock <= 0 or args.clock > 27:
        raise ValueError("this clock implementation supports constraints up to 27 MHz")
    settings = {"device": DEVICE, "family": FAMILY, "clock_hz": clock_hz, "seed": args.seed,
                "toolchain": args.toolchain, "sanity": args.sanity}
    if args.step != "lint" and args.toolchain == "oss":
        versions = {}
        for tool, switch in (("yosys", "-V"), ("nextpnr-himbaechel", "-V")):
            output = subprocess.run([tool, switch], capture_output=True, text=True, check=True, timeout=10)
            versions[tool] = (output.stdout or output.stderr).strip().splitlines()[0]
        settings["tool_versions"] = versions
    parameters = ()
    micro_assets = []
    parameter_storage = None
    strict_storage = False
    if args.micro:
        source = None
        micro_dir = args.build.resolve() / "micro-kernel"
        write_micro_vectors(micro_dir, args.seed)
        top = "tangnano20k_micro_external" if args.micro == "external" else "tangnano20k_micro"
        if args.micro != "external":
            parameters = [("BACKEND", 1 if args.micro == "resident" else 2),
                          ("FIXED_LANES", 8 if args.micro == "fixed8" else 16)]
        rtl = sources("rtl/compute", "rtl/io", "rtl/micro", "rtl/memory")
        rtl = [name for name in rtl if not name.endswith("/storage_probe.sv")]
        rtl += [str(BOARD / "reset_sync.sv"), str(micro_dir / "micro_fixed.sv"),
                str(micro_dir / "micro_fixed_8.sv")]
        micro_assets = [micro_dir / name for name in ("micro_params.svh", "model_params.svh",
                                                     "micro_signs.mem", "micro_scales.mem")]
        path = args.build.resolve() / "fpga" / "micro-kernel" / args.micro
        settings["micro"] = args.micro
    elif args.sanity:
        source = None
        top = "uart_sanity"
        rtl = sources("rtl/io") + [str(BOARD / f"{name}.sv") for name in ("reset_sync", top)]
        path = args.build.resolve() / "fpga" / top
    else:
        source, manifest = model_artifact(args)
        settings |= {"model_id": manifest["model_id"], "build_id": manifest["build_id"],
                     "backend": args.backend, "profile": args.profile}
        if "hardware" in manifest:
            settings["hardware"] = manifest["hardware"]
        parameter_storage = manifest.get("parameter_storage")
        strict_storage = bool(parameter_storage and not parameter_storage["rom_nonbinary"] and
                              ("factor_layout" in manifest or "kv_cache" in manifest
                               or manifest.get("fixed_strategy") == "tiled2"))
        top = "tangnano20k_external" if args.backend == "external" else "tangnano20k"
        rtl = sources("rtl/compute", "rtl/memory", "rtl/model", "rtl/control",
                      "rtl/io", "rtl/board/tangnano20k")
        rtl = [name for name in rtl if not name.endswith("/storage_probe.sv")]
        if "systolic_prefill" in manifest:
            rtl.extend(str(ROOT / "rtl/experiment" / f"{name}.sv")
                       for name in ("projection_bench", "projection_compare"))
        rtl.append(str(source / "fixed_tile.sv"))
        path = args.build.resolve() / "fpga" / args.profile / manifest["model_id"] / args.backend
        if args.baud != 115200:
            settings["baud"] = args.baud
            parameters = [("BAUD", args.baud)]
    cst = BOARD / "tangnano20k.cst"
    sdram_cst = BOARD / "sdram.cst"
    assets = [Path(file) for file in rtl]
    assets.extend((ROOT / "rtl/common").glob("*.svh"))
    assets.extend((ROOT / "rtl/io").glob("*.svh"))
    assets.extend((cst, Path(__file__)))
    if top.endswith("_external") and args.toolchain == "oss":
        assets.append(sdram_cst)
    if source:
        assets.extend(source / name for name in ("model_params.svh", *manifest["memories"]))
    hasher = hashlib.sha256(json.dumps(settings, sort_keys=True).encode())
    for file in [*assets, *micro_assets]:
        hasher.update(hashlib.sha256(file.read_bytes()).digest())
    cwd = path / hasher.hexdigest()[:16]
    cwd.mkdir(parents=True, exist_ok=True)
    if top.endswith("_external") and args.toolchain == "oss":
        base = cst.read_text()
        cst = cwd / "external.cst"
        cst.write_text(base + "\n" + sdram_cst.read_text(), encoding="utf-8")
    if source:
        for name in ("model_params.svh", *manifest["memories"]):
            shutil.copyfile(source / name, cwd / name)
    for file in micro_assets:
        shutil.copyfile(file, cwd / file.name)
    sdc = BOARD / "tangnano20k.sdc"
    timing = sdc.read_text() if args.clock == 27 else (
        f"create_clock -name clk -period {1000/args.clock:.6f} [get_ports clk]\n"
    )
    (cwd / "timing.sdc").write_text(timing, encoding="utf-8")
    (cwd / "build_config.json").write_text(json.dumps(settings, indent=2, sort_keys=True), encoding="utf-8")
    if args.step == "lint":
        run(["verilator", "--lint-only", "--assert", "--top-module", top,
             f"-I{ROOT / 'rtl/common'}", f"-I{ROOT / 'rtl/io'}", f"-I{cwd}",
             *rtl], cwd, "lint.log")
    elif args.toolchain == "gowin":
        gowin_build(cwd, top, rtl, cst, args, parameters)
    else:
        synthesize(cwd, top, rtl, clock_hz, parameters, parameter_storage, strict_storage)
        if args.step in ("pnr", "bitstream", "flash"):
            route(cwd, cst, args.clock, args.seed)
        if args.step in ("bitstream", "flash"):
            run(["gowin_pack", "-d", FAMILY, "-o", "siliconlm.fs", "route.json"], cwd, "pack.log")
    if args.step == "flash":
        if args.clock != 27:
            raise ValueError("board programming requires the verified 27 MHz oscillator build")
        program(cwd, args.programmer)
    print(cwd)


def main():
    parser = argparse.ArgumentParser(description="Build the Tang Nano 20K bitstream with the open flow")
    parser.add_argument("step", choices=("lint", "synth", "pnr", "bitstream", "flash"))
    parser.add_argument("--profile", choices=PROFILES, default="nano64")
    parser.add_argument("--backend", choices=BACKENDS, default="resident")
    parser.add_argument("--build", type=Path, default=ROOT / "build")
    parser.add_argument("--checkpoint", type=Path)
    parser.add_argument("--model-dir", type=Path)
    parser.add_argument("--binary-lanes", type=int, choices=(1, 2, 4, 8, 16), default=8)
    parser.add_argument("--dense-lanes", type=int, choices=(1, 2, 4, 8), default=1)
    parser.add_argument("--fixed-strategy", choices=FIXED_STRATEGIES, default="direct")
    parser.add_argument("--constant-parameters", action="store_true")
    parser.add_argument("--clock", type=float, default=27)
    parser.add_argument("--baud", type=int, choices=(115200, 460800), default=115200)
    parser.add_argument("--seed", type=int, default=42)
    parser.add_argument("--toolchain", choices=("oss", "gowin"), default="oss")
    parser.add_argument("--gowin", default="gw_sh")
    parser.add_argument("--programmer", default="openFPGALoader")
    parser.add_argument("--sanity", action="store_true")
    parser.add_argument("--micro", choices=("resident", "external", "fixed8", "fixed16"))
    args = parser.parse_args()
    try:
        build(args)
    except (OSError, ValueError) as error:
        parser.error(str(error))


if __name__ == "__main__":
    main()
