# SiliconLM — Creation Specification

**Repository:** `siliconlm`  
**Document:** `creation.md` · v1.0  
**Target:** Sipeed Tang Nano 20K (Gowin GW2AR-LV18QN88C8/I7)  
**Status:** Implementation specification; no training, simulation, synthesis, timing or board results are implied.  
**Primary language:** SystemVerilog; Python for training, compilation, reference models and host tooling.

## 0. Instructions to Codex

Build this repository from the specification, not merely a scaffold, tutorial or proposal. SiliconLM is a reproducible research-grade, small-scale, model-specialized autoregressive language model implemented on a real FPGA. Prioritize functional correctness, reproducible evidence, realistic resource use and clear architectural comparisons over impressive but unsupported performance claims.

Before changing an existing repository, inspect its tree, git status, relevant instructions and existing implementations. Preserve unrelated work. If starting from an empty repository, create the layout in §17. Work through the gates in §19 in order, implementing and testing each vertical slice before integrating it. Maintain `docs/progress.md` with completed work, exact commands, observed results, failed checks, blockers and next tasks. Keep assumptions separate from measurements. Update `docs/decisions.md` for any material departure from this contract; do not silently change dimensions, numerical semantics or the benchmark model. Prefer small, reviewable changes. Do not fabricate hardware reports, install proprietary tools without permission, assume access to a physical FPGA, or flash a device without the owner's approval. No credentials, personal data or external paid services should be required.

When an environment lacks a tool, run every available test, identify the missing executable or device, and provide a reproducible command to complete the blocked gate. A passing software test is not a board result. A simulated cycle count is not a measured hardware throughput. Do not declare the project complete until the mandatory deliverables and evidence are present, or clearly mark incomplete gates.

## 1. Problem and project thesis

Autoregressive decoding repeatedly applies the same model weights to each new token. At small batch sizes, fetching weights from external memory can dominate latency and energy. SiliconLM investigates three ways of executing the **same quantized model**: external SDRAM weight storage, on-chip initialized weight ROM, and synthesis-time specialization of selected fixed-weight operators. A tiny end-to-end transformer provides a meaningful systems workload while a fully specialized micro-kernel isolates the physical trade-off of replacing weight reads with logic.

The inspiration is model-specialized inference silicon and low-bit neural networks, not an attempt to reproduce a commercial ASIC or to run a production LLM on a 20K-class FPGA. FPGA configuration is rewritable. Initialized BRAM is still memory; only a datapath whose operations and connections are fixed by the compiled weights qualifies as logic-specialized. Do not conflate zero off-chip weight traffic with zero weight-memory traffic. A hybrid architecture may be the most practical design on this board.

### 1.1 Mandatory outcomes

- A trained, byte-level, decoder-only transformer that performs real autoregressive generation on a narrow text task.
- A deterministic integer software reference and a model-to-RTL compiler that emits build-time weights, fixed arithmetic and machine-readable manifests.
- A complete synthesizable FPGA inference engine with embeddings, position encoding, causal self-attention, KV cache, normalization, residuals, FFN, logits and greedy decoding. No host execution of these functions during the hardware demo.
- On-chip-only inference with no SDRAM accesses (including KV cache, scratch and model weights), proved by architecture, netlist/interface inspection and simulation; board evidence when available.
- Three comparable implementations: external-weight SDRAM, on-chip ROM, and hybrid specialized logic. A separate all-logic fixed-weight micro-kernel compares exactly matched arithmetic with ROM and external-memory variants.
- Bit-exact verification, resource/timing analysis, cycle counters, reproducible benchmarks and a clean terminal demo. Real board execution is a required final gate, but may be marked blocked if Codex has no device access.

### 1.2 Non-goals

No billion-parameter LLM, ChatGPT-equivalent ability, cloud service, GPU at inference time, external RAM in the resident build, runtime training, floating-point RTL, operating system, PCIe, speculative decoding, batching, or production-grade chat application. No claim of commercial ASIC speed or power parity. No requirement to buy a larger board. Full hardwiring of the entire main transformer and ASIC place-and-route are stretch investigations, not reasons to delay the useful main implementation.

## 2. Hardware and toolchain

The target has 20,736 LUT4s, 15,552 flip-flops, 46 block SRAMs totaling 828 Kbits, 48 18×18 multipliers, and 8 MiB of SDR SDRAM. The SDRAM is off-fabric memory even though it is packaged with the FPGA. Use the existing board, USB cable and laptop; incremental hardware budget CAD $0. The nominal board clock is 27 MHz; verify the oscillator and UART/reset pin assignments against the actual board revision and official examples before committing constraints. Use one synchronous system clock initially. Target 27 MHz timing closure; 54 MHz or higher only after an independently constrained clock/PLL implementation closes timing.

Primary tools: Python 3.11, NumPy, PyTorch CPU, pytest, pyserial, Verilator (with C++ harness or cocotb), Git, Make, and a supported Gowin flow. Prefer the open-source OSS CAD Suite (Yosys, nextpnr-himbaechel Gowin backend, Apicula/gowin_pack, openFPGALoader). Use Gowin EDA as the supported fallback if open-flow device support, BRAM initialization or timing is blocked. Use native Linux or WSL2 on Windows for builds, with physical programming through a supported host/USB connection. Verify exact flags and device family against installed tool versions; do not confuse GW2A-18 with GW2A-18C. Quartus is not the toolchain for this FPGA. Pin Python packages and record HDL tool versions, device, constraint files and synthesis seed. Do not require CUDA for training.

Target RTL: synthesizable SystemVerilog, explicit signedness and widths, conservative constructs compatible with both flows. If necessary lower only the synthesis subset with a documented frontend such as sv2v; verify equivalence. Verilator lint and tests must use the same source semantics. Prefer portable inferred RAM wrappers and isolate vendor-specific primitives and pin maps in `rtl/board/`.

## 3. Model contract (freeze before RTL integration)

| Property | Main profile `nano64` | Micro profile `micro16` |
|---|---:|---:|
| Layers L | 2 | 1 |
| Model dimension D | 64 | 16 |
| Attention heads H | 4 | 2 |
| Head dimension Dh | 16 | 8 |
| FFN hidden dimension F | 128 | 32 |
| Max context C | 64 | 32 |
| Vocabulary V | 256 | 256 |
| Tokenizer | raw UTF-8 bytes | raw UTF-8 bytes |
| Linear matrices | binary ±1 + per-output-row scale | same |
| Embedding and position tables | signed INT8 | signed INT8 |
| Activation / KV cache | signed INT8 | signed INT8 |
| Normalization | pre-RMSNorm | pre-RMSNorm |
| FFN activation | ReLU | ReLU |
| Biases | none | none |
| LM head | tied token embedding | tied token embedding |
| Position encoding | learned absolute position | same |
| Generation | greedy argmax | greedy argmax |

`nano64` is the main full model. `micro16` is a smaller end-to-end fallback and exploration profile, not a replacement for the primary profile unless synthesis proves it necessary. Test both through the same compiler and reference pipeline. The hardware must not accidentally assume four heads or dimension 64; use generated compile-time constants. For `micro16` the attention score scale uses `sqrt(8)` rather than an integer divide; export a deterministic fixed-point multiplier as defined in §5. Model dimensions are fixed at synthesis, not runtime.

For layer `l`, processing a token at absolute position `p`:

