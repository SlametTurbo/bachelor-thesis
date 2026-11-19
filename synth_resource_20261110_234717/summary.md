# Resource utilization per modul (Yosys synth_xilinx)

- Yosys: Yosys 0.38 (git sha1 543faed9c, gcc 9.4.0-1ubuntu1~20.04.2 -fPIC -Os)
- Repo: `/home/adhitiya/mriscv-spi` (commit e4883e0)
- Opsi: `synth_xilinx -flatten -abc9 -arch xc7`, blok terpilih dengan `keep_hierarchy`

## Blok SoC (`basys3_top`)

| Modul | Instansi | LUT | FF | CARRY4 | LUTRAM | BRAM | DSP |
|---|---:|---:|---:|---:|---:|---:|---:|
| `mriscvcore` | 1 | 1950 | 1002 | 207 | 8 | 0 | 0 |
| `axi4_interconnect` | 1 | 1386 | 76 | 0 | 0 | 0 | 0 |
| `uart` | 1 | 157 | 161 | 19 | 0 | 0 | 0 |
| `i2c_master` | 1 | 122 | 100 | 10 | 0 | 0 | 0 |
| `completogpio` | 2 | 116 | 102 | 0 | 0 | 0 | 0 |
| `AXI_SP32B1024` | 1 | 51 | 53 | 0 | 0 | 0 | 0 |
| `spi_axi_slave` | 1 | 42 | 42 | 2 | 0 | 0 | 0 |
| `DAC_interface_AXI` | 1 | 34 | 22 | 2 | 0 | 0 | 0 |
| `basys3_top (top dan logika integrasi)` | 1 | 33 | 60 | 10 | 1 | 0 | 0 |
| `spi_axi_master` | 1 | 23 | 153 | 2 | 0 | 0 | 0 |
| `ADC_interface_AXI` | 1 | 13 | 16 | 0 | 0 | 0 | 0 |
| `SP32B1024` | 1 | 2 | 0 | 0 | 0 | 16 | 0 |
| **Total** | | **3929** | **1787** | **252** | **9** | **16** | **0** |

## Submodul `mriscvcore` (standalone, `-noiopad`)

| Modul | Instansi | LUT | FF | CARRY4 | LUTRAM | BRAM | DSP |
|---|---:|---:|---:|---:|---:|---:|---:|
| `MULT` | 1 | 779 | 248 | 103 | 0 | 0 | 0 |
| `ALU` | 1 | 505 | 302 | 25 | 0 | 0 | 0 |
| `UTILITY` | 1 | 385 | 256 | 80 | 0 | 0 | 0 |
| `IRQ` | 1 | 312 | 425 | 32 | 0 | 0 | 0 |
| `DECO_INSTR` | 1 | 191 | 44 | 0 | 0 | 0 | 0 |
| `MEMORY_INTERFACE` | 1 | 187 | 75 | 8 | 0 | 0 | 0 |
| `mriscvcore (logika di luar submodul)` | 1 | 38 | 0 | 0 | 0 | 0 | 0 |
| `FSM` | 1 | 32 | 14 | 0 | 0 | 0 | 0 |
| `REG_FILE` | 1 | 8 | 64 | 0 | 8 | 0 | 0 |
| **Total** | | **2437** | **1428** | **248** | **8** | **0** | **0** |

## Selisih terhadap sintesis flat

| | LUT | FF | CARRY4 | LUTRAM | BRAM | DSP |
|---|---:|---:|---:|---:|---:|---:|
| Flat `basys3_top` | 2739 | 1655 | 252 | 9 | 16 | 0 |
| Total dengan hierarki | 3929 | 1787 | 252 | 9 | 16 | 0 |
| Selisih | +1190 | +132 | +0 | +0 | +0 | +0 |

Selisih muncul karena `keep_hierarchy` mencegah optimasi lintas batas modul, misalnya input yang terikat konstan atau output yang tidak terpakai. Angka per modul menunjukkan proporsi antarblok dan tidak menggantikan angka desain akhir.
