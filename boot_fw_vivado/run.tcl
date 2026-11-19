set_param general.maxThreads 8
set fp [open "/home/adhitiya/template_thesis_latex_dteti/boot_fw_vivado/files.txt"]; set files [split [string trim [read $fp]] "\n"]; close $fp
read_verilog $files
read_xdc "/home/adhitiya/template_thesis_latex_dteti/boot_fw_20261113_190418/encoder_oled/rtl/basys3_spi.xdc"
synth_design -top basys3_top -part xc7a35tcpg236-1
create_generated_clock -name clk_core -source [get_ports clk100] -divide_by 2 [get_pins divcnt_reg/Q]
set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]
opt_design
place_design
route_design
report_timing_summary -max_paths 10 -file "/home/adhitiya/template_thesis_latex_dteti/boot_fw_vivado/timing.txt"
report_utilization -file "/home/adhitiya/template_thesis_latex_dteti/boot_fw_vivado/util.txt"
write_bitstream -force "/home/adhitiya/template_thesis_latex_dteti/boot_fw_vivado/vivado_boot_encoder_oled.bit"
