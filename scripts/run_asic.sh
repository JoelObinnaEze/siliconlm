#!/usr/bin/env bash
set -euo pipefail

if [[ $# != 3 ]]; then
    echo "usage: bash scripts/run_asic.sh ORFS_FLOW MODEL_DIR OUTPUT_DIR" >&2
    exit 2
fi

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
flow=$(realpath "$1")
model=$(realpath "$2")
output=$(realpath -m "$3")
export PYTHONPATH="$root/src"
export QT_QPA_PLATFORM=offscreen
"${PYTHON:-python3}" "$root/scripts/asic_kernel.py" --model-dir "$model" --output "$output"

for mode in runtime direct shared; do
    work="$output/$mode"
    (
        cd "$work"
        verilator --binary --top-module tb --timing --trace-vcd -Wno-TIMESCALEMOD -j 2 \
            kernel.sv tb.sv "$root/rtl/compute/binary_dot.sv" >simulation-build.log 2>&1
        ./obj_dir/Vtb >simulation.log
    )
    make -C "$flow" DESIGN_CONFIG="$work/config.mk" WORK_HOME="$output/flow" \
        NUM_CORES="${NUM_CORES:-4}" finish >"$work/flow.log" 2>&1 || {
        tail -n 20 "$work/flow.log" >&2
        exit 1
    }
done
