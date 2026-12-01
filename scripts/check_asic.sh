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
klayout=${KLAYOUT_CMD:-klayout}
platform=sky130hd
# Use the upstream LVS repair with the original routing and DRC toolchain.
lvs_revision=5eebdc0d06879cf674e86e3fb8efa2803e6e44dc
lvs_source="https://raw.githubusercontent.com/The-OpenROAD-Project/OpenROAD-flow-scripts/$lvs_revision/flow/platforms/$platform"
lvs="$output/lvs-$lvs_revision"
mkdir -p "$lvs"
for kind in cdl lvs; do
    file=sky130hd.cdl
    if [[ $kind == lvs ]]; then file=sky130hd.lylvs; fi
    if [[ ! -f "$lvs/$file" ]]; then
        curl -fsSL --retry 3 "$lvs_source/$kind/$file" -o "$lvs/$file.tmp"
        mv "$lvs/$file.tmp" "$lvs/$file"
    fi
done
(cd "$lvs" && sha256sum --check <<'HASHES'
7fe13f045cdab9574e977a7c7cb02c3a4fb3f1db39cbd6ff11047fc8e0542107  sky130hd.cdl
d2d231d7cd00a8261d6653c5f3757badefb1dc0aba29441d8406272e75cd8b90  sky130hd.lylvs
HASHES
)
sed -E 's/^if ! compare *$/if ! compare/' "$lvs/sky130hd.lylvs" > "$lvs/sky130hd-base.lylvs"
patch --silent --fuzz=0 -o "$lvs/sky130hd-strict.lylvs" "$lvs/sky130hd-base.lylvs" "$root/scripts/sky130_lvs_ports.patch"

failed=0
for mode in runtime direct shared; do
    work="$output/$mode"
    files="$output/flow/results/sky130hd/siliconlm_$mode/base"
    checks="$work/physical-closeout"
    mkdir -p "$checks"
    export SILICONLM_ODB="$files/6_final.odb"
    export SILICONLM_SDC="$files/6_final.sdc"
    export SILICONLM_SPEF="$files/6_final.spef"
    export SILICONLM_VCD="$work/kernel.vcd"
    "${OPENROAD_EXE:-openroad}" -exit -no_init "$root/scripts/asic_power.tcl" > "$checks/power.log" 2>&1
    if [[ ! -s "$files/6_final.cdl" || "$files/6_final.odb" -nt "$files/6_final.cdl" ]]; then
        make -C "$flow" DESIGN_CONFIG="$work/config.mk" WORK_HOME="$output/flow" \
            "$files/6_final.cdl" > "$checks/cdl.log" 2>&1
    fi
    cat "$files/6_final.cdl" "$lvs/sky130hd.cdl" > "$checks/reference.cdl"
    rm -f -- "$checks/drc.lyrdb" "$checks/lvs.lvsdb"
    drc=ERROR
    if "$klayout" -zz -rd in_gds="$files/6_final.gds" -rd report_file="$checks/drc.lyrdb" \
            -r "$flow/platforms/$platform/drc/sky130hd.lydrc" > "$checks/drc.log" 2>&1; then
        drc=$("${PYTHON:-python3}" -c 'import sys, xml.etree.ElementTree as E; print(len(E.parse(sys.argv[1]).getroot().find("items")))' "$checks/drc.lyrdb")
    fi
    lvs_result=FAIL
    if "$klayout" -b -rd in_gds="$files/6_final.gds" -rd cdl_file="$checks/reference.cdl" \
            -rd top_cell=siliconlm_dot -rd kernel_mode="$mode" -rd report_file="$checks/lvs.lvsdb" \
            -rd target_netlist="$checks/extracted.cir" -r "$lvs/sky130hd-strict.lylvs" > "$checks/lvs.log" 2>&1 \
            && [[ -s "$checks/lvs.lvsdb" ]] \
            && grep -Fxq 'INFO : Congratulations! Netlists match.' "$checks/lvs.log"; then
        lvs_result=PASS
    fi
    printf 'DRC markers %s\nLVS %s\n' "$drc" "$lvs_result" | tee "$checks/physical-checks.txt"
    if [[ $drc != 0 || $lvs_result != PASS ]]; then failed=1; fi
done
exit "$failed"
