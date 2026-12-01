# Specializing a checkpoint

The export hashes the canonical checkpoint tensors independently of storage
layout. The build identifier also covers backend, fixed rows, lane settings,
parameter placement, and the activity protocol revision. Each
artifact has individual payload digests, a checkpoint digest, and a complete
integer stage trace. V1 exports keep their wire identities and output layout.

```bash
export PYTHONPATH=src
python -m siliconlm.compiler --profile hardwired8 --backend hardwired \
  --checkpoint checkpoints/v2-normal/binary.pt --fixed-strategy shared \
  --constant-parameters --output build/generated
```

Four arithmetic variants share the same post-accumulation scale, rounding,
and saturation.

- **Direct** emits balanced, explicitly sign-extended trees for each row.
- **Shared** deduplicates partial sums for the same activation span and
  canonicalizes complementary sign patterns. Wider parent expressions
  safely negate or subtract child results.
- **Partition** shares positive-only and all-channel partial sums and
  computes twice the positive sum minus the full activation sum.
- **Tiled** time-multiplexes four activation channels. Fixed arithmetic
  computes distinct signed results for the current activation window.
  The compiler connects each row-and-part address to an arithmetic
  result. No selected sign vector is sent to runtime arithmetic lanes.

Constant parameter compilation shares identical Boolean subexpressions
within each table and emits enabled output registers. Registers preserve
the one-cycle timing of the former ROM outputs. The bitstream build
collects the elaborated memory cells before packing, and compares the
learned memory inventory with the corresponding manifest.

The compared implementations reuse the original binary and activation
precision. The direct, shared and partitioned variants register a complete
dot before scaling. The tiled variant accumulates one window per cycle.
Additional precision, ternary weights and alternative layer schedules
would change the experiment and require a separately trained checkpoint
and verified arithmetic contract.
