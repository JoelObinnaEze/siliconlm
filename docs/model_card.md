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

The first run used the standard 20-epoch cap per phase. The separate
extended run used `--epochs 60 --patience 8` with the same split and
arithmetic contract. Its result remains below 90%. The initial benchmark
checkpoint remains fixed for all three hardware comparisons. Extrapolation
and per-task scores, failure examples, teacher-forced accuracy and byte
perplexity are in [results](../results). The readme's model IDs apply to
exported quantized bytes. Initial checkpoint SHA-256 is
`cecde07218d0f3aed64949453e79a867ea8f8a308ba88df41d2d75a1bd147fcc`.
