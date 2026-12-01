# Sequence continuation model

SiliconLM trains on first-party synthetic ASCII. UP and DN traverse digits
modulo ten. ALT repeats a pair of distinct uppercase symbols. REP and CPY
repeat a three-character lowercase motif. CPY shows the motif once and REP
twice or three times. Each completion is six bytes and uniquely determined
by the prompt. The generator enumerates the finite grammar and splits by
task plus starting digit or motif. Motifs ending in `h` for REP and CPY form
an extrapolation split.

The float model and its binary fine-tune use the same parameter shapes.
The differentiable QAT path approximates the exported attention multiplier,
fixed-point multiplication, and integer square root with float32 operations.
It uses fake quantization for activations, gains, scales and attention
weights. Each QAT epoch runs the exact deployment reference on a recorded
validation subset. CPU training settings and dataset hashes are saved with
the checkpoints.

The seeded compiler fixtures are for verification. Evaluate trained
checkpoints separately with `make eval`.

| Held-out exact continuation | Float | Fake quantization | Integer |
|---|---:|---:|---:|
| Initial run, 130 examples | 77.7% | 79.2% | 79.2% |
| Extended run, 130 examples | 89.2% | 88.5% | 88.5% |
| Completion-only run, 130 examples | 90.0% | 90.0% | 90.0% |

The first run used the standard 20-epoch cap per phase. The extended and
completion-only runs used the same `--epochs 60 --patience 8` settings, split
and arithmetic contract. `--completion-only` keeps prompt bytes as context and
excludes the loss for predicting prompt bytes in both training phases. It met
the 90% target with 117/130 exact predictions on each of the validation and
test splits. On the extrapolation split, the deployment model achieved 1/126
exact and 473/756 bytes correct. Those prompts use motif endings held out
from training. [Completion-only metrics and failure examples](../results/quality-nano64-completion.json)
· [Training configuration](../results/nano64-completion-training.json)

The 16/4 resident image (model `5197b9f80e1a1697`, build
`b2f1fa27e7f1ce2b`) matched the integer reference on all 130 test prompts
on the Tang Nano 20K. Its board output matched the task completion in 117
of those cases. [Physical held-out run](../results/board-completion-heldout.json)
· [Post-route evidence](../results/raw/nano64-completion-resident-16x4/)

The hardware throughput comparison holds the initial checkpoint fixed.
The benchmark checkpoint SHA-256 is
`cecde07218d0f3aed64949453e79a867ea8f8a308ba88df41d2d75a1bd147fcc`.

```bash
PYTHONPATH=src python -m siliconlm.train --profile nano64 \
  --output checkpoints/nano64-completion --epochs 60 --patience 8 --completion-only
PYTHONPATH=src python -m siliconlm.evaluate --profile nano64 \
  --checkpoints checkpoints/nano64-completion --output results/quality-nano64-completion.json
```

## Diagnostic command policy

The v2 models learn to generate a four-character diagnostic command after
an ASCII category and station address. The normal policy maps ADC, BUS,
PIN, and CLK prompts to TEST, SCAN, READ, and SYNC. The safety policy changes
the BUS label to HOLD. Only the dataset generator uses this mapping.
Inference is the existing transformer on the FPGA.

Each policy uses the same 100 two-character station addresses. It holds
out all prompts for ten addresses for validation and ten more for testing.
The longer-format split uses ten four-character addresses. The splits have
320, 40, 40 and 40 prompts with balanced labels. A 32-symbol, checkpoint-bound
alphabet converts displayed ASCII to wire token IDs.

| Integer model | Held-out exact | Longer-format exact |
|---|---:|---:|
| D8 normal | 40/40 | 13/40 |
| D8 safety | 40/40 | 0/40 |
| D16 normal | 40/40 | 17/40 |
| D32 normal | 40/40 | 29/40 |

For normal D8 the 4-gram baseline scored 10/40 on the held-out split.
The D8 models independently reached the same held-out score on the
physical board. On the identical prompt `BUS:B4>` their board outputs
were `SCAN` and `HOLD`. The different model IDs, generated HDL hashes and
bitstream digests distinguish the programmed implementations.
[Normal quality](../results/v2/v2-quality-normal.json) · [Safety quality](../results/v2/v2-quality-safe.json)
· [D16 quality](../results/v2/v2-quality-large.json)
· [D32 quality](../results/v2/v2-quality-wide.json)

