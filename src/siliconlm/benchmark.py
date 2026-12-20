import csv
import json
import math
import statistics
import time
from datetime import UTC, datetime
from pathlib import Path

from .compiler.export import load_artifacts
from .config import PROFILES
from .host.protocol import ACTIVITY_COUNTERS, COUNTERS, RESET_CONTEXT, ProtocolError
from .integer_ref import IntegerModel

SCHEMA = (
    "model_id", "build_id", "profile", "backend", "specialization_coverage",
    "prompt_id", "prompt_len", "generate_len", "run_index", "tool_versions", "clock_hz",
    "measurement_kind", *COUNTERS,
    "core_tokens_per_s", "decode_tokens_per_s", "wall_time_s", "wall_tokens_per_s",
    "exact_match", "lut4", "ff", "bram_blocks", "dsp", "worst_slack_ns", "fmax_mhz",
    "notes", "prompt_hex", "output_hex", "expected_hex", "task_expected_hex", "task_exact_match",
    *ACTIVITY_COUNTERS, "first_token_wall_s",
)


def route_metrics(path, clock):
    empty = dict.fromkeys(("lut4", "ff", "bram_blocks", "dsp", "worst_slack_ns", "fmax_mhz"))
    if path is None:
        return empty
    report = json.loads(path.read_bytes())
    utilization = report["utilization"]
    clocks = list(report["fmax"].values())
    if len(clocks) != 1 or abs(clocks[0]["constraint"] - clock / 1e6) > 0.001:
        raise ValueError("route timing clock does not match INFO")
    frequency = clocks[0]["achieved"]
    dsp = sum(utilization[key]["used"] for key in utilization
              if key.startswith(("MULT", "PADD", "ALU54D")))
    return dict(lut4=utilization["LUT4"]["used"], ff=utilization["DFF"]["used"],
                bram_blocks=utilization["BSRAM"]["used"], dsp=dsp,
                fmax_mhz=frequency, worst_slack_ns=1000 / clocks[0]["constraint"] - 1000 / frequency)


def percentile(values, p):
    return sorted(values)[math.ceil(p * len(values)) - 1]


def summarize(rows):
    groups = {}
    for row in rows:
        groups.setdefault((row["backend"], row["prompt_id"]), []).append(row)
    return [{
        "backend": backend, "prompt_id": prompt_id, "samples": len(rows),
        "matches": sum(r["exact_match"] is True for r in rows),
        "median_core_tokens_per_s": statistics.median(r["core_tokens_per_s"] for r in rows)
        if all(r["core_tokens_per_s"] is not None for r in rows) else None,
        "median_wall_time_s": statistics.median(r["wall_time_s"] for r in rows)
        if all(r["wall_time_s"] is not None for r in rows) else None,
        "p95_wall_time_s": percentile([r["wall_time_s"] for r in rows], .95)
        if all(r["wall_time_s"] is not None for r in rows) else None,
    } for (backend, prompt_id), rows in sorted(groups.items())]