```text
x = sat8(token_embedding[token] + position_embedding[p])
for l in 0..L-1:
    z = RMSNorm(x, gain_attn[l])
    q = Q[l](z); k = K[l](z); v = V[l](z)
    KV[l, p] = (k, v)
    a = concatenate over heads causal_attention(q, KV[l, 0:p+1])
    x = sat8(x + O[l](a))
    z = RMSNorm(x, gain_ffn[l])
    h = ReLU(UP[l](z))
    x = sat8(x + DOWN[l](h))
x = RMSNorm(x, gain_final)
logits = token_embedding @ x
next_token = argmax(logits)  # tie -> smallest unsigned byte ID
```

Q, K, V, O each have shape D×D; UP is F×D; DOWN is D×F. Matrix rows are outputs, columns inputs. Heads occupy consecutive channels. There is no dropout during evaluation, no bias, no RoPE, no GQA, no gating. Each transformer block has two learned RMSNorm gain vectors and a final RMSNorm follows the blocks. Learned absolute positions require no RoPE hardware and make the bounded-context behavior explicit. Token embedding is physically shared by input lookup and final classifier. The selected model is deliberately simpler than Llama.

Parameter audit for `nano64`: binary matrices = 2 × (4 × 64² + 2 × 64 × 128) = 65,536 weights; embedding = 16,384; position = 4,096; norm gains = 320; total 86,336 learned weight/gain entries before 896 per-row binary scale values (87,232 entries if scales are counted separately). Do not advertise the earlier approximate 98k count for this architecture. `micro16` has 2,048 binary weights, 4,096 token embeddings, 512 position entries, 48 norm gains, and 112 row scales. Export both actual counts and per-tensor shapes from the compiler.

## 4. Training and evaluation

Use a narrow, reproducible task where a small model can be objectively evaluated: structured ASCII sequence continuation. Create a first-party deterministic generator (no scraped or copyrighted corpus needed) with examples of ascending/descending digit cycles, alternating symbols, repeated motifs, and copy/continuation of a short motif. Use compact prompts and completions whose complete tokenized length fits the context; examples should distinguish tasks via a short ASCII prefix. Document the grammar, sampling distribution and task ambiguity. Include examples such as `UP:3456>7890`, `ALT:ABAB>ABAB`, `REP:xyzxyz>xyz` only where the grammar uniquely defines the expected continuation; do not hardcode these in the inference engine. Store prompts and exact expected completions in fixtures and evaluation sets, not as runtime lookup tables.

- Seed generator/training/evaluation (default 42); save seed, dataset generator version, dataset hash, split counts and length distribution. Split by canonical underlying task instance, deduplicate complete and prompt examples across splits, reserve held-out motif/start combinations where feasible and report extrapolation separately from held-out in-distribution results. Do not select test examples after observing outputs.
- Initial budget: up to 50,000 unique training examples, 2,000 validation and 2,000 test examples, or report the actual finite grammar cardinality and shrink splits without duplication. Use mini-batches with padding masks or per-example fixed-length buckets; do not teach padding as an ordinary target. Raw bytes have no dedicated BOS/EOS/PAD: use explicit masks, prompt lengths and requested generation counts. Teacher-forced loss uses next-byte targets.
- Train float baseline first using AdamW, batch size 64, LR 3e-4, gradient clipping 1.0, validation early stopping, initial cap 20 epochs. Allow CLI overrides; record every run. Then binary quantization-aware training with straight-through estimators, learned positive row scales, INT8 fake quantization and the deployment nonlinearities. Initialize binary scales from row mean absolute weight; fine-tune from the float baseline, initial LR 1e-4, cap 20 epochs. CPU training is supported. If exact fixed-point forward is too slow, use a differentiable approximate forward plus exact deployment validation every epoch; report the approximation and export only validated artifacts.
- Report train/validation/test loss, teacher-forced accuracy, free-running next-byte accuracy, exact continuation match by task, and comparison of float, binary fake-quantized and integer deployed models. Report byte perplexity where computed from comparable logits; dequantize raw logit units by 256 for ordinary CE. Compare against simple task-appropriate baselines (e.g. unigram / n-gram) and report any algorithmic oracle separately. Include held-out and failure examples. No claim of instruction-following or general reasoning ability.
- Initial aspirational gate: at least 90% exact match on the defined in-distribution structured test, and deployed exact match within 5 percentage points of float. These are goals, not prerequisites to truthfully demonstrating hardware. If missed, keep the hardware arithmetic contract stable, improve the corpus/training or narrow the task with documented evidence; retain all failed results and explicitly label quality gates unmet. Include a deterministic random-weight checkpoint for CI only; never present it as a trained model.

Deliver `train.py`, `generate_dataset.py`, `evaluate.py`, reproducible configs, license/provenance notes, checkpoint metadata and small exported fixture. Training is offline. Runtime hardware never reads a checkpoint or invokes Python/PyTorch.

## 5. Exact fixed-point arithmetic contract

The Python integer reference is normative for hardware comparison. Implement it without hidden float operations in the forward path, including nonlinearities. Use arbitrary-width Python integers or sufficiently wide NumPy operands before arithmetic to avoid silent wrapping. The compiler may use high-precision floating-point to generate constants; it must serialize the exact integer values and hashes. Train against these quantized semantics. Unless stated otherwise, activations and table entries are signed two's complement 8-bit with real value `raw / 16` (four fractional bits). Saturation is to [-128,127]. Intermediate calculations must never wrap; size each datapath from worst-case bounds and assert bounds in tests.

### 5.1 Rounding, saturation, and binary linear layers

Define `rdiv(n,d)` for positive denominator as nearest integer, ties away from zero:

```python
def rdiv(n: int, d: int) -> int:
    assert d > 0
    return ((abs(n) + d // 2) // d) * (-1 if n < 0 else 1)

def sat8(n: int) -> int:
    return max(-128, min(127, n))
```

For every matrix row, encode `bit=1` as +1, `bit=0` as −1, including sign of zero as +1. Row scale is unsigned 16-bit with 16 fractional bits (`scale_raw/65536`, representable [0, 65535/65536]); constrain training to this range and reject unexpected nonfinite scales. Quantize all export constants using ties away from zero and saturate to their defined formats. Use 32-bit signed accumulator, sign-extend operands before negating (−INT8_MIN = +128), accumulate `sum(sign_i * x_i)` without intermediate saturation. Compute `y=sat8(rdiv(acc * scale_raw,65536))`. Explicitly cast the unsigned scale to a positive signed widened operand and use a signed 64-bit reference product; RTL may use a smaller proven width. Zero scale is legal. ReLU is `max(0,y)`. Residual/embedding sums widen to at least 9 bits before saturation. Use the same rounding in every backend.

### 5.2 RMSNorm

Gain is signed INT16 with eight fractional bits (real gain `g/256`). RMSNorm uses raw input integers and epsilon equivalent to one squared raw unit. For vector length D:

```text
S = sum(x[i]^2)
rms_q8 = isqrt(((S + D) << 16) // D)
y[i] = sat8(rdiv(x[i] * g[i] * 16, rms_q8))
```

