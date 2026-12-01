# Architecture decisions

- The source specification is retained byte-for-byte. No original-code license was selected by the owner. MIT remains the proposal in §17.
- The engineering host is Windows with WSL2 Ubuntu. FPGA synthesis and routing use the open Linux flow. Physical programming needs owner approval under §§0 and 11.3.
- Synthesis uses Yosys with the Slang SystemVerilog frontend. The compiler
  emits a preprocessor header shared by Verilator and Yosys. The probe ran
  on WSL Python 3.12.3, while model training uses CPython 3.11.17.
- Compiler identity uses UTF-8, sorted-key compact JSON for architecture and
  arithmetic version, followed by canonical tensor bytes. Each input is
  prefixed by its unsigned 64-bit little-endian length. Build ID uses the
  same framing over the binary model digest and the build configuration.
- Initial training preserves all five tasks and the preset held-out split,
  recording the shortfall against the aspirational quality target.
