# SiliconLM V3

Build a fully specialized D64 byte-level transformer that runs on the existing Tang Nano 20K, scores **40/40 on each of the two frozen V2 evaluation splits**, and performs **zero runtime learned-parameter memory reads**. Use NanoQuant to test whether low-rank binary factors reduce the hardware cost of D64. Build and measure a 4 × 4 systolic projection against the existing parallel datapath, then integrate it into prompt prefill if it earns the area.

## Starting point

Pin the V2 comparison to commit `ecb58a1d272a633cd0234ee4ca4aaf162822ff25`. Keep the D64 diagnostic profile at one transformer block, width 64, eight attention heads of width eight, feed-forward width 128, 16 context positions and the existing 32-symbol alphabet. Preserve the normal diagnostic policy, tied output head and UART generation interface. The V1 `nano64` profile is a separate model and is outside the D64 acceptance test.

| V2 build | Packed LUT4 sites | BSRAM | Timing | Exact continuations |
| --- | ---: | ---: | --- | --- |
| Augmented D32, hardwired tiled | 8,881 | 2 | 57.65 MHz routed, measured on board at 27 MHz | 40/40 held out and 40/40 four-character addresses on board |
| Original-data D64, hardwired tiled | 23,146 | 2 | Placement failed | 40/40 held out and 27/40 four-character addresses in the integer reference |

D64 exceeded the 20,736-site device limit by 2,410 sites, about 10.4% of its packed demand. V2 had already eliminated learned-memory reads in this build. The fit problem is the cost of selecting and applying specialized arithmetic and other constants across the wider datapath. Compare post-pack and post-route utilization, since raw synthesis cell counts use a different accounting basis. [V2 design space][design] · [V2 model card][model] · [D64 logs][d64] · [Board limits][board]

## 1. Establish the quality control

1. Reproduce the V2 D64 integer regression and failed pack using the archived model and the original clock constraint. Record model ID, build ID, tools and route seed. Re-run the augmented D32 image as the board reference before measuring V3.
2. Train a D64 float teacher on the existing normal diagnostic corpus with V2's train-only address-length augmentation and completion-only loss. From the same training recipe, export an unfactored, V2-style binary QAT D64 as the quality and area control. Use training seeds 42 and 43 to check repeatability. Keep the dataset seed at 42 and use the existing validation split for checkpoint and configuration choices.
3. Freeze the held-out and four-character evaluation files by SHA-256. Build calibration examples only from the training partition. Select ranks, scale formats and route candidates without using the final split scores. The release check uses the same selected checkpoint for software and board. If it misses either target, report the exact failing cases and retain the frozen split as a regression.

**Task accuracy** means the entire expected continuation matches for every prompt in both frozen splits. Use the corpus's expected outputs and generation lengths. Report 40/40 separately for held-out prompts and unseen four-character addresses. **Bit-exactness** means matching the same V3 export's integer reference. Check intermediate values, logits, tie-breaking and output bytes in simulation, and compare output bytes for all 80 prompts on the board. Record teacher, unfactored control and NanoQuant results separately. The 100% target applies to these two fixed diagnostic suites. [V2 evaluation recipe][model] · [Verification harness][verification]

## 2. Compile NanoQuant factors into D64 hardware

Port the offline NanoQuant steps needed for the small SiliconLM model into its PyTorch flow. Start from the D64 float checkpoint. Use calibration statistics and latent binary ADMM initialization, refine factors and scales against block outputs, then tune scales with factors frozen against teacher logits. Document any change from the upstream algorithm. Keep the existing CPU training path usable. Hardware inference uses generated SystemVerilog and integer arithmetic. [NanoQuant paper][nanoquant] · [Upstream reference][nanoquant-code]

For each selected projection with weight shape `d_out × d_in`, export `U[d_out,r]` and `V[d_in,r]` with coefficients in `{-1,+1}`, and the input and output channel scale vectors. The factored evaluation order is `s_out ⊙ (U · (Vᵀ · (s_in ⊙ x)))`. Generate the two signed reductions directly from their factors. Keep the runtime intermediate of length `r` as activation state. Retain the original signed add/subtract path for matrices kept unfactored.

