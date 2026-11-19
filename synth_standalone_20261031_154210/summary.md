# Hasil sintesis standalone periferal (Yosys synth_xilinx)

- Tanggal: 2026-10-31 15:42
- Yosys: Yosys 0.38 (git sha1 543faed9c, gcc 9.4.0-1ubuntu1~20.04.2 -fPIC -Os)
- Opsi: `synth_xilinx -flatten -abc9 -noiopad -arch xc7`
- Repo: `/home/adhitiya/mriscv-spi` (commit 6945684, ada perubahan belum di-commit)

| Modul | LUT (LUT1-6+INV) | FF | CARRY4 | MUXF7/8 | LUTRAM/SRL | BRAM |
|---|---:|---:|---:|---:|---:|---:|
| `uart` | 161 | 161 | 19 | 0 | 0 | 0 |
| `i2c_master` | 122 | 100 | 10 | 6 | 0 | 0 |
| desain penuh (`basys3_top`, dari synth_log_ram64_seed17.txt) | 2730 | 1655 | 252 | 0 | 9 | 16 |

Catatan: baris desain penuh berasal dari log sintesis yang sudah ada
(dengan IBUF/OBUF, tidak memakai -noiopad); angka LUT/FF tetap sebanding.
Rincian per jenis cell ada di `uart_stat.txt` dan `i2c_master_stat.txt`.
