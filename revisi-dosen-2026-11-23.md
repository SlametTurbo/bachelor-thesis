# Revisi Dosen (Agus Bejo, D.Eng.) — diterima 2026-11-23

Syarat tanda tangan pendadaran: semua poin diperbaiki + lampiran **tabel revisi 3 kolom**
(No | Catatan dosen | Perbaikan beserta halaman).

Status: `[ ]` belum, `[~]` sedang, `[x]` selesai, `[-]` tidak perlu tindakan.

## Daftar poin

| No | Bagian | Catatan dosen (ringkas) | Rencana perbaikan | Status | Halaman |
|---|---|---|---|---|---|
| 1 | Intisari | Masih terkesan AI. Susun 4 bagian: (1) masalah: RISC-V open ISA jadi alternatif, banyak core RISC-V tetapi environment SoC-nya berbasis tool proprietary seperti Vivado; (2) solusi: SoC berbasis mriscv yang dimodifikasi + open-source toolchain; (3) eksperimen/evaluasi: arsitektur SoC (core mriscv, AXI4-Lite interconnect, periferal SPI/UART/GPIO); (4) kesimpulan: simulasi + verifikasi di Basys3 berfungsi, tulis LUT/slices, estimasi daya, Fmax | Tulis ulang intisari (dan abstract) dengan 4 bagian; periferal = SPI loader, UART, I2C, GPIO | [x] 2026-11-23: intisari dan abstract ditulis ulang 4 paragraf (masalah, solusi + kontribusi, eksperimen, kesimpulan dengan LUT/FF/BRAM, Fmax openXC7 + catatan Vivado 58,02 MHz, daya Vivado 0,082 W / dinamis 0,009 W); masing-masing tetap 1 halaman | |
| 2 | Bab I hlm. 1 | Paragraf 2 → 3 terlalu melompat. Jembatani: chip yang banyak dipakai berupa SoC/mikrokontroler berisi prosesor; SoC berbasis prosesor proprietary butuh lisensi mahal; maka open ISA RISC-V jadi alternatif | Tambah paragraf/kalimat jembatan + sumber | [x] 2026-11-23: awal paragraf 3 Bab I: chip umumnya SoC/MCU berprosesor (Asanović & Patterson 2014), lisensi ISA mahal → hambatan SoC proprietary → ISA open sebagai alternatif | |
| 3 | Rumusan Masalah | Poin 1–3 OK, poin 4 dihapus | Hapus rumusan 4; sesuaikan tujuan 4, Bab IV (U10–U12), Bab V | [x] 2026-11-23: rumusan 4 dan tujuan 4 dihapus; tujuan 1 diperluas dengan evaluasi (fungsional, Fmax, resource); U5–U12 dipetakan ke tujuan 1 di Tabel Skenario (Bab III) dan Tabel Ringkasan (Bab IV); kalimat penutup subbab Bab IV disesuaikan; Kesimpulan butir 4 digabung ke butir 1 | |
| 4 | 2.2.1 ISA RISC-V | Jelaskan konsep open ISA, kategori base integer 32/64-bit, ekstensi (M, A, F, C, V, G, dst.), lalu RV32I yang dipakai dan format instruksinya; tabel daftar instruksi per tipe R, I, S, B, U, J | Tulis ulang 2.2.1 + tabel format + tabel instruksi per tipe | [x] 2026-11-23: paragraf open ISA (proprietary vs open), base RV32I/RV64I/RV32E/RV64E/RV128I, Tabel 2.2 ekstensi (M, Zmmul, A, F, D, C, V, G), RV32I 40 instruksi, format SB/UJ → B/J (spek 2024), Tabel 2.4 instruksi per format | hlm. 9–11 |
| 5 | 2.2.2 Core mriscv | Perlu gambar blok modul penyusun mriscv | Pindah/adaptasi diagram blok internal mriscvcore dari Bab III ke Bab II | [x] 2026-11-23: Gambar 2.1 modul penyusun mriscvcore (versi ringkas) + daftar fungsi 8 modul; rujuk ke 3.4.2 untuk detail | hlm. 12–13 |
| 6 | 2.2.3 AXI4-Lite | Tunjukkan detail wire dan arahnya untuk 5 channel (AW, W, B, AR, R); tambah penjelasan AXI4-Lite interconnect (master mriscv ke slave periferal) | Tabel/diagram sinyal per channel + subbagian interconnect | [x] 2026-11-23: Tabel 2.5 sinyal AXI4-Lite (global, AW, W, B, AR, R) dengan arah M→S/S→M; paragraf interconnect (address decoding, arbitration, DECERR) + Gambar 2.3; 2 master 8 slave dirujuk ke 3.4.3 | hlm. 14–16 |
| 7 | 2.2.4 Serial | Gambar interface/pin SPI, UART, I2C + fungsi tiap wire | Diagram TikZ koneksi master–slave tiap protokol + penjelasan sinyal | [x] 2026-11-23: Gambar 2.4 SPI (SCLK/MOSI/MISO/CS + fungsi), Gambar 2.5 UART (TX/RX/GND), Gambar 2.6 I2C (SDA/SCL, pull-up, 1 master 2 slave) | hlm. 16–18 2026-11-24: + Gambar 2.6 format frame UART 8N1 (I2C jadi 2.7), hlm. 18 + Gambar 2.8 transaksi tulis I2C, hlm. 19 |
| 8 | 2.2.5 Basys3 | Tampilkan gambar dan spesifikasi | 2026-11-26: Gambar 2.9 foto board + Tabel 2.6 spesifikasi Basys3/XC7A35T (hlm. 19–20) | [x] | |
| 9 | 2.2.6 KY-040, OLED | Tampilkan gambar dan interface/pin | 2026-11-26: Gambar 2.10 + Tabel 2.7 (KY-040), Gambar 2.11 + Tabel 2.8 (OLED), hlm. 21–22; foto di contents/chapter-2/img/ | [x] | |
| 10 | 2.2.7 Toolchain | Sudah cukup | — | [-] | |
| 11 | 3.1 Alat dan Bahan | Cukup | — | [-] | |
| 12 | 3.4.1 Hierarki RTL | Sudah baik, Gambar 3.4 sangat baik. Bagian mriscvcore sebaiknya dijelaskan lebih detail di Bab II | Digabung dengan poin 5 | [x] 2026-11-23, lihat poin 5 | hlm. 12–13 |
| 13 | Bab III modul top level | Tampilkan potongan kode Verilog tiap modul (entitas/port/wiring) | Listing deklarasi port tiap modul dari ~/mriscv-spi | [x] 2026-11-23: 8 listing port (mriscvcore, impl_axi, AXI_SP32B1024, completogpio, uart, i2c_master, spi_axi_master, basys3_top) + kalimat pengantar per modul; diverifikasi ke RTL | hlm. 35, 38, 41, 44, 49, 52, 60, 64 |
| 14 | Bab III umum | OK, alur agak sulit dipahami tetapi informasi lengkap | 2026-11-25: tahap 3.3 dirujukkan ke subbab; pembuka 3.4 + keterangan asal modul; UART/I2C ditandai rancangan baru (hlm. 44, 49); ringkasan rujukan maju di 3.5.4 (hlm. 59) dan 3.5.6 (hlm. 62); komentar "isi belum diringkas" dihapus | [x] | |
| 15 | Bab IV gambar | Gambar 4.26 diperbesar dan portrait; Gambar 4.28(c) tidak terlihat | 4.26 (kini 4.1) diperbesar. 4.28(c) (kini 4.3(c)) = foto encoder_oled.c (OLED 0x18), Tabel 4.7 U7 + paragraf disesuaikan, 2026-11-26 | [x] | |
| 16 | Tabel 4.8 | Samakan variabel seperti William/Muhajir → sudah ada di Tabel 4.15, OK | — | [-] | |
| 17 | Tabel 4.13 | Kolom penelitian ini di kanan mriscv_vivado | Kolom ditukar | [x] 2026-11-23 | |
| 18 | Kesimpulan | Sudah OK | — | [-] | |
| — | Lampiran | Tabel revisi 3 kolom | Dibuat dari tabel ini setelah semua poin selesai | [~] 2026-12-01: halaman No. 3, 16, 17, 18 diperbarui (+1 setelah tambahan flatten/ABC9 di Bab III), PDF dikompilasi ulang. 2026-11-23: draf `tabel-revisi/tabel-revisi-dosen.tex` (2 hlm., 18 poin, nomor lama dalam kurung); poin 8, 9, 15c bertanda MENUNGGU FOTO; halaman wajib dicek ulang setelah foto masuk | |