Here `isqrt` floors the exact integer square root. Denominator is at least 256 for all-zero input; no divide by zero. `D` is a power of two for supported profiles, so mean division is a shift. For `nano64`, S ≤ 1,048,576; widened radicand after mean fits 31 bits, but the pre-shift numerator can exceed 32 bits. Use at least 40 bits before shifting or shift the exact mean representation safely; use 64-bit reference arithmetic. Implement iterative integer sqrt and signed rounded division in RTL, or an exactly equivalent verified alternative. Share the units across channels. Do not silently replace RMSNorm with max norm or approximate reciprocal unless creating a separate, explicitly versioned arithmetic contract.

### 5.3 Attention and softmax

Store K/V for every layer and position on-chip in the resident builds. For each head and valid cache position `t ≤ p`, compute raw dot `dot[t] = sum(q[i] * k[t,i])` with signed 32-bit accumulation. Convert to logits in units of 1/16: `score[t] = rdiv(dot[t] * attn_mul, 2**20)` where `attn_mul = round_half_away(2**20 / (16*sqrt(Dh)))`. Export the integer multiplier (for Dh=16, 16384; for Dh=8, 23170). Do not saturate scores to INT8. Compute score maximum, then `d = max_score - score[t]` using widened signed arithmetic. Export LUT entries `exp_lut[d] = round_half_away(4096*exp(-d/16))` for d=0..128, unsigned 13-bit; entries for d>128 are zero. At least one weight is 4096, so denominator cannot be zero on a valid request.

```text
w[t] = LUT[max_score - score[t]] or 0
W = sum(w[t])
context[i] = sat8(rdiv(sum(w[t] * v[t,i]), W))
```

Use at least 19 bits unsigned for W at C=64 (max 262,144 requires 19), and 32 signed bits for value accumulation (worst magnitude 33,554,432). Signed/unsigned casts must be explicit. No future positions may be read or contribute. This weighted-average implementation avoids quantizing probabilities separately, and the software reference must use the identical order and rounding. A score scratch array may be reused across heads. Tests cover all-equal scores, one dominant score, maximum context, truncation cutoff, negative values and ties.

### 5.4 Output logits and greedy selection

Use tied embedding rows and raw INT8 activations; sum signed INT8×INT8 products into signed 32-bit logits (real scale 1/256). Do not saturate/rescale before argmax. Initialize best score to signed minimum and scan token IDs in ascending order; update on strict greater-than only. Reference can expose every logit for tests; production hardware may stream rows directly to argmax without storing all 256 logits. No sampling in v1. Byte outputs may be invalid UTF-8: display losslessly escaped bytes and optionally decoded text with replacement. Never silently discard generated bytes.

## 6. Memory and resource budget

Raw storage for main model (not mapped BRAM utilization):

| Allocation | Bytes |
|---|---:|
| Packed binary signs (65,536 bits) | 8,192 |
| 896 unsigned 16-bit row scales | 1,792 |
| Tied token embedding | 16,384 |
| Learned position embedding | 4,096 |
| 320 signed 16-bit norm gains | 640 |
| KV cache (2 × L × C × D INT8) | 16,384 |
| **Subtotal** | **47,488** |
| Softmax LUT (129 × 16-bit container) | 258 |
| Initial scratch / vector / buffering budget | 8,192 |
| **Planning total** | **55,938 bytes (~54.6 KiB)** |

The board's nominal 828 Kbits correspond to about 101–103.5 KiB depending on notation; the physical 46 × 18,432-bit blocks give 105,984 bytes (103.5 KiB). The raw planning total does not predict physical blocks: RAM depth/width granularity, port counts, initialization, replication, byte packing and banking can dominate. The softmax table may map to LUT ROM. Report actual physical blocks and logic use. Set initial soft limits at 85% of LUTs, FFs, BRAM blocks and DSPs (no more than 39 BRAM blocks); hard fit is device limits plus legal routing and timing. Aim to preserve debug/iteration headroom. No fake resource estimates.

Use an early standalone synthesis probe for sign ROM, embedding ROM, KV RAM, scratch RAM and a representative banked dot-product tile before implementing all attention logic. Confirm memory inference and initialization with post-synthesis reports and hardware fixtures. Keep vector scratch small; avoid duplicating embedding table or caching the full attention matrix. Start with single-port synchronous reads where possible and explicit read-latency control; bank according to actual bandwidth needs. Use read-first/no-collision semantics by scheduling reads and writes on different cycles unless a verified wrapper provides the required behavior. Reset valid metadata, not every RAM element. Never allow stale cache values to affect a new sequence.

If physical fit fails, first reduce lane count, sharing, banking and LUT-based unrolling; then use `micro16` only if documented synthesis evidence shows `nano64` remains infeasible. Do not silently use SDRAM for resident weights, cache or scratch. Keep original model comparisons and report why fallback is necessary.

## 7. Execution architecture

Use one token-at-a-time, batch-one inference core with a deterministic FSM and shared engines. Avoid fully unrolling the transformer or constructing a separate datapath per layer. The same layer scheduler and quantization arithmetic must be used for all full-model backends. The initial implementation is deliberately serial where bandwidth is difficult; only optimize after bit-exact integration. The accelerator must autonomously consume the complete prompt and feed its own generated byte IDs back into the embedding stage.

```mermaid
flowchart TD
    HOST[Host CLI: bytes only] <--> UART[UART and packet parser]
    UART <--> CTRL[Request / generation FSM]
    CTRL --> EMB[Token + position embedding]
    EMB --> NORM[RMSNorm]
    NORM --> LIN[Binary linear engine]
    W[External / ROM / specialized weight backend] --> LIN
    LIN --> ATT[QK score + softmax + AV]
    ATT <--> KV[On-chip K/V cache]
    ATT --> LIN
    LIN --> RES[Residual and FFN stages]
    RES --> NORM
    RES --> HEAD[Tied INT8 output projection and argmax]
    HEAD --> CTRL
    CTRL --> PERF[Performance and traffic counters]
```

### 7.1 Scheduling contract

1. Validate request, reset context-valid length and counters, store prompt bytes in a bounded FIFO, mark request active. Do not clear the full K/V RAM on reset or per prompt.
2. For each prompt byte in order, use its absolute position to read embedding and position vectors, add and saturate. Run the layer stack; append each layer's K/V before computing attention so the current token can attend to itself. No future cache read.
3. Skip the final RMSNorm/output projection for non-final prompt positions because those values cannot affect later cache state. Compute final logits for the last prompt byte.
4. Emit one argmax byte. For each subsequent requested byte, feed the previous generated byte into the same engine at the next position and compute logits. A requested continuation of G bytes after P prompt bytes requires P+G−1 transformer evaluations. The last emitted byte need not be reprocessed. Keep `P+G ≤ C` for a simple externally visible context limit. No sliding window or continuation state between requests in v1.
5. Buffer output while UART is busy; use ready/valid backpressure, never drop a byte. Send completion statistics and return idle. If a watchdog, protocol or internal error occurs, invalidate context, report a deterministic error and return to a recoverable idle state. Reset can abort all work.

### 7.2 Shared engines and starting lane choices

