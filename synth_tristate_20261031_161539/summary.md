# Uji tri-state jalur write-back mriscvcore (Yosys synth_xilinx)

- Tanggal: 2026-10-31 16:16
- Yosys: Yosys 0.38 (git sha1 543faed9c, gcc 9.4.0-1ubuntu1~20.04.2 -fPIC -Os)
- Opsi: `synth_xilinx -flatten -abc9 -arch xc7 -top mriscvcore`
- Repo: `/home/adhitiya/mriscv-spi` (commit 6945684)

| Varian | Sintesis | Sel tri-state tersisa | Warning multi-driver/konflik | Warning undriven | Masalah `check` | LUT | FF |
|---|---|---:|---:|---:|---:|---:|---:|
| `lokal` | OK | 0 | 0 | 0 | 0 | 1983 | 1002 |
| `lokal_tri` | OK | 0 | 64 | 0 | 0 | 546 | 268 |
| `upstream` | OK | 0 | 64 | 0 | 0 | 543 | 268 |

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
      1     0: $flatten\MULT_inst.\u1.$eq$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal/MULT/MULT.v:40$241_Y
      1     0: $flatten\MULT_inst.\u3.$eq$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal/MULT/MULT.v:40$1492_Y
      1     0: $flatten\MULT_inst.\u5.$eq$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal/MULT/MULT.v:40$241_Y
      1       0: 2'00 -> 2'00 -> 2'00: $flatten\MEMORY_INTERFACE_inst.$shl$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal/MEMORY_INTERFACE/MEMORY_INTERFACE.v:238$224_Y
      1     1: $flatten\FSM_inst.$logic_and$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal/FSM/FSM.v:128$117_Y
      1     1: $flatten\MULT_inst.\u1.$eq$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal/MULT/MULT.v:41$242_Y
      1     1: $flatten\MULT_inst.\u3.$eq$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal/MULT/MULT.v:41$1493_Y
      1     1: $flatten\MULT_inst.\u5.$eq$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal/MULT/MULT.v:41$242_Y
      1    10: $flatten\MEMORY_INTERFACE_inst.$logic_and$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal/MEMORY_INTERFACE/MEMORY_INTERFACE.v:130$198_Y
      1 10.6. Executing TRIBUF pass.
      1    11: $flatten\MEMORY_INTERFACE_inst.$logic_and$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal/MEMORY_INTERFACE/MEMORY_INTERFACE.v:106$196_Y
      1    12: $flatten\MEMORY_INTERFACE_inst.$logic_and$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal/MEMORY_INTERFACE/MEMORY_INTERFACE.v:103$194_Y
      1       1: 2'01 -> 2'01 -> 2'01: $flatten\MEMORY_INTERFACE_inst.$ternary$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal/MEMORY_INTERFACE/MEMORY_INTERFACE.v:233$223_Y
      1      1/3: $1$memwr$\ram$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal/REG_FILE/REG_FILE.v:32$299_EN[31:0]$306
      1    13: $flatten\MEMORY_INTERFACE_inst.$logic_and$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal/MEMORY_INTERFACE/MEMORY_INTERFACE.v:90$186_Y
      1    14: $flatten\MEMORY_INTERFACE_inst.$logic_and$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal/MEMORY_INTERFACE/MEMORY_INTERFACE.v:86$183_Y
      1    15: $flatten\MEMORY_INTERFACE_inst.$logic_and$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal/MEMORY_INTERFACE/MEMORY_INTERFACE.v:79$177_Y
      1 1. Executing Verilog-2005 frontend: /home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal/mriscvcore.v
      1     2: $flatten\FSM_inst.$logic_and$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal/FSM/FSM.v:125$116_Y
      1     2: $flatten\MULT_inst.$eq$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal/MULT/MULT.v:227$283_Y