## Keputusan penulis (dijawab 2026-11-23)

- (a) LUT dan Fmax dari openXC7, daya dari Vivado.
- (b) Tujuan 4 dihapus (opsi 1): U10–U12 digabung ke tujuan 1, Bab IV/V disesuaikan.
- (c) Gambar ada pada penulis, menyusul. Sementara siapkan tabel spesifikasi/pin + placeholder.

## Opsi yang dulu ditawarkan

- **(a) Angka intisari.** Opsi 1 (usulan): LUT dan Fmax dari openXC7 (2730 LUT, Fmax 59,55–69,44 MHz) + daya dari Vivado (0,082 W) dengan keterangan. Opsi 2: semua dari Vivado (2378 LUT, Fmax 58,02 MHz, 0,082 W).
- **(b) Rumusan 4 dihapus → tujuan 4?** Opsi 1 (usulan): tujuan 4 ikut dihapus, U10–U12 digabung ke tujuan 1, Bab IV/V disesuaikan. Opsi 2: tujuan 4 tetap tanpa pasangan rumusan.
- **(c) Gambar Basys3, KY-040, OLED.** Opsi 1 (usulan): foto sendiri (bisa crop dari foto pengujian) + tabel pin. Opsi 2: gambar dari datasheet/reference manual dengan sitasi.

## Catatan

