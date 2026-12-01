import argparse
import gzip
import io
import json
import tarfile
from hashlib import sha256
from pathlib import Path

from siliconlm.compiler.export import load_artifacts

ROOT = Path(__file__).resolve().parents[1]


def package(model_dir, evidence, image, output):
    manifest, _ = load_artifacts(model_dir)
    build = json.loads((evidence / "evidence.json").read_bytes())
    timing = json.loads((evidence / "timing.json").read_bytes())
    if (manifest["provenance"]["kind"] != "trained" or build["build_id"] != manifest["build_id"]
            or build["model_id"] != manifest["model_id"] or build["clock_hz"] != 27_000_000):
        raise ValueError("release bundle requires a matching trained 27 MHz model and board build")
    if not timing["fmax"] or any(r["constraint"] != 27 or r["achieved"] < 27
                                for r in timing["fmax"].values()):
        raise ValueError("route report does not close at the board clock")
    bitstream = image.read_bytes()
    if sha256(bitstream).hexdigest() != build["bitstream_sha256"]:
        raise ValueError("bitstream differs from the archived board image")
    files = {f"model/{name}": (model_dir / name).read_bytes()
             for name in ("model_manifest.json", *manifest["payload_sha256"])}
    files |= {
        "LICENSE": (ROOT / "LICENSE").read_bytes(),
        "siliconlm.fs": bitstream,
        "evidence.json": (evidence / "evidence.json").read_bytes(),
        "timing.json": (evidence / "timing.json").read_bytes(),
        "programming.txt": (
            "Target: Sipeed Tang Nano 20K (GW2AR-LV18QN88C8/I7), 27 MHz board oscillator.\n"
            "Load siliconlm.fs into volatile SRAM. See docs/board.md for the supported programmer.\n"
            f"UART baud: {build.get('baud', 115200)}.\n"
            f"Model identity: {manifest['model_id']}.\nBuild identity: {manifest['build_id']}.\n"
        ).encode(),
    }
    output.parent.mkdir(parents=True, exist_ok=True)
    with output.open("wb") as raw, gzip.GzipFile(filename="", fileobj=raw, mode="wb", mtime=0) as zipped:
        with tarfile.open(mode="w", fileobj=zipped) as bundle:
            for name, data in sorted(files.items()):
                info = tarfile.TarInfo(name)
                info.size = len(data)
                bundle.addfile(info, io.BytesIO(data))
    digest = sha256(output.read_bytes()).hexdigest()
    output.with_name(output.name + ".sha256").write_text(f"{digest}  {output.name}\n",
                                                          encoding="ascii", newline="\n")
    return digest


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Package a verified v2 model and FPGA image")
    parser.add_argument("--model-dir", type=Path, required=True)
    parser.add_argument("--evidence", type=Path, required=True)
    parser.add_argument("--image", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    print(package(args.model_dir, args.evidence, args.image, args.output))
