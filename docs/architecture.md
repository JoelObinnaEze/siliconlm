# Architecture

Each request pre-fills causal K/V state, projects the final prompt token,
and feeds each resulting byte back into the token engine. Each request owns
its position space, so prior cache contents need no bulk reset. The LM
head shares the input token embedding table.

All model backends share the transformer schedule. The resident variant
reads on-chip signs. Hybrid replaces selected complete rows with generated
add/subtract circuits. The external experiment moves the packed sign data
to a separately provisioned backend.

`token_step` owns embedding, normalization, linear projection, residuals
and the tied logits scan. Its state machine shares those stages across
layers. The separate `attention` module streams K/V data, stores scores and
weights for one head and performs rounded value sums. The baseline binary
dot consumes eight activations per sign byte. Wider builds consume two sign
bytes per read and bank or pack storage to issue several QK and output head
products per cycle. Value accumulation retains scalar reads. Norm and
attention use separate iterative math instances that run during their stages.

The main hybrid replaces layer 0 Q rows 0–3. It reads the same activation
and scale values as resident. The compiler removes those four packed rows
and translates later sign addresses. The fixed tile has activation and row
selection only, and the netlist maps its adder trees to logic.

The external controller uses four 32-bit beats per transaction and holds
one 16-byte sign line. Reuse requires sequential byte or paired-byte access
within that line. The token boundary returns to address zero and forces a new fetch.
Refresh and provisioning run independently from the inference counters.
Together the three designs isolate the benefit of removing off-fabric
traffic from the separate area cost of compiling signs into logic. In an
ASIC, a different cell library, interconnect and physical memory layout
would change this trade-off. This device is reconfigured through SRAM.

## V2 specialized inference

The same token scheduler implements the D8, D16 and D32 diagnostic profiles.
The `hardwired` backend removes runtime sign fetches. In its full-row compute
variants the compiler selects one of the complete matrix row expressions.
The tiled variant selects precomputed signed sums for four-channel windows
and accumulates them before applying the same row scale. The level-two
selector implementation removes the learned embedding, position, gain and
scale memories while keeping their registered latency. [Specialization](specialization.md)
