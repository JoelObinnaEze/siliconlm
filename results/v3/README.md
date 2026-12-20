# SiliconLM V3 engineering results

SiliconLM V3 deploys a fully specialized D64 diagnostic transformer on the
Tang Nano 20K. It uses one 64-channel block, eight attention heads, a
128-channel feed-forward layer, a 16-position context, the original
32-symbol alphabet and the V2 UART interface.

## Evidence

| Gate | Result |
| --- | --- |
| Pinned V2 replay | At `ecb58a1d272a633cd0234ee4ca4aaf162822ff25`, the D64 integer model scored 40/40 held out and 27/40 on four-character addresses. RTL matched the integer reference. The route again failed at 23,146 of 20,736 packed LUT4 sites. The archived augmented D32 scored 40/40 on each split on the physical board. |
| D64 quality controls | The float teachers and unfactored QAT exports trained with seeds 42 and 43 each scored 40/40 on both frozen suites. The seed-42 tiled2 control routed at 27 MHz. |
| Factor deployment | The selected rank-8 model reached 40/40 on each split on the board, matched the integer export on every request and rejected UART weight upload and verification. |
| Zero learned traffic | No sign storage or other learned memory in the elaborated model. The only initialized memory was the algorithmic exponential table. Board requests returned zero sign, learned-parameter and external weight traffic. |
| Independent KV quantization | Separately selectable four-bit keys and values. Both four-bit banks passed all 80 board cases against their own integer reference with the same trained factors as the eight-bit build. |
| Systolic projection | The pinned V2 Q and selected factored V3 Q passed accumulator, output, stall and reset tests on both implementations. Each pair routed at 27 MHz. See the cycle and route logs below. |
| Systolic prefill | The full image closed timing, passed all 80 board requests and reduced core first-token latency in all ten measured pairs for the representative prompt. Decode cycles and learned traffic were unchanged. |

[Pinned D64 failure](routes/pinned-v2/nextpnr.log) ·
[D32 board replay](d32-v2-board.json) ·
[D64 board results](d64-factor-tuned-board.json) ·
[Four-bit D64 board results](d64-factor-tuned-kv4-board.json) ·
[Live four-bit demo](d64-kv4-demo.cast)

## Factorization and fit

V3 adapts NanoQuant to CPU training for one small transformer block. It
collects diagonal input-activation and output-gradient statistics on 192
deterministically sampled training sequences, with 20% shrinkage. The
alternating latent binary solves use a 32-step ridge-regularized ADMM
initialization, a row-wise sign/magnitude projection and Frobenius
balancing. Block reconstruction tunes latent factors and scales with an
STE. The next phase freezes binary signs and tunes scales against teacher
logits using temperature-2 KL. The rank and precision sweep uses the
original validation split. Four-address and held-out test examples
never enter training or calibration.

