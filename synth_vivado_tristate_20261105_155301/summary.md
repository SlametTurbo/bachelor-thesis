# Vivado vs tri-state mriscvcore (2026-11-05 15:54:45)

| Varian | LUT synth | FF synth | LUT opt | FF opt |
|---|---|---|---|---|
| lokal | 1728 | 898 | 1728 | 898 |
| upstream | 1720 | 898 | 1720 | 898 |

## Pesan relevan: lokal
```
      1 25 Infos, 2 Warnings, 0 Critical Warnings and 0 Errors encountered.
      1 79 Infos, 43 Warnings, 0 Critical Warnings and 0 Errors encountered.
      1 # Command line       : vivado -mode batch -nojournal -log /home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/lokal/vivado.log -source /home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/lokal/run.tcl
      1 Command: report_drc -file /home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/lokal/drc_synth.txt
      1 # Current directory  : /home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/lokal
      1 # if {[catch {opt_design} msg]} { puts "OPT_DESIGN_GAGAL: $msg" } else { report_utilization -file /home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/lokal/util_opt.txt }
      1 INFO: [Project 1-461] DRC finished with 0 Errors
      1 INFO: [Synth 8-11241] undeclared symbol 'done_exec', assumed default net type 'wire' [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/lokal/mriscvcore.v:225]
      1 INFO: [Synth 8-11241] undeclared symbol 'enable_exec', assumed default net type 'wire' [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/lokal/mriscvcore.v:233]
      1 INFO: [Synth 8-11241] undeclared symbol 'enable_exec_mem', assumed default net type 'wire' [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/lokal/mriscvcore.v:234]
      1 INFO: [Synth 8-11241] undeclared symbol 'enable_pc', assumed default net type 'wire' [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/lokal/mriscvcore.v:206]
      1 INFO: [Synth 8-11241] undeclared symbol 'rdw_rsrn', assumed default net type 'wire' [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/lokal/mriscvcore.v:132]
      1 INFO: [Synth 8-155] case statement is not full and has no default [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/lokal/DECO_INSTR/DECO_INSTR.v:28]
      1 INFO: [Synth 8-155] case statement is not full and has no default [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/lokal/FSM/FSM.v:77]
      1 INFO: [Synth 8-155] case statement is not full and has no default [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/lokal/MEMORY_INTERFACE/MEMORY_INTERFACE.v:225]
      1 INFO: [Synth 8-155] case statement is not full and has no default [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/lokal/MEMORY_INTERFACE/MEMORY_INTERFACE.v:256]
      1 INFO: [Synth 8-6155] done synthesizing module 'Alg_Booth' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/lokal/MULT/MULT.v:47]
      1 INFO: [Synth 8-6155] done synthesizing module 'Alg_Booth__parameterized0' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/lokal/MULT/MULT.v:47]
      1 INFO: [Synth 8-6155] done synthesizing module 'ALU' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/lokal/ALU/ALU.v:3]
      1 INFO: [Synth 8-6155] done synthesizing module 'ALU_add' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/lokal/ALU/ALU.v:387]
      1 INFO: [Synth 8-6155] done synthesizing module 'ALU_and' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/lokal/ALU/ALU.v:450]
      1 INFO: [Synth 8-6155] done synthesizing module 'ALU_beq' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/lokal/ALU/ALU.v:543]
      1 INFO: [Synth 8-6155] done synthesizing module 'ALU_blt' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/lokal/ALU/ALU.v:561]
      1 INFO: [Synth 8-6155] done synthesizing module 'ALU_bltu' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/lokal/ALU/ALU.v:579]
      1 INFO: [Synth 8-6155] done synthesizing module 'ALU_or' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/lokal/ALU/ALU.v:512]
      1 INFO: [Synth 8-6155] done synthesizing module 'ALU_sub' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/lokal/ALU/ALU.v:419]
      1 INFO: [Synth 8-6155] done synthesizing module 'ALU_sXXx' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/lokal/ALU/ALU.v:597]
      1 INFO: [Synth 8-6155] done synthesizing module 'ALU_xor' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/lokal/ALU/ALU.v:481]
      1 INFO: [Synth 8-6155] done synthesizing module 'Count' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/lokal/IRQ/IRQ.v:41]
      1 INFO: [Synth 8-6155] done synthesizing module 'DECO_INSTR' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/lokal/DECO_INSTR/DECO_INSTR.v:3]
      1 INFO: [Synth 8-6155] done synthesizing module 'divM' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/lokal/IRQ/IRQ.v:3]
      1 INFO: [Synth 8-6155] done synthesizing module 'FSM' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/lokal/FSM/FSM.v:3]
      1 INFO: [Synth 8-6155] done synthesizing module 'FSM_Booth' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/lokal/MULT/MULT.v:3]
      1 INFO: [Synth 8-6155] done synthesizing module 'FSM_Booth__parameterized0' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/lokal/MULT/MULT.v:3]
      1 INFO: [Synth 8-6155] done synthesizing module 'IRQ' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/lokal/IRQ/IRQ.v:114]
      1 INFO: [Synth 8-6155] done synthesizing module 'MEMORY_INTERFACE' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/lokal/MEMORY_INTERFACE/MEMORY_INTERFACE.v:3]
      1 INFO: [Synth 8-6155] done synthesizing module 'mriscvcore' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/lokal/mriscvcore.v:10]
      1 INFO: [Synth 8-6155] done synthesizing module 'MULT' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/lokal/MULT/MULT.v:105]
      1 INFO: [Synth 8-6155] done synthesizing module 'REG_FILE' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/lokal/REG_FILE/REG_FILE.v:40]
      1 INFO: [Synth 8-6155] done synthesizing module 'true_dpram_sclk' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/lokal/REG_FILE/REG_FILE.v:17]
```

