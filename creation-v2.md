# SiliconLM v2.0 — Complete Model-Specialized AI Hardware

## 1. Objective

Extend SiliconLM into a comprehensive investigation and physical demonstration of model-specialized AI inference hardware, inspired by Taalas and fixed-model inference ASICs.

The original objective was to demonstrate what happens when trained neural network weights stop being data fetched by a processor and instead become part of the computation circuit itself.

The current repository successfully demonstrates:

- End-to-end transformer inference on the Tang Nano 20K.
- Binary weight quantization and fixed-point inference.
- Deterministic model-to-RTL compilation.
- External SDRAM and resident ROM inference.
- Partial fixed-weight arithmetic specialization.
- Bit-exact software, simulation and physical FPGA verification.
- Measured architectural performance and resource trade-offs.

However, the full-model hybrid implementation specializes only four query projection rows. Most model weights still require internal ROM accesses.

Close this gap and complete the remaining research objectives.

Read the entire repository, including `creation.md`, the RTL, compiler, tests, model card, benchmark reports, architectural decisions and archived hardware evidence before changing anything.

Preserve all existing working functionality and benchmark evidence. Do not replace the existing implementation with a simplified demonstration.

## 2. Non-negotiable requirements

- Continue using the existing Tang Nano 20K as the primary physical hardware platform.
- Prioritize zero additional hardware expenditure.
- Use free and open-source tooling wherever practical.
- Preserve existing public interfaces and reproducible builds.
- Maintain bit-exact verification against the integer reference.
- Implement functional synthesizable RTL, not behavioral mockups.
- Do not substitute host-side computation for FPGA inference.
- Do not fabricate performance measurements, power measurements, timing reports or verification results.
- Clearly distinguish simulation, synthesis estimates, post-route estimates and physical measurements.
- Do not declare an objective complete unless its acceptance criteria are satisfied.
- Make independent engineering decisions where necessary and document their reasoning.
- Continue through all locally achievable objectives rather than stopping after producing a plan.

## 3. Fully weight-specialized transformer

Create a new backend named `hardwired`.

Unlike the resident and hybrid backends, this backend must implement every binary transformer projection using model-specific arithmetic generated from the trained checkpoint.

Cover all applicable projection matrices:

- Query projection.
- Key projection.
- Value projection.
- Attention output projection.
- Feed-forward expansion.
- Feed-forward contraction.
- Any additional learned linear transformations introduced by the architecture.

For this backend, binary weight signs must be represented by compile-time arithmetic, constant connectivity or equivalent specialized combinational logic.

The binary projection datapath must not fetch weight signs from:

- External SDRAM.
- Block RAM.
- Distributed ROM.
- Runtime-addressable weight tables.
- Host memory.

Do not satisfy this requirement merely by replacing a block RAM with an addressable LUT-based ROM.

Implement and verify genuine constant-weight computation.

## 4. Fully specialized model profile

Introduce a small model profile, initially named `hardwired8`, with the following proposed starting configuration:

| Parameter | Starting value |
|---|---|
| Architecture | Decoder-only transformer |
| Hidden dimension | 8 |
| Transformer layers | 1 |
| Attention heads | 1 |
| Feed-forward dimension | 16 |
| Context length | 16 |
| Vocabulary | 32 tokens |
| Binary projection weights | 512 |
| Activations | INT8 |
| Accumulators | Sufficient signed precision for exact arithmetic |

Treat these dimensions as a starting point rather than an unconditional final architecture.

Investigate resource utilization through synthesis and placement before selecting the final configuration.

If this configuration does not fit, optimize the specialized datapath before reducing model size.

If substantial resources remain, investigate larger profiles, including hidden dimensions of 12, 16 and 32, subject to architectural compatibility.

The final objective is the largest practical, genuinely weight-specialized transformer that fits and operates correctly on the existing FPGA.

Do not require the full nano64 model to fit as specialized arithmetic. Preserve nano64 as the larger comparison model.

## 5. Eliminate all learned-parameter memory reads

Implement two explicitly distinguished levels of specialization.

### Level 1 — Binary projection specialization

All binary projection weights must become specialized arithmetic.

Embedding weights, normalization gains, positional embeddings, quantization scales and other nonbinary parameters may initially remain in ROM.

Measure these accesses separately.

### Level 2 — Complete learned-parameter specialization

Investigate replacing every remaining learned parameter with specialized logic or compile-time constants.