The original sequence checkpoint got 87/87 on in-distribution CPY and REP
prompts, including 50/50 expected `h` bytes. On the longer-standing unseen
motif split it first diverged at byte index 2 or 3 in 125 of 126 cases.
It matched 115 of 252 expected `h` bytes there. The issue is sensitive to
motif structure and position. The symbol itself was familiar.
[V1 motif error slice](../results/v2/v1-motif-error-analysis.json)

```bash
export PYTHONPATH=src
python -m siliconlm.generate_dataset --task diagnostics --seed 42 --output data/v2-normal
python -m siliconlm.train --profile hardwired8 --data data/v2-normal \
  --output checkpoints/v2-normal --seed 42 --epochs 180 --patience 18 \
  --batch-size 32 --threads 1 --exact-validation 16 --float-lr 0.003 \
  --binary-lr 0.0006 --completion-only
python -m siliconlm.evaluate --profile hardwired8 --data data/v2-normal \
  --checkpoints checkpoints/v2-normal --output results/v2/v2-quality-normal.json
```

For the safety model use dataset task `diagnostics-safe`, the same dataset
seed and training seed 137. Use the normal data and training seed 42 for D16,
with the `hardwired16` profile and a 140-epoch limit. Training settings and
histories are preserved in [results/v2](../results/v2/). D32 uses the
same normal corpus and seed with the `hardwired32` profile and 120 epochs.

## D32 closeout experiments

The evaluation corpus stayed at dataset seed 42 in every run. The train-only
augmentation expands each two-character training address into one three- and
one five-character address, retaining its owner digit at index two. It adds
640 examples to the original 320. The completion is inherited from its own
training row. The validation, test and four-character extrapolation files
are identical byte for byte to the original. They supply no training rows.
Checkpoint selection uses only the original validation loss.

| Variant | Training seed | Held-out exact | Four-character exact (float / QAT / integer) |
|---|---:|---:|---:|
| D32 four heads, completion loss | 42 | 40/40 | 30 / 29 / 29 of 40 |
| D32 four heads, completion loss | 43 | 40/40 | 30 / 27 / 27 of 40 |
| D32 four heads, original data, matching update budget | 42 | 40/40 | 24 / 22 / 22 of 40 |
| D32 two heads, completion loss | 42 | 40/40 | 39 / 30 / 30 of 40 |
| D32 four heads, full-sequence loss | 42 | 40/40 | 1 / 1 / 1 of 40 |
| D32 four heads, augmented, completion loss | 42 | 40/40 | 40 / 40 / 40 of 40 |
| D32 four heads, augmented, completion loss | 43 | 40/40 | 40 / 40 / 40 of 40 |
| D32 four heads, augmented, full-sequence loss | 42 | 40/40 | 40 / 40 / 40 of 40 |
| D64 eight heads, original data, completion loss | 42 | 40/40 | 40 / 27 / 27 of 40 |

The two-head variant keeps capacity and the feed-forward width constant.
Its float improvement mostly disappears after quantization. The augmentation
result replicated across two model seeds and both objectives on seed 42.
The main experiment caps training at 120 epochs per phase. An additional
unaugmented run used 360 epochs and the same 3,600-update cap per phase as
augmentation. It scored 22/40, so additional optimizer steps by themselves
did not reproduce the improvement. All results apply to the fixed
four-command corpus. The target length remains unseen and lies within the
training range.

The seed-42 augmented checkpoint matched the integer reference on all 80
board prompts and obtained 40/40 task exact in each split. The original
checkpoint and physical measurements are preserved separately.
[Quality metrics and training histories](../results/v2/closeout/quality/)
· [Augmented board results](../results/v2/closeout/board/)

```bash
export PYTHONPATH=src
python -m siliconlm.generate_dataset --task diagnostics --seed 42 \
  --augment-diagnostic-lengths --output data/v2-normal-augmented
python -m siliconlm.train --profile hardwired32 --data data/v2-normal-augmented \
  --output checkpoints/v2-d32-augmented --seed 42 --epochs 120 --patience 18 \
  --batch-size 32 --threads 1 --exact-validation 16 --float-lr .003 \
  --binary-lr .0006 --completion-only
python -m siliconlm.evaluate --profile hardwired32 --data data/v2-normal \
  --checkpoints checkpoints/v2-d32-augmented --output build/quality-augmented.json
```

For the paired seed use `--seed 43` in training only. For the objective
ablation omit `--completion-only`. Use `hardwired32h2` for the two-head
variant and `hardwired64` for the capacity experiment. Both use the original
training data. Archive a separate checkpoint directory for each recipe.
The update-budget control uses the original data with `--epochs 360` and
`--patience 54`.
