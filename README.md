# SiliconLM

[![SiliconLM verification](https://github.com/JoelObinnaEze/siliconlm/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/JoelObinnaEze/siliconlm/actions/workflows/ci.yml?query=branch%3Amain)

**SiliconLM compiles trained transformer weights into model-specialized
SystemVerilog.** The generated circuit embeds the learned parameters and
runs autoregressive inference on a Tang Nano 20K with zero learned-parameter
memory reads. The project validates the design on the physical FPGA and
compares three projection kernels through SKY130 place and route, DRC and LVS.

[V3 release and downloads](https://github.com/JoelObinnaEze/siliconlm/releases/tag/v3.0.0)
· [V3 engineering report](results/v3/README.md)
· [SKY130 results](docs/asic.md)

## What V3 demonstrates

| Result | Evidence |
| --- | --- |
| **Fit a width-64 transformer on the Tang Nano 20K.** | The fully specialized rank-8 binary design uses **11,717 of 20,736 packed LUT4 sites**, down from 13,631 for the matched unfactored control. The measured board clock is 27 MHz. |
| **Verify the deployed model end to end.** | Diagnostic inference scored **40/40 on each frozen split** and matched the integer reference on all 80 board requests. Both four-bit KV cache and systolic prefill builds passed the same board checks. |
| **Measure the cost of prefill acceleration.** | Systolic prefill reduced core first-token cycles by **4.0%** for a representative request, with unchanged decode cycles. The design uses 16,759 LUT4 sites and 23 block RAMs. |
| **Respecialize the FPGA for another task.** | A telemetry checkpoint scored **191/192 on each of two synthetic trend suites** and matched the integer reference on all 384 board requests. |

### Run the telemetry demo without an FPGA

The board capture shows `RISE` for readings `20 25 33 38`. The host
encodes their consecutive changes as `T:P05P08P05>`. You can replay the same
compiled model in Verilator. [Recorded board run](results/v3/telemetry/demo.cast)
· [Board evaluation and traffic counters](results/v3/telemetry/board.json)

With the [repository toolchain set up](#try-the-trained-model-without-hardware),
run these commands from the repository root.

```bash
mkdir -p build/telemetry-demo
(
  cd results/v3/release
  sha256sum -c siliconlm-v3-telemetry.tar.gz.sha256
)
tar -xzf results/v3/release/siliconlm-v3-telemetry.tar.gz -C build/telemetry-demo
make sim-transport MODEL_DIR=build/telemetry-demo/model
prompt=$(PYTHONPATH=src .venv/bin/python -m siliconlm.telemetry 20 25 33 38)
PYTHONPATH=src .venv/bin/python -m siliconlm.host \
  --simulate build/telemetry-demo/model/obj_protocol/Vsim_protocol_top \
  generate --prompt "$prompt" --count 4 --activity
```

The reported accuracy applies to the synthetic diagnostic and telemetry
suites. [Evaluation design and limitations](results/v3/README.md#telemetry-triage-checkpoint)

## V2 model specialization and ASIC results

Two model-specialized bitstreams returned `SCAN` and `HOLD` for the same `BUS:B4>`
prompt. Across nine FPGA architectures and settings, all 4,770 measured
requests matched the integer reference. The three SKY130 projection
kernels passed DRC and LVS on their routed layouts.

[V2 research report](docs/research_report.md) · [Matched FPGA results](docs/design_space.md)
· [V2 gate audit](docs/progress.md#v2-implementation-order)

![The real board returns SCAN and HOLD after programming separate trained bitstreams](results/v2/respecialization.gif)

[V2 release bundles](https://github.com/JoelObinnaEze/siliconlm/releases/tag/v2.0.0)
include the trained model exports and verified SRAM bitstreams.
For a hardware-free diagnostic demo, verify and extract the normal D8
archive, follow the setup below, then point `MODEL_DIR` at its `model/` directory.

```bash
make sim-transport MODEL_DIR="$MODEL_DIR"
PYTHONPATH=src .venv/bin/python -m siliconlm.host \
  --simulate "$MODEL_DIR/obj_protocol/Vsim_protocol_top" \
  generate --prompt 'BUS:B4>' --count 4 --activity
```

## V1 benchmark and demo

**52% more core throughput with identical outputs at 27 MHz.** Widening the
resident datapath from 8/1 to 16/4 binary/dense lanes raised median throughput
from 113.5 to 172.2 generated tokens/s including prefill, using the same 24
block RAMs. It improved end-to-end UART throughput from 94.5 to 135.1 tokens/s.

[Engineering walkthrough](docs/walkthrough.md) ·
[Benchmarks and raw measurements](docs/benchmarks.md) ·
[Try it without hardware](#try-the-trained-model-without-hardware)

![Live Tang Nano 20K request. The FPGA continues REP:cebcebceb> with cebceb and returns its cycle and memory counters.](results/board-demo.gif)

[Replay the original terminal capture](results/tuned-resident-demo.cast)

## Verified on hardware

Five configurations used the same trained `nano64` model and matched the
integer reference on all 1,700 measured requests. Both model profiles also
passed bit-exact Verilator stage, logit and output tests.

| Backend and binary/dense lanes | Core tok/s, P48 G16 | UART wall tok/s, P48 G16 | LUT4 | FF | BSRAM | Post-route Fmax |
|---|---:|---:|---:|---:|---:|---:|
| External SDRAM, 8/1 | 91.7 | 78.7 | 5,897 | 2,153 | 21 | 58.12 MHz |
| Resident ROM, 8/1 | 113.5 | 94.5 | 4,585 | 1,350 | 24 | 55.68 MHz |
| Hybrid, 8/1 | 113.6 | 94.5 | 15,248 | 2,808 | 24 | 40.03 MHz |
| **Resident ROM, 16/4** | **172.2** | **135.1** | **12,676** | **2,778** | **24** | **45.71 MHz** |
| Resident ROM, 16/8 | 181.6 | 135.2 | 14,330 | 2,810 | 28 | 43.56 MHz |

Throughput values are medians of ten measured runs at a 48-byte prompt and
16 generated bytes. The wider resident builds trade LUTs and multipliers for
parallel computation. Going from 16/4 to 16/8 gains 5.5% core throughput with
almost identical UART wall throughput. The hybrid experiment fixes four Q
rows in logic and records the corresponding area cost and memory savings.

Separate completion-only training reached **117/130 exact held-out
continuations (90.0%)** on the synthetic sequence tasks and reproduced that
score on the FPGA. The throughput experiment holds the original checkpoint
fixed at 103/130 (79.2%).
[Model evaluation](docs/model_card.md) · [Held-out board run](results/board-completion-heldout.json)
· [Raw evidence](results) · [Gate status](docs/progress.md)

```mermaid
flowchart LR
    UART[UART byte protocol] --> Control[Prompt and generation controller]
    Control --> Step[Embedding, transformer layers, tied output head]
    Step --> Control
    Step --> KV[On-chip K/V]
    Signs[ROM, fixed rows, or SDRAM] --> Step
```

## Try the trained model without hardware

Use Linux or WSL with GNU Make, a C++ compiler, [uv](https://docs.astral.sh/uv/),
and the [OSS CAD Suite 2026-11-30](https://github.com/YosysHQ/oss-cad-suite-build/releases/tag/2026-11-30).
Source the suite's `environment` file, then run this from the repository root.
The release includes the same trained integer model that scored 117/130 on
the board. Verilator runs the project’s SystemVerilog and UART protocol.

```bash
make setup
bundle=siliconlm-nano64-resident-16x4
release=https://github.com/JoelObinnaEze/siliconlm/releases/download/v1.0.1
mkdir -p build/release
(
  set -e
  cd build/release
  curl -fsSLO "$release/$bundle.tar.gz"
  curl -fsSLO "$release/$bundle.tar.gz.sha256"
  sha256sum -c "$bundle.tar.gz.sha256"
  tar -xzf "$bundle.tar.gz"
)
model="$PWD/build/release/$bundle"
make sim-transport MODEL_DIR="$model"
PYTHONPATH=src .venv/bin/python -m siliconlm.host \
  --simulate "$model/obj_protocol/Vsim_protocol_top" \
  --expected-model 5197b9f80e1a1697 generate --prompt 'REP:cebcebceb>' --count 6
```

The model returns `cebceb`, followed by its cycle and memory counters.
[Release and model provenance](https://github.com/JoelObinnaEze/siliconlm/releases/tag/v1.0.1)

## Build and test

The test suite generates deterministic fixtures from scratch.

```bash
make doctor
make test
make test-full
make test-lanes
make lint
make probe
make setup-training
make dataset
make train PROFILE=nano64
make eval PROFILE=nano64
make export PROFILE=nano64 BACKEND=resident
make bitstream PROFILE=nano64 BACKEND=resident
```

`make bitstream` prints the build directory. Model artifacts live under
`build/generated/<profile>/<model-id>/<backend>`. Export with
`BINARY_LANES=16 DENSE_LANES=4` for the tuned resident configuration.
Non-default exports place the files in a build-ID subdirectory. Repeat
export and bitstream for `hybrid` or `external`. `MODEL_DIR` accepts an already
exported artifact, so a WSL build can use a checkpoint exported from Windows.
Simulation and tool probes default to seed-42 test fixtures. When the default
checkpoint is absent, FPGA builds also use a fixture and label it in the
manifest. The benchmark used an explicitly exported trained checkpoint.

## Board demo

Program the UART sanity image from `make sanity` first. Use the SRAM-only
operation described in [Board setup](docs/board.md) with an authorized device.
Then load a model image and query its IDs before entering a prompt.

```bash
export PYTHONPATH=src
python -m siliconlm.host --port "$PORT" info
python -m siliconlm.host --port "$PORT" --expected-model "$MODEL_ID" \
  generate --prompt 'REP:cebcebceb>' --count 6
python -m siliconlm.host --port "$PORT" selftest \
  --model-dir "$MODEL_DIR" --workloads tests/fixtures/workloads.jsonl
```

For the external image, run `python -m siliconlm.host --port "$PORT"
provision "$MODEL_DIR"` before `generate`. Provisioning verifies the packed
signs by reading SDRAM and comparing its CRC with both the host and compiled
model values. The measured benchmark excludes the provisioning transfer from
inference time. `make report` regenerates the table and plot from the
benchmark JSON. [Benchmark commands and limitations](docs/benchmarks.md)
· [Live terminal recording](results/tuned-resident-demo.cast)

## License and provenance

The [MIT License](LICENSE) covers SiliconLM’s original code, documentation,
synthetic dataset, and trained model exports. Third-party dependencies and
referenced board examples retain their own licenses.
