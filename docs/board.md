# Tang Nano 20K

Pin constraints use the official Sipeed examples at revision
`e23949a0a77381b94960cbc4e97a7c5e5ba8d222`. The 27 MHz oscillator
is pin 4. The board button on pin 88 is active high. The board top
inverts it at the reset synchronizer's active-low input. UART receive
is pin 70, transmit pin 69 and LED pin 15. The LED is active low and
lights during a request/response or when the last response is an error.
The sanity image toggles it on each accepted loopback byte. These
assignments are LVCMOS33.
[Sipeed UART constraints](https://github.com/sipeed/TangNano-20K-example/blob/e23949a0a77381b94960cbc4e97a7c5e5ba8d222/uart/src/top.cst)
[Sipeed LED and timing files](https://github.com/sipeed/TangNano-20K-example/tree/e23949a0a77381b94960cbc4e97a7c5e5ba8d222/led/blink_led/src)

The baud divider is 234 clocks per bit, or 115,384.6 baud at 27 MHz,
with +0.16% baud error. The two synchronizers are in the board clock
domain. Resident and hybrid expose no SDRAM ports. The build uses the
`GW2AR-LV18QN88C8/I7` nextpnr part, `GW2A-18C` packer family, and
`gw2a` mapping family in Yosys.
[Apicula device guidance](https://github.com/YosysHQ/apicula)

The Windows Gowin Programmer V1.9.11.03 Education CLI detected GW2AR
device ID `0x0000081B`. The WSL USB scan saw no devices. The
volatile programming tests used the Windows CLI. Program a sanity
image via the Windows CLI's SRAM Program operation (index 2) with
`--device GW2AR-18C --cable-index 1 --channel 0 --operation_index 2
--fsFile <absolute-bitstream-path>`. Close the serial port before
programming. Open the verified UART interface after programming,
send arbitrary bytes and confirm exact echo. Use the same volatile
operation for the model bitstream. Linux systems with direct USB
access can use `openFPGALoader -b tangnano20k -m <bitstream>`.

The actual UART was the second FTDI interface, COM4. Initial unpaced
loopback returned 66 of 256 bytes. Paced 32-byte writes returned all 256.
The host transport applies equivalent pacing. Program/reconfigure and
`RESET_CONTEXT` were exercised on hardware. Reset during a request was
also exercised in simulation.

The board ID and effective pin map were verified electrically through
programming, UART and SDRAM readback. The physical PCB silkscreen
revision and oscillator tolerance were not independently inspected.

The live terminal session is in the
[resident demo recording](../results/resident-demo.cast). Replay it with
`asciinema play results/resident-demo.cast`, or record a new live run
using `scripts/record_board_demo.py`.
[Asciinema cast format](https://docs.asciinema.org/manual/asciicast/v2/)

## V2 diagnostic images

The V2 bundles contain the matching `siliconlm.fs`, model export, route
evidence and checksum. The D32 normal and D8 safety images use 115,200
baud. The separately benchmarked high-speed D8 image requires 460,800.
Load the selected image with the same SRAM operation described above.
The model cannot be updated over UART.

```bash
export PYTHONPATH=src
python -m siliconlm.host --port "$PORT" info
python -m siliconlm.host --port "$PORT" --expected-profile hardwired32 \
  generate --prompt 'BUS:B4>' --count 4 --activity
python scripts/check_hardwired_uart.py --port "$PORT" --model-dir "$MODEL_DIR" --prompt 'BUS:B4>'
```

The D32 normal model returns `SCAN`. The D8 safety model returns `HOLD`
on the same prompt. In both cases the raw wire check rejects weight
upload commands and verifies counters before and after the attempt.
