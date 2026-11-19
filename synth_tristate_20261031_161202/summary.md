# Uji tri-state jalur write-back mriscvcore (Yosys synth_xilinx)

- Tanggal: 2026-10-31 16:12
- Yosys: Yosys 0.38 (git sha1 543faed9c, gcc 9.4.0-1ubuntu1~20.04.2 -fPIC -Os)
- Opsi: `synth_xilinx -flatten -abc9 -noiopad -arch xc7 -top mriscvcore`
- Repo: `/home/adhitiya/mriscv-spi` (commit 6945684)

| Varian | Sintesis | Sel tri-state tersisa | Warning multi-driver/konflik | Warning undriven | Masalah `check` | LUT | FF |
|---|---|---:|---:|---:|---:|---:|---:|
| `lokal` | OK | 0 | 0 | 0 | 0 | 1979 | 1002 |
| `lokal_tri` | GAGAL (rc=1) | - | 0 | 0 | - | - | - |
| `upstream` | GAGAL (rc=1) | - | 0 | 0 | - | - | - |

## Cara membaca

- **Yosys menangani tri-state** bila varian `lokal_tri` (dan `upstream`)
  sintesisnya OK, sel tri-state tersisa = 0, tanpa warning multi-driver,
  dan `check` 0 masalah. LUT/FF yang mirip dengan `lokal` menandakan
  Yosys menghasilkan struktur mux yang setara.
- **Yosys tidak menangani** bila ada sel tri-state tersisa, warning
  multi-driver/konflik, atau sintesis gagal.
- Uji ini hanya membuktikan hasil sintesis secara struktural. Kesetaraan
  fungsi perlu simulasi SoC (mis. testbench basys3_top_*) dengan core
  varian `lokal_tri`.

## Kutipan warning terkait tri-state/driver

### lokal
```
      1     0: $flatten\MULT_inst.\u1.$eq$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal/MULT/MULT.v:40$241_Y
      1     0: $flatten\MULT_inst.\u3.$eq$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal/MULT/MULT.v:40$1492_Y
      1     0: $flatten\MULT_inst.\u5.$eq$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal/MULT/MULT.v:40$241_Y
      1       0: 2'00 -> 2'00 -> 2'00: $flatten\MEMORY_INTERFACE_inst.$shl$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal/MEMORY_INTERFACE/MEMORY_INTERFACE.v:238$224_Y
      1     1: $flatten\FSM_inst.$logic_and$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal/FSM/FSM.v:128$117_Y
      1     1: $flatten\MULT_inst.\u1.$eq$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal/MULT/MULT.v:41$242_Y
      1     1: $flatten\MULT_inst.\u3.$eq$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal/MULT/MULT.v:41$1493_Y
      1     1: $flatten\MULT_inst.\u5.$eq$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal/MULT/MULT.v:41$242_Y
      1    10: $flatten\MEMORY_INTERFACE_inst.$logic_and$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal/MEMORY_INTERFACE/MEMORY_INTERFACE.v:130$198_Y
      1 10.6. Executing TRIBUF pass.
      1    11: $flatten\MEMORY_INTERFACE_inst.$logic_and$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal/MEMORY_INTERFACE/MEMORY_INTERFACE.v:106$196_Y
      1    12: $flatten\MEMORY_INTERFACE_inst.$logic_and$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal/MEMORY_INTERFACE/MEMORY_INTERFACE.v:103$194_Y
      1       1: 2'01 -> 2'01 -> 2'01: $flatten\MEMORY_INTERFACE_inst.$ternary$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal/MEMORY_INTERFACE/MEMORY_INTERFACE.v:233$223_Y
      1      1/3: $1$memwr$\ram$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal/REG_FILE/REG_FILE.v:32$299_EN[31:0]$306
      1    13: $flatten\MEMORY_INTERFACE_inst.$logic_and$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal/MEMORY_INTERFACE/MEMORY_INTERFACE.v:90$186_Y
      1    14: $flatten\MEMORY_INTERFACE_inst.$logic_and$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal/MEMORY_INTERFACE/MEMORY_INTERFACE.v:86$183_Y
      1    15: $flatten\MEMORY_INTERFACE_inst.$logic_and$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal/MEMORY_INTERFACE/MEMORY_INTERFACE.v:79$177_Y
      1 1. Executing Verilog-2005 frontend: /home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal/mriscvcore.v
      1     2: $flatten\FSM_inst.$logic_and$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal/FSM/FSM.v:125$116_Y
      1     2: $flatten\MULT_inst.$eq$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal/MULT/MULT.v:227$283_Y
```

