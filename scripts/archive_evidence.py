import argparse
import hashlib
import json
import re
from collections import Counter
from pathlib import Path

from verify_rtl import ROOT


def archive(fpga, output, generated=None):
    output.mkdir(parents=True, exist_ok=True)
    paths = (ROOT.as_posix(), str(ROOT), "/mnt/" + ROOT.as_posix().replace(":", "").lower()[0:1] +
             ROOT.as_posix()[2:] if ROOT.drive else ROOT.as_posix())

    def copy(name, text):
        for path in paths:
            text = text.replace(path.replace("\\", "\\\\"), ".").replace(path, ".")
        text = re.sub(r"/home/[^/\s]+", "/home/<user>", text)
        text = "\n".join(line.rstrip() for line in text.splitlines()) + "\n"
        (output / name).write_text(text, encoding="utf-8", newline="\n")

    config = json.loads((fpga / "build_config.json").read_bytes())
    metadata = config | {"configuration_dir": fpga.name}
    bitstream = fpga / "siliconlm.fs"
    if bitstream.exists():
        metadata["bitstream_sha256"] = hashlib.sha256(bitstream.read_bytes()).hexdigest()
    for name in ("timing.json", "timing.sdc", "nextpnr.log", "pack.log", "memory-audit.json"):
        path = fpga / name
        if path.exists():
            copy(name, path.read_text(encoding="utf-8"))
    yosys = fpga / "yosys.log"
    if yosys.exists():
        text = yosys.read_text(encoding="utf-8")
        copy("synthesis-stat.txt", text[text.rindex("\n=== "):].lstrip())
    if (fpga / "synth.json").exists():
        modules = json.loads((fpga / "synth.json").read_bytes())["modules"]
        top = next(module for module in modules.values() if int(module["attributes"].get("top", "0"), 2))
        cells = top["cells"]
        fixed_cells = {
            name: cell for name, cell in cells.items() if "g_fixed" in name or
            re.search(r"(?:fixed_tile|micro_fixed(?:_8)?)\.sv", cell["attributes"].get("src", ""))
        }
        rom_cells = {name: cell for name, cell in cells.items() if "weights.rom" in name or "g_resident.contents" in name}
        print(f"{output.name}: {len(fixed_cells)} fixed cells, {len(rom_cells)} sign ROM cells")
        metadata.update(ports=sorted(top["ports"]), flat_cells=Counter(c["type"] for c in cells.values()),
                        fixed_tile_cells=Counter(c["type"] for c in fixed_cells.values()),
                        sign_rom_cells=Counter(c["type"] for c in rom_cells.values()))
    if generated is not None:
        copy("model_manifest.json", (generated / "model_manifest.json").read_text(encoding="utf-8"))
    program = fpga / "program-stdout.log"
    if not program.exists():
        program = fpga / "program.log"
    if program.exists():
        raw = program.read_text(encoding="utf-8", errors="replace")
        copy("program.txt", "\n".join(line.strip() for line in raw.splitlines()
                                      if any(s in line for s in ("Target Device", "Operation", "Status Code",
                                                                  "User Code", "Finished.", "Cost "))) + "\n")
    copy("evidence.json", json.dumps(metadata, indent=2, sort_keys=True) + "\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("fpga", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--generated", type=Path)
    args = parser.parse_args()
    archive(args.fpga, args.output, args.generated)