| Block | Starting implementation | Optimization path |
|---|---|---|
| Binary linear | 8 INT8 activations per issue, sign-controlled add/sub, one row accumulator | 16 lanes only after bank/area evidence; fixed-sign tiles |
| Dense dot / attention score / output projection | 4 signed INT8 multipliers per issue, one accumulator | 8 lanes if BRAM/DSP budget permits |
| Attention value | Reuse DSPs where practical, widened 13-bit weight × signed INT8 activation | Multiple channels per issue |
| RMSNorm | Shared square accumulator, iterative integer sqrt, shared iterative divider | Pipeline / optimize only with bit-exact equivalence |
| Softmax | Per-head score RAM, max scan, LUT, denominator and value accumulation | Merge scans where legal |
| Residual / ReLU / quantization | Widened arithmetic, saturation, shared scale multiplier | Parallelize if useful |
| KV cache | Single logical K/V storage per layer; banking derived from measured access pattern | Replicate only with budget evidence |
| Argmax | Stream embedding rows and maintain running winner | Avoid logits RAM in normal mode |

Lane counts are initial design parameters, not guaranteed P&R results. Support compile-time lane configurations 1/2/4/8 (binary up to 16) with correct handling of remainder lanes and synchronous memory latency. Where the shared divider is expensive, use a multi-cycle restoring implementation and expose its cycle contribution. Avoid general combinational `/` or `%` in critical RTL; power-of-two divides use the specified signed rounding. Synthesize standalone engines and inspect DSP inference before expanding them.

### 7.3 Performance hypothesis

At maximum context, the main model uses 65,536 binary signed additions per processed token, at most 16,384 QK/AV scalar products across its two layers, and 16,384 INT8 products for each output projection. With ideal 8-lane binary and 4-lane dense execution, binary dots alone need at least 8,192 issue cycles and dense dots roughly another 8,192 for a decoded token at full context. This excludes all loading, scheduling, scaling, normalization, divisions, stalls and pipeline fill/drain. At 27 MHz the resulting ideal upper bound is roughly 1,648 tokens/s for this particular lane configuration and workload; actual throughput will be lower and depends on context. If measuring a shorter context, calculate its own bound. Do not set 17k/20k tokens/s as a requirement. Initial engineering goal: demonstrate a correct working design, then investigate whether 100+ core tokens/s is achievable at the verified board clock. Report both core and UART-limited throughput and do not infer speed from theoretical arithmetic alone.

## 8. Three memory architectures and honest specialization

### A — `external` (SDRAM baseline)

Store packed binary signs in the board's SDRAM; optionally place scales there under a separate named experiment. For the mandatory matched comparison only signs move between backends; embeddings, gains, position tables, scales and KV/scratch remain on-chip in every variant. At startup, use a distinct provisioning image or the same build's provisioning command to upload the compiler's packed sign image via UART, initialize SDRAM, and verify readback CRC before running inference. Clearly distinguish initialization traffic from decoding traffic. Do not preload all signs into an on-chip cache for this baseline. A bounded read FIFO/burst buffer is permitted (initial cap 256 bytes); document caching policy and avoid retaining weights across token evaluations except bytes required for in-flight work. Use a tested SDR SDRAM controller with initialization, mode register, refresh, timing parameters, burst handling and a 32-bit data path. Validate the exact controller timings against official device documentation and board revision. Prefer a clean, license-compatible existing controller or the user's existing verified module if available; do not assume it exists. Verify address mapping, byte lanes and refresh under load. Counters distinguish physical read/write transactions, physical data beats/bytes, and bytes delivered to the binary engine. If board access or controller integration is blocked, retain a clearly marked simulated external-memory baseline and list the missing physical evidence; do not present a delay model as real SDRAM performance.

### B — `resident` (on-chip ROM baseline)

Use packed sign ROM initialized at build time, with the same logical layout and quantized model as A. All state resides within FPGA fabric; external memory controller and pins are absent or demonstrably inactive/safe. No runtime model write path. Read signs on demand and use dynamic sign-controlled arithmetic. This build establishes a complete, memory-resident transformer and is the primary board bring-up path. Its weight ROM is still memory and must not be called fully hardwired compute.

### C — `hybrid` (synthesis-specialized full model)

Compile a deterministic selection of complete output rows into constant-sign arithmetic. Initial target: layer 0 Q projection, rows 0..3, all 64 input coefficients per row. Process input activations using fixed `+`/`−` connections and a width-safe generated reduction tree. A specialized row has no sign ROM interface, weight-select mux or runtime sign input. Input activation values and scale factors may still be read; state this explicitly. The scheduler routes these row IDs to the specialized engine and other rows to the resident ROM engine. Use row-completion handshake and same rounding/scaling as B. Remove specialized rows' sign data from the runtime-addressable ROM (compact mapping or zeroed inaccessible holes with proof); compiler manifest lists every selected row and sign coefficient count. Expand the selection (4, 8, 16 rows and then other projections) only when exact comparison and fit permit. This is a full transformer containing genuinely logic-specialized operators, not a fully hardwired model. Report specialized coefficient coverage (`specialized_signs / total_binary_signs`), LUT/FF overhead, removed ROM reads and latency separately.

### D — fixed-weight micro-kernel experiment

Mandatory isolated experiment: 16×16 binary linear matrix with 16-bit row scales and INT8 input/output, deterministic trained slice or seeded fixed fixture. Generate all 16 rows as constant arithmetic circuits with no sign memory, and compare against ROM-controlled and external-controlled arithmetic using the same coefficients, scale, interface, input vectors and output semantics. Reuse comparable activation storage and report both matched-parallelism and best-fit configurations if they differ. For fair comparison report lane count, pipeline stages, cycles/vector, Fmax, LUT/FF/BRAM/DSP, and weight traffic. The all-logic variant may time-multiplex row outputs via output selection, but not use runtime weight-bit selection. The synthesizer may optimize duplicate expressions; inspect the resulting netlist and document whether constants became logic or memory. This small experiment is the strongest direct demonstration of weight-as-structure on the 20K device.

Stretch: increase the fully specialized block size or try `micro16` with all binary projections as logic; the nonbinary embedding, scales, positions and normalization still use tables. Do not call the entire transformer memoryless. Full-model bitstream specialization and the model-to-RTL compiler are central; absolute hardwiring coverage must be measured, not asserted.

## 9. RTL interfaces and numerical ownership

Conventions: active-low external reset synchronized to the system clock; internal `rst` active high. One clock domain for core. Synchronize asynchronous UART RX through two flip-flops. Every stream uses `valid`, `ready`, data stable while `valid && !ready`, and transfer only on rising edges with both asserted. A start/busy/done interface accepts start only while idle, latches all parameters, pulses done once, and never accepts overlapping requests unless expressly designed for it. No inferred latches, simulation-only constructs in synth paths, or ambiguous signed expressions. Use explicit vector widths, generated constants and localparams; prefer `logic signed` internally and explicit packing at module interfaces.

| Module / responsibility | Required interface (conceptual signal contract) |
|---|---|
| `inference_core` | `clk,rst`, prompt byte stream, request `{prompt_len,generate_len,request_id}`, generated byte stream, completion/error/status, counters; no UART dependency |
| `token_step` | `start`, `token_id[7:0]`, `pos`, `emit_logits`, `busy`, `done`, `next_token[7:0]`, debug-only stage trace |
| `layer_engine` | layer ID, vector-buffer access, position, start/busy/done, owns causal transformer schedule |
| `binary_linear` | matrix/layer/row selection, input vector access, backend read request/response, output row index/value stream, done |
| `weight_backend` | logical `layer,matrix,row,word_index`, ready/valid request; fixed-width sign word and response valid/ready; exactly one outstanding request initially; invalid requests assert/error |
| `fixed_tile` | activation vector/stream, row selection or output row stream, start/done; **no sign-data input** |
| `dense_dot` | signed operands, lane mask, `first,last`, streaming valid/ready, signed accumulator result |
| `rmsnorm` | vector access, gain access, normalized vector writes, start/busy/done |
| `attention` | Q vector, position/layer, K/V access and head output stream, start/busy/done |
| `kv_cache` | synchronous read/write, layer/position/channel/bank, K or V selector; explicit read response latency and validity |
| `lm_head` | normalized vector access, embedding ROM access, optional debug logits stream, winner/done |
| `perf_counters` | request lifecycle, stage busy/event signals, memory events, latched snapshot |

