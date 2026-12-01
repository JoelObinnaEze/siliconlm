import argparse
import html
import json
import math
import statistics
from pathlib import Path


def collect(directory, workload):
    points = []
    for path in sorted(directory.glob("bench-*-board.json")):
        data = json.loads(path.read_bytes())
        runs = [row for row in data["runs"] if row["prompt_id"] == workload]
        if not runs:
            continue
        if data["metadata"]["failed"] or not all(row["exact_match"] for row in runs):
            raise ValueError(f"cannot report a failing run: {path}")
        head = runs[0]

        def median(field):
            return statistics.median(row[field] for row in runs)

        wall = sorted(row["wall_time_s"] for row in runs)
        point = dict(
            name=path.stem.removeprefix("bench-normal-").removesuffix("-board"),
            model=head["model_id"], lut=head["lut4"], ff=head["ff"], bram=head["bram_blocks"],
            dsp=head["dsp"], fmax=head["fmax_mhz"], coverage=head["specialization_coverage"],
            cycles=median("core_cycles"), core=median("core_tokens_per_s"), decode=median("decode_tokens_per_s"),
            wall=median("wall_tokens_per_s"), p95_ms=1e3*wall[math.ceil(0.95*len(wall))-1],
            mad_ms=1e3*statistics.median(abs(value-statistics.median(wall)) for value in wall),
            ttft_ms=1e3*median("first_token_wall_s"), prefill=median("prefill_cycles"),
            rom=int(median("sign_rom_reads")), nonbinary=int(median("nonbinary_rom_reads")),
            selectors=int(median("constant_selector_issues")), external=int(median("external_read_bytes")),
            kv=int(median("kv_reads"))+int(median("kv_writes")), samples=len(runs),
            raw=path.name, compute=int(median("compute_cycles")),
            fmax_core=head["generate_len"]*head["fmax_mhz"]*1e6/median("core_cycles"),
        )
        points.append(point)
    if not points or len({p["model"] for p in points}) != 1:
        raise ValueError("report requires data for one identical model")
    for p in points:
        p["pareto"] = not any(q["lut"] <= p["lut"] and q["core"] >= p["core"] and
                             q["coverage"] >= p["coverage"] and
                             (q["lut"], q["core"], q["coverage"]) != (p["lut"], p["core"], p["coverage"])
                             for q in points)
    return points


def report(directory, workload):
    points = collect(directory, workload)
    lines = ["# SiliconLM v2 board comparison", "", f"Workload `{workload}`. Rates are medians at 27 MHz.",
             "Fmax rates are timing projections. MAD is median absolute deviation of UART wall time.", "",
             "| Design | LUT4 | FF | BSRAM | DSP | Fmax MHz | Core tok/s | Decode tok/s | UART tok/s | Fmax core tok/s | Core tok/s/LUT |",
             "|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|"]
    for p in points:
        lines.append(f"| [{p['name']}]({p['raw']}) | {p['lut']} | {p['ff']} | {p['bram']} | {p['dsp']} | "
                     f"{p['fmax']:.2f} | {p['core']:.1f} | {p['decode']:.1f} | {p['wall']:.1f} | "
                     f"{p['fmax_core']:.1f} | {p['core']/p['lut']:.3f} |")
    lines += ["", "| Design | Cycles | Prefill cycles | TTFT ms | p95 wall ms | Wall MAD ms | Sign ROM | "
              "Learned ROM | Constant selections | SDRAM bytes | KV word accesses | Fixed signs | Pareto |",
              "|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|"]
    for p in points:
        lines.append(f"| {p['name']} | {p['cycles']:.0f} | {p['prefill']:.0f} | {p['ttft_ms']:.3f} | "
                     f"{p['p95_ms']:.3f} | {p['mad_ms']:.3f} | {p['rom']} | {p['nonbinary']} | {p['selectors']} | "
                     f"{p['external']} | {p['kv']} | {p['coverage']:.1%} | {'yes' if p['pareto'] else '—'} |")
    (directory / "board-summary.md").write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")

    low_lut = min(p["lut"] for p in points)-150
    high_lut = max(p["lut"] for p in points)+150
    low_rate = min(p["core"] for p in points)-100
    high_rate = max(p["core"] for p in points)+100
    svg = ['<svg xmlns="http://www.w3.org/2000/svg" width="740" height="420" viewBox="0 0 740 420">',
           '<title>Matched-FPGA datapaths and the area, speed, specialization frontier</title>',
           '<rect width="740" height="420" fill="#fff"/>',
           '<g fill="#17342e" font-family="system-ui,sans-serif" font-size="12">',
           '<text x="22" y="29" font-size="19" font-weight="700">Matched FPGA datapaths at 27 MHz</text>',
           '<text x="22" y="53">Outlined markers lie on the area, core rate and fixed-sign frontier.</text>',
           '<path d="M74 75V350H685" fill="none" stroke="#7b928b"/>',
           '<text x="320" y="401">Routed LUT4 cells</text><text x="22" y="72">Core tok/s</text>']
    ordered = sorted(points, key=lambda p: (p["core"], -p["lut"]))
    for i, p in enumerate(ordered):
        x = 76+594*(p["lut"]-low_lut)/(high_lut-low_lut)
        y = 350-264*(p["core"]-low_rate)/(high_rate-low_rate)
        color = "#157465" if p["coverage"] == 1 else "#a66923" if p["coverage"] else "#3f5ba2"
        dx = 8 if x < 575 else -8
        anchor = "start" if dx > 0 else "end"
        svg += [f'<circle cx="{x:.1f}" cy="{y:.1f}" r="6" fill="{color}" '
                f'stroke="{"#111" if p["pareto"] else "none"}" stroke-width="2"/>',
                f'<text x="{x+dx:.1f}" y="{y+14*(i%3)-8:.1f}" text-anchor="{anchor}">'
                f'{html.escape(p["name"])} · {p["lut"]} / {p["core"]:.0f}</text>']
    svg.append("</g></svg>")
    (directory / "pareto.svg").write_text("\n".join(svg) + "\n", encoding="utf-8", newline="\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Report matched v2 physical benchmark results")
    parser.add_argument("directory", type=Path)
    parser.add_argument("--workload", default="context-8-4")
    args = parser.parse_args()
    report(args.directory, args.workload)
