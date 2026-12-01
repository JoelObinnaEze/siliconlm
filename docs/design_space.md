# FPGA design space

Use the same trained D8 checkpoint, token workload and 27 MHz oscillator
for storage, arithmetic and transport comparisons. The optimizer does not
pick an implementation based on unmeasured timing. The automated route
sweep returns the observed timing of each configuration and preserves
failed logs.

```bash
export PYTHONPATH=src
python scripts/fpga_sweep.py --index build/v2-sweep/index.json export \
  --checkpoint checkpoints/v2-normal/binary.pt
python scripts/fpga_sweep.py --index build/v2-sweep/index.json route --jobs 2
```

Training and export can run on Windows with PyTorch. Route in Linux or WSL
using the same checkout and artifact directory. Use the source and route
paths in the sweep index with the board self-test and benchmark commands.

The [matched-clock report](../results/v2/board-summary.md) calculates the
area, throughput and fixed-sign Pareto frontier. Post-route Fmax rates use
the measured cycle count and routed Fmax. They are projections under the
given constraints. All board clock measurements use 27 MHz.

The D12 proposal would require a separate scheduler and sign packing
change. The engine uses power-of-two channel widths for wrap and packed
word alignment. The evaluated capacity ladder uses D8, D16 and D32.
The full-row D32 shared implementation packed to 43,495 LUT4 sites against
20,736 available. Partial arithmetic reuse reduces the simultaneous
operator footprint at the cost of more cycles per token. A D16 full-row
route exceeded its 600-second budget. The original D8, D16 and D32 tiled
profiles ran on the board.

| Tiled profile | Binary signs | Other learned values | LUT4 | BSRAM | Fmax MHz | Held-out exact | Format OOD |
|---|---:|---:|---:|---:|---:|---:|---:|
| D8 | 512 | 464 | 3,722 | 0 | 56.90 | 40/40 | 13/40 |
| D16 | 2,048 | 928 | 4,327 | 2 | 53.08 | 40/40 | 17/40 |
| D32 | 8,192 | 1,856 | 8,383 | 2 | 56.65 | 40/40 | 29/40 |

D8 OOD was measured with the same checkpoint on the full-row constant
build. D16 and D32 used independently trained parameters, the same task
splits and unchanged arithmetic. D32 is the largest board-verified profile.
Its block RAMs hold dynamic state. [D16 timeout](../results/raw/v2-d16-full-row-timeout/)
· [D32 over-capacity packing](../results/raw/v2-d32-full-row-capacity/)
· [D32 tiled audit](../results/raw/v2-meter-wide-tiled/)

The augmented D32 checkpoint uses 8,881 LUT4 sites and two BSRAMs and
closed at 57.65 MHz. At the same measured 27 MHz it reproduced the original
D32 cycle and traffic counts on the demonstration prompt and scored 40/40
on longer addresses. This is a separate hardware image and quality run.
[Augmented route and board evidence](../results/v2/closeout/board/)

D64 doubles channels, attention heads and feed-forward width while keeping
head width, vocabulary, context, tiled arithmetic and constant placement
unchanged. It has 32,768 fixed binary coefficients and 3,712 other learned
values. Yosys synthesized it and Verilator matched the reference. nextpnr
packed 23,146 LUT4 sites against 20,736 available, then failed to find a
legal placement. It used 2,376 FFs, two BSRAMs and four MULT18X18 blocks.
The LUT4 demand of the arithmetic selection and wider datapath is the fit
limit in this image. There is no D64 bitstream, board timing or throughput.
[D64 synthesis and failed-placement evidence](../results/v2/closeout/d64/)

Increasing UART from 115,200 to 460,800 baud raised D8 wall throughput
from 119.8 to 242.9 tokens/s on P8/G4 at identical core cycles.
Host time to first token stayed near 16 ms. The host fetches the separate
instrumentation frame after stopping the generation wall clock.

![FPGA Pareto frontier](../results/v2/pareto.svg)
