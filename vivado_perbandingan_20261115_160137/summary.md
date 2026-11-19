# Data Perbandingan Vivado -- mriscv SoC (vivado_perbandingan_20261115_160137)

| Tahap | Slice LUT | FF | BRAM36 (tile) | DSP | WNS total (ns) | WNS clk_core (ns) | Fmax clk_core (MHz) | Daya total (W) | Dinamis (W) | Statis (W) |
|---|---|---|---|---|---|---|---|---|---|---|
| synth | 2547 (12.25%) | 1559 (3.75%) | 17 (34.00%) | 0 | 2.949 | - | - | 0.086 | 0.013 | 0.073 |
| route | 2378 (11.43%) | 1559 (3.75%) | 17 (34.00%) | 0 | 1.382 | - | - | 0.082 | 0.009 | 0.073 |

WNS per clock (route): {}
Confidence level daya (route): Low
Timing: All user specified timing constraints are met.
CRITICAL WARNING: 0, ERROR: 0

## Fmax per jenis jalur (clk_core)
synth: full paths=3631 worst_slack=7.345 T_min=12.655 Fmax=79.02 path=u_impl/inst_axi4_interconnect/counter_wrequests_reg[0]/C -> u_impl/mriscvcore_inst/REG_FILE_inst/MEM_FILE/ram_reg/ADDRARDADDR[5]
synth: half paths=435 worst_slack=2.949 T_min=14.102 Fmax=70.91 path=u_impl/mriscvcore_inst/REG_FILE_inst/MEM_FILE/ram_reg/CLKARDCLK -> u_impl/inst_AXI_SP32B1024/A_reg[9]/D
route: full paths=3631 worst_slack=6.162 T_min=13.838 Fmax=72.26 path=u_impl/inst_axi4_interconnect/counter_wrequests_reg[0]/C -> u_impl/mriscvcore_inst/REG_FILE_inst/MEM_FILE/ram_reg/ADDRARDADDR[8]
route: half paths=435 worst_slack=1.382 T_min=17.236 Fmax=58.02 path=u_impl/inst_axi4_interconnect/counter_wrequests_reg[0]/C -> u_impl/inst_AXI_SP32B1024/DP_reg[16]/CE