- Cadangan sebelum revisi: `backup/2026-11-23/chapter-4.before-revisi-dosen.tex`.
- Catatan dosen poin 6 menyebut "4 slave"; desain akhir memakai 8 slave AXI4-Lite.
- Catatan dosen poin 7 menulis "SPI, UART dan UART", kemungkinan maksudnya SPI, UART, dan I2C.

## Antisipasi penguji (dari revisi-pendadaran-amu.pdf, catatan penguji ke teman)

Format tabel revisi teman: No | Saran | Respon Perbaikan | Halaman Perbaikan → pakai format yang sama untuk lampiran.

| No | Catatan penguji ke teman | Kondisi naskah kita | Tindakan |
|---|---|---|---|
| P1 | Abstrak harus menyebut kontribusi engineering secara eksplisit | Belum eksplisit | [x] 2026-11-23: kalimat kontribusi di paragraf 2 intisari/abstract |
| P2 | Gap penelitian dalam bentuk tabel (kolom fitur, tandai yang belum pernah dilakukan) | 2.1 hanya prosa | [x] 2026-11-23: Tabel 2.1 (penelitian, core, FPGA, toolchain, periferal serial, Fmax FPGA), data dicek ke PDF tiap paper; hlm. 8 |
| P3 | Bab III: alasan teknis harus mendahului daftar perubahan | Sebagian besar modifikasi sudah memuat alasan (latch, tri-state, SP32B1024, override parameter) | [x] 2026-11-23: 3.5.1 SP32B1024 dan 3.5.5 parameter interconnect diubah jadi alasan → perubahan (default 2 master/5 slave, tanpa warning Yosys); subbab lain sudah alasan dulu; hlm. 52, 60 |
| P4 | Bab IV: jangan hanya "berhasil", jelaskan mengapa (jalur data, register, blok hardware aktif) | U5–U9 masih cenderung "berhasil" | [x] 2026-11-23: Tabel 4.8 jalur data U5–U9 (akses firmware, address, slave, blok hardware, output) + paragraf AR/R dan AW/W/B per uji; hlm. 90 |
| P5 | Analisis timing: bahas critical path berasal dari mana | Vivado critical path sudah dibahas; critical path nextpnr belum | [x] 2026-11-23: critical path seed 15 di MULT.v (u3.state → carry chain Karatsuba → ~Out+1 → rdu), 14,4 ns = 4,3 logic + 10,1 routing; dari results/seedsweep/ram64/s15.log + basys.json; diverifikasi ulang 2026-11-23 (nextpnr seed 15 dijalankan lagi: 69,44 MHz, critical path dan fasm identik); deskripsi MULT.v diseragamkan jadi Karatsuba + 3 Booth multiplier di Bab II, III, IV, VI; hlm. 96 |
| P6 | Resource: tinggi/normal? dibanding penelitian lain? penyebab? | Sudah ada per submodul + perbandingan | [x] 2026-11-26 dibaca ulang: U10 (angka + penyebab: MULT tanpa DSP, BRAM 16x2 bit, ruang sisa), 4.6 (vs Nair-Lalu, PicoRV32/Zero-Riscy/RI5CY, alasan tidak bisa diperingkat) |
| P7 | Kesimpulan menjawab tujuan, bukan "berhasil" | Sudah spesifik dengan angka | [x] 2026-11-26 dibaca ulang: 3 butir = 3 tujuan, 17 angka dicocokkan ke Bab IV, semua sama |
| P8 | Singkatan RISC-V ditulis di awal pendahuluan dan setiap bab | Hanya di daftar singkatan | [x] 2026-11-23: kepanjangan pada kemunculan pertama di Bab I–V |
| P4b | encoder_test.c di U7 membaca GPIO bank 1, bukan bank 2 (sisa versi lama) | Tabel 4.7 dan Tabel Skenario masih mencantumkannya | [x] 2026-11-23: encoder_test.c dihapus dari Tabel 4.7 (U7 cukup encoder_7seg.c) dan dari lampiran kode; Tabel Skenario tidak menyebut nama firmware |
| P9 | Cek typo dan rujukan | — | [x] 2026-11-23: 0 error/undefined; semua label fig/tab dirujuk (Gambar hierarki RTL Bab III diaktifkan lagi); kata rujukan cocok dgn jenis label; ejaan istilah Inggris (aspell) + kata hapax Indonesia dibaca manual (penjalanan → pelaksanaan); angka 4 digit diseragamkan tanpa titik; commit lampiran e4883e0 (tidak ada) → 597c578 (isi identik); judul bib KY-040/Yosys dirapikan. Overfull tersisa: sampul template + tabel FSM 1–7 pt (tidak terlihat). Pass ulang setelah foto masuk. |
| P10–11 | Tujuan/toolchain kurang spesifik, sebutkan versi dan apa yang diperbaiki | Tujuan 1 menyebut nama tool tanpa versi | [x] 2026-11-23: tujuan 1 memuat Yosys 0.38, nextpnr-xilinx 0.8.2, openXC7 0.8.2 |
