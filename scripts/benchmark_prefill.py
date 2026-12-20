"""Interleave FPGA runs of one D64 export with and without systolic prefill."""
import argparse
import json
import statistics
from pathlib import Path

from build_fpga import program
from siliconlm.benchmark import validate_traffic
from siliconlm.compiler.export import load_artifacts
from siliconlm.host.protocol import Device
from siliconlm.host.transport import SerialTransport
from siliconlm.integer_ref import IntegerModel


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--parallel-model", type=Path, required=True)
    parser.add_argument("--systolic-model", type=Path, required=True)
    parser.add_argument("--parallel-image", type=Path, required=True)
    parser.add_argument("--systolic-image", type=Path, required=True)
    parser.add_argument("--programmer", required=True)
    parser.add_argument("--port", required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    a, weights = load_artifacts(args.parallel_model)
    b, _ = load_artifacts(args.systolic_model)
    if a["model_id"] != b["model_id"] or a.get("kv_cache") != b.get("kv_cache"):
        raise ValueError("benchmark requires identical trained parameters and cache precision")
    model = IntegerModel.from_manifest(a, weights)
    workloads = [("short", "A", 4), ("diagnostic", "ADC:A0>", 4), ("odd-batch", "BUS:A05>", 4),
                 ("max-prompt", "ADC:A0>ADC:A0>A", 1), ("max-context", "PIN:A0>R", 8)]
    variants = {"parallel": (a, args.parallel_image), "systolic": (b, args.systolic_image)}
    raw = []
    current = None
    for i in range(13):
        order = ("parallel", "systolic") if i % 2 == 0 else ("systolic", "parallel")
        for key in order:
            manifest, image = variants[key]
            if current != key:
                program(image.resolve(), args.programmer)
                current = key
            with SerialTransport(args.port, 115200, 8) as link:
                device = Device(link, timeout=8)
                info = device.info(manifest["model_id"], "hardwired", model.profile.name, manifest["build_id"])
                assert info.clock_hz == 27_000_000
                for label, prompt, count in workloads:
                    encoded = model.profile.encode(prompt)
                    result = device.generate(encoded, count, info, activity=True)
                    validate_traffic(manifest, result["counters"])
                    assert result["output_hex"] == model.generate(encoded, count).hex()
                    raw.append(dict(round=i, variant=key, workload=label, prompt=prompt,
                                    warmup=i < 3, generated=count, **result))
            args.output.parent.mkdir(parents=True, exist_ok=True)
            args.output.write_text(json.dumps(dict(raw=raw, complete=False), indent=2) + "\n", encoding="utf-8")

    def summarize(samples):
        return dict(median=statistics.median(samples), minimum=min(samples), maximum=max(samples))

    summary = []
    for label, _, count in workloads:
        samples = {key: [row for row in raw if row["variant"] == key and row["workload"] == label
                         and not row["warmup"]] for key in variants}
        pairs = list(zip(samples["parallel"], samples["systolic"], strict=True))
        delta = [x["counters"]["first_token_cycles"] - y["counters"]["first_token_cycles"] for x, y in pairs]
        decode_equal = all(x["counters"]["decode_cycles"] == y["counters"]["decode_cycles"] for x, y in pairs)
        row = dict(workload=label, measured_pairs=len(pairs), decode_cycles_equal=decode_equal,
                   paired_ttft_cycles_saved=summarize(delta))
        for key, rows in samples.items():
            row[key] = dict(core_ttft_cycles=summarize([r["counters"]["first_token_cycles"] for r in rows]),
                            uart_ttft_s=summarize([r["first_token_wall_s"] for r in rows]),
                            uart_wall_s=summarize([r["wall_time_s"] for r in rows]))
            if count > 1:
                row[key]["core_cycles_per_decode_token"] = summarize(
                    [r["counters"]["decode_cycles"]/(count-1) for r in rows])
        summary.append(row)
    args.output.write_text(json.dumps(dict(
        raw=raw, complete=True, measurements=summary,
        model_id=a["model_id"], build_ids={key: m["build_id"] for key, (m, _) in variants.items()},
    ), indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
