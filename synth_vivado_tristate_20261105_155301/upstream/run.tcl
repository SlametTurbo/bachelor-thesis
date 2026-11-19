set src "/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/upstream"
foreach f {mriscvcore.v ALU/ALU.v DECO_INSTR/DECO_INSTR.v FSM/FSM.v IRQ/IRQ.v
       MEMORY_INTERFACE/MEMORY_INTERFACE.v MULT/MULT.v REG_FILE/REG_FILE.v
       UTILITIES/UTILITY.v} { read_verilog $src/$f }
synth_design -top mriscvcore -part xc7a35tcpg236-1 -mode out_of_context -flatten_hierarchy rebuilt
report_utilization -file /home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/upstream/util_synth.txt
report_drc -file /home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/upstream/drc_synth.txt
if {[catch {opt_design} msg]} { puts "OPT_DESIGN_GAGAL: $msg" } else { report_utilization -file /home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/upstream/util_opt.txt }
