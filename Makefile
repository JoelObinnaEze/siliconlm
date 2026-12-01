PYTHON ?= python3
UV ?= uv
PROFILE ?= nano64
BACKEND ?= resident
SEED ?= 42
BUILD_DIR ?= build
CHECKPOINT ?= checkpoints/$(PROFILE)/binary.pt
TRAIN_ARGS ?=
EVAL_ARGS ?=
SHELL := /bin/bash
export PYTHONPATH := src

.PHONY: setup setup-training doctor test test-python test-rtl probe dataset train eval export
setup:
	$(UV) venv --python 3.11
	$(UV) pip sync requirements-lock.txt

setup-training:
	$(UV) pip install torch==2.7.1+cpu --index https://download.pytorch.org/whl/cpu

doctor:
	$(PYTHON) scripts/doctor.py

test: test-python test-rtl

test-python:
	$(PYTHON) -m pytest

test-rtl:
	$(PYTHON) scripts/verify_rtl.py micro --build "$(BUILD_DIR)" --seed $(SEED)

probe:
	$(PYTHON) scripts/verify_rtl.py storage-probe --build "$(BUILD_DIR)" --seed $(SEED)

dataset:
	$(PYTHON) -m siliconlm.generate_dataset --seed $(SEED)

train:
	$(PYTHON) -m siliconlm.train --profile $(PROFILE) --seed $(SEED) --output checkpoints/$(PROFILE) $(TRAIN_ARGS)

eval:
	$(PYTHON) -m siliconlm.evaluate --profile $(PROFILE) --checkpoints checkpoints/$(PROFILE) --output results/quality-$(PROFILE).json $(EVAL_ARGS)

export:
	$(PYTHON) -m siliconlm.compiler --profile $(PROFILE) --backend $(BACKEND) --checkpoint "$(CHECKPOINT)" --output "$(BUILD_DIR)/generated"
