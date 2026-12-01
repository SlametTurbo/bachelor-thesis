# Tindak Lanjut `review_naskah_mriscv.md`

Dicek terhadap naskah per 2026-11-26. Review tersebut kemungkinan dibuat dari PDF lama, sehingga sebagian temuan sudah tidak berlaku. Belum ada perubahan yang diterapkan dari daftar ini.

Status: `[ ]` belum, `[x]` selesai, `[-]` tidak dikerjakan (bahan tanya-jawab).

---

## A. Valid, perlu diperbaiki

- [ ] **A1. Sisa template masih tercetak di PDF**
  - [ ] Persembahan (`contents/dedication/dedication.tex`): masih "Tuliskan kepada siapa skripsi ini dipersembahkan!" dan "contoh". **Butuh isi dari penulis.**
  - [ ] Kata Pengantar (`contents/preface/preface.tex`):
    - Masih ada teks merah "Contoh: Puji syukur…" dan "(pilih yang sesuai)" pada Kaprodi.
    - [x] Nama pembimbing pertama dan kedua masih kosong ("⋯⋯"). (2026-12-01: diisi)
    - Masih ada baris "<isi dengan nama orang lainnya>".
    - Teks penutup masih berwarna merah.
    - **Butuh isi dari penulis.**
  - [x] Pernyataan Bebas Plagiasi (`contents/statement/statement.tex`): kolom Nama, NIM, Tahun terdaftar, dan Program Studi kosong. (2026-12-01: diisi, termasuk nama/NIM di blok tanda tangan; tanggal masih template) **Butuh isi dari penulis**, atau diisi tangan setelah dicetak.
  - [x] (2026-12-01: dihapus) Catatan merah di akhir Daftar Pustaka (`main.tex:170-174`, "Catatan: Daftar pustaka adalah apa yang dirujuk…"). Hapus. Aman dikerjakan langsung.

- [x] **A2. Inkonsistensi seed U11 (review K2)** (2026-11-26: diganti "pada pengujian U11 hasilnya tidak berubah sama sekali selama *seed* dibuat tetap")
  - Lokasi: `chapter-4.tex:524`, kalimat "…sedangkan pengujian U11 memakai *seed default* yang tetap."
  - Sekarang U11 dijalankan dengan *seed* 15 yang dikunci di Makefile (4.5.2).
  - Ganti frasa tersebut agar konsisten.

- [x] **A3. Subbab "penggunaan kecerdasan buatan" dijanjikan tetapi tidak ada (review K6)** (2026-11-26: dipilih (a), frasa dihapus dari pembuka Bab III dan Sistematika 1.6, paragraf tetap di akhir 3.3)
  - Pembuka Bab III (`chapter-1.tex:80`, Sistematika 1.6) dan `chapter-3.tex:3` menyebut "…serta penggunaan kecerdasan buatan."
  - Judul subbabnya dikomentari di `chapter-3.tex:2060`. Isinya tinggal satu paragraf di akhir 3.3 (`chapter-3.tex:115`).
  - **Pilih salah satu:**
    - (a) Hapus frasa itu dari kedua pembuka.
    - (b) Aktifkan kembali judul subbabnya dan pindahkan paragrafnya ke sana.

- [x] **A4. Pembangkitan clock 50 MHz tidak dijelaskan (review T1)** (2026-11-26: satu kalimat ditambahkan di paragraf *top module* 3.5.7)
  - Di RTL (`~/mriscv-spi/rtl/basys3_top.v:36-39`), clock 100 MHz dibagi dua oleh *toggle flip-flop* (`divcnt`) tanpa MMCM. Hasilnya, `wire clk = divcnt`.
  - Paragraf *top module* (`chapter-3.tex:1522`, 3.5.7) baru menyebut POR dan sinkronisasi *switch*.
  - Tambah satu kalimat.

