# Model specialization

`hardwired` is a complete end-to-end inference backend. The compiler emits
an arithmetic implementation for every row of Q, K, V, O, UP and DOWN.
For the D8 profile that is 56 rows and 512 binary coefficients per token
step. The eight-dimensional profile uses one attention head, 16 positions,
and a 32-symbol vocabulary.

| Level | Binary projections | Embedding, position, gains, scales | Dynamic storage |
|---|---|---|---|
| Resident | Sign ROM drives reusable add/subtract lanes | Learned ROM | Prompt, activations, scores, K/V |
| Hybrid | Four Q rows in arithmetic, remaining signs in ROM | Learned ROM | Same |
| Hardwired binary | All six matrices in generated arithmetic | Learned ROM | Same |
| Hardwired learned parameters | All six matrices in generated arithmetic | Immutable Boolean selectors and registered outputs | Same |

`signs.bin` stays in the inference export for offline reference verification.
The board build copies only the HDL and listed initialized memories.
Hardwired exports contain no `signs.mem` or sign address translation table.
The scheduler has no binary sign-read path. Its regression asserts that
each canonical row hits a specialized expression and that sign read states
are unreachable.

With `--constant-parameters`, token, candidate, position, channel and row
indices drive Boolean logic with constant leaves. These selectors still
move values. For example, the tied output head selects the immutable
candidate embedding and uses the existing shared multiplier lanes. Scales
and gains likewise feed shared arithmetic from constant logic. The
elaborated design has no bank, ROM or RAM for these learned parameters.
The exponential LUT is algorithmic. The KV cache and other request state
remain dynamic.

```mermaid
flowchart LR
  A[Live activations] --> S[Fixed add and subtract expressions]
  R[Canonical row and part] --> M[Select arithmetic result]
  S --> M
  M --> Q[Apply scale and saturate]
  C[Immutable parameter selectors] --> Q
  Q --> K[Live transformer state]
```

See the [elaborated memory audit](../results/raw/v2-normal-constants/memory-audit.json),
the [synthesized cell audit](../results/raw/v2-normal-constants/evidence.json),
and the [physical UART rejection and generation proof](../results/v2/early/v2-normal-constants-wire-guard.json).
