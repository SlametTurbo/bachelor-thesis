set_param general.maxThreads 8
# Fmax per jalur: requirement 20 ns (siklus penuh) -> T >= 20 - slack;
# requirement 10 ns (rise->fall / fall->rise, FF negedge) -> T/2 >= 10 - slack -> T >= 20 - 2*slack
proc fmax_report {fn} {
    set f [open $fn w]
    set best(full) 0.0; set best(half) 0.0; set wp(full) "-"; set wp(half) "-"; set ws(full) "-"; set ws(half) "-"
    set n(full) 0; set n(half) 0
    foreach p [get_timing_paths -setup -max_paths 20000 -nworst 1 -group clk_core] {
        set s [get_property SLACK $p]; set r [get_property REQUIREMENT $p]
        if {$r > 15.0} { set k full; set need [expr {20.0 - $s}] } else { set k half; set need [expr {20.0 - 2.0*$s}] }
        incr n($k)
        if {$need > $best($k)} { set best($k) $need; set ws($k) $s; set wp($k) "[get_property STARTPOINT_PIN $p] -> [get_property ENDPOINT_PIN $p]" }
    }
    foreach k {full half} {
        if {$best($k) > 0} { set fm [format %.2f [expr {1000.0/$best($k)}]] } else { set fm "-" }
        puts $f "$k paths=$n($k) worst_slack=$ws($k) T_min=[format %.3f $best($k)] Fmax=$fm path=$wp($k)"
    }
    close $f
}
set fp [open "/home/adhitiya/template_thesis_latex_dteti/vivado_perbandingan_20261115_160137/files.txt"]; set files [split [string trim [read $fp]] "\n"]; close $fp
read_verilog $files
read_xdc "/home/adhitiya/template_thesis_latex_dteti/vivado_perbandingan_20261115_160137/src/basys3_spi.xdc"
synth_design -top basys3_top -part xc7a35tcpg236-1
create_generated_clock -name clk_core -source [get_ports clk100] -divide_by 2 [get_pins divcnt_reg/Q]
set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]
report_utilization -file "/home/adhitiya/template_thesis_latex_dteti/vivado_perbandingan_20261115_160137/util_synth.txt"
report_timing_summary -max_paths 10 -report_unconstrained -file "/home/adhitiya/template_thesis_latex_dteti/vivado_perbandingan_20261115_160137/timing_synth.txt"
report_power -file "/home/adhitiya/template_thesis_latex_dteti/vivado_perbandingan_20261115_160137/power_synth.txt"
fmax_report "/home/adhitiya/template_thesis_latex_dteti/vivado_perbandingan_20261115_160137/fmax_synth.txt"
opt_design
place_design
route_design
report_utilization -file "/home/adhitiya/template_thesis_latex_dteti/vivado_perbandingan_20261115_160137/util_route.txt"
report_utilization -hierarchical -file "/home/adhitiya/template_thesis_latex_dteti/vivado_perbandingan_20261115_160137/util_hier.txt"
report_timing_summary -max_paths 10 -report_unconstrained -file "/home/adhitiya/template_thesis_latex_dteti/vivado_perbandingan_20261115_160137/timing_route.txt"
report_power -file "/home/adhitiya/template_thesis_latex_dteti/vivado_perbandingan_20261115_160137/power_route.txt"
fmax_report "/home/adhitiya/template_thesis_latex_dteti/vivado_perbandingan_20261115_160137/fmax_route.txt"
report_power -hierarchical_depth 4 -file "/home/adhitiya/template_thesis_latex_dteti/vivado_perbandingan_20261115_160137/power_hier.txt"
report_clocks -file "/home/adhitiya/template_thesis_latex_dteti/vivado_perbandingan_20261115_160137/clocks.txt"
write_checkpoint -force "/home/adhitiya/template_thesis_latex_dteti/vivado_perbandingan_20261115_160137/routed.dcp"
