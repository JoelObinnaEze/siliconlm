# RTL timing and interfaces

Internal reset is active high and synchronous. Start/busy/done operations
sample input on an idle start edge and raise done for one cycle. Storage
reads sample an address on the enabled rising edge and update output on
that edge. The consumer reads the output on the next rising edge. The KV
cache uses separate K and V stores and disallows concurrent read and write.
Cache write addresses are layer-major, position-major, then channel.
Reset invalidates metadata and leaves data RAM intact.

The sign backend accepts a byte address and produces a packed group of
eight or sixteen signs. The output is held until accepted. The logical address is
derived from layer, matrix, row and word by the token scheduler.
The fixed tile receives the activation vector and a canonical scale row
ID, and provides a combinational sum and hit. Its caller registers the
sum before scale and saturation. Default hybrid address translation
removes four contiguous Q rows. A generated row map handles arbitrary
selections.

`math_unit` takes 16 iterations for integer square root and 32 for
rounded division. Products and attention sums are widened before signed
division. The dense dot accepts masked lanes with first/last and holds
its output stable under backpressure.

The framed UART protocol implements §11.1. `inference_core` accepts request
metadata before accepting the bounded prompt byte stream. Its counters
include the prompt stream transfer and exclude packet framing. The
`OUTPUT_BYTE` state holds index and data stable. Cycles waiting there for
acceptance count as UART stalls, independently of core cycles. A handshake
cycle itself is excluded. The final result holds its counts until the
packet scheduler takes a snapshot. A watchdog aborts the active token
and invalidates any pending storage response.

Bad range reports the context capacity for generation, or the requested
chunk length for `LOAD_SIGNS`. Bad length reports the wire payload length.
Unknown opcode reports the wire opcode. `VERIFY_FAILED` detail contains
the low 16 bits of the observed SDRAM CRC. Other detail fields are zero.
External writes accept 16–256 bytes, with both length and address aligned
to 16 bytes and the full interval inside `signs.bin`. Any valid write clears
readiness until a complete readback matches both CRC values.

The SDR output clock is a forwarded divide-by-two phase. There is no
internal SDR clock domain. Commands launch at the SDR falling phase, then
have one core period before the next SDR rising edge. Unmasked x32 data
uses little-endian word lanes. The controller initializes after 200 µs,
uses CAS 3, four-beat sequential bursts, auto-precharge and periodic
refresh. Setup and recovery cycles are visible in `sdram_controller.sv`.

## Configurable lane interfaces

Sign addresses remain byte offsets. One response contains either one sign
byte or an aligned pair, depending on the compiled binary issue width.
Widths below eight hold the response until every group has been consumed.
The resident counter counts ROM word reads, so each read represents two
bytes in a 16-lane image. SDRAM counters continue to count four-beat bursts.

Dense issue width controls QK and the output projection. An embedding ROM
word holds consecutive channels in little-endian byte order. Lookup selects
one byte from the word and the projection consumes the whole word. The key
cache splits channels across banks, writes the addressed byte and reads one
aligned group per issue. The value cache uses a single byte port. All reads
keep the existing one-cycle synchronous latency.

## V2 activity counters

V2 adds GET_ACTIVITY (`0x12`) with an empty payload. The reply (`0x85`)
contains ten little-endian uint64 fields for the last successful generation.
It is cleared by reset, RESET_CONTEXT, and acceptance of a new generation.
The original INFO, TOKEN and DONE sizes stay stable.

| Offset | Field |
|--:|---|
| 0 | Nonbinary learned ROM issues |
| 8 | Immutable constant-selector issues |
| 16 | Logical specialized coefficient uses |
| 24 | K/V read issues |
| 32 | K/V scalar writes |
| 40 | Compute-classified cycles |
| 48 | Sign memory wait cycles |
| 56 | Other control cycles |
| 64 | Cycles issuing one or more logical activation accesses |
| 72 | Prefill core cycles before the first output projection |

The compute, memory-wait and control categories partition the original core
counter. Part of compute includes the attention schedule and its deterministic
cache access latency. Sign memory wait counts unmet ready or valid handshakes.
The activation count measures issue cycles. It is distinct from bytes or
transistor activity. The host validates coefficient, KV, parameter and prefill
counts against the manifest and records UART time to first token separately.