- [x] **A5. Rujukan `CLAUDE.md` di komentar kode lampiran (review K6)** (2026-11-26: diubah di salinan lampiran saja, dan teks lampiran kini menyebut "dengan sedikit penyesuaian pada komentar kode")
  - `contents/appendix/kode/mriscv.h:103`: "lihat CLAUDE.md bagian 'UART hardware'".
  - `contents/appendix/kode/oled_i2c_stress.c:64`: "(lihat CLAUDE.md)".
  - Lampiran menyatakan kodenya identik dengan *commit* `597c578`.
  - **Pilih salah satu:**
    - (a) Ubah komentar di salinan lampiran saja, sehingga sedikit berbeda dari *repository*.
    - (b) Ubah juga di *repository*. Jangan ikut meng-*commit* *header* komentar uart.v/i2c_master.v yang belum di-*commit*, karena keduanya mengubah hasil sintesis.

## B. Bukti riscv-tests hilang dari naskah (review K3)

- [-] **B1. Kembalikan paragraf ringkas riscv-tests dan uji *one-hot* ke 3.8 (verifikasi simulasi)** (2026-11-26: tidak dimasukkan ke naskah, disimpan sebagai jawaban sidang)
  - Hasil yang dimiliki:
    - `mriscvcore_tb.v` *upstream* dengan riscv-tests rv32ui/um lulus **41/41** pada *core* lokal (AND-OR) dan pada *core upstream* (*tri-state*).
    - *Trace* bus kedua *core* identik: 13.576 transaksi, 0 beda, `$finish` pada 1.832.820 ns yang sama.
    - Uji *one-hot write-back* juga lulus.
  - Riwayat: bagian ini pernah ditulis di 4.1.2 pada 2026-11-05, lalu ikut terhapus bersama U2 *tri-state* pada hari yang sama.
  - Teks lama: `backup/2026-11-05/chapter-4.before-hapus-u2.tex` (sekitar baris 85-105, termasuk gambar *waveform* `contents/chapter-4/img/wave_*.pdf`).
  - Skrip ulang: `sim_upstream_tb.sh`.
  - Ini jawaban terkuat untuk pertanyaan "bagaimana membuktikan seluruh instruksi RV32I benar?".

## C. Bahan tanya-jawab saja (tidak diubah di naskah)

- [-] **K1, Fmax nextpnr terlalu optimistis.**
  - Sudah diakui di batasan 7 dan 4.5.4.
  - Angka Vivado 58,02 MHz adalah batas bawah, karena dihitung dari `1/(T−WNS)` pada target 50 MHz.
  - *Board* belum pernah dijalankan di atas 50 MHz.
- [x] **K2, alasan memilih seed 15.** (2026-11-26: alasan ditambahkan di 4.5.3, yaitu *safety margin* terbesar, ditambah pernyataan bahwa distribusi 20 *seed* yang mewakili desain)
  - Distribusi 20 *seed* sudah dilaporkan (64,92 ± 2,73 MHz).
  - Seed 15 dikunci supaya *bitstream* final dapat direproduksi.
- [x] **K4, 2730 vs 4353 vs 2378 LUT.** (2026-11-26: rincian 4353 ditambahkan di 4.5.1, yaitu 1556 LUT1 *feed-through* untuk *carry chain*, 64 LUTRAM, 1 SRL16E, dan 2 XORCY menjadi LUT2. Sumbernya log nextpnr dan kode `pack_carry_xc7.cc`) Ketiganya diukur pada tahap berbeda:
  - Yosys: setelah sintesis, menghitung LUT2–6 + INV.
  - nextpnr: setelah *place-and-route*, termasuk LUT *route-through* dan LUTRAM.
  - Vivado: dengan optimasi sendiri.
  - Selisih 283 vs 153 LUT untuk UART+I2C juga muncul karena perbedaan ini.
- [-] **K5, motivasi open-source.**
  - Alasannya meliputi biaya lisensi, *reproducibility*, dan keterbukaan alur untuk riset lab yang menuju *tapeout*.
  - Vivado hanya dipakai sebagai pembanding (batasan 7).
- [-] **K6, kontribusi dan peran AI.**
  - Siapkan penjelasan lisan untuk setiap modifikasi RTL: SP32B1024, *latch*→FF, *tri-state*→AND-OR, `spi_axi_master`, `addr_mask`/parameter, dan *top*.