This includes:

- Token embeddings.
- Positional embeddings, if applicable.
- Output projection parameters.
- Normalization gains.
- Quantization scales.
- Learned biases, if applicable.
- Other checkpoint-derived parameters.

For embedding lookup, distinguish immutable token-indexed combinational lookup from weight-fetching during matrix multiplication. Document this distinction rather than pretending that input-dependent constant selection involves no data movement.

The final fully specialized backend must have no runtime-addressable learned-weight storage. Any unavoidable constant-selection circuitry must be explicitly classified and justified.

Dynamic state such as the KV cache, intermediate activations and control state may continue to use on-chip memory.

Do not confuse eliminating learned-weight fetches with eliminating all memory operations.

## 6. Model compiler improvements

Extend the existing compiler into a hardware specialization and optimization toolchain.

It must accept a trained checkpoint and automatically generate the required specialized RTL.

Implement or investigate:

- Constant folding.
- Signed arithmetic specialization.
- Balanced reduction trees.
- Common-subexpression elimination across output rows.
- Shared partial sums.
- Grouping identical and complementary sign patterns.
- Algebraic simplification.
- Dead logic elimination.
- Pipeline insertion.
- Resource-aware architecture selection.
- Configurable arithmetic parallelism.
- Timing-aware reduction structures.
- Specialized constant multiplication where beneficial.

Investigate alternative formulations such as:

`sum(w_i * x_i) = 2 * sum(x_i where w_i = +1) - sum(x_i)`

Compare their hardware cost with direct signed reduction trees.

Preserve exact arithmetic semantics, including intermediate widths, rounding, saturation and overflow behavior.

Generate machine-readable compilation manifests containing:

- Model identity and checkpoint hash.
- Build identity.
- Architecture configuration.
- Total learned parameters.
- Specialized parameter count.
- Remaining ROM parameter count.
- Specialized projection coverage.
- Weight storage requirements.
- Generated RTL hashes.
- Expected arithmetic behavior.
- Compiler optimization settings.
- Estimated and measured hardware resource usage when available.

Identical inputs and compiler settings must generate deterministic artifacts.

## 7. Architecture exploration and optimization

Develop an automated design-space exploration workflow.

Investigate multiple specialized datapath implementations rather than relying on a single fully unrolled architecture.

Compare:

- Fully parallel fixed-weight reduction trees.
- Partially parallel specialized arithmetic.
- Shared-subexpression architectures.
- Pipelined specialized computation.
- Layer-specific datapaths.
- Resource-shared arithmetic with statically specialized operations.
- Sparse or structured-weight architectures.
- Alternative fixed-point widths.
- Binary versus ternary weights where beneficial.

For every configuration, record:

- LUT utilization.
- Flip-flop utilization.
- Block RAM utilization.
- DSP utilization.
- Post-route maximum frequency.
- Clock cycles per token.
- Estimated throughput.
- Measured throughput where available.
- Weight specialization coverage.
- Numerical correctness.

Construct a Pareto frontier showing the trade-off between area, throughput and specialization coverage.

Do not assume fully hardwired arithmetic is inherently superior to ROM-based inference. The existing hybrid results already demonstrate why this assumption must be tested.

Identify and explain the actual bottlenecks.

## 8. Model quality and practical language capability

Preserve the existing synthetic sequence-continuation model and its evaluation results.

Develop at least one additional trained model demonstrating meaningful language or structured command generation.

Possible tasks include:

- Embedded command completion.
- Hardware diagnostic command generation.
- Restricted natural-language instruction completion.
- Structured configuration generation.
- Small domain-specific dialogue.
- FPGA or embedded-system control commands.

Select the task that provides the strongest combination of meaningful capability, reproducibility, model size and FPGA feasibility.

The model must perform genuine learned autoregressive inference.

Do not implement a rule-based system, hardcoded response lookup table or deterministic parser disguised as a language model.

Create:

- A documented dataset.
- Deterministic training, validation and test splits.
- An out-of-distribution evaluation split.
- Reproducible training scripts.
- Floating-point reference models.
- Quantization-aware training.
- Integer deployment evaluation.
- Physical FPGA evaluation.

Investigate improvements to the existing model's weak extrapolation performance.

Evaluate:

- Exact completion accuracy.
- Token-level accuracy.
- Perplexity or appropriate cross-entropy metrics.
- Quantization-related quality loss.
- Generalization to unseen prompts.
- Generalization to unseen sequence structures.
- Comparison against simple non-neural baselines.