This adaptation uses SVD initialization and small direct linear solves.
The single-block setup starts untouched matrices from the paired binary
QAT control and reconstructs the whole block against the float teacher.
It omits upstream block-prefix correction, robust diagonal clipping,
large-model batching and GPU kernels. These were separate algorithm and
execution decisions. [NanoQuant paper](https://arxiv.org/html/2602.06694v3) ·
[Pinned upstream revision](https://github.com/SamsungLabs/NanoQuant/tree/bd1802a31a5eea936a7925eff0004eff696f2b91)

The sweep tests Q, K, V, O, UP and DOWN individually at ranks 8, 16, 24 and
32, each with Q8, Q12 and Q16 scales. It then tests paired and fully
factored maps. The initial fully rank-8 map scored 39/40 on validation.
With 96 refinement updates and 96 scale-only updates, the fully rank-8
map scored 40/40 at all three scale precisions. The deployment uses Q8
scales and the tuned rank-8 map. The unchanged validation data selected
the candidate, and hardware measurements established its physical fit.
[Rank and precision sweep](training/nanoquant-sweep.json) ·
[Frozen dataset hashes](dataset.sha256)

| Full UART image, route seed 42 | Packed LUT4 | FF | BSRAM | Post-route Fmax |
| --- | ---: | ---: | ---: | ---: |
| V2 tiled D64, original-data checkpoint | 23,146 | 2,376 | 2 | Placement failed |
| V3 unfactored tiled2, augmented control | 13,631 | 2,090 | 2 | 57.42 MHz |
| V3 initial full rank 8, Q12 | 12,729 | 2,172 | 4 | 56.77 MHz |
| V3 full rank 16, Q8 | 15,554 | 2,165 | 4 | 55.86 MHz |
| V3 tuned full rank 8, Q8 | 11,717 | 2,164 | 4 | 55.70 MHz |
| V3 tuned full rank 8, Q8, four-bit K/V | 11,587 | 2,156 | 4 | 56.56 MHz |
| V3 tuned full rank 8, Q8, systolic prefill | 16,759 | 4,207 | 23 | 53.33 MHz |

The controlled factor comparison uses the same seed-42 training recipe
and mixed implementation infrastructure. The fully factored Q8 model
uses 14.0% fewer packed LUT4 sites than the unfactored tiled2 control.
The Boolean selectors behind the new two-lane tile account for much of
the improvement over V2. Factorization further changes arithmetic,
scale storage and latency. The route table records packed demand.
Post-route occupancy, DSP primitives and named netlist cell groups
are available separately. Synthesis can merge logic between groups.
[Route inventory](route-summary.json)

For a 64 × 64 projection at rank 8, the two factors use 1,024 sign bits
and the two Q8 scale vectors use 1,024 bits. This is 0.50 payload bits
per original weight versus 1.25 for the unfactored signs and Q16 row
scales. The manifest adds per-matrix layout metadata. The payload has
zero padding for these shapes. See the route inventory for effective
bits including layout metadata. Host bundles also carry the source
checkpoint's canonical binary tensors for identity and replay. Only
used coefficients and scales are elaborated into the image.

The factor pipeline widens the signed input before scaling, rounds the
scaled input to signed Q12, and keeps the inner factor in signed 24-bit
state. The outer reduction uses a signed 32-bit accumulator. Output
scaling rounds ties away from zero and saturates once to the original
signed Q4 projection interface. Simulation checks the scaled inputs,
both signed reductions, stage outputs, logits and greedy bytes for 87
requests, including all 80 frozen cases. [Simulation record](frozen-rtl.txt)

## KV cache precision

`--key-bits` and `--value-bits` are independent compiler options. They
change the FPGA build identity and golden trace while retaining the
trained model identity. In four-bit mode, each signed Q4 K or V entry
rounds to an integer, saturates to `[-8, 7]`, and writes four bits.
The read path appends four zero bits to recover the Q4 attention interface.
Attention and the projection weight representation keep their existing
interfaces. No runtime scale, multiplier, or cache metadata is needed.

D64 cache payload drops from 16,384 to 8,192 bits. The four-bit build
still occupies four BSRAMs because the two cache banks and the rest of
the runtime memories have separate addressing and block granularity.
All four K/V combinations scored 40/40 on both D32 evaluation splits in
the integer reference. The four-bit K/V hardware builds passed both
suites on D32 and D64. [D32 ablation](kv-d32-ablation.json)

## Systolic projection

The matched harness streams the same vectors into the same input banks.
Its baseline uses four-lane tiled partial sums. The output-stationary
4 × 4 array shifts activations across columns, forwards each immutable
sign down the array and keeps one signed accumulator per output cell.
Both compute the entire Q matrix. The V3 case also includes scaled input,
both passes, round/saturate, intermediate storage and all output writes.
Directed cases cover signed extrema, zeros, partial batches, backpressure
and abort/reset. Actual pre-Q vectors come from training prompts.

| Systolic comparison | Parallel LUT4 | Systolic LUT4 | Parallel Fmax | Systolic Fmax |
| --- | ---: | ---: | ---: | ---: |
| Pinned V2 Q | 2,894 | 3,018 | 53.17 MHz | 70.36 MHz |
| Rank-8 V3 Q | 3,272 | 3,431 | 49.89 MHz | 78.75 MHz |

The rank-8 Q systolic path took 490 cycles for one token and 1,952 for
eight. The parallel path took 544 and 4,352 cycles respectively. The
single-token saving is smaller than the full model's batch restore cost.
The full-image dispatch starts at two tokens and keeps the ordinary
sequential path for single-token prompts and decode.
[Raw projection measurements](projection/)

The paired board experiment interleaved the two images with three warmup
rounds and ten measured rounds per workload at 27 MHz and 115200 baud.
Every case matched the integer export and had zero learned-memory traffic.

| Prompt / output bytes | Parallel first-token cycles | Systolic first-token cycles | Cycles saved |
| --- | ---: | ---: | ---: |
| 1 / 4 | 20,624 | 20,624 | 0 |
| 7 / 4 | 111,332 | 106,849 | 4,483 |
| 8 / 4 | 127,458 | 122,241 | 5,217 |
| 15 / 1 | 248,404 | 238,705 | 9,699 |
| 8 / 8 | 127,458 | 122,241 | 5,217 |

Core cycle counts were identical within each repeated workload. The
representative prompt improved by 4.0% on core first-token time.
Its median host-observed first-token time was 14.52 ms with the parallel
image and 14.07 ms with systolic prefill. The ranges overlapped.
All paired decode cycle counts matched exactly. The prefill image ships
as a separate board bundle alongside the lower-area parallel images.
[Raw paired measurements and spread](prefill-board.json) ·
[Systolic board accuracy and traffic](d64-systolic-board.json) ·
[Live board demo](d64-systolic-demo.cast)

## Reproduce

Use the normal project setup and free Yosys, nextpnr-himbaechel,
Gowin packer and Verilator toolchain. The archived routing uses Yosys
0.71+140 and nextpnr 0.11.1-134 at seed 42. Board runs use the 27 MHz
oscillator and 115200 baud. On Windows use the verified Gowin SRAM
workflow and the second FTDI UART described in [board setup](../../docs/board.md).

```bash
export PYTHONPATH=src
python -m siliconlm.generate_dataset --task diagnostics --seed 42 --output data/v2-normal
python -m siliconlm.generate_dataset --task diagnostics --seed 42 \
  --augment-diagnostic-lengths --output build/v3/data
for split in validation test extrapolation; do
  cmp "data/v2-normal/$split.jsonl" "build/v3/data/$split.jsonl"
done
sha256sum -c results/v3/dataset.sha256
for seed in 42 43; do
  python -m siliconlm.train --profile hardwired64 --data build/v3/data \
    --output "build/v3/d64-s$seed" --seed "$seed" --epochs 120 --patience 18 \
    --batch-size 32 --threads 1 --exact-validation 16 --float-lr .003 \
    --binary-lr .0006 --completion-only
done
python -m siliconlm.nanoquant --data build/v3/data --checkpoints build/v3/d64-s42 \
  --output build/v3/nanoquant
```

To skip training, extract the checkpoints bundle and verify its
`SHA256SUMS`. Recompile the selected export as follows.

```bash
model=$(python -m siliconlm.compiler --profile hardwired64 --backend hardwired \
  --checkpoint build/v3/d64-s42/binary.pt --factors build/v3/nanoquant/all-tuned-q8.json \
  --fixed-strategy tiled2 --constant-parameters --output build/v3/model)
python scripts/build_fpga.py bitstream --profile hardwired64 --backend hardwired \
  --model-dir "$model" --build build/v3/fpga --clock 27 --seed 42
python scripts/verify_rtl.py core --profile hardwired64 --backend hardwired --full --model-dir "$model"
python scripts/compare_projection.py --model "$model" --data build/v3/data --output build/v3/q-compare
python scripts/verify_v3.py --model "$model" --data build/v3/data --output build/v3/integer.json
make doctor test-full test-lanes test-hardwired lint probe
```

Add `--key-bits 4 --value-bits 4` to reproduce the four-bit cache image.
Add `--systolic-prefill` to generate the prefill variant. The options
can be combined. The combined path passed RTL stage checks, and this
combination has no physical board result.
After SRAM programming, run `scripts/verify_v3.py` with the same model
directory and `--port "$PORT"` to replay the board acceptance. The
[versioned archives](release/) include manifests, compiled SRAM images,
checkpoint tensors and SHA-256 sidecars.

For the board benchmark, provide the parallel and systolic export paths
and their routed image directories. The runner programs each image
into SRAM and verifies its wire identity before measuring.

```bash
python scripts/benchmark_prefill.py --parallel-model "$PARALLEL_MODEL" \
  --parallel-image "$PARALLEL_IMAGE_DIR" --systolic-model "$SYSTOLIC_MODEL" \
  --systolic-image "$SYSTOLIC_IMAGE_DIR" --programmer openFPGALoader \
  --port "$PORT" --output build/v3/prefill-board.json
```
