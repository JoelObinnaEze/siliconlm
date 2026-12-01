import argparse
import json
import time
import zlib
from pathlib import Path

from siliconlm.host.transport import SerialTransport

parser = argparse.ArgumentParser(description="Verify the isolated binary kernel on hardware")
parser.add_argument("--port", required=True)
parser.add_argument("--mode", choices=("resident", "external", "fixed8", "fixed16"), required=True)
parser.add_argument("--fixtures", type=Path, default=Path("build/micro-kernel"))
parser.add_argument("--result", type=Path, required=True)
args = parser.parse_args()
rows = []
with SerialTransport(args.port, 115200, 1) as port:
    if args.mode == "external":
        packed = (args.fixtures / "micro_signs.bin").read_bytes()
        port.write(packed)
        status = port.read(21)
        expected = b"\xa5" + zlib.crc32(packed).to_bytes(4, "little") + packed[-16:]
        if status != expected:
            parser.exit(1, f"Micro SDRAM readback failed: {status.hex()} expected {expected.hex()}\n")
    for index, line in enumerate((args.fixtures / "micro_vectors.txt").read_text().splitlines()):
        source, target = (bytes.fromhex(v)[::-1] for v in line.split())
        before = time.perf_counter()
        port.write(source)
        actual = port.read(len(target))
        elapsed = time.perf_counter() - before
        rows.append(dict(case=index, input_hex=source.hex(), expected_hex=target.hex(),
                         actual_hex=actual.hex(), elapsed_s=elapsed, exact=actual == target))
args.result.parent.mkdir(parents=True, exist_ok=True)
args.result.write_text(json.dumps({"mode": args.mode, "kind": "board", "vectors": rows},
                                 indent=2, sort_keys=True) + "\n")
failures = sum(not row["exact"] for row in rows)
print(f"{args.mode}: {len(rows) - failures}/{len(rows)} hardware vectors match")
if failures:
    parser.exit(1, "Hardware vector mismatch\n")
