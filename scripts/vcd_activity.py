import argparse
import json
from pathlib import Path


def activity(path):
    scopes, signals, current = [], {}, {}
    time = 0
    with path.open(encoding="utf-8") as waveform:
        for line in waveform:
            fields = line.split()
            if not fields:
                continue
            command = fields[0]
            if command == "$scope":
                scopes.append(fields[2])
            elif command == "$upscope":
                scopes.pop()
            elif command == "$var":
                _, kind, width, identifier, name, *_ = fields
                if kind not in ("real", "string"):
                    signal = signals.setdefault(identifier, dict(names=[], width=int(width), toggles=0))
                    signal["names"].append(".".join((*scopes, name)))
            elif command.startswith("#"):
                time = int(command[1:])
            elif command[0] in "01xXzZbB":
                if command[0] in "bB":
                    if len(fields) != 2:
                        continue
                    value, identifier = command[1:].lower(), fields[1]
                else:
                    value, identifier = command[0].lower(), command[1:]
                if identifier not in signals:
                    continue
                signal = signals[identifier]
                value = value.rjust(signal["width"], value[0] if value[0] in "xz" else "0")
                previous = current.get(identifier)
                if previous is not None:
                    signal["toggles"] += sum({a, b} == {"0", "1"} for a, b in zip(previous, value, strict=True))
                current[identifier] = value
    return dict(observation_ticks=time, distinct_signals=len(signals),
                known_bit_transitions=sum(signal["toggles"] for signal in signals.values()),
                most_active=sorted(signals.values(), key=lambda signal: -signal["toggles"])[:24])


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Summarize digital VCD activity as an unweighted proxy")
    parser.add_argument("vcd", type=Path)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    args.output.write_text(json.dumps(activity(args.vcd), indent=2, sort_keys=True) + "\n",
                           encoding="utf-8", newline="\n")
