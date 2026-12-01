read_liberty $::env(SILICONLM_LIBERTY)
read_db $::env(SILICONLM_ODB)
read_sdc $::env(SILICONLM_SDC)
read_spef $::env(SILICONLM_SPEF)
read_vcd -scope tb/dut $::env(SILICONLM_VCD)
report_power
