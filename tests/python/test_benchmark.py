import json

import pytest

from siliconlm.benchmark import percentile, route_metrics, summarize, validate_traffic
from siliconlm.host.protocol import COUNTERS, ProtocolError


def test_route_report_requires_matching_clock_and_reports_physical_cells(tmp_path):
    report = tmp_path / "timing.json"
    utilization = {key: {"used": v} for key, v in
                   {"LUT4": 100, "DFF": 200, "BSRAM": 3, "MULT18X18": 4}.items()}
    report.write_text(json.dumps({"fmax": {"clk": {"constraint": 27, "achieved": 54}},
                                  "utilization": utilization}))
    result = route_metrics(report, 27_000_000)
    assert result["worst_slack_ns"] == pytest.approx(1000 / 54)
    assert (result["lut4"], result["ff"], result["bram_blocks"], result["dsp"]) == (100, 200, 3, 4)
    assert all(v is None for v in route_metrics(None, 27_000_000).values())
    with pytest.raises(ValueError, match="clock"):
        route_metrics(report, 54_000_000)


def test_percentile_and_failures_are_kept():
    assert percentile(range(1, 21), 0.95) == 19
    root = dict(backend="resident", prompt_id="p", core_tokens_per_s=5, wall_time_s=1, exact_match=True)
    result = summarize([root, root | {"exact_match": False, "core_tokens_per_s": None, "wall_time_s": None}])
    assert result[0]["samples"] == 2
    assert result[0]["matches"] == 1
    assert result[0]["median_core_tokens_per_s"] is None


def test_sign_traffic_counts_physical_words_at_selected_width():
    manifest = dict(backend="resident", counts={"binary": 2048}, specialized_signs=0,
                    specialized_rows=[], memories={"signs.mem": {"word_bits": 16}})
    counters = dict.fromkeys(COUNTERS, 0) | {"transformer_steps": 3, "sign_rom_reads": 384}
    validate_traffic(manifest, counters)
    with pytest.raises(ProtocolError, match="sign_rom_reads"):
        validate_traffic(manifest, counters | {"sign_rom_reads": 768})