Use separate address/response valid signals wherever BRAM read latency or memory stalls apply. `word_index` packs input channels in groups of eight; scale and row lookup are independent from sign memory. Compile-time lane widths may consume multiple words or split one word. Put detailed port declarations, latency diagrams, assertions and RAM banking decisions in `docs/interfaces.md` before integrating modules. Internal signal naming may be refined, but do not change externally observable semantics without recording a decision. `token_step` must not emit output when `emit_logits=0`. No hidden software fallback inside the RTL simulation harness.

## 10. Compiler, artifact format and model identity

Implement a Python package `siliconlm.compiler` with a deterministic CLI. Input: locally produced PyTorch checkpoint, explicit architecture/profile, export config and specialization selection. Only load trusted local checkpoints; prefer weights-only loading / non-executable tensor formats. Validate all expected tensor names, shapes, finite values and quantization ranges. Fail on extra/missing tensors, mismatched profiles or incompatible checkpoint version. Use one canonical logical tensor order: ascending layer, Q/K/V/O/UP/DOWN, output row, input column. Binary signs packed LSB-first: bit 0 is first input column; one byte per group of eight. INT8 entries are two's complement bytes; INT16/UINT16 little-endian. Initialize every ROM location deterministically and define padding bytes as zero. All generated text/hex uses stable order, line endings and fixed widths; no timestamps in content-hashed files.

Compiler emits into `build/generated/<profile>/<model_id>/<backend>/`:

- `model_pkg.sv` (dimensions, arithmetic version, offsets, IDs and optional constants; use synthesis-compatible headers if package support is limited).
- `signs.bin`, `signs.mem`, `scales.mem`, `embedding.mem`, `position.mem`, `norm.mem`, `exp_lut.mem`; define each word width/depth, packing and intended inferred memory shape in the manifest. External image is based on the canonical packed signs. Resident/hybrid physical images may be reorganized for banks with reversible mapping.
- `fixed_tiles.sv` for selected rows; deterministic generator emits explicit signed operands and balanced tree levels, no accidental narrow unary negation. A generated row's RTL must not simply hardcode an array and dynamically fetch a sign. Include source tensor/row metadata. Keep generated RTL machine-produced, not manually patched.
- `model_manifest.json`: schema/arithmetic version, architecture, tensor counts/shapes, quantization definitions, row scales, tensor offsets, hashes of canonical bytes and generated payloads, model ID, build/backend ID, physical bank map, selected rows and specialized coverage. Model ID is SHA-256 of a canonical serialization of architecture, arithmetic version and ordered tensor bytes (document exact length framing and UTF-8 canonical JSON rules). Same model ID across all backends; separate build ID includes backend and specialization settings. Report a short ID on UART (first 8 digest bytes in network byte order as opaque bytes), full ID in manifest/results.
- `golden_vectors.jsonl` and optional binary vectors containing exact expected activations, per-stage values, logits and generated bytes for fixed test prompts. Trace files large enough for debugging may live outside git; commit small deterministic fixtures.

Ensure artifact generation is idempotent: two runs with identical inputs produce identical payload hashes. Include compiler round-trip tests unpacking all sign/scale/embedding data and confirming equality with the integer reference. Compile the same model to all backends in one reproducible experiment. Use real training weights for headline benchmarks, not synthetic convenient constants. Synthetic edge cases and seeded micro fixtures are separately identified.

## 11. Host interface and board bring-up

### 11.1 UART wire protocol v1

Start 115200 baud, 8 data bits, no parity, one stop bit, no flow control; parameterize clock and baud. Validate baud error against chosen divider. Binary framed protocol avoids delimiter confusion with arbitrary byte tokens. All multibyte numeric fields little-endian unless opaque hashes. Frame:

```text
magic[2] = 0x53 0x4C ('SL')
version u8 = 1
opcode u8
request_id u16
payload_len u16 (max 1024)
payload[payload_len]
crc16 u16 (CRC-16/CCITT-FALSE: poly 0x1021, init 0xFFFF,
           no reflection, xorout 0; covers version through payload)
```

Reject bad version, length, CRC and unknown opcode; parser must resynchronize after noise/truncation with a configurable inter-byte timeout. Never consume oversized payload into a small buffer. Provide exactly one in-flight generation request; host waits for terminal response. Parser may accept `GET_INFO` while idle only; send BUSY for inappropriate requests if safe. Ensure command buffering and protocol error responses cannot deadlock with token backpressure. Keep parser generic, dispatch payloads only after CRC validation. Implement CRC known-answer test (`123456789` -> 0x29B1).

| Opcode | Direction | Payload |
|---|---|---|
| `0x01 GET_INFO` | host→FPGA | empty |
| `0x81 INFO` | FPGA→host | profile u8 (0=micro16,1=nano64), backend u8 (0=external,1=resident,2=hybrid), D u16, L u8, H u8, C u16, V u16, clock_hz u32, model ID prefix[8], build ID prefix[8], provisioning_ready u8 |
| `0x02 GENERATE` | host→FPGA | prompt_len u16, generate_len u16, prompt bytes; require 1≤P, 1≤G, P+G≤C, exact length |
| `0x82 TOKEN` | FPGA→host | output_index u16 (0-based), token u8 |
| `0x83 DONE` | FPGA→host | generated_count u16, counters snapshot (see below) |
| `0x03 RESET_CONTEXT` | host→FPGA | empty, idle only |
| `0x84 ACK` | FPGA→host | acknowledged opcode u8 |
| `0x10 LOAD_SIGNS` | host→FPGA | external only: byte_offset u32, chunk_len u16, bytes; bounded and aligned as documented |
| `0x11 VERIFY_SIGNS` | host→FPGA | external only: expected CRC32 u32 (IEEE CRC-32); read back all bytes, compare to host value and compiled expected CRC; set ready only on match |
| `0xFF ERROR` | FPGA→host | error_code u8, detail u16 |

Counters snapshot order: each unsigned 64-bit little-endian field in this exact order: `core_cycles`, `first_token_cycles`, `decode_cycles`, `uart_stall_cycles`, `transformer_steps`, `output_projections`, `sign_rom_reads`, `specialized_rows`, `external_read_transactions`, `external_read_bytes`, `external_write_transactions`, `external_write_bytes`. Counters count generation only; separate provisioning stats may be logged. Define errors `1 BAD_VERSION,2 BAD_LENGTH,3 BAD_CRC,4 BAD_OPCODE,5 BUSY,6 NOT_READY,7 BAD_RANGE,8 TIMEOUT,9 INTERNAL,10 VERIFY_FAILED`. INFO clock field is configured nominal frequency, not a measurement. Reject or invalidate any external load after verification until it is verified again. Resident and hybrid reject LOAD/VERIFY. On reset, external provisioning_ready clears; resident/hybrid ready once reset completes. Document status and error detail codes. Use host and RTL integration tests to ensure actual frame layout matches this contract.

