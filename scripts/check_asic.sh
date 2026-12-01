#!/usr/bin/env bash
set -euo pipefail

if [[ $# != 2 ]]; then
    echo "usage: bash scripts/check_asic.sh ORFS_FLOW OUTPUT_DIR" >&2
    exit 2
fi

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
flow=$(realpath "$1")
output=$(realpath "$2")
export QT_QPA_PLATFORM=offscreen
export SILICONLM_LIBERTY="$flow/platforms/sky130hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib"
# Preserve pin order and express the library's ideal shorts as zero ohms.
sed -E -e '/^[[:space:]]*[xX][^[:space:]]/ s@[[:space:]]+/[[:space:]]+(sky130_)@ \1@g' \
    -e '/^[[:space:]]*[rR][^[:space:]]/ s/[[:space:]]+short[[:space:]]*$/ 0/' \
    "$flow/platforms/sky130hd/cdl/sky130hd.cdl" > "$output/sky130-klayout.cdl"
for mode in runtime direct shared; do
    work="$output/$mode"
    files="$output/flow/results/sky130hd/siliconlm_$mode/base"
    export SILICONLM_ODB="$files/6_final.odb"
    export SILICONLM_SDC="$files/6_final.sdc"
    export SILICONLM_SPEF="$files/6_final.spef"
    export SILICONLM_VCD="$work/kernel.vcd"
    "${OPENROAD_EXE:-openroad}" -exit -no_init "$root/scripts/asic_power.tcl" > "$work/power.log" 2>&1
    rc_drc=0
    rc_lvs=0
    make -C "$flow" DESIGN_CONFIG="$work/config.mk" WORK_HOME="$output/flow" drc > "$work/drc.log" 2>&1 || rc_drc=$?
    make -C "$flow" DESIGN_CONFIG="$work/config.mk" WORK_HOME="$output/flow" \
        CDL_FILE="$output/sky130-klayout.cdl" lvs > "$work/lvs.log" 2>&1 || rc_lvs=$?
    printf 'DRC exit %s\nLVS exit %s\n' "$rc_drc" "$rc_lvs" > "$work/physical-checks.txt"
done