```

### lokal_tri
```
      1     0: $flatten\MULT_inst.\u1.$eq$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal_tri/MULT/MULT.v:40$237_Y
      1     0: $flatten\MULT_inst.\u3.$eq$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal_tri/MULT/MULT.v:40$1488_Y
      1     0: $flatten\MULT_inst.\u5.$eq$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal_tri/MULT/MULT.v:40$237_Y
      1       0: 2'00 -> 2'00 -> 2'00: $flatten\MEMORY_INTERFACE_inst.$shl$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal_tri/MEMORY_INTERFACE/MEMORY_INTERFACE.v:238$220_Y
      1     1: $flatten\FSM_inst.$logic_and$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal_tri/FSM/FSM.v:128$113_Y
      1     1: $flatten\MULT_inst.\u1.$eq$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal_tri/MULT/MULT.v:41$238_Y
      1     1: $flatten\MULT_inst.\u3.$eq$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal_tri/MULT/MULT.v:41$1489_Y
      1     1: $flatten\MULT_inst.\u5.$eq$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal_tri/MULT/MULT.v:41$238_Y
      1    10: $flatten\MEMORY_INTERFACE_inst.$logic_and$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal_tri/MEMORY_INTERFACE/MEMORY_INTERFACE.v:130$194_Y
      1 10.6. Executing TRIBUF pass.
      1    11: $flatten\MEMORY_INTERFACE_inst.$logic_and$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal_tri/MEMORY_INTERFACE/MEMORY_INTERFACE.v:106$192_Y
      1    12: $flatten\MEMORY_INTERFACE_inst.$logic_and$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal_tri/MEMORY_INTERFACE/MEMORY_INTERFACE.v:103$190_Y
      1       1: 2'01 -> 2'01 -> 2'01: $flatten\MEMORY_INTERFACE_inst.$ternary$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal_tri/MEMORY_INTERFACE/MEMORY_INTERFACE.v:233$219_Y
      1      1/3: $1$memwr$\ram$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal_tri/REG_FILE/REG_FILE.v:32$295_EN[31:0]$302
      1    13: $flatten\MEMORY_INTERFACE_inst.$logic_and$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal_tri/MEMORY_INTERFACE/MEMORY_INTERFACE.v:90$182_Y
      1    14: $flatten\MEMORY_INTERFACE_inst.$logic_and$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal_tri/MEMORY_INTERFACE/MEMORY_INTERFACE.v:86$179_Y
      1    15: $flatten\MEMORY_INTERFACE_inst.$logic_and$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal_tri/MEMORY_INTERFACE/MEMORY_INTERFACE.v:79$173_Y
      1 1. Executing Verilog-2005 frontend: /home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal_tri/mriscvcore.v
      1     2: $flatten\FSM_inst.$logic_and$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal_tri/FSM/FSM.v:125$112_Y
      1     2: $flatten\MULT_inst.$eq$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/lokal_tri/MULT/MULT.v:227$279_Y
```

### upstream
```
      1     0: $flatten\MULT_inst.\u1.$eq$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/upstream/MULT/MULT.v:40$237_Y
      1     0: $flatten\MULT_inst.\u3.$eq$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/upstream/MULT/MULT.v:40$1488_Y
      1     0: $flatten\MULT_inst.\u5.$eq$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/upstream/MULT/MULT.v:40$237_Y
      1       0: 2'00 -> 2'00 -> 2'00: $flatten\MEMORY_INTERFACE_inst.$shl$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/upstream/MEMORY_INTERFACE/MEMORY_INTERFACE.v:238$220_Y
      1     1: $flatten\FSM_inst.$logic_and$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/upstream/FSM/FSM.v:128$113_Y
      1     1: $flatten\MULT_inst.\u1.$eq$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/upstream/MULT/MULT.v:41$238_Y
      1     1: $flatten\MULT_inst.\u3.$eq$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/upstream/MULT/MULT.v:41$1489_Y
      1     1: $flatten\MULT_inst.\u5.$eq$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/upstream/MULT/MULT.v:41$238_Y
      1    10: $flatten\MEMORY_INTERFACE_inst.$logic_and$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/upstream/MEMORY_INTERFACE/MEMORY_INTERFACE.v:130$194_Y
      1 10.6. Executing TRIBUF pass.
      1    11: $flatten\MEMORY_INTERFACE_inst.$logic_and$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/upstream/MEMORY_INTERFACE/MEMORY_INTERFACE.v:106$192_Y
      1    12: $flatten\MEMORY_INTERFACE_inst.$logic_and$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/upstream/MEMORY_INTERFACE/MEMORY_INTERFACE.v:103$190_Y
      1       1: 2'01 -> 2'01 -> 2'01: $flatten\MEMORY_INTERFACE_inst.$ternary$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/upstream/MEMORY_INTERFACE/MEMORY_INTERFACE.v:233$219_Y
      1      1/3: $1$memwr$\ram$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/upstream/REG_FILE/REG_FILE.v:32$295_EN[31:0]$302
      1    13: $flatten\MEMORY_INTERFACE_inst.$logic_and$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/upstream/MEMORY_INTERFACE/MEMORY_INTERFACE.v:90$182_Y
      1    14: $flatten\MEMORY_INTERFACE_inst.$logic_and$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/upstream/MEMORY_INTERFACE/MEMORY_INTERFACE.v:86$179_Y
      1    15: $flatten\MEMORY_INTERFACE_inst.$logic_and$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/upstream/MEMORY_INTERFACE/MEMORY_INTERFACE.v:79$173_Y
      1 1. Executing Verilog-2005 frontend: /home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/upstream/mriscvcore.v
      1     2: $flatten\FSM_inst.$logic_and$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/upstream/FSM/FSM.v:125$112_Y
      1     2: $flatten\MULT_inst.$eq$/home/adhitiya/template_thesis_latex_dteti/synth_tristate_20261031_161539/src/upstream/MULT/MULT.v:227$279_Y
```

File: `lokal_vs_lokal_tri.diff` (bukti varian 2 hanya mengubah jalur rd),
`upstream_vs_lokal.diff`, `<varian>.log`, `<varian>_stat.txt`, `<varian>_check.txt`.
