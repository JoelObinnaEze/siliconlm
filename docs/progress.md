# Implementation progress

## V3 implementation

The [V3 specification](../creation-v3.md) keeps the diagnostic corpus and
UART protocol and extends the fully specialized model to D64. See the
[V3 results and commands](../results/v3/README.md) for the new hardware,
quantization and prefill comparisons.

## V2 implementation order

The [v2 specification](../creation-v2.md) extends the published v1 results.
First reproduce v1 and qualify a complete 512-sign pipeline in simulation
and on the Tang Nano 20K. Then measure optimization and remaining parameter
storage, train a second task and checkpoint, run the matched board matrix,
and carry the matched kernel into the ASIC flow. Power and ASIC claims require
their own tool or instrument evidence.

| Gate | Status | Acceptance and present evidence |
|---|---|---|
| V2-G0 Baseline | PASS | Reconnected board passed 34 v1 self-tests. The pre-change `make doctor test-full test-lanes lint probe` passed. |
| V2-G1 Fixed arithmetic | PASS | Direct, shared and partitioned arithmetic implement all 512 signs. The compiler verifies deterministic export and distinct hashes after a sign change. |
| V2-G2 Complete simulation | PASS | `make test-hardwired` checked every stage, logit and byte on four backends plus shared constants and partitioned arithmetic with extreme tensors. |
| V2-G3 Routing | PASS | `make bitstream PROFILE=hardwired8 BACKEND=hardwired` routed both trained models and the constant-selector variant at 27 MHz. |
| V2-G4 Physical inference | PASS | Both trained images generated over UART after volatile SRAM programming. [Direct and constant board evidence](../results/v2/early/) |
| V2-G5 All binary weights | PASS | 56 fixed rows per step, 100% binary coverage, zero sign traffic and no sign-store cells in the synthesized implementations. |
| V2-G6 Other parameters | PASS | 464 nonbinary values are selected by generated Boolean logic. The [pre-map audit](../results/raw/v2-normal-constants/memory-audit.json) identifies dynamic and algorithmic memories only. |
| V2-G7 Practical model | PASS | Both D8 policies scored 40/40 held out. Augmented D32 scored 40/40 held out and 40/40 on the preserved four-character split with two seeds in the integer reference and with seed 42 on the board. [Quality evidence](model_card.md#d32-closeout-experiments) |
| V2-G8 Respecialization | PASS | The same `BUS:B4>` prompt produced `SCAN` and `HOLD` on separate FPGA bitstreams. Both images reject raw upload and verify opcodes. [Serial proof and casts](../results/v2/early/) |
| V2-G9 Benchmarks | PASS | 4,770 measured generations across nine images, matched D8 checkpoint, zero failures. Exact traffic, activation and cache checks ran on every request. [Report](../results/v2/board-summary.md) |
| V2-G10 Design space | PARTIAL | Direct, shared, partitioned and tiled datapaths, selectable lanes and two UART rates were measured. D32 fit and ran physically. D64 synthesized, then failed placement over LUT capacity. Section 7 includes additional architecture comparisons outside the completed sweep. [Capacity and Pareto analysis](design_space.md) |
| V2-G11 Power | PARTIAL | Matched FPGA activity and ASIC power estimates are archived. Calibrated FPGA energy is **BLOCKED** because the owner has no calibrated instrument. [Measurement procedure](power.md#physical-procedure) |
| V2-G12 ASIC | PASS | The three matched SKY130 kernels passed functional and formal checks, routed and extracted parasitics. Every published GDS had zero DRC markers and passed port-aware LVS. Each rejected deliberate output and supply opens. [Root cause and evidence](asic.md) |
| V2-G13 Regression | PASS | 36 Python tests, v1 RTL and lane checks, v2 full-context and extreme-value RTL checks, Gowin memory inference and the physical UART tests passed. The closeout independently replayed 4,770 archived results and checked 245,760 tiled arithmetic vectors. [Verification](verification.md#closeout-audit) |
| V2-G14 Reproduction | PASS | Versioned trained checkpoints, timed FPGA images, golden vectors and routed ASIC evidence have SHA-256 checksums. The public quickstart reproduces the archived board demonstration in simulation. [Release](https://github.com/JoelObinnaEze/siliconlm/releases/tag/v2.0.0) |

### V2 physical decisions

- The direct D8 architecture proved the no-sign-memory contract first.
  Constant selectors then eliminated learned ROM issues. The tiled
  architecture was selected for larger profiles after the D16 full-row
  route timed out and the D32 full-row pack exceeded available LUTs.
- The D32 tiled bitstream closed at 56.65 MHz against 27 MHz, matched
  all 80 held-out and longer-format prompts against its integer
  reference, and obtained task exact scores of 40/40 and 29/40.
  The original D32 image was restored to volatile SRAM after verifying
  the separate D32 closeout checkpoint.
  [D32 physical and netlist evidence](../results/raw/v2-meter-wide-tiled/)
- The normal D8 level-two image used 115,200 baud for the matched
  architecture comparison. The separately verified 460,800-baud
  image doubled end-to-end throughput on P8/G4 at the same core
  cycle count. It has separate route and raw evidence.

### Closeout audit against `creation-v2.md`

| Spec sections | Evidence and remaining scope |
|---|---|
| 1–5 | V1 preserved. D8 and D32 run complete hardwired inference on board. Direct checking of every pre-map memory found a single algorithmic ROM and uninitialized runtime arrays in D32 and D64. |
| 6–7 | Deterministic export, manifests, replicated arithmetic, an automated sweep and Pareto data are present. A dedicated pipeline, layer-local datapaths, sparse/ternary operators and a precision sweep were outside the measured design space. Dense/dot lane control and four-lane tiling are exercised. |
| 8–9 | The diagnostics corpus, float/QAT/integer metrics, V1 extrapolation analysis, two physical checkpoint behaviors and D32 augmentation are archived. |
| 10–11 | All nine matched images used one D8 checkpoint, identical workload and 27 MHz. Physical serial rates and raw timing are distinct from post-route Fmax projections. Activity-access cycles describe the scheduler's accesses. |
| 12–13 | Board energy is blocked by instrumentation. OpenSTA estimates are separate. Three matched projection kernels passed DRC and LVS with extracted timing. A complete transformer ASIC was outside the routed study. |
| 14–17 | Complete regression, independent arithmetic and counter checks, public bundles, actual terminal recordings and the research report are available. |
| 18–20 | Published evidence covers the final acceptance objectives with the power blocker and design-space limitations recorded above. The optional D64 fit did not pass. |

## V1 gates

| Gate | Status | Evidence |
|---|---|---|
| G0 Foundation | PASS | Windows CPython 3.11.17 and WSL Ubuntu tooling exercised. The committed seed-42 fixture is generated by the same compiler used for trained artifacts. |
| G1 Reference | PASS | 23 Python tests. Trained and evaluated float and binary nano64 through exact deployment. Completion-only training reached the 90% held-out target. |
| G2 Core primitives | PASS | Verilator matched 32 vectors across three micro backends, 208 sqrt/divide inputs and a dense dot with backpressure. Yosys mapped the nano64 standalone storage probe to 21 block RAMs. |
| G3 Token engine | PASS | Seven resident requests for each profile with every stage, all emitted logits and output bytes compared. Includes longest prompt, longest continuation, reset and repeated requests. |
| G4 Board resident | PASS | GW2AR detected. Authorized SRAM sanity image passed all 256 UART bytes. Trained resident passed 34 board workloads, including both context boundaries, and met the 27 MHz timing constraint. |
| G5 Specialization | PASS | Trained hybrid matched the resident model and reference on board and in RTL. The isolated fixed8 and fixed16 kernels passed all 32 physical vectors each. |
| G6 External baseline | PASS | External controller passed simulated bus timing and refresh checks, physical readback CRC, 32 micro-kernel vectors and 34 full-model workloads. |
| G7 Evaluation | PASS | The matched model and workload matrix passed 1,700 measured board requests across five variants. CSV/JSON records, route reports, failures, quality outcomes and respecialization evidence are retained. |
| G8 Stretch | NOT RUN | Optional. |

The source specification is retained verbatim as `creation.md`.

## Reproducible checks

- `make doctor` in WSL with OSS CAD Suite 2026-11-30 found Verilator 5.055,
  Yosys 0.71+140, nextpnr 0.11.1-134 and openFPGALoader 1.2.0.
- `python -m siliconlm.generate_dataset --seed 42` generated 1,052 train,
  130 validation, 130 test and 126 extrapolation examples. Dataset SHA-256
  is `225223e3239d0e39f0399e2da6136ce9a171376c4c5c3c2debcfd798f580821f`.
- `make train PROFILE=nano64` ran 20 float and 20 binary CPU epochs in
  Python 3.11.17 and PyTorch 2.7.1+cpu. Histories and evaluated metrics
  are in [results](../results). This deployment checkpoint reached 103/130
  exact test continuations and supplies the fixed weights for benchmarks.
- `make eval PROFILE=nano64` evaluated all four splits for float, fake
  quantization, integer deployment, unigram and 4-gram baselines.
- `make test-python`, `make test-rtl`, and `make probe` completed in WSL.
  The first RTL compile failed because the generated micro module had the
  full-model name. Its generator now emits the instantiated name.
- `make probe` synthesized the sign ROM, embedding ROM, both KV banks,
  scratch RAM and an eight-lane binary dot. Reported cells include 20
  SP, one SPX9 and 188 LUT4, with 77 ALU cells. This probe was unrouted.
- `make sim PROFILE=micro16` and `make sim PROFILE=nano64` passed
  with 7 requests each, including the 31-step and 63-step context limits.
  These runs used seeded fixtures. The resident core completed each step
  with zero external transactions in both profiles.
- `make sanity` and the three `make bitstream PROFILE=nano64` build
  variants placed, routed and packed. Only the clock, reset, UART and LED
  ports appear in the resident and hybrid netlists. Route and board data
  are under [results](../results).
- Owner-approved SRAM programming used the local Gowin CLI's operation
  index 2 for device GW2AR-18C and cable-index 1, channel 0. Initial
  unpaced UART echoed 66/256 bytes. The paced test echoed 256/256.
- The first physical SDRAM build failed readback. Adding explicit
  embedded-pin constraints produced the same bitstream because nextpnr
  already assigned those names to the same pads. Forwarding a divided
  13.5 MHz SDR clock removed the combinational clock inversion.
  A diagnostic micro build read words 1, 2, 3, 3 from each burst and
  returned CRC32 `3266eea0` instead of `0dd51cf6`. Moving capture one
  SDR edge earlier fixed readback. Both full and micro external board
  tests then passed. A vendor build exercised the fallback flow after
  updating its clock constraint to Gowin SDC syntax.
- Verilator's FST build required a missing LZ4 header. The failure
  replay uses VCD instead, which keeps the default test setup
  independent of LZ4.
- The second `nano64` checkpoint used the 60-epoch override and
  validation stopping. It scored 115/130 exact held-out continuations.
  The recompiled hybrid model `0e5371400f9e5bca…` passed all 34
  board workloads. Its output for `UP:3456>` changed from `890112`
  to `234567`, both matching their respective integer references.
- All board programming used volatile SRAM.
- The final open-flow comparison used image configurations
  `30bc5911d5d5623b` for resident, `f0b3905b6ac8df8a` for hybrid and
  `8916efff025e4036` for external, each from the same trained model.
  The final hybrid placement took longer and completed at seed 42.
  Extra placement trials were stopped after the default flow succeeded.
- Final checks passed with `make doctor test-full lint probe`,
  `make lint` for both profiles across all backends, and `make compare`
  on the trained artifact. The RTL suite
  covers both profiles, extremes, trace parity, UART, and the SDR device
  model. An RTL-simulator benchmark smoke run matched all 34 requests.

## Wider lanes and completion training

- `make test-full lint probe`, `make test-lanes`, and the 23 Python tests
  passed. The width sweep covers binary 1, 2, 4, 8 and 16, and dense 1, 2,
  4 and 8. All three storage choices passed at 16/8 on `micro16`. The
  `nano64` 16/8 fixture and trained image passed every-stage, logit and
  output comparison through their maximum context. The same trained
  16/8 export passed on all three backends in Verilator. The compiler preserved
  the canonical model ID and baseline layout for existing exports.
  [Verilator result excerpt](../results/raw/lane-verification.log)
- A fresh WSL clone with a new environment installed from
  `requirements-lock.txt` passed `make doctor test-full test-lanes lint
  probe`. Regenerating the benchmark report reproduced the committed
  Markdown and SVG byte for byte. GitHub Actions uses the same test targets.
- The open-flow resident 16/4 and 16/8 builds closed timing at 27 MHz.
  Each passed all 34 board self-tests and 340 measured requests with the
  original checkpoint, including ROM word count and zero external traffic.
  The P48/G16 median rose from 113.5 to 172.2 and 181.6 tokens/s
  respectively. Their post-route Fmax was 45.71 and 43.56 MHz.
  [Benchmark details](benchmarks.md) · [Live 16/4 capture](../results/tuned-resident-demo.cast)
- A manual minibatch check with different prompt lengths verified that
  the completion-only loss begins at each final prompt byte. The full
  retrain reached 117/130 exact on each held-out validation and test split.
  It reached 1/126 exact on the motif extrapolation split. The compiled
  16/4 resident model passed exact stage, logit and byte checks in Verilator,
  routed at 44.81 MHz against the 27 MHz target, and matched the integer
  reference on all 34 board self-tests and all 130 held-out test prompts.
  The task exact count on the FPGA was 117/130. The completion-only
  resident image `5197b9f80e1a1697` / `b2f1fa27e7f1ce2b` is in volatile
  SRAM on the board. [Model card](model_card.md) · [Held-out board run](../results/board-completion-heldout.json)

## Public release

- The downloadable resident model export matches the board manifest and
  includes the compiler payload hashes and golden vectors. The archive
  passed all 34 simulator self-tests and returned `cebceb` for
  `REP:cebcebceb>`. [Model bundle and checksum](https://github.com/JoelObinnaEze/siliconlm/releases/tag/v1.0.1)
- The OSS CAD Suite environment sets its own `VIRTUAL_ENV`. The first
  public-clone quickstart exposed that this redirected `uv pip sync` to
  the toolchain. Setup now selects CPython 3.11.17 and targets
  `.venv/bin/python` explicitly. The fixed quickstart passed from a fresh
  clone, and Actions runs the same setup command.
