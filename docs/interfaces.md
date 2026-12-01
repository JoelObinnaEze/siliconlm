# RTL timing and interfaces

Internal reset is active high and synchronous. Start/busy/done operations
sample input on an idle start edge and raise done for one cycle. Storage
reads sample an address on the enabled rising edge and update output on
that edge. The consumer reads the output on the next rising edge. KV
cache uses separate byte-addressed K and V banks and disallows concurrent
read and write. Cache addresses are layer-major, position-major, then
channel. Reset invalidates metadata and leaves data RAM intact.

The sign backend accepts one byte address and produces one packed group of
eight signs. The output is held until accepted. The logical address is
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