### 11.2 Host CLI

Create `python -m siliconlm.host` with `info`, `provision`, `generate`, `benchmark`, and `selftest` subcommands. Accept port, baud, timeout, prompt via UTF-8 or hex, generation length, expected model ID and optional JSON output. Verify INFO before sending a request; refuse mismatched models, dimensions or backend where requested. Decode byte streams losslessly and print incremental output; host only tokenizes raw bytes, provisions the external baseline, verifies packets and displays data. The host must never calculate the next token for an FPGA demo. A software reference comparison is an explicit separate mode and may run after receiving output. Record timestamp, board/port alias (avoid exposing personal machine paths), backend, model ID, prompts, raw output bytes and counters. Include a `--simulate` transport that runs the real RTL harness rather than replacing inference with Python; if a software-only transport exists, label it distinctly.

### 11.3 Physical board

Start with UART loopback, reset and LED sanity bitstream. Verify board revision, voltage/IO standard, actual clock/pins and serial-port mapping from official references; do not guess or copy another Tang board's constraint file. Use documented LED polarity. LEDs indicate idle/busy/error/completion using available board LEDs and a stable documented mapping; not mandatory for arithmetic. Never drive SDRAM pins from the resident design beyond a vendor-recommended safe idle/disabled state if board/package configuration requires it. Avoid cross-domain logic unless necessary; if SDRAM controller requires another phase/clock, explicitly constrain related clocks and verify crossings. No blanket false paths. First hardware run uses SRAM programming (volatile) when supported; permanent flash is opt-in. Capture exact flash command and actual serial demo transcript. Validate reset/repeated prompts and long generation. Do not claim device programming unless observed.

## 12. Verification strategy

Test in Python first, then RTL unit tests, then full simulation, then synthesis and physical board. Use pytest and Verilator/cocotb or a Verilator C++ harness. CI must run deterministic small tests without network, GPU, proprietary licenses or board. Include a tiny generated fixture committed under a test-only path. Do not require full training for CI. Add timeouts that fail loudly; preserve logs and waveform-on-failure. Keep waveform artifacts out of git by default.

| Layer | Required coverage |
|---|---|
| Arithmetic | All 256 INT8 codes where tractable, −128 negation, max accumulation, positive/negative half ties, saturation, zero/max scale, signed/unsigned widths, sqrt floor, divide bounds and denominator positivity |
| Compiler | Pack/unpack sign mapping, endian/order, shape errors, nonfinite rejection, row-specialization selection, reproducibility, manifest hash consistency, ROM vs external image equivalence |
| Binary/dense engines | Known hand-calculated vectors; random matrices and inputs; full negative/min/max values; lane tails; backpressure; reset mid-operation; dynamic vs fixed-row equality |
| RMSNorm | All-zero vector, constant/alternating extremes, random vector, zero/negative gain, near saturation; every output compared bit-for-bit |
| Attention | Length 1, maximum context, causal mask, future-cache poison, current-token inclusion, score ties, exp cutoff, signed value product, per-head offsets, all-equal values |
| Cache/memory | Bank addresses, layer isolation, read latency, full boundaries, refresh/response stalls, no stale cache leakage on second request, memory CRC and readback for external |
| Full model | Both profiles, multiple prompts, all legal context boundary cases, greedy ties, repeated requests, random valid byte tokens (including zero), output matches integer reference exactly |
| Protocol | Golden packets, CRC failure, oversized length, truncation timeout, resync, bad version/opcode, zero length, busy, reset, provision errors, TX backpressure |
| Cross-backend | Identical model ID, identical stage outputs/logits/generated bytes for A/B/C and matching micro-kernel vectors; different storage traffic is expected |
| Physical | Loopback, model ID, at least 20 pre-registered prompt fixtures, repeated reset, max context, counter sanity, all enabled backends where available |

In simulation expose optional stage tracing of embedding, norm, Q/K/V, score/LUT weights/denominator, attention outputs, residual, FFN, logits and winner. Compare at first divergent stage and print layer, position, channel, expected, actual, seed and artifact ID. Use `ifdef SIM_TRACE` or an explicit debug interface stripped from production builds. Store reference vectors with exact arithmetic version. Random tests use fixed seeds plus override for reproduction. RTL assertions check valid stability, row/position/address bounds, single outstanding response, legal FSM state, nonzero denominators, absence of cache future reads, no output before a request, exactly G output tokens, and zero off-chip events for resident/hybrid. Avoid relying on counters alone for proof: inspect top-level connections and synthesized netlist for absent/inactive external controller and no host inference. Optional SymbiYosys formal properties for FIFO, counter and handshake safety; do not claim formal proof for the complete transformer unless actually done.

## 13. Benchmark methodology

Use fixed pretrained checkpoint, identical integer arithmetic, prompt set, request lengths and model dimensions across A/B/C. Store benchmark input fixture before running. Initial matrix: prompt lengths 4, 16, 32, 48; continuation lengths 1, 8, 16 only where P+G≤64. Include maximum valid context case, and at least 20 representative prompts spanning supported tasks. Run 3 warm-up requests and 10 measured repetitions per workload/config when practical; report median and p95 across repetitions, number of samples, clock, synthesis seed and tool versions. Exclude provisioning from core inference throughput, but report startup/provisioning time separately. Track both nominal board clock and achieved post-route Fmax. Compare at common 27 MHz first, then optionally compare each variant at its independently verified Fmax. When physical measurements are missing, publish simulation counts only with a clearly stated clock assumption.

### 13.1 Counter definitions

- `core_cycles`: request acceptance to last generated token becoming available in internal output buffer, excluding cycles explicitly stalled solely by UART output backpressure (document any overlap; implement mutually exclusive accounting). Does not include host packet parsing or SDRAM provisioning.
- `first_token_cycles`: same core-cycle basis from request acceptance to first token becoming available. Includes processing the prompt.
- `decode_cycles`: core cycles after first token availability until last token availability; zero for G=1. Decode tokens/s = (G−1) × verified clock_hz / decode_cycles for G>1. Do not divide by zero. End-to-end core generation rate = G × clock_hz/core_cycles. Host wall-clock rate uses first request write through validated DONE response and includes serial overhead; report separately.
- `uart_stall_cycles`: cycles during an active request stalled solely by output transport. Count on explicit stall signal. If buffering prevents stalls it may be zero despite host overhead.
- `transformer_steps`: actual completed token evaluations, expect P+G−1 on success; `output_projections`: expect G (prompt non-final projection skipped).
- `sign_rom_reads`: actual accepted on-chip sign word reads; document words/bytes per port and count physical port reads, not coefficient count.
- `specialized_rows`: completed fixed-row invocations; count only genuinely fixed-arithmetic rows.
- External transaction counters increment on actual SDRAM data read/write commands/bursts, external byte counters count physical transferred data beats × bus width in bytes, including overfetch. Refresh is not weight traffic; report refresh counts separately if measured. For resident/hybrid all four external counters must be zero; they must also have no active external-memory datapath.