def write_results(path, rows, metadata):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.with_suffix(".json").write_text(json.dumps({
        "metadata": metadata, "runs": rows, "summary": summarize(rows),
    }, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    with path.with_suffix(".csv").open("w", encoding="utf-8", newline="") as file:
        writer = csv.DictWriter(file, fieldnames=SCHEMA)
        writer.writeheader()
        for row in rows:
            versions = row["tool_versions"]
            writer.writerow(row if versions is None else row | {
                "tool_versions": json.dumps(versions, sort_keys=True, separators=(",", ":")),
            })


def validate_traffic(manifest, counters):
    backend = manifest["backend"]
    steps = counters["transformer_steps"]
    signs = manifest["counts"]["binary"]
    rom_reads = 0
    if backend in ("resident", "hybrid"):
        word_bits = manifest["memories"]["signs.mem"]["word_bits"]
        rom_reads = (signs - manifest["specialized_signs"]) // word_bits * steps
    expected = (
        rom_reads,
        len(manifest["specialized_rows"]) * steps,
        signs // 128 * steps if backend == "external" else 0,
        signs // 8 * steps if backend == "external" else 0,
        0, 0,
    )
    for field, value in zip(COUNTERS[6:], expected, strict=True):
        if counters[field] != value:
            raise ProtocolError(f"{field} was {counters[field]}, expected {value}")

    if manifest.get("activity_version"):
        profile = PROFILES[manifest["architecture"]["name"]]
        dim, layers, vocab = profile.dim, profile.layers, profile.vocab
        dense = manifest.get("hardware", {}).get("dense_lanes", 1)
        outputs = counters["output_projections"]
        rows = manifest["counts"]["scale"]
        issues = (2*dim + 2*layers*dim + rows + manifest.get("factor_scale_issues", 0))*steps
        issues += (dim + vocab*dim//dense)*outputs
        selectors = manifest.get("parameter_storage", {}).get("constant_nonbinary", 0) != 0
        expected_activity = dict(
            nonbinary_rom_reads=0 if selectors else issues,
            constant_selector_issues=issues if selectors else 0,
            specialized_terms=manifest["specialized_signs"]*steps,
            kv_reads=layers*(dim//dense + dim)*steps*(steps+1)//2,
            kv_writes=layers*2*dim*steps,
            prefill_cycles=counters["first_token_cycles"] - vocab*(2*dim//dense + 1),
        )
        for field, value in expected_activity.items():
            if counters[field] != value:
                raise ProtocolError(f"{field} was {counters[field]}, expected {value}")
        partition = sum(counters[k] for k in ("compute_cycles", "memory_wait_cycles", "control_cycles"))
        if partition != counters["core_cycles"] or not 0 < counters["activation_access_cycles"] <= partition:
            raise ProtocolError("activity cycles are inconsistent")


def measure(args, device, info):
    manifest, tensors = load_artifacts(args.model_dir)
    engine = IntegerModel.from_manifest(manifest, tensors)
    workloads = [json.loads(line) for line in args.workloads.read_bytes().splitlines() if line.strip()]
    workloads = [w for w in workloads if len(bytes.fromhex(w["prompt_hex"])) + w["generate_len"] <= info.context]
    if not workloads or len({w["id"] for w in workloads}) != len(workloads):
        raise ValueError("workloads must contain unique requests that fit the context")
    benchmarking = args.command == "benchmark"
    if benchmarking and (args.warmups < 0 or args.repetitions < 1):
        raise ValueError("invalid benchmark repetition counts")
    measurement_kind = "rtl-sim" if args.simulate else "board"
    route = route_metrics(args.timing if benchmarking else None, info.clock_hz)
    metadata = {
        "measurement_kind": measurement_kind, "port_alias": None if args.simulate else args.port_alias,
        "model_id": manifest["model_id"], "build_id": manifest["build_id"],
        "clock_hz": info.clock_hz, "workloads": len(workloads),
        "repetitions": args.repetitions if benchmarking else 1,
        "warmups": args.warmups if benchmarking else 0, "provisioning_wall_time_s": None,
        "hardware": manifest.get("hardware", {"binary_lanes": 8, "dense_lanes": 1}),
        "activity_version": manifest.get("activity_version"),
        "started_utc": datetime.now(UTC).isoformat(),
    }
    if info.backend == "external" and (not info.provisioning_ready or benchmarking):
        start = time.perf_counter()
        device.provision((args.model_dir / "signs.bin").read_bytes(), info)
        metadata["provisioning_wall_time_s"] = time.perf_counter() - start
        info = device.info(manifest["model_id"], info.backend, info.profile, manifest["build_id"])
    device.acknowledge(RESET_CONTEXT)
    rows = []
    failed = 0
    for work in workloads:
        prompt = bytes.fromhex(work["prompt_hex"])
        generated = work["generate_len"]
        expected = engine.generate(prompt, generated).hex()
        for index in range(-metadata["warmups"], metadata["repetitions"]):
            record = dict.fromkeys(SCHEMA)
            record.update(
                model_id=manifest["model_id"], build_id=manifest["build_id"], profile=info.profile,
                backend=info.backend, specialization_coverage=manifest["specialization_coverage"],
                prompt_id=work["id"], prompt_len=len(prompt), generate_len=generated, run_index=index,
                clock_hz=info.clock_hz, measurement_kind=measurement_kind, prompt_hex=prompt.hex(),
                expected_hex=expected, task_expected_hex=work.get("task_expected_hex"), **route,
            )
            if benchmarking and args.timing is not None:
                build_config = args.timing.parent / "build_config.json"
                if build_config.exists():
                    config = json.loads(build_config.read_bytes())
                    if config.get("build_id") != manifest["build_id"]:
                        raise ValueError("route data does not match the connected build")
                    record["tool_versions"] = config.get("tool_versions")
            try:
                result = device.generate(prompt, generated, info, activity=bool(manifest.get("activity_version")))
                stats = result["counters"]
                validate_traffic(manifest, stats)
                wall = result["wall_time_s"]
                actual = result["output_hex"]
                match = actual == expected
                record.update(stats, exact_match=match, output_hex=actual,
                              core_tokens_per_s=generated * info.clock_hz / stats["core_cycles"],
                              decode_tokens_per_s=(generated - 1) * info.clock_hz / stats["decode_cycles"]
                              if stats["decode_cycles"] else None,
                              wall_time_s=wall, wall_tokens_per_s=generated / wall,
                              first_token_wall_s=result["first_token_wall_s"],
                              task_exact_match=actual == record["task_expected_hex"]
                              if record["task_expected_hex"] is not None else None)
                if args.simulate:
                    record["notes"] = "configured clock; wall time measures simulator and host"
                if not match:
                    failed += 1
            except (ProtocolError, TimeoutError) as error:
                failed += 1
                record["notes"] = str(error)
                record["exact_match"] = False
            if index >= 0 or record["exact_match"] is False:
                rows.append(record)
        matches = sum(row["exact_match"] is True for row in rows if row["prompt_id"] == work["id"])
        print(f"{work['id']}: {matches}/{metadata['repetitions']} model matches", flush=True)
    result = dict(metadata=metadata | {"failed": failed}, runs=rows)
    if benchmarking:
        write_results(args.output, rows, result["metadata"])
    if failed:
        # Persist mismatch/timeout evidence before marking the run unsuccessful.
        if args.json_output:
            args.json_output.parent.mkdir(parents=True, exist_ok=True)
            args.json_output.write_text(json.dumps(result, indent=2, sort_keys=True) + "\n", encoding="utf-8")
        raise ProtocolError(f"{failed} measured or warm-up requests failed")
    return result