Target at least 90% exact completion on a clearly defined in-distribution task, while maximizing out-of-distribution generalization.

Do not weaken or manipulate evaluation datasets to achieve the target.

Report the actual achieved quality if the target is not met.

## 9. Demonstrate genuine model respecialization

Produce at least two independently trained checkpoints with meaningfully different learned parameters.

Compile each checkpoint into its own specialized RTL and FPGA bitstream.

Demonstrate that:

1. The same prompt can produce different outputs under the two trained models.
2. Both outputs match their respective integer references.
3. The generated specialized arithmetic differs between checkpoints.
4. The synthesized hardware differs in a meaningful, traceable manner.
5. Changing the specialized model requires recompilation and reprogramming.

Prove that the fully specialized backend cannot change its learned model through the runtime UART interface.

Distinguish FPGA reconfiguration from permanent ASIC fabrication.

The FPGA is a reprogrammable prototype of model-specialized silicon. Do not claim that its weights are physically permanent.

## 10. Comprehensive architectural benchmarking

Preserve the existing nano64 measurements.

Add a matched-model architectural comparison using the new smaller model profile.

Compare at minimum:

1. External SDRAM backend.
2. Resident ROM backend.
3. Hybrid specialized backend.
4. Fully binary-weight-specialized backend.
5. Fully learned-parameter-specialized backend, if successfully implemented.

Use the same checkpoint, workloads, numerical precision and clock frequency for controlled comparisons.

Also report comparisons at each architecture's independently achievable operating frequency, clearly separated from matched-clock results.

Measure:

- Prefill latency.
- Time to first token.
- Decode-only throughput.
- Prefill-inclusive throughput.
- End-to-end UART throughput.
- Cycles per generated token.
- External memory transactions.
- External memory bytes transferred.
- Internal learned-weight reads.
- Dynamic activation and KV-cache accesses.
- Specialized arithmetic execution counts.
- FPGA resource utilization.
- Post-route timing.
- Throughput per LUT.
- Throughput per hardware resource.
- Area versus throughput trade-offs.

Report medians, variability and p95 latency using reproducible workloads.

Do not compare throughput between different model sizes as though they perform equivalent work.

Investigate whether the current UART transport limits measured end-to-end performance.

If beneficial, implement improved buffering, flow control, batched requests or a higher validated baud rate while preserving existing compatibility.

## 11. Hardware performance counters

Extend the inference engine's hardware counters to independently track:

- External weight reads and bytes.
- Internal binary weight reads.
- Nonbinary learned-parameter reads.
- Specialized projection rows executed.
- Specialized operations executed.
- KV-cache accesses.
- Compute-active cycles.
- Memory-stall cycles.
- Control-stall cycles.
- UART-related stalls where observable.
- Prefill cycles.
- Decode cycles.

Verify the counters against expected operation counts from the software reference.

For the completely specialized binary backend, demonstrate zero runtime binary weight fetches during physical autoregressive inference.

Where Level 2 specialization succeeds, demonstrate the absence of runtime-addressable learned-weight memory in the synthesized implementation.

Validate claims using RTL inspection, simulation assertions, synthesis reports and physical board counters together.

A counter permanently tied to zero is not sufficient evidence.

## 12. Power and energy analysis

Investigate the energy implications of weight placement and specialization.

If suitable physical measurement equipment is already available, measure:

- Idle board power.
- Active board power.
- Incremental inference power.
- Total energy per request.
- Energy per generated token.
- Tokens per joule.

Use matched workloads and sufficiently long measurement intervals.

Clearly document the measurement instrument, supply voltage, sampling procedure, uncertainty and whether the measurement covers the complete board or only the FPGA power rail.

If physical measurement equipment is unavailable:

- Do not invent physical measurements.
- Investigate supported FPGA power estimation workflows.
- Generate switching-activity traces from representative inference workloads.
- Use validated activity-based estimation tools where available.
- Analyze weight movement, switching activity and memory-access reductions.
- Clearly label all modeled quantities as estimates or proxies.
- Provide a reproducible future physical measurement procedure.

Physical energy measurements remain an explicitly open objective until they are actually performed.

Do not purchase equipment without owner approval.

## 13. ASIC implementation

Complete the original optional ASIC exploration.