Latch counters before response serialization. Use 64-bit counters or provably bounded alternative widened at the protocol; implement saturating behavior or report overflow rather than silently wrap. Maintain stage cycle profiling in simulation/optional debug build. Check counter values against known small simulations and independently counted bus events. Include failures/timeouts in logs; no cherry-picked throughput values.

### 13.2 Metrics and results schema

Export CSV and JSON, one record per workload/backend/run with fields: `model_id, build_id, profile, backend, specialization_coverage, prompt_id, prompt_len, generate_len, run_index, tool_versions, clock_hz, measurement_kind, core_cycles, first_token_cycles, decode_cycles, uart_stall_cycles, core_tokens_per_s, decode_tokens_per_s, wall_time_s, wall_tokens_per_s, sign_rom_reads, specialized_rows, external_read_transactions, external_read_bytes, external_write_transactions, external_write_bytes, exact_match, lut4, ff, bram_blocks, dsp, worst_slack_ns, fmax_mhz, notes`. Null unknown fields; do not fill with zeros or predictions. Include raw synthesis/P&R reports and parser tests, report utilization against board capacity. Record clock target, achieved slack, constraints and route status. Unrouted synthesis cannot establish Fmax. Do not claim a speedup without same workload and basis. Quantization quality metrics are separate from hardware parity: hardware must match the deployed integer model even when model predictions are wrong.

Power is optional: if a suitable calibrated USB power meter or current sensor is already available, document measurement setup, idle subtraction, sample rate, rail scope, duration and uncertainty. Board input power includes peripherals. Only compute joules/token from measured active power and throughput under the same workload; otherwise leave power and energy metrics unmeasured. No additional purchases required.

## 14. Build, synthesis and CI

Provide reproducible commands from repository root. These are required command targets to implement (not commands claimed to work yet):

```bash
make setup                   # local venv, pinned dependencies
make doctor                  # check tools, print versions; no silent installs
make dataset                 # deterministic fixtures/splits
make train PROFILE=nano64    # float + quantized checkpoints; configurable budget
make eval PROFILE=nano64
make export PROFILE=nano64 BACKEND=resident CHECKPOINT=path/to/checkpoint
make lint
make test                    # Python and mandatory RTL smoke/unit tests
make sim PROFILE=micro16 BACKEND=resident
make sim PROFILE=nano64 BACKEND=resident
make compare PROFILE=nano64  # bit-exact backend comparison
make synth PROFILE=nano64 BACKEND=resident
make pnr PROFILE=nano64 BACKEND=resident
make bitstream PROFILE=nano64 BACKEND=resident
make flash PROFILE=nano64 BACKEND=resident PORT=... # explicit physical action
make benchmark PROFILE=nano64 BACKEND=resident TRANSPORT=rtl-sim
make report                  # generates tables/plots from actual results only
```

Support `PROFILE`, `BACKEND`, `CHECKPOINT`, `SEED`, `CLOCK_MHZ`, `TOOLCHAIN`, `BUILD_DIR`, `TRANSPORT` and board port overrides. Make dependencies explicit; never rely on stale generated files or accidentally mix artifacts. Build output paths include profile/backend/model ID and config hash. Export before synth; sim and synth consume the same generated constants. `make clean` removes generated artifacts only, not source, trained checkpoints or results. `make test` should be possible on CPU with test fixtures. A separate `make test-full` exercises main profile, long contexts and all backends. Use GitHub Actions for lint, Python tests, deterministic export, Verilator unit/integration smoke. Add synthesis smoke if supported by reproducible tool setup; board tests stay manual. Pin CI action versions or commits and document any download requirements. Avoid installing large packages automatically during normal builds. Provide setup for Linux/WSL2 and Windows serial host.

Use official part support and sample constraints; preserve real tool output. Required synthesis checks: no unintended latches, no unconstrained clocks/paths of interest, correct part, RAM and DSP inference, no unsupported generated constructs, no active SDRAM interface in resident/hybrid. For open flow, inspect current Apicula examples for correct device/family arguments and use official pack/program docs. Vendor flow uses equivalent source, constraints and initialization semantics. If one toolchain lacks capabilities, document fallback, not a false successful build.

## 15. Demo and portfolio deliverables

Primary demo: terminal displays detected FPGA profile/backend/model ID, user enters a structured ASCII prompt, hardware emits raw continuation bytes in real time, terminal prints token/cycle counters and external traffic. Show the same prompt with resident and hybrid builds; compare against the offline integer reference. For external build show nonzero actual SDRAM traffic, if available. Demonstrate re-specialization by exporting a second distinct trained checkpoint or a deliberately modified test fixture, rebuilding, and showing a new model ID and changed reference/hardware outputs where they differ. No model update over UART in resident/hybrid. Explain that FPGA is reconfigurable; the hardwired operations are fixed until reconfiguration.

README must include: problem statement, honest result/status table, diagram, board target, architecture choices, install/build/test instructions, reproducible demo, measured benchmark table/plots, quality results, limitations, references, and license/provenance. Use `docs/architecture.md`, `docs/numerics.md`, `docs/interfaces.md`, `docs/verification.md`, `docs/benchmarks.md`, `docs/board.md`, `docs/model_card.md`, `docs/progress.md`, `docs/decisions.md` for detail. Include a concise engineering case study: why external reads matter, why ROM is not the same as fixed compute, area/bandwidth/latency trade-offs, and what would scale differently on a custom ASIC. Publish actual logs and machine-readable results, not polished screenshots standing in for evidence. Include a short demo recording only when real hardware is available. Provide résumé-ready bullets only after verified results, with real metrics or qualitative scope when metrics are unavailable.

## 16. Optional ASIC exploration (after FPGA gates)

Use OpenROAD/OpenLane with an available open PDK (e.g., Sky130) for the isolated fixed-weight micro-kernel and corresponding ROM/control or programmable-weight baseline. Use identical numerical semantics, clock target, PDK, corners and comparable area/timing constraints. Report synthesized cell area, flop/combinational count, post-route timing and estimated power only with stated assumptions/activity; standard-cell ROM emulation is not an SRAM macro. Do not compare PDK area or power directly to commercial-node Taalas/AMD hardware. Do not claim tapeout, manufactured silicon, or full-model ASIC implementation. Provide RTL-to-GDSII reproducibility, DRC/LVS status if actually run, and label estimates. Stretch compiler features: ternary weights, additional activations, parameterized model shapes, automatic specialization search, more aggressive common-subexpression sharing and larger boards. Each is a separate experiment/version; retain v1 numerical semantics and comparable baselines.

## 17. Repository structure

