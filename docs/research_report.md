# SiliconLM v2 research report

## Abstract

SiliconLM compiles a trained binary transformer into model-specific FPGA
arithmetic. A diagnostic model ran on the Tang Nano 20K with every binary
coefficient represented by fixed arithmetic. A second compilation mode
represented the remaining learned parameters as Boolean selectors. Two
independent checkpoints produced different commands for an identical
prompt when the board was reconfigured.

## Motivation and related work

Autoregressive inference revisits the same trained parameters for each new
token. An on-chip ROM reduces off-chip transport while maintaining a
weight lookup. Specializing arithmetic replaces that lookup with
connections and operations, subject to the resources, delay and switching
costs of those additional expressions. This is an independent FPGA
experiment inspired by fixed-model silicon. [Taalas](https://taalas.com/)
· [OpenROAD Flow Scripts](https://openroad-flow-scripts.readthedocs.io/en/latest/)

## Architecture and implementation

The same scheduler runs the external, resident, hybrid and hardwired
datapaths. It consumes the same canonical signed weights and exact
integer arithmetic contract across the experiment. Hardwired D8 emits
56 fixed rows and 512 coefficient uses per step. The level-two build
eliminates learned-memory requests for all 976 learned values and
retains registers, the KV cache and an algorithmic exponential LUT.
[Architecture](architecture.md) · [Compiler](compiler.md)

## Experimental methodology

Train a normal and safety diagnostic policy with independent seeds, hold
out complete station addresses, and evaluate a second longer-format split.
For the architecture comparison use the normal D8 checkpoint, 53 requests,
three warm-ups, ten measured repetitions and a 27 MHz oscillator. Check
every byte against the integer model and verify independent activity
counters. Record separate core and serial timings. Use the same D8 Q
weights for the matched ASIC kernel experiment. [Model card](model_card.md)
· [Verification](verification.md)

## Results

For the 8-token prompt and 4-token continuation, the constant-selector
D8 image measured 5,863.5 core tokens/s and zero learned ROM or SDRAM
reads. The resident image measured 5,447.1 core tokens/s and used
3,950 LUT4 sites. The constant-selector image used 4,609. A 460,800-baud
image with the same inference cycle count raised UART throughput from
119.8 to 242.9 tokens/s.
[Matched board measurements](../results/v2/board-summary.md)

The normal and safety policies each scored 40/40 on the in-distribution
held-out split. The board returned SCAN and HOLD for `BUS:B4>`.
The longer-format results were 13/40 and 0/40 respectively.
[Board recordings and UART proof](../results/v2/early/)

Tiling enabled a physical D32 model with 8,192 fixed binary weights and
1,856 learned values in immutable selectors. It used 8,383 LUT4 sites and
two block RAMs for dynamic state and scored 29/40 on the longer format.
[Capacity measurements](design_space.md) · [D32 board evidence](../results/v2/wide-tiled-uart.json)

The closeout trained a separate D32 with disjoint three- and five-character
addresses. The unchanged four-character test improved from 29/40 and 27/40
to 40/40 across paired seeds, and seed 42 repeated 40/40 on the board. A
two-head model reached 30/40 after quantization. Full-sequence loss on the
original corpus scored 1/40. The augmented board image used 8,881 LUT4 sites
at 57.65 MHz extracted Fmax. D64 exceeded capacity at 23,146 of 20,736 sites.
[D32 controls](model_card.md#d32-closeout-experiments) · [D64 fit log](../results/v2/closeout/d64/)

## Analysis

The shared expression strategy lowers routed area compared with
unshared full-row arithmetic. The four-lane tiled architecture applies
the same reasoning across rows and channel windows. Only the selected
arithmetic result is accumulated. This increases projection cycles and
reduces the amount of simultaneously resident arithmetic. For the D8
comparison, the reported Fmax projection favors resident ROM despite
its slower matched-clock cycle count.
[FPGA design space](design_space.md) · [ASIC comparison](asic.md)

In SKY130HD, the shared fixed arithmetic was larger than a reusable
runtime-sign kernel (12,949 versus 8,885 µm²) but had better extracted
timing (177 versus 168 MHz). OpenSTA estimated 1.07 versus 2.15 mW for
the selected 512-vector workload at 50 MHz. These separate outcomes
show why area, activity and timing require matched measurements.
[ASIC measurements and method](asic.md)

All three published GDS layouts passed the open DRC and port-aware LVS
checks. Removing the substrate mapping reintroduced all mismatches.
Removing multi-finger equivalence reintroduced the runtime and direct
mismatches. All three rejected opened-output and opened-supply controls.
[Physical verification and diagnosis](asic.md)

## Limitations and conclusions

Logical weight movement shrinks to zero in the constant-selector
design, while immutable selection and runtime-dependent state remain.
Routing and host transport can dominate protocol throughput even when
the core emits many small model tokens per second. The task and user
interface exercise a restricted diagnostic grammar. Energy and maximum
operating frequency require separate physical instrumentation.
[Limitations](limitations.md) · [Power scope](power.md)

## Reproduction

Use the [training commands](model_card.md#diagnostic-command-policy) and
[matched FPGA sweep](design_space.md) to create model artifacts. Use
`make test-hardwired` and the [physical programming workflow](board.md)
to verify and load the chosen image. The [ASIC recipe](asic.md) gives
the same Q projection inputs and constraints for all three kernels.