- Run the first layer-sensitivity sweep over Q, K, V, O, UP and DOWN, one projection at a time, at ranks 8, 16 and 24. Add rank 32 for sensitive layers when validation and area estimates warrant it. Then combine the strongest candidates and try a full factorization as a control. Choose the final per-matrix map on validation, fixed-point accuracy and measured implementation cost. At least one NanoQuant projection must run in the final D64 image to claim NanoQuant deployment.
- Report packed factor bits as `r × (d_in + d_out)`. Include both scale vectors, padding and metadata in the effective bits per original weight. For a 64 × 64 projection, rank 16 uses 2,048 sign bits. Two 64-element vectors at 16 bits per scale add 2,048 more bits before padding. Use the V2 binary-plus-row-scale representation as the storage comparison and measure logic usage separately.
- Define fixed-point formats and intermediate widths in the export manifest. Keep the existing activation interface at the projection boundary. Widen before signed negation and accumulation, define every rescale and saturation point, and keep partial sums wide across chunks. Match the integer reference at both factor outputs, scale boundaries and the existing stage outputs. Sweep scale precision offline with validation and directed numeric cases before changing any deployment width.
- Reuse the compiler, integer reference, tiled scheduler and route harness. First route a fixed-weight D64 build with the existing tiled execution style. Measure factored projection logic, constant selectors and the tied head separately to localize LUT demand. If needed, try smaller tiles, shared fixed subexpressions or narrower validated scale paths, and measure each against the same export. Preserve failed runs and record which change bought capacity.

### Zero-fetch acceptance

Compile signs, factors, rescale coefficients, embeddings, position values, normalization gains, projection scales and any other learned values into immutable arithmetic or Boolean logic. The installed image begins with its model ready to run. KV cache, prompt buffers, activations and partial sums are runtime data. The algorithmic exponential table is independent of the trained checkpoint.

- Extend the V2 pre-map memory audit and physical netlist inventory. Identify each inferred memory and initialization source, including distributed RAM. Confirm that learned coefficients exist only in logic and that the board interface exposes no weight transport.
- Assert that learned reads, writes and external weight transactions are zero over reset, prompt prefill, token decode, context-boundary and repeated requests. Exercise the raw UART weight-upload and verify opcodes and require the existing rejection behavior. Repeat generation after rejection.
- Archive the model and build IDs, memory audit, netlist evidence and raw counter logs. Treat a clocked coefficient lookup in an inferred learned ROM, a boot-time parameter load or a runtime coefficient preload as a gate failure.

## 3. Compare one real projection on a 4 × 4 systolic tile

Start with the full 64 × 64 D64 Q projection from the pinned V2 checkpoint. Take actual pre-Q activations from prompt traces and run the same projection with the existing parallel tiled implementation and with a synthesized 4 × 4 output-stationary array. Four rows work on four token vectors and four columns on four output channels. Hold the partial sums in the processing elements. Move signed activations across rows and reuse each immutable coefficient across the active token rows using the wavefront schedule. Generate coefficients as logic with the same zero-fetch contract. Tile the full reduction and all outputs, mask incomplete token batches, and preserve the existing scale, rounding and saturation order.

Once the NanoQuant D64 candidate is chosen, repeat the matched comparison on that candidate's Q projection. If Q is factored, compare the complete two-pass projection against the same factored export on the parallel path. Include intermediate storage, scaling and both passes in the latency. Use a shared interface and equal input and output buffering assumptions for each comparison.

| Measurement | Required coverage |
| --- | --- |
| Correctness | Real activation traces plus zero, signed extrema, saturation, masked lanes, reset and stalls. Match accumulators and final projection outputs. |
| Core cycles | 1, 2, 3, 4, 5, 8, 12 and 16 projection inputs. Count from the first accepted input to the last accepted output. Track staging, wavefront fill/drain, output writeback and stalls. Report one-token latency and the first measured batch size that wins. |
| Array utilization | Valid signed accumulations divided by 16 times elapsed tile cycles. Report utilization over the whole projection and over the compute window. |
| Hardware cost | Route each variant on the same GW2AR part with the same toolchain, top-level measurement boundary, 27 MHz constraint and route seeds. Record packed LUT4 sites, FF, DSP primitives, BSRAM, post-route Fmax and slack. |

