# Limits of the experiments

- The diagnostic corpus has four commands and a narrow input grammar.
  It demonstrates learned autoregressive command selection. It does not
  exercise free-form language, and the host neither executes the command
  nor interprets model output as permission to act.
- The original D8 policy scored 13/40 on longer unseen addresses and the
  independently trained safety policy scored 0/40. With the same splits,
  D16 scored 17/40 and the original D32 scored 29/40. A separate D32
  checkpoint trained on lengths 2, 3 and 5 scored 40/40 on the preserved
  four-character test set with two training seeds. The four-character
  format remained unseen but was bracketed by training lengths. This is
  evidence of transfer within this grammar and finite context.
- Immutable selector inputs and dynamic KV reads remain even when there
  are no learned-memory requests. Quantization, the task vocabulary,
  position tables and a finite context limit what the deployed model can
  represent.
- FPGA route timing describes a particular process model and seed.
  Board inference uses the fitted design at the board oscillator rate.
  Physical energy remains unmeasured. SKY130 estimates apply to the
  matched projection kernels only.
- The tiled D64 model synthesized and matched its integer reference in
  RTL. It exceeded the Tang Nano 20K LUT4 capacity by 2,410 sites, and
  nextpnr failed placement. Physical D64 inference remains unverified.
- DRC and LVS cover the three routed SKY130HD projection kernels under
  the documented open decks. This project has no fabricated ASIC or complete
  transformer ASIC layout.
- Reprogramming the FPGA changes the model. SRAM loads are volatile,
  so power cycling the board requires loading the demo image again.