## Pesan relevan: upstream
```
      1 25 Infos, 2 Warnings, 0 Critical Warnings and 0 Errors encountered.
      1 79 Infos, 43 Warnings, 32 Critical Warnings and 0 Errors encountered.
      1 # Command line       : vivado -mode batch -nojournal -log /home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/upstream/vivado.log -source /home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/upstream/run.tcl
      1 Command: report_drc -file /home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/upstream/drc_synth.txt
      1 # Current directory  : /home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/upstream
      1 # if {[catch {opt_design} msg]} { puts "OPT_DESIGN_GAGAL: $msg" } else { report_utilization -file /home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/upstream/util_opt.txt }
      1 INFO: [Project 1-461] DRC finished with 0 Errors
      1 INFO: [Synth 8-11241] undeclared symbol 'done_exec', assumed default net type 'wire' [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/upstream/mriscvcore.v:223]
      1 INFO: [Synth 8-11241] undeclared symbol 'enable_exec', assumed default net type 'wire' [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/upstream/mriscvcore.v:231]
      1 INFO: [Synth 8-11241] undeclared symbol 'enable_exec_mem', assumed default net type 'wire' [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/upstream/mriscvcore.v:232]
      1 INFO: [Synth 8-11241] undeclared symbol 'enable_pc', assumed default net type 'wire' [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/upstream/mriscvcore.v:204]
      1 INFO: [Synth 8-11241] undeclared symbol 'rdw_rsrn', assumed default net type 'wire' [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/upstream/mriscvcore.v:130]
      1 INFO: [Synth 8-155] case statement is not full and has no default [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/upstream/DECO_INSTR/DECO_INSTR.v:28]
      1 INFO: [Synth 8-155] case statement is not full and has no default [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/upstream/FSM/FSM.v:77]
      1 INFO: [Synth 8-155] case statement is not full and has no default [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/upstream/MEMORY_INTERFACE/MEMORY_INTERFACE.v:225]
      1 INFO: [Synth 8-155] case statement is not full and has no default [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/upstream/MEMORY_INTERFACE/MEMORY_INTERFACE.v:256]
      1 INFO: [Synth 8-6155] done synthesizing module 'Alg_Booth' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/upstream/MULT/MULT.v:47]
      1 INFO: [Synth 8-6155] done synthesizing module 'Alg_Booth__parameterized0' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/upstream/MULT/MULT.v:47]
      1 INFO: [Synth 8-6155] done synthesizing module 'ALU' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/upstream/ALU/ALU.v:3]
      1 INFO: [Synth 8-6155] done synthesizing module 'ALU_add' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/upstream/ALU/ALU.v:387]
      1 INFO: [Synth 8-6155] done synthesizing module 'ALU_and' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/upstream/ALU/ALU.v:450]
      1 INFO: [Synth 8-6155] done synthesizing module 'ALU_beq' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/upstream/ALU/ALU.v:543]
      1 INFO: [Synth 8-6155] done synthesizing module 'ALU_blt' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/upstream/ALU/ALU.v:561]
      1 INFO: [Synth 8-6155] done synthesizing module 'ALU_bltu' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/upstream/ALU/ALU.v:579]
      1 INFO: [Synth 8-6155] done synthesizing module 'ALU_or' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/upstream/ALU/ALU.v:512]
      1 INFO: [Synth 8-6155] done synthesizing module 'ALU_sub' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/upstream/ALU/ALU.v:419]
      1 INFO: [Synth 8-6155] done synthesizing module 'ALU_sXXx' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/upstream/ALU/ALU.v:597]
      1 INFO: [Synth 8-6155] done synthesizing module 'ALU_xor' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/upstream/ALU/ALU.v:481]
      1 INFO: [Synth 8-6155] done synthesizing module 'Count' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/upstream/IRQ/IRQ.v:41]
      1 INFO: [Synth 8-6155] done synthesizing module 'DECO_INSTR' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/upstream/DECO_INSTR/DECO_INSTR.v:3]
      1 INFO: [Synth 8-6155] done synthesizing module 'divM' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/upstream/IRQ/IRQ.v:3]
      1 INFO: [Synth 8-6155] done synthesizing module 'FSM' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/upstream/FSM/FSM.v:3]
      1 INFO: [Synth 8-6155] done synthesizing module 'FSM_Booth' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/upstream/MULT/MULT.v:3]
      1 INFO: [Synth 8-6155] done synthesizing module 'FSM_Booth__parameterized0' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/upstream/MULT/MULT.v:3]
      1 INFO: [Synth 8-6155] done synthesizing module 'IRQ' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/upstream/IRQ/IRQ.v:114]
      1 INFO: [Synth 8-6155] done synthesizing module 'MEMORY_INTERFACE' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/upstream/MEMORY_INTERFACE/MEMORY_INTERFACE.v:3]
      1 INFO: [Synth 8-6155] done synthesizing module 'mriscvcore' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/upstream/mriscvcore.v:10]
      1 INFO: [Synth 8-6155] done synthesizing module 'MULT' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/upstream/MULT/MULT.v:105]
      1 INFO: [Synth 8-6155] done synthesizing module 'REG_FILE' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/upstream/REG_FILE/REG_FILE.v:40]
      1 INFO: [Synth 8-6155] done synthesizing module 'true_dpram_sclk' (0#1) [/home/adhitiya/template_thesis_latex_dteti/synth_vivado_tristate_20261105_155301/src/upstream/REG_FILE/REG_FILE.v:17]
```