Use an open-source RTL-to-GDSII flow such as Yosys and OpenROAD/OpenLane with an available open PDK, preferably SKY130 or an appropriate supported alternative.

Implement comparable versions of:

- A conventional runtime-weight matrix-vector kernel.
- A fixed-weight specialized matrix-vector kernel.
- An optimized fixed-weight specialized kernel.
- A fully specialized small transformer or representative complete transformer block, if computationally practical.

Use the same numerical behavior, matrix dimensions and workload across matched kernels.

Perform:

- Logic synthesis.
- Floorplanning.
- Placement.
- Clock-tree synthesis.
- Routing.
- Static timing analysis.
- Physical verification using available supported tools.
- Activity-based power estimation where supported.

Archive:

- Synthesis reports.
- Netlists.
- Timing reports.
- Area reports.
- Physical implementation images.
- GDSII artifacts where practical.
- DRC and LVS results where available.
- Power estimation methodology and results.

Compare area, timing, throughput and estimated energy using the same PDK, process conditions, voltage, temperature and clock constraints.

Investigate whether the specialization trade-offs observed on FPGA differ under ASIC standard-cell implementation.

Do not claim equivalence to Taalas's proprietary physical architecture. This is an independently developed proof of the model-specialization principle.

Treat ASIC power estimates as estimates, and GDSII generation as a physical design exercise rather than fabricated silicon.

## 14. Verification requirements

Extend the existing verification framework rather than creating a disconnected testing system.

Require:

- Python unit tests.
- Compiler determinism tests.
- Quantization correctness tests.
- Arithmetic boundary tests.
- Randomized differential tests.
- Bit-exact SystemVerilog tests.
- Layer-by-layer comparison.
- Attention and KV-cache tests.
- Complete autoregressive generation tests.
- Reset and repeated-request tests.
- Backpressure and UART tests.
- Maximum-context tests.
- Memory-address boundary tests.
- Specialized backend tests.
- Hardware performance-counter tests.
- Cross-backend numerical equivalence tests.
- Physical board verification.

Add assertions proving that the specialized backend cannot request binary weight memory.

Inspect synthesized netlists and memory utilization to ensure specialization has not silently reverted to addressable weight storage.

Where appropriate, use formal verification for equivalence between fixed-weight arithmetic kernels and their conventional counterparts.

Maintain automated CI.

All existing tests must continue passing.

## 15. Reproducibility and public artifacts

Ensure the project can be reproduced from a clean clone.

Provide:

- Pinned dependencies.
- Documented toolchain versions.
- Automated environment setup.
- Deterministic training commands.
- Model export commands.
- Simulation commands.
- FPGA synthesis and implementation commands.
- Benchmark commands.
- ASIC implementation commands.
- Release artifacts with checksums.
- Trained model artifacts with provenance.
- Golden verification vectors.
- Raw benchmark measurements.
- Generated reports.
- Clear physical board programming instructions.

Respect the repository's licensing and third-party licenses.

Do not introduce unexplained binary artifacts or undocumented pretrained models.

## 16. Final demonstration

Produce a compelling, technically accurate demonstration showing the progression from conventional inference to model-specialized computation.

The demonstration should allow a user to:

1. Select an inference architecture.
2. Enter a supported prompt.
3. Observe text generated directly by the FPGA.
4. Inspect live performance and memory counters.
5. Compare identical-model results across architectures.
6. Observe the specialized backend operating without runtime binary weight fetches.
7. Change the compiled model by installing a different bitstream.
8. Observe the changed learned behavior.
9. Examine the associated hardware changes.

Provide a terminal interface and optionally a lightweight dashboard if it improves the demonstration.

The interface must remain a presentation and transport layer. All neural network inference must occur on the FPGA.

Archive a real demonstration recording only after successful physical execution.

## 17. Research-quality documentation

Update the README to communicate the actual engineering contribution rather than merely listing features.

Explain:

- Why autoregressive inference is sensitive to weight movement.
- How conventional, resident and fixed-weight architectures differ.
- Why FPGA specialization has substantial area costs.
- How the compiler translates learned parameters into hardware.
- Which learned parameters are specialized.
- What remains dynamically stored.
- How architectural optimization improves the design.
- How quantization affects model quality.
- How FPGA and ASIC implementations differ.
- Where the architectural approach becomes beneficial.
- Where the approach performs poorly.
- The limits of scaling the architecture to larger models.

Create or update:

