# Uji one-hot jalur write-back mriscvcore (G6)

- Tanggal: 2026-11-02 14:54
- Icarus Verilog version 12.0 (stable) ()
- Repo: `/home/adhitiya/mriscv-spi` (commit 6945684, ada perubahan belum di-commit)
- Lama eksekusi per firmware: 20 ms waktu simulasi (clock core 50 MHz), SW=0xA5, MARCH=rv32i

| Firmware | Word | Write-back | (rd != x0) | >1 gate aktif | >1 rd_* bukan nol | Tanpa gate | ALU | MULT | UTIL | MEM | IRQ | Trap | LED |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| `mul_test` | 526 | 74832 | 53766 | 0 | 0 | 0 | 47825 | 200 | 21163 | 5644 | 0 | 0 | 0x00 |
| `gpio_bank_test` | 49 | 69183 | 68577 | 0 | 0 | 0 | 62504 | 0 | 609 | 6070 | 0 | 0 | 0xa5 |
| `i2c_test` | 109 | 64842 | 63569 | 0 | 0 | 0 | 63159 | 0 | 1315 | 368 | 0 | 0 | 0xee |
| `uart_stress` | 80 | 59139 | 58716 | 0 | 0 | 0 | 29292 | 0 | 883 | 28964 | 0 | 0 | 0x02 |
| `ledshow` | 51 | 78941 | 52651 | 0 | 0 | 0 | 52647 | 0 | 26293 | 1 | 0 | 0 | 0x70 |

**Total:** 346937 write-back, 0 kali lebih dari satu gate aktif, 0 kali lebih dari satu rd_* bukan nol.

## Cara membaca

- **Asumsi one-hot terpenuhi** bila kolom ">1 gate aktif" dan ">1 rd_* bukan nol" bernilai 0 untuk semua firmware.
- ">1 gate aktif" tetapi ">1 rd_* bukan nol" = 0: dua unit meloloskan data bersamaan, tetapi salah satunya kebetulan bernilai 0 sehingga hasil OR tetap benar. Tetap dicatat sebagai pelanggaran asumsi.
- ">1 rd_* bukan nol" > 0: nilai yang ditulis ke register salah. Detail (pc, inst, nilai tiap unit) ada di `run_<fw>/sim.log`, baris `PELANGGARAN`.
- "Tanpa gate": write-back saat tidak ada satu pun gate aktif, sehingga register diisi 0. Seharusnya 0; bila tidak, cek `sim.log`. (Hasil instruksi yang sah bernilai 0 tidak masuk kolom ini, karena yang dihitung gate, bukan data.)
- Kolom ALU/MULT/UTIL/MEM/IRQ: jumlah write-back yang dilayani tiap unit (hanya kasus satu gate). IRQ harus 0.
- Trap = 0 dan output UART yang wajar menandakan firmware berjalan normal. `mul_test`: LED = jumlah vektor gagal (harus 0x00), output UART di `run_mul_test/uart.txt`.
- Batasan: hanya mencakup instruksi yang benar-benar dieksekusi firmware uji (bukti empiris, bukan bukti formal).

## Output UART per firmware

### mul_test
```
MUL TEST: 000000C8/000000C8 operasi LULUS

```

### gpio_bank_test
```

```

### i2c_test
```

```

### uart_stress
```
#00000000 The quick brown fox jumps over the lazy dog 0123456789
#00000001 The quick brown fox jumps over the lazy dog 0123456789
#00000002 The quick brown fox jumps over the lazy dog 0123456789
#00000003 The quick brown fox
```

### ledshow
```

```
