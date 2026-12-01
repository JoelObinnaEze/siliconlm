# Routed SKY130 projection kernels

Three SKY130HD implementations use the same trained 8×8 slice of
`layers.0.q.weight`. The runtime baseline registers the 64 supplied signs
and selects a row. The specialized versions select a direct or shared
fixed arithmetic result. All three registered kernels produced 512/512
reference dot products including INT8 limits. A Yosys SAT proof established
identical combinational results for all activation and row inputs.
[Formal proof](../results/v2/asic/formal-equivalence.log)

OpenROAD synthesized, floorplanned, placed, built the clock tree, routed,
and extracted parasitics. Each run used a 150 µm × 150 µm die box, a 20 ns
clock constraint, and the SKY130HD TT library at 1.80 V and 25 °C. Fmax is
an extracted estimate. Standard-cell area excludes filler.

| Kernel | Stdcell area µm² | Setup slack ns | Hold slack ns | Fmax MHz | VCD-based power mW |
|---|---:|---:|---:|---:|---:|
| Runtime signs | 8,884.77 | 14.06 | 0.687 | 168.33 | 2.15 |
| Direct fixed | 14,422.60 | 12.93 | 0.789 | 141.35 | 1.40 |
| Shared fixed | 12,948.70 | 14.35 | 0.911 | 177.00 | 1.07 |

OpenSTA annotated 144 pins per routed design from the common 512-vector
test. Each vector occupies two cycles at 50 MHz. Estimated energy per
two-cycle test interval was about 86, 56, and 43 pJ respectively. These
estimates apply to this kernel and workload. [Power method](power.md)

KLayout's SKY130 deck reported zero DRC markers for all three GDS files.
The stock CDL caused parser errors for instance separators and ideal
shorts. After syntax normalization the deck reached comparison and
reported an LVS mismatch. The published layouts are matched projection
kernels and remain unsigned-off research artifacts.
[Routed GDS, metrics and physical checks](../results/v2/asic/)

![OpenROAD detailed routing for the shared fixed kernel](../results/v2/asic/shared/routing.png)

## Reproduction

The run used OpenROAD `26Q2-1164-g08f67ee5ec`, ORFS commit
`eaba6576441bf7c1743ea56ecdb1904210ec02c2`, Yosys `0.71+140`, Verilator
`5.055`, and KLayout `0.28.16`. The OpenROAD Ubuntu 24.04 package
SHA-256 was `f3f1eeaa18f327503f72cc45dcef5b1514ec2e89726ec53b4553bf4f951168a3`.
Include both SKY130HD and SKY130HS. The HD extraction rules link to HS.
[OpenROAD installation](https://openroad-flow-scripts.readthedocs.io/en/latest/user/BuildWithPrebuilt.html)

```bash
export OPENROAD_EXE=$(command -v openroad)
export YOSYS_EXE=$(command -v yosys)
export KLAYOUT_CMD=$(command -v klayout)
bash scripts/run_asic.sh "$ORFS/flow" "$MODEL_DIR" build/v2-sky130
bash scripts/check_asic.sh "$ORFS/flow" build/v2-sky130
yosys -p 'read_verilog -sv rtl/compute/binary_dot.sv build/v2-sky130/equivalence.sv; prep -top kernel_equivalence -flatten; sat -verify -prove good 1 -set-def-inputs -timeout 80'
```

Use the normal trained D8 model export. The script generates the test
vectors, constraints, and formal miter. A locally unpacked installation
needs the runtime shared libraries, Tcl, Qt offscreen plugin and Ruby
standard library in its environment.
