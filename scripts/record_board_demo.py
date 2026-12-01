import argparse
import json
import shlex
import subprocess
import sys
import time
from pathlib import Path

parser = argparse.ArgumentParser(description="Record a live board request as an asciinema cast")
parser.add_argument("--port", required=True)
parser.add_argument("--model-id", required=True)
parser.add_argument("--output", type=Path, required=True)
parser.add_argument("--prompt", default="UP:3456>")
parser.add_argument("--count", type=int, default=6)
args = parser.parse_args()
args.output.parent.mkdir(parents=True, exist_ok=True)
start = time.perf_counter()
command = [sys.executable, "-m", "siliconlm.host", "--port", args.port,
           "--expected-model", args.model_id, "generate", "--prompt", args.prompt, "--count", str(args.count)]
with args.output.open("w", encoding="utf-8", newline="\n") as cast:
    cast.write(json.dumps({"version": 2, "width": 84, "height": 25, "timestamp": int(time.time()),
                           "title": "SiliconLM on Tang Nano 20K"}) + "\n")
    shown = shlex.join(command[1:3]) + ' --port "$PORT" ' + shlex.join(command[5:])
    cast.write(json.dumps([0, "o", f"$ python {shown}\r\n"]) + "\n")
    with subprocess.Popen(command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                          text=True, encoding="utf-8") as process:
        for line in process.stdout:
            print(line, end="", flush=True)
            cast.write(json.dumps([round(time.perf_counter() - start, 6), "o",
                                   line.replace("\n", "\r\n")]) + "\n")
        status = process.wait()
if status:
    sys.exit(status)
