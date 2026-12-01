# Limits of the experiments

- The diagnostic corpus has four commands and a narrow input grammar.
  It demonstrates learned autoregressive command selection. It does not
  exercise free-form language, and the host neither executes the command
  nor interprets model output as permission to act.
- The original D8 policy scored 13/40 on longer unseen addresses and the
  independently trained safety policy scored 0/40. With the same splits,
  D16 scored 17/40 and D32 scored 29/40. Increasing capacity helped,
  with 11 errors remaining on the longest addresses.
- Immutable selector inputs and dynamic KV reads remain even when there
  are no learned-memory requests. Quantization, the task vocabulary,
  position tables and a finite context limit what the deployed model can
  represent.
- FPGA route timing describes a particular process model and seed.
  Board inference uses the fitted design at the board oscillator rate.
  Physical energy remains unmeasured. SKY130 estimates apply to the
  matched projection kernels only.
- Reprogramming the FPGA changes the model. SRAM loads are volatile,
  so power cycling the board requires loading the demo image again.