```text
siliconlm/
├── creation.md
├── README.md
├── LICENSE                    # proposed MIT for original code; owner confirms
├── .gitignore
├── pyproject.toml
├── requirements-lock.txt
├── Makefile
├── configs/
│   ├── nano64.yaml
│   ├── micro16.yaml
│   ├── training.yaml
│   └── specialization.yaml
├── src/siliconlm/
│   ├── model.py
│   ├── quantization.py
│   ├── dataset.py
│   ├── train.py
│   ├── evaluate.py
│   ├── integer_ref.py
│   ├── compiler/
│   │   ├── __main__.py
│   │   ├── export.py
│   │   ├── packing.py
│   │   ├── fixed_codegen.py
│   │   └── manifest.py
│   ├── host/
│   │   ├── __main__.py
│   │   ├── protocol.py
│   │   └── transport.py
│   └── benchmark.py
├── rtl/
│   ├── common/                # FIFO, ready/valid, arithmetic, counter, RAM
│   ├── compute/               # binary_linear, dense_dot, sqrt, divide, fixed_tile
│   ├── model/                 # token_step, layer, rmsnorm, attention, lm_head
│   ├── memory/                # ROM, KV RAM, backend mux, SDRAM controller
│   ├── control/               # inference_core, request FSM, packet parser
│   ├── io/                    # UART RX/TX, CRC
│   ├── board/tangnano20k/     # top, verified CST/SDC, board-specific wrappers
│   └── micro/                 # isolated fixed-weight comparison
├── sim/                       # Verilator/cocotb harnesses, trace support
├── tests/
│   ├── python/
│   ├── rtl/
│   ├── integration/
│   └── fixtures/              # small deterministic generated test model
├── scripts/                   # dataset, build, flash, report, tool checks
├── docs/
├── results/                   # committed small raw evidence and summaries
├── .github/workflows/ci.yml
└── build/                     # ignored: generated RTL, ROMs, logs, bitstreams
```

Create `checkpoints/` and `data/` as local ignored directories with documented retrieval/generation steps. Commit small fixtures, configs, source, reference traces and useful raw evidence; avoid giant waveforms, full datasets, private paths or binaries. If publishing trained checkpoints/bitstreams, use explicit release artifacts with hashes and provenance. Do not copy third-party source without respecting licenses. Proposed original-code license MIT; retain third-party notices and dataset/checkpoint terms. If owner has not selected a license, mark the proposed choice in decisions and do not relicense existing code.

## 18. Sources and background

Use these sources as implementation references, not as proof that SiliconLM achieves their results. Record exact revisions/versions of code that influences implementation and distinguish original work from reused material.

- Sipeed Tang Nano 20K official board wiki: https://wiki.sipeed.com/hardware/en/tang/tang-nano-20k/nano-20k.html — board/device resources and official examples/pin references.
- Sipeed official board example repository: https://github.com/sipeed/TangNano-20K-example
- Project Apicula: https://github.com/YosysHQ/apicula — Gowin bitstream flow and target examples.
- nextpnr: https://github.com/YosysHQ/nextpnr — supported place-and-route flow.
- Yosys: https://github.com/YosysHQ/yosys — synthesis.
- Verilator: https://verilator.org/guide/latest/ — lint and simulation.
- FINN: https://github.com/Xilinx/finn — quantized neural-network FPGA dataflow and compilation ideas; not assumed compatible with Gowin out of the box.
- BitNet b1.58: https://arxiv.org/abs/2402.17764 — low-bit LLM motivation; its ternary weights differ from this project's binary weights.
- BitNet inference implementation: https://github.com/microsoft/BitNet — software comparison background.
- llama2.c: https://github.com/karpathy/llama2.c — minimal autoregressive inference reference; SiliconLM deliberately uses learned absolute position, byte tokens and different fixed-point semantics.
- OpenROAD: https://github.com/The-OpenROAD-Project/OpenROAD — optional ASIC flow.
- Taalas: https://taalas.com/ — model-specialized silicon motivation. Do not reproduce marketing throughput numbers as comparable data without confirming model, process, batch/context and measurement conditions.

## 19. Implementation gates and definition of done

Work in this order. Do not proceed on the basis of placeholder passes. Each gate requires its evidence and an explicit status in `docs/progress.md` (`PASS`, `FAIL`, `BLOCKED`, `NOT RUN`).

| Gate | Implement | Evidence required to pass |
|---|---|---|
| G0 — Foundation | Repo, dependency lock, tool doctor, architecture/numerics docs | Setup and doctor logs; deterministic CI fixture; no hidden paid dependency |
| G1 — Reference | Dataset, float/binary training, exact integer reference, export/compiler | Reproducible fixture, shape/hash tests, hand-calculated arithmetic tests; real quality results when trained checkpoint available |
| G2 — Core primitives | Binary dot, dense dot, rounding, divider, sqrt, ROM, cache, micro-kernel | Bit-exact unit tests, synthesis probes, resource report where tool exists |
| G3 — Token engine | `micro16` end-to-end then `nano64` resident | Exact stage/logit/generated-byte parity, max context, reset/repeated requests, no external traffic, real RTL simulation |
| G4 — Board resident | UART/CRC, host CLI, constraints, synthesis/P&R/bitstream, physical demo | Verified timing and utilization, 20 hardware fixture matches, model ID and serial logs; physical portion blocked if no board |
| G5 — Specialization | Codegen, hybrid routing, micro-kernel matched comparison | Same model ID and outputs; no sign inputs for fixed rows; netlist evidence, actual coverage, cycle/resource comparison |
| G6 — External baseline | SDRAM provisioning, CRC, burst controller, same full model | Actual bus transaction evidence, identical outputs, external vs resident vs hybrid benchmark; simulated-only explicitly blocked for physical result |
| G7 — Evaluation | Results, quality, resource/timing/cycle comparisons, docs, demo | Reproducible benchmark script, raw evidence, honest missing metrics, documented limits and failure examples |
| G8 — Stretch | Larger specialization / ASIC micro-kernel | Separate experiment, actual reports; does not block core project completion |

### Final acceptance checklist

- [ ] Original `creation.md` retained; all material decisions documented.
- [ ] Clean-clone setup and reproducible CPU training/export work.
- [ ] Actual trained quantized model, measured held-out quality, and documented limits.
- [ ] Python reference is bit-exact to normative arithmetic and produces golden traces.
- [ ] Full inference RTL implements every required stage; no host-generated tokens or canned outputs.
- [ ] Main resident build passes bit-exact tests and meets board resource/timing constraints, or documented fallback with evidence (primary target remains marked unmet).
- [ ] Resident/hybrid netlists and simulations prove zero external-memory traffic; real board demo where accessible.
- [ ] Hybrid contains actual fixed-weight arithmetic; manifest and netlist prove coverage.
- [ ] Isolated fully specialized micro-kernel and matched baselines are verified.
- [ ] External backend reads actual SDRAM on hardware, or physical baseline is explicitly blocked with simulated results separately labeled.
- [ ] All backends produce identical output bytes for identical model/request; counter invariants pass.
- [ ] Test logs, actual tool reports, benchmark CSV/JSON and reproducible commands are present.
- [ ] README distinguishes trained model quality, simulation, synthesis, physical measurement and estimates.
- [ ] No unsupported performance, power, permanent-silicon or full-hardwiring claims.

## 20. First Codex session

Start by inspecting the repository and development environment. Create the repository foundation, configuration schema, integer arithmetic helpers and deterministic micro fixture. Implement `rdiv`, `sat8`, binary dot, norm and attention as unit-tested pure integer Python functions, then model step and export manifest. Write a tiny hand-computed vector test and compiler round-trip. Verify `micro16` and `nano64` parameter audits. Add `make doctor`, `make test` and a minimal progress log. Then implement the first real RTL vertical slice: binary dot + scale, compile-generated fixed-row tile and ROM-backed tile; compare both against the same fixtures with Verilator. Run a standalone synthesis resource probe if the tool exists. Do not jump directly to a large full-model RTL skeleton or produce fake benchmark data. Continue gate by gate until the repository fulfills the specification. If interrupted, leave runnable tested code and exact remaining steps rather than an untested pile of modules.