- `docs/architecture.md`
- `docs/specialization.md`
- `docs/compiler.md`
- `docs/design_space.md`
- `docs/benchmarks.md`
- `docs/model_card.md`
- `docs/verification.md`
- `docs/power.md`
- `docs/asic.md`
- `docs/limitations.md`
- `docs/progress.md`
- `docs/research_report.md`

Include meaningful architecture diagrams, Pareto plots, timing comparisons, memory-traffic comparisons and physical implementation visuals.

The research report should follow a concise engineering-paper structure:

1. Abstract.
2. Motivation.
3. Related work.
4. Architecture.
5. Implementation.
6. Experimental methodology.
7. Results.
8. Analysis.
9. Limitations.
10. Conclusions.
11. Reproducibility instructions.

Cite relevant primary technical sources. Do not invent references or make unsupported claims about commercial hardware.

## 18. Implementation gates

Track the following gates in `docs/progress.md`.

| Gate | Objective |
|---|---|
| V2-G0 | Existing repository audited and baseline reproduced |
| V2-G1 | Fully specialized binary kernel implemented and verified |
| V2-G2 | Complete specialized transformer functional in simulation |
| V2-G3 | Specialized transformer successfully routed |
| V2-G4 | Physical FPGA specialized-model inference verified |
| V2-G5 | All binary projection weights specialized |
| V2-G6 | Remaining learned-parameter specialization completed or technically characterized |
| V2-G7 | Improved practical language model trained and evaluated |
| V2-G8 | Independent model respecialization demonstrated |
| V2-G9 | Matched-model architectural benchmarks completed |
| V2-G10 | Compiler optimization and design-space exploration completed |
| V2-G11 | Power and energy analysis completed to available evidence level |
| V2-G12 | ASIC implementation and comparative analysis completed |
| V2-G13 | Comprehensive regression verification completed |
| V2-G14 | Reproducible release and research documentation completed |

Every gate must contain:

- Status: PASS, PARTIAL, BLOCKED or FAIL.
- Acceptance criteria.
- Commands executed.
- Evidence paths.
- Actual results.
- Remaining limitations.
- Reasons for architectural deviations.

Do not mark blocked or partially satisfied gates as passed.

## 19. Final acceptance criteria

The project is considered complete only when the evidence supports the following:

- A trained transformer generates tokens directly on the physical FPGA.
- Every binary projection weight in at least one complete model becomes specialized hardware arithmetic.
- Runtime binary weight fetching is eliminated for that model.
- Full learned-parameter specialization has been implemented where feasible, with remaining limitations explicitly documented.
- The specialized backend matches the integer reference bit for bit.
- Two trained checkpoints can produce demonstrably different specialized hardware implementations.
- Conventional, resident, hybrid and specialized architectures have been compared using identical models and workloads.
- Model quality has been evaluated on meaningful held-out tasks.
- Generalization limitations have been measured rather than hidden.
- Hardware design-space exploration is reproducible.
- ASIC-level specialization trade-offs have been investigated with actual tool-generated implementation evidence.
- Power and energy claims are supported by appropriately classified evidence.
- The existing project's functionality and results remain intact.
- A clean clone can reproduce the documented software and hardware workflows.

The ultimate success condition is a credible demonstration that a trained model can become a computation circuit, accompanied by rigorous evidence of when this architectural approach is beneficial and when it is not.

## 20. Execution instructions

Begin by auditing and reproducing the existing baseline.

Create a dependency-ordered implementation plan and execute it immediately.

Prioritize the fully specialized physical FPGA model before optional interface improvements.

Work through subsequent gates systematically. When a gate fails, diagnose the issue, implement a fix, rerun the relevant verification and record the outcome.

If the original proposed architecture exceeds the FPGA's resource budget, use measured synthesis results to guide optimization or model-size changes.

Do not discard an unsuccessful architecture without preserving its results when they are technically informative.

Reuse the existing training, compiler, verification and benchmarking infrastructure.

Create logically scoped commits as objectives are completed.

Use the existing local FPGA toolchain and board-access workflows when available and authorized. Preserve volatile programming practices unless the owner explicitly authorizes persistent programming.

Do not purchase hardware, invoke paid cloud services or perform irreversible hardware operations without approval.

Do not stop at scaffolding, recommendations, pseudocode or an implementation plan.

Complete every achievable gate, verify the actual results, update the repository documentation and provide a final evidence-based completion audit identifying anything that remains incomplete.

Begin implementation now.