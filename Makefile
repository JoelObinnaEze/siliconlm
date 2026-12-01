PYTHON ?= $(if $(wildcard .venv/bin/python),.venv/bin/python,python3)
UV ?= uv
PROFILE ?= nano64
BACKEND ?= resident
SEED ?= 42
BUILD_DIR ?= build
CHECKPOINT ?= checkpoints/$(PROFILE)/binary.pt
TRAIN_ARGS ?=
EVAL_ARGS ?=
SIM_CHECKPOINT ?=
BINARY_LANES ?= 8
DENSE_LANES ?= 1
FIXED_STRATEGY ?= direct
CONSTANT_PARAMETERS ?= 0
CLOCK_MHZ ?= 27
BAUD ?= 115200
TOOLCHAIN ?= oss
MODEL_DIR ?=
PORT ?=
TRANSPORT ?= rtl-sim
WORKLOADS ?= tests/fixtures/workloads.jsonl
SIM_EXEC ?=
RESULTS_DIR ?= results
TIMING ?=
MICRO_MODE ?= fixed8
BENCH_ARGS ?=
PROGRAMMER ?= openFPGALoader
GOWIN ?= gw_sh
FPGA_CONFIG = --build "$(BUILD_DIR)" --profile $(PROFILE) --backend $(BACKEND) --clock $(CLOCK_MHZ) --baud $(BAUD) --seed $(SEED) --toolchain $(TOOLCHAIN) --gowin "$(GOWIN)"
LANE_ARGS = --binary-lanes $(BINARY_LANES) --dense-lanes $(DENSE_LANES)
MODEL_ARGS = $(LANE_ARGS) --fixed-strategy $(FIXED_STRATEGY) $(if $(filter 1,$(CONSTANT_PARAMETERS)),--constant-parameters)
FPGA_ARGS = $(FPGA_CONFIG) $(if $(MODEL_DIR),--model-dir "$(MODEL_DIR)",$(MODEL_ARGS) $(if $(wildcard $(CHECKPOINT)),--checkpoint "$(CHECKPOINT)"))
SHELL := /bin/bash
export PYTHONPATH := src

.PHONY: setup setup-training doctor test test-python test-rtl test-full probe dataset train eval export sim compare
setup:
	$(UV) venv --python 3.11.17
	$(UV) pip sync --python .venv/bin/python requirements-lock.txt

setup-training:
	$(UV) pip install --python .venv/bin/python -r requirements-training-lock.txt --index https://download.pytorch.org/whl/cpu --default-index https://pypi.org/simple

doctor:
	$(PYTHON) scripts/doctor.py

test: test-python test-rtl

test-python:
	$(PYTHON) -m pytest

test-rtl:
	$(PYTHON) scripts/verify_rtl.py micro --build "$(BUILD_DIR)" --seed $(SEED)
	$(PYTHON) scripts/verify_rtl.py core --build "$(BUILD_DIR)" --seed $(SEED)
	$(PYTHON) scripts/verify_protocol.py --test --build "$(BUILD_DIR)" --seed $(SEED)

.PHONY: sim-transport
sim-transport:
	$(PYTHON) scripts/verify_protocol.py --build "$(BUILD_DIR)" --seed $(SEED) $(if $(MODEL_DIR),--model-dir "$(MODEL_DIR)")

test-full: test
	$(PYTHON) scripts/verify_rtl.py compare --build "$(BUILD_DIR)" --seed $(SEED) --profile micro16 --full
	$(PYTHON) scripts/verify_rtl.py compare --build "$(BUILD_DIR)" --seed $(SEED) --profile nano64 --full
	$(PYTHON) scripts/verify_rtl.py core --build "$(BUILD_DIR)" --seed $(SEED) --edge
	$(PYTHON) scripts/verify_protocol.py --test --external --build "$(BUILD_DIR)" --seed $(SEED)

probe:
	$(PYTHON) scripts/verify_rtl.py storage-probe --build "$(BUILD_DIR)" --seed $(SEED)

dataset:
	$(PYTHON) -m siliconlm.generate_dataset --seed $(SEED)

train:
	$(PYTHON) -m siliconlm.train --profile $(PROFILE) --seed $(SEED) --output checkpoints/$(PROFILE) $(TRAIN_ARGS)

eval:
	$(PYTHON) -m siliconlm.evaluate --profile $(PROFILE) --checkpoints checkpoints/$(PROFILE) --output results/quality-$(PROFILE).json $(EVAL_ARGS)

export:
	$(PYTHON) -m siliconlm.compiler --profile $(PROFILE) --backend $(BACKEND) --checkpoint "$(CHECKPOINT)" --output "$(BUILD_DIR)/generated" $(MODEL_ARGS)

sim:
	$(PYTHON) scripts/verify_rtl.py core --build "$(BUILD_DIR)" --seed $(SEED) --profile $(PROFILE) --backend $(BACKEND) --full $(if $(MODEL_DIR),--model-dir "$(MODEL_DIR)",$(MODEL_ARGS) $(if $(SIM_CHECKPOINT),--checkpoint "$(SIM_CHECKPOINT)"))

