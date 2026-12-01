# Power and activity

Physical FPGA power is **BLOCKED**. The owner confirmed that no calibrated
USB or FPGA-rail instrument is available. Cycle counts and memory traffic
describe work and data movement. The Gowin Power Analyzer accepts VCD or SAIF
for estimates. The Verilator signal coverage has not been correlated with a
vendor fitted netlist for this experiment. [Gowin Power Analyzer guide](https://cdn.gowinsemi.com.cn/SUG282E.pdf)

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

## Physical procedure

1. Place a calibrated logging meter inline with the board's USB supply
   while preserving data on the same path. Record model, calibration date,
   voltage and current accuracy, sampling cadence, ambient temperature and
   board revision. Fix the power source, cable, 27 MHz oscillator, 115,200
   baud, UART link and surrounding load. Separate rail measurements require
   a documented test point and an isolated, calibrated rail instrument.
2. SRAM-load the matched D8 resident and constant-selector images in turn.
   Confirm `info` identity and one bit-exact request after each load. Wait
   two minutes after programming and leave the serial link connected for
   idle readings. Keep meter logging continuously through each pair.
3. Use the same `context-8-4` request from the seed-42 diagnostic benchmark.
   Run three warmups outside the measurement window. Pilot a request count
   that takes at least 120 seconds and spans at least 100 instrument samples.
   Use exactly that count for both images. Bracket a repeat with host UTC
   timestamps immediately before and after the benchmark command, align the
   meter timebase, and record the number of completed requests with exact
   output. Follow with an idle capture of equal length. Collect at least
   five pairs per image, alternating which image is measured first.
4. Archive time-stamped voltage/current CSV and UART JSON. Integrate sampled
   `V × I` by trapezoidal rule over each bracket, with interpolated boundary
   samples. Report idle and active watts, incremental watts, total and
   idle-subtracted joules per request and generated token, and tokens per
   joule. Report paired variation and meter accuracy including the effect
   of timing alignment. USB measures whole-board energy, including the
   FTDI and regulators. Separate FPGA-rail results must identify the rail.

```bash
export PYTHONPATH=src
python scripts/diagnostic_workloads.py --data data/v2-normal --split benchmark \
  --output build/power-all.jsonl
grep '"context-8-4"' build/power-all.jsonl > build/power-p8g4.jsonl
python -m siliconlm.host --port "$PORT" --baud 115200 benchmark \
  --model-dir "$MODEL_DIR" --workloads build/power-p8g4.jsonl \
  --warmups 0 --repetitions "$REPETITIONS" --output "$RUN"
```

Find both image manifests through the [matched design-space recipe](design_space.md).
