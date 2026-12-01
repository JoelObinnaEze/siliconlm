# Power and activity

Physical FPGA power remains open. The host exposed the FTDI programmer and
UART, and this experiment used no calibrated board or rail power instrument.
Cycle counts and memory traffic describe work and data movement.

The trained D8 resident and constant-selector builds ran the same seven
bit-exact simulation requests. The emitted RTL traces contain 5,914,343
and 8,317,627 known bit transitions respectively. The trace includes
different sets of design signals and each distinct identifier is counted
once. This unweighted proxy includes clock and control transitions and
can miss gate hazards. It cannot establish relative power.
[Resident trace summary](../results/v2/activity-resident.json) · [Constant-selector trace summary](../results/v2/activity-constants.json)

```bash
PYTHONPATH=src python scripts/verify_rtl.py core --profile hardwired8 \
  --backend hardwired --model-dir "$MODEL_DIR" --full --activity-trace
python scripts/vcd_activity.py "$MODEL_DIR/request_activity.vcd" --output activity.json
```

ASIC activity uses the same 512 dot-product vectors per variant. The RTL
testbench lets each input vector settle through a registered pipeline and
dumps the DUT VCD. OpenSTA annotates the routed netlist with the named
signals it can match, propagates activity for remaining logic, and uses
the SKY130 TT Liberty at 1.80 V and 25 °C with extracted parasitics.
This is an activity-based estimate for a projection kernel. [ASIC method and results](asic.md)

For future physical measurement, use a suitably rated calibrated inline
USB power meter or a documented FPGA-rail measurement point. Keep USB
voltage and clock configuration fixed. Measure idle and a repeated
inference loop over matched intervals long enough for the instrument
sample cadence. Record individual voltage and current samples, integrate
energy over each interval, and report total and idle-subtracted means
with variability and instrument uncertainty. Divide by generated tokens
only from the same measured interval. The USB result covers the board.
