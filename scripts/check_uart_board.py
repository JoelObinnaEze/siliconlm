import argparse
import json
from pathlib import Path

from siliconlm.host.transport import SerialTransport

parser = argparse.ArgumentParser(description="Verify a programmed UART sanity bitstream")
parser.add_argument("--port", required=True)
parser.add_argument("--output", type=Path)
args = parser.parse_args()
payload = bytes(range(256))
with SerialTransport(args.port, 115200, 2) as port:
    port.write(payload)
    received = bytearray()
    for _ in range(8):
        if len(received) == len(payload):
            break
        received.extend(port.read(len(payload) - len(received)))
result = dict(transport="board", port_alias="tangnano20k", sent=payload.hex(),
              received=received.hex(), exact=payload == received)
if args.output:
    args.output.write_text(json.dumps(result, indent=2, sort_keys=True) + "\n", encoding="utf-8")
print(f"{len(received)}/{len(payload)} board loopback bytes, exact={result['exact']}")
if not result["exact"]:
    parser.exit(1, "UART mismatch\n")