- [-] **K7, perbandingan tidak setara.** (2026-11-26: diputuskan penulis, data pembanding di Tabel 4.16 tidak disitasi. Pencarian sumber daring tidak menemukan data setara. Yang ada hanya README PicoRV32 untuk *core* saja dan Heinz dkk. 2019 untuk PicoRV32 di PYNQ, sedangkan untuk Zero-riscy dan RI5CY tidak ada data FPGA.)
  - Beda FPGA, beda target *clock*, dan tidak ada CPI/CoreMark (sudah diakui di Saran).
  - Data PicoRV32, Zero-Riscy, dan RI5CY berasal dari skripsi teman sepembimbing. Lihat memori `skripsi-teman-pembanding`.
- [-] **T2, *negedge* dan path kritis di `MULT.v`.** Perbaikannya diusulkan di Saran 1.
- [-] **T3, *latch* diganti FF menambah latensi satu *clock*.** Terbukti berjalan di *board* dan lulus riscv-tests (B1).
- [-] **T4, akses ke alamat tak terpetakan ≥ 0x80000 menggantung bus.** Sifat *interconnect upstream*.
- [-] **T5, UART tanpa FIFO.**
  - 52 dari 4080 *byte* hilang pada aliran kontinu 100% dengan 1 *stop bit*.
  - Penyebabnya, `uart_putc()` memblokir sambil *polling*.
- [-] **T6, SPI *loader*.**
  - Hanya mendukung *write*. *Read* dan *check last request* versi Duran dihapus.
  - SCLK hanya diuji pada 100 kHz.
  - Integritas *upload* dibuktikan oleh *firmware* yang berjalan benar.
  - *Loader* juga dapat menulis ke *slave* lain, misalnya `make gpio`, dan sudah dicoba di *board*.
- [-] **T7, RAM 64 KB tidak diuji penuh.** Program terbesar 3132 *byte*. *Address map* diverifikasi di 3.8.2 (38 pemeriksaan).
- [-] **T8, uji periferal kualitatif.** Bit-bang OLED tanpa ACK, I2C hanya diuji dengan satu *slave*, dan *stress test* 20 detik.
- [-] **T9, Zmmul hanya untuk `mul_test.c`.** Firmware itu dikompilasi `-march=rv32i_zmmul`, firmware lain memakai `rv32i`.
- [-] **T10, *seven-segment* 2 digit.**
- [-] **T11, *power vectorless*.** Disebut sebagai estimasi di batasan 6.
- [-] **Sitasi lemah.**
  - Siaran pers [6], TI KeyStone untuk UART, UG1037 untuk AXI, ISA v2.1 dan v20240411.
  - Repositori GitHub disitasi sebagai `@misc` karena `mriscv_vivado` tidak punya paper (dicek 2026-11-26).
- [-] **Perbaikan `spi_axi_slave.v` (rready, 2026-10-09).** Tidak disebut di naskah. Ditemukan lewat *testbench address map*.

## D. Sudah tidak berlaku

- Rumusan masalah 1 yang besar: sengaja digabung, mengikuti arahan dosen dan pola Amu.
- Penamaan SPI yang membingungkan: sudah dijelaskan di pembuka 3.4.3 dan Tabel Peta Alamat.
- U11 dengan seed sama "tidak bermakna": **ditangani 2026-11-26.** U11 kini dirumuskan sebagai kontrol bagi U12 (3.9.3).
  - Kriteria di Tabel 3.10: identik pada setiap *run* ($s = 0$).
  - Penutup 4.5.2: variasi 2,73 MHz pada U12 seluruhnya berasal dari *seed*.
  - Temuan *header* komentar (2758 LUT, 63,47 MHz) sengaja tidak dimasukkan, disimpan sebagai jawaban tanya-jawab.
- "Daftar Singkatan bergeser satu baris": artefak ekstraksi teks, bukan masalah di PDF.
- "Angka 64 GB vs 1,2 GB tanpa sumber": diukur pada komputer penelitian dan dinyatakan begitu di 1.1.
