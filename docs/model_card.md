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