### lokal_tri
```
      1 10.6. Executing TRIBUF pass.
      1      1/3: $1$memwr$\ram$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal_tri/REG_FILE/REG_FILE.v:32$295_EN[31:0]$302
      1 1. Executing Verilog-2005 frontend: /home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal_tri/mriscvcore.v
      1      2/3: $1$memwr$\ram$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal_tri/REG_FILE/REG_FILE.v:32$295_DATA[31:0]$301
      1 2. Executing Verilog-2005 frontend: /home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal_tri/ALU/ALU.v
      1      3/3: $1$memwr$\ram$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal_tri/REG_FILE/REG_FILE.v:32$295_ADDR[4:0]$300
      1 3. Executing Verilog-2005 frontend: /home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal_tri/DECO_INSTR/DECO_INSTR.v
      1 4. Executing Verilog-2005 frontend: /home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal_tri/FSM/FSM.v
      1 5. Executing Verilog-2005 frontend: /home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal_tri/IRQ/IRQ.v
      1 6. Executing Verilog-2005 frontend: /home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal_tri/MEMORY_INTERFACE/MEMORY_INTERFACE.v
      1 7. Executing Verilog-2005 frontend: /home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal_tri/MULT/MULT.v
      1 8. Executing Verilog-2005 frontend: /home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal_tri/REG_FILE/REG_FILE.v
      1 9. Executing Verilog-2005 frontend: /home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal_tri/UTILITIES/UTILITY.v
      1 Creating decoders for process `$paramod\Alg_Booth\SWORD=s32'00000000000000000000000000010010.$proc$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal_tri/MULT/MULT.v:64$1475'.
      1 Creating decoders for process `$paramod\ALU_add\REG_ALU=1'1\REG_OUT=1'1.$proc$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal_tri/ALU/ALU.v:403$1469'.
      1 Creating decoders for process `$paramod\ALU_and\REG_ALU=1'1\REG_OUT=1'1.$proc$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal_tri/ALU/ALU.v:466$1463'.
      1 Creating decoders for process `$paramod\ALU_beq\REG_ALU=1'1\REG_OUT=1'1.$proc$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal_tri/ALU/ALU.v:556$1455'.
      1 Creating decoders for process `$paramod\ALU_blt\REG_ALU=1'1\REG_OUT=1'1.$proc$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal_tri/ALU/ALU.v:574$1453'.
      1 Creating decoders for process `$paramod\ALU_bltu\REG_ALU=1'1\REG_OUT=1'1.$proc$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal_tri/ALU/ALU.v:592$1451'.
      1 Creating decoders for process `$paramod\ALU_or\REG_ALU=1'1\REG_OUT=1'1.$proc$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/lokal_tri/ALU/ALU.v:528$1457'.
```

### upstream
```
      1 10.6. Executing TRIBUF pass.
      1      1/3: $1$memwr$\ram$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/upstream/REG_FILE/REG_FILE.v:32$295_EN[31:0]$302
      1 1. Executing Verilog-2005 frontend: /home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/upstream/mriscvcore.v
      1      2/3: $1$memwr$\ram$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/upstream/REG_FILE/REG_FILE.v:32$295_DATA[31:0]$301
      1 2. Executing Verilog-2005 frontend: /home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/upstream/ALU/ALU.v
      1      3/3: $1$memwr$\ram$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/upstream/REG_FILE/REG_FILE.v:32$295_ADDR[4:0]$300
      1 3. Executing Verilog-2005 frontend: /home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/upstream/DECO_INSTR/DECO_INSTR.v
      1 4. Executing Verilog-2005 frontend: /home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/upstream/FSM/FSM.v
      1 5. Executing Verilog-2005 frontend: /home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/upstream/IRQ/IRQ.v
      1 6. Executing Verilog-2005 frontend: /home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/upstream/MEMORY_INTERFACE/MEMORY_INTERFACE.v
      1 7. Executing Verilog-2005 frontend: /home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/upstream/MULT/MULT.v
      1 8. Executing Verilog-2005 frontend: /home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/upstream/REG_FILE/REG_FILE.v
      1 9. Executing Verilog-2005 frontend: /home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/upstream/UTILITIES/UTILITY.v
      1 Creating decoders for process `$paramod\Alg_Booth\SWORD=s32'00000000000000000000000000010010.$proc$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/upstream/MULT/MULT.v:64$1475'.
      1 Creating decoders for process `$paramod\ALU_add\REG_ALU=1'1\REG_OUT=1'1.$proc$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/upstream/ALU/ALU.v:403$1469'.
      1 Creating decoders for process `$paramod\ALU_and\REG_ALU=1'1\REG_OUT=1'1.$proc$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/upstream/ALU/ALU.v:466$1463'.
      1 Creating decoders for process `$paramod\ALU_beq\REG_ALU=1'1\REG_OUT=1'1.$proc$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/upstream/ALU/ALU.v:556$1455'.
      1 Creating decoders for process `$paramod\ALU_blt\REG_ALU=1'1\REG_OUT=1'1.$proc$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/upstream/ALU/ALU.v:574$1453'.
      1 Creating decoders for process `$paramod\ALU_bltu\REG_ALU=1'1\REG_OUT=1'1.$proc$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/upstream/ALU/ALU.v:592$1451'.
      1 Creating decoders for process `$paramod\ALU_or\REG_ALU=1'1\REG_OUT=1'1.$proc$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161202/src/upstream/ALU/ALU.v:528$1457'.
```

File: `lokal_vs_lokal_tri.diff` (bukti varian 2 hanya mengubah jalur rd),
`upstream_vs_lokal.diff`, `<varian>.log`, `<varian>_stat.txt`, `<varian>_check.txt`.
