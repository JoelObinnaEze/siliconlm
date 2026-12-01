# SiliconLM v2 board comparison

Workload `context-8-4`. Rates are medians at 27 MHz.
Fmax rates are timing projections. MAD is median absolute deviation of UART wall time.

| Design | LUT4 | FF | BSRAM | DSP | Fmax MHz | Core tok/s | Decode tok/s | UART tok/s | Fmax core tok/s | Core tok/s/LUT |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| [constants](bench-normal-constants-board.json) | 4609 | 1721 | 0 | 5 | 63.08 | 5863.5 | 11426.2 | 119.8 | 13698.8 | 1.272 |
| [external](bench-normal-external-board.json) | 5082 | 2372 | 1 | 5 | 65.68 | 5107.6 | 10334.3 | 120.3 | 12425.0 | 1.005 |
| [fast](bench-normal-fast-board.json) | 4745 | 1717 | 0 | 5 | 64.79 | 5863.5 | 11426.2 | 242.9 | 14069.8 | 1.236 |
| [hardwired](bench-normal-hardwired-board.json) | 5601 | 1723 | 0 | 5 | 55.18 | 5863.5 | 11426.2 | 121.0 | 11982.3 | 1.047 |
| [hybrid](bench-normal-hybrid-board.json) | 4684 | 1793 | 0 | 5 | 63.95 | 5471.4 | 10873.9 | 120.3 | 12959.3 | 1.168 |
| [partition](bench-normal-partition-board.json) | 4839 | 1724 | 0 | 5 | 56.03 | 5863.5 | 11426.2 | 120.0 | 12168.9 | 1.212 |
| [resident](bench-normal-resident-board.json) | 3950 | 1601 | 0 | 5 | 74.00 | 5447.1 | 10839.0 | 120.9 | 14928.6 | 1.379 |
| [shared](bench-normal-shared-board.json) | 4630 | 1726 | 0 | 5 | 65.86 | 5863.5 | 11426.2 | 120.9 | 14303.3 | 1.266 |
| [tiled](bench-normal-tiled-board.json) | 3722 | 1556 | 0 | 5 | 56.90 | 5621.8 | 11088.3 | 120.8 | 11847.2 | 1.510 |

| Design | Cycles | Prefill cycles | TTFT ms | p95 wall ms | Wall MAD ms | Sign ROM | Learned ROM | Constant selections | SDRAM bytes | KV word accesses | Fixed signs | Pareto |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| constants | 18419 | 10786 | 16.536 | 33.514 | 0.106 | 0 | 0 | 2024 | 0 | 1232 | 100.0% | yes |
| external | 21145 | 12771 | 16.358 | 33.474 | 0.140 | 0 | 2024 | 0 | 704 | 1232 | 0.0% | — |
| fast | 18419 | 10786 | 16.195 | 16.758 | 0.109 | 0 | 0 | 2024 | 0 | 1232 | 100.0% | — |
| hardwired | 18419 | 10786 | 16.197 | 33.278 | 0.021 | 0 | 2024 | 0 | 0 | 1232 | 100.0% | — |
| hybrid | 19739 | 11746 | 16.340 | 33.308 | 0.024 | 660 | 2024 | 0 | 0 | 1232 | 6.2% | — |
| partition | 18419 | 10786 | 16.433 | 33.468 | 0.083 | 0 | 2024 | 0 | 0 | 1232 | 100.0% | — |
| resident | 19827 | 11810 | 16.237 | 33.303 | 0.030 | 704 | 2024 | 0 | 0 | 1232 | 0.0% | — |
| shared | 18419 | 10786 | 16.191 | 33.240 | 0.072 | 0 | 2024 | 0 | 0 | 1232 | 100.0% | — |
| tiled | 19211 | 11362 | 16.395 | 33.312 | 0.135 | 0 | 0 | 2024 | 0 | 1232 | 100.0% | yes |