**Integrate only if the array reduces measured projection cycles at an actual prompt length, and the full D64 image still fits and closes at 27 MHz.** Start with Q alone. Batch pre-Q activations on chip, then consume Q outputs in original token order. Keep positional encoding, causal masking and K/V cache visibility identical to the sequential path. Make sure the first generated byte comes from the final prompt position as in V2. Keep the parallel path for decode and short prompts. Derive any prefill dispatch threshold from measured crossover on a separate benchmark workload.

Compare complete parallel and systolic-prefill images with the same NanoQuant checkpoint, board clock, UART rate and prompts. Use short prompts, representative diagnostic prompts, partial batches and the longest legal prompt/continuation combinations. Time prefill through the first emitted token, steady-state single-token decode and UART wall time separately. Interleave paired runs, use three warmups and at least ten measured repetitions per case, and report medians and spread. Keep the systolic path in the release image only if it improves core time to first token on a representative prompt beyond repeat-run variation, with unchanged decode cycles, exact outputs and zero learned traffic. If it fails that gate, ship the verified parallel D64 image and publish the crossover and area results. [Systolic experiment inspiration][dorjee] · [TPU dataflow background][tpu]

## 4. Release gates and evidence

| Gate | Required evidence |
| --- | --- |
| Baselines | V2 D64 integer and pack replay, plus a physical augmented D32 control. |
| Quantization | Pinned NanoQuant recipe and hashes, validation-only selection, rank/precision table, and unfactored versus factored quality and area comparisons. |
| Regression | Existing `make doctor test-full test-lanes test-hardwired lint probe` and new D64 trained-export checks. Archive first-divergence traces for stage, logit or byte mismatches. |
| Full D64 fit | Route and pack the full UART-enabled image at 27 MHz, with non-negative timing slack, within 20,736 LUT4 sites, 15,552 FFs, 46 BSRAMs and the device's DSP capacity of 48 18×18 multipliers. Record primitive counts by type and the packer's DSP occupancy. Program the physical board through the existing SRAM workflow. |
| Board accuracy and traffic | One selected image scores 40/40 on both frozen splits, matches its integer reference on all 80 cases and passes the zero-fetch acceptance checks. |
| Systolic experiment | Matched 4 × 4 versus parallel report with identical outputs, crossover and post-route resource costs. Include a paired full-model board benchmark if integrated. |
| Reproduction | Versioned trained export, bitstream and checksums, build commands and tool versions, manifests, raw route/cycle logs, evaluation JSON and a board demo. Publish failure evidence for any unmet gate. |

Keep V2 results and entry points reproducible. Record FPGA evidence in `results/v3/` and put the build and board replay commands next to the results. Publish synthesis estimates, routed timing and physical measurements with their own labels. If no D64 candidate meets all three release requirements, report the closest run with its exact quality, packed utilization and timing or traffic failure. Keep D32 as the board-verified reference until a D64 image passes.

[design]: https://github.com/JoelObinnaEze/siliconlm/blob/ecb58a1d272a633cd0234ee4ca4aaf162822ff25/docs/design_space.md
[model]: https://github.com/JoelObinnaEze/siliconlm/blob/ecb58a1d272a633cd0234ee4ca4aaf162822ff25/docs/model_card.md#d32-closeout-experiments
[d64]: https://github.com/JoelObinnaEze/siliconlm/tree/ecb58a1d272a633cd0234ee4ca4aaf162822ff25/results/v2/closeout/d64
[verification]: https://github.com/JoelObinnaEze/siliconlm/blob/ecb58a1d272a633cd0234ee4ca4aaf162822ff25/docs/verification.md#v2
[board]: https://wiki.sipeed.com/hardware/en/tang/tang-nano-20k/nano-20k.html
[nanoquant]: https://arxiv.org/html/2602.06694v3
[nanoquant-code]: https://github.com/SamsungLabs/NanoQuant
[dorjee]: https://lnkd.in/p/gEnxEPYy
[tpu]: https://cloud.google.com/blog/products/ai-machine-learning/an-in-depth-look-at-googles-first-tensor-processing-unit-tpu
