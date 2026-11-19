set_param general.maxThreads 8
set fp [open "/home/adhitiya/template_thesis_latex_dteti/vivado_board_20261105_165100/tri/files.txt"]; set files [split [string trim [read $fp]] "\n"]; close $fp
read_verilog $files
read_xdc "/home/adhitiya/template_thesis_latex_dteti/vivado_board_20261105_165100/src/tri/basys3_spi.xdc"
synth_design -top basys3_top -part xc7a35tcpg236-1
# clock core = divcnt (toggle-FF dari clk100) -> 50 MHz
create_generated_clock -name clk_core -source [get_ports clk100] -divide_by 2 [get_pins divcnt_reg/Q]
set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]
report_utilization -file "/home/adhitiya/template_thesis_latex_dteti/vivado_board_20261105_165100/tri/util_synth.txt"
opt_design
place_design
route_design
report_utilization -file "/home/adhitiya/template_thesis_latex_dteti/vivado_board_20261105_165100/tri/util_route.txt"
report_utilization -hierarchical -file "/home/adhitiya/template_thesis_latex_dteti/vivado_board_20261105_165100/tri/util_hier.txt"
report_timing_summary -max_paths 10 -report_unconstrained -file "/home/adhitiya/template_thesis_latex_dteti/vivado_board_20261105_165100/tri/timing.txt"
report_clocks -file "/home/adhitiya/template_thesis_latex_dteti/vivado_board_20261105_165100/tri/clocks.txt"
report_drc -file "/home/adhitiya/template_thesis_latex_dteti/vivado_board_20261105_165100/tri/drc.txt"
write_checkpoint -force "/home/adhitiya/template_thesis_latex_dteti/vivado_board_20261105_165100/tri/routed.dcp"
write_bitstream -force "/home/adhitiya/template_thesis_latex_dteti/vivado_board_20261105_165100/vivado_tri.bit"
