# Architecture decisions

- The source specification is retained byte-for-byte. The project uses the
  MIT License proposed in §17 for its original code, documentation,
  synthetic dataset, and trained model exports. [License](../LICENSE)
- The engineering host is Windows with WSL2 Ubuntu. FPGA synthesis and routing use the open Linux flow. Physical programming needs owner approval under §§0 and 11.3.
- Synthesis uses Yosys with the Slang SystemVerilog frontend. The compiler
  emits a preprocessor header shared by Verilator and Yosys. The probe ran
  on WSL Python 3.12.3, while model training uses CPython 3.11.17.
- Compiler identity uses UTF-8, sorted-key compact JSON for architecture and
  arithmetic version, followed by canonical tensor bytes. Each input is
  prefixed by its unsigned 64-bit little-endian length. Build ID uses the
  same framing over the binary model digest and the build configuration.
- The quality experiment preserved the data split and arithmetic contract,
  and restricted the objective to completion bytes. The hardware speed
  comparison retains the original checkpoint so issue width is the only
  change between resident configurations.
- The baseline engine issues 8 binary and 1 dense lane. Wider variants read
  paired sign bytes, pack the tied embedding by dense width and bank the key
  cache by channel. This gives the output head and QK score enough operands
  per cycle. Value reads and integer division stay serial. Model identity
  hashes canonical tensors. Build identity also hashes non-default widths,
  preserving existing manifests and allowing independent builds of the same
  checkpoint. Timing and hardware measurements use the board's 27 MHz clock.
- The board control and token schedule use a single physical core clock.
  SDRAM has a forwarded 13.5 MHz clock with a clock-enable inside the
  27 MHz controller. The additional core period increases memory timing
  margin. Phase and capture order were confirmed through readback.
- The sparsest safe scaling favored the resident build. Four fully fixed
  Q rows retained full model fit but increased LUT use with small core-cycle
  savings. The isolated eight-lane experiment shows the lower area cost of
  splitting the fixed rows into two groups.
- The USB bridge dropped middle bytes of long unpaced host writes.
  The serial transport uses 32-byte chunks and a short inter-chunk delay.
  Verilator's protocol transport operates on ready/valid byte streams.
