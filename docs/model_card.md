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