compare:
	$(PYTHON) scripts/verify_rtl.py compare --build "$(BUILD_DIR)" --seed $(SEED) --profile $(PROFILE) $(LANE_ARGS) $(if $(MODEL_DIR),--model-dir "$(MODEL_DIR)",$(if $(SIM_CHECKPOINT),--checkpoint "$(SIM_CHECKPOINT)"))

.PHONY: lint synth pnr bitstream flash sanity
lint:
	$(PYTHON) scripts/build_fpga.py lint $(FPGA_CONFIG) $(if $(MODEL_DIR),--model-dir "$(MODEL_DIR)",$(LANE_ARGS))

.PHONY: test-lanes test-hardwired
test-lanes:
	$(PYTHON) scripts/verify_rtl.py core --build "$(BUILD_DIR)" --seed $(SEED) --binary-lanes 1 --dense-lanes 1
	$(PYTHON) scripts/verify_rtl.py core --build "$(BUILD_DIR)" --seed $(SEED) --binary-lanes 2 --dense-lanes 2 --backend external
	$(PYTHON) scripts/verify_rtl.py core --build "$(BUILD_DIR)" --seed $(SEED) --binary-lanes 4 --dense-lanes 4 --backend hybrid
	$(PYTHON) scripts/verify_rtl.py core --build "$(BUILD_DIR)" --seed $(SEED) --binary-lanes 8 --dense-lanes 8
	$(PYTHON) scripts/verify_rtl.py compare --build "$(BUILD_DIR)" --seed $(SEED) --binary-lanes 16 --dense-lanes 8
	$(PYTHON) scripts/verify_rtl.py core --build "$(BUILD_DIR)" --seed $(SEED) --binary-lanes 16 --dense-lanes 8 --profile nano64 --full

test-hardwired:
	$(PYTHON) scripts/verify_rtl.py compare --build "$(BUILD_DIR)" --seed $(SEED) --profile hardwired8 --full
	$(PYTHON) scripts/verify_rtl.py core --build "$(BUILD_DIR)" --seed $(SEED) --profile hardwired8 --backend hardwired --fixed-strategy shared --constant-parameters --full --edge
	$(PYTHON) scripts/verify_rtl.py core --build "$(BUILD_DIR)" --seed $(SEED) --profile hardwired8 --backend hardwired --fixed-strategy partition --full --edge
	$(PYTHON) scripts/verify_rtl.py core --build "$(BUILD_DIR)" --seed $(SEED) --profile hardwired8 --backend hardwired --fixed-strategy tiled --constant-parameters --full --edge

synth pnr bitstream:
	$(PYTHON) scripts/build_fpga.py $@ $(FPGA_ARGS)

sanity:
	$(PYTHON) scripts/build_fpga.py bitstream --sanity --build "$(BUILD_DIR)" --clock $(CLOCK_MHZ) --seed $(SEED)

flash:
	$(PYTHON) scripts/build_fpga.py flash $(FPGA_ARGS) --programmer "$(PROGRAMMER)"
	$(if $(PORT),$(PYTHON) -m siliconlm.host --port "$(PORT)" --baud $(BAUD) --expected-profile $(PROFILE) --expected-backend $(BACKEND) info,true)

.PHONY: micro-bitstream benchmark report clean
micro-bitstream:
	$(PYTHON) scripts/build_fpga.py bitstream --micro $(MICRO_MODE) --build "$(BUILD_DIR)" --clock $(CLOCK_MHZ) --seed $(SEED)

benchmark:
	@test -n "$(MODEL_DIR)" || { echo 'Set MODEL_DIR to the compiler artifact directory.'; exit 2; }
	@set -eo pipefail; \
	if [[ "$(TRANSPORT)" == rtl-sim ]]; then \
	  sim="$(SIM_EXEC)"; \
	  if [[ -z "$$sim" ]]; then sim="$$($(PYTHON) scripts/verify_protocol.py --model-dir "$(MODEL_DIR)" | tail -n 1)"; fi; \
	  set -- --simulate "$$sim"; \
	elif [[ "$(TRANSPORT)" == board && -n "$(PORT)" ]]; then set -- --port "$(PORT)"; \
	else echo 'Use TRANSPORT=rtl-sim or TRANSPORT=board PORT=<uart port>.'; exit 2; fi; \
	$(PYTHON) -m siliconlm.host "$$@" --baud $(BAUD) --expected-profile $(PROFILE) --expected-backend $(BACKEND) benchmark --model-dir "$(MODEL_DIR)" --workloads "$(WORKLOADS)" $(if $(TIMING),--timing "$(TIMING)") --output "$(RESULTS_DIR)/bench-$(BACKEND)-$(TRANSPORT)" $(BENCH_ARGS)

report:
	$(PYTHON) scripts/report.py "$(RESULTS_DIR)"

clean:
	$(PYTHON) scripts/clean_build.py "$(BUILD_DIR)"
