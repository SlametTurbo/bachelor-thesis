# Percobaan Board Vivado: rd Tri-state vs OR (2026-11-05 16:54:01)

RTL: /home/adhitiya/mriscv-spi (e4883e0 Minor changes). Vivado: vivado v2025.1 (64-bit). Part: xc7a35tcpg236-1.

| Varian | Bitstream | Slice LUT | FF | BRAM tile | DSP | WNS (ns) | WHS (ns) | Tricell→logic | CRITICAL WARNING | ERROR |
|---|---|---|---|---|---|---|---|---|---|---|
| ctrl | vivado_ctrl.bit | 2378 | 1559 | 17 | 0 | 1.382 | 0.040 | 0 | 0 | 0 |
| tri | vivado_tri.bit | 2417 | 1559 | 17 | 0 | 1.128 | 0.118 | 0 | 0 | 0 |

## ctrl: CRITICAL WARNING / ERROR (dikelompokkan)
```
```
Timing: All user specified timing constraints are met.

## tri: CRITICAL WARNING / ERROR (dikelompokkan)
```
```
Timing: All user specified timing constraints are met.

## Prosedur uji board (isi kolom Hasil)

Kabel: Basys3 via USB (JTAG + UART), Cheetah ke Pmod SPI seperti biasa. Terminal serial 115200 8N1.
Jalankan dulu varian **ctrl** (harus semuanya lulus, membuktikan alur Vivado + board benar), baru **tri**.

```bash
openFPGALoader -b basys3 /home/adhitiya/template_thesis_latex_dteti/vivado_board_20261105_165100/vivado_<ctrl|tri>.bit
python3 /home/adhitiya/mriscv-spi/tools/cheetah_mriscv.py --bitrate 100 upload /home/adhitiya/template_thesis_latex_dteti/vivado_board_20261105_165100/fw/test_tristate.bin   # 1
make -C /home/adhitiya/mriscv-spi prog FW=ledshow                                                      # 2
make -C /home/adhitiya/mriscv-spi prog FW=mul_test                                                     # 3 (baca UART)
make -C /home/adhitiya/mriscv-spi prog FW=uart_stress                                                  # 4 (UART, ~20 s)
```

| # | Firmware | Harapan bila rd utuh | Harapan bila rd = 0 (seperti Yosys) | Hasil ctrl | Hasil tri |
|---|---|---|---|---|---|
| 1 | test_tristate | LED = 10101010, LD15 mati | LED mati semua | | |
| 2 | ledshow | pola LED berjalan | LED mati / diam | | |
| 3 | mul_test | UART "MUL TEST: ... LULUS", 200/200 | tidak ada output UART | | |
| 4 | uart_stress | baris counter mengalir tanpa corrupt | tidak ada output UART | | |

Catat juga: LD15 (trap) menyala atau tidak, dan foto/screenshot untuk naskah.
