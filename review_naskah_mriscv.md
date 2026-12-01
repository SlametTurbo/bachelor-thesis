# Review Naskah Skripsi: "Perancangan System-on-Chip (SoC) Berbasis mriscv"

Penulis: Muhammad Shafa Adhitiya

Cakupan review: seluruh teks naskah (Bab I–V, daftar pustaka, lampiran). Gambar dan foto tidak diperiksa, dan klaim tentang RTL belum dicocokkan dengan repositori `mriscv-spi`. Angka yang saya hitung ulang (rata-rata 64,92; standar deviasi 2,73; median 64,85; throughput 98,2%; 3428 baris; rentang Fmax 9,89 MHz) semuanya cocok.

Tingkat: **[KRITIS]** besar kemungkinan diserang di sidang, **[SEDANG]** perlu diperbaiki atau dijelaskan, **[RINGAN]** penulisan dan kerapian.

---

## 1. Ringkasan

Naskah rapi dan jujur mengakui banyak keterbatasan. Masalah utamanya ada pada tiga hal:

1. Klaim Fmax bertumpu pada angka yang oleh naskah sendiri diakui terlalu optimistis.
2. Kontribusi teknis tipis dan bukti kebenaran core tidak memadai.
3. Perbandingan dengan penelitian lain tidak setara dan sebagian datanya tanpa sumber.

---

## 2. Temuan kritis

### K1. [KRITIS] Fmax: angka headline tidak dapat dipertanggungjawabkan (Abstrak, 3.9.3, 4.5, Bab V)
- Abstrak dan kesimpulan menonjolkan Fmax 59,55–69,44 MHz dari nextpnr. Subbab 4.5.4 mengakui nextpnr tidak menganalisis port BRAM, write port LUTRAM, maupun 48 FF negedge.
- Subbab 4.5.4 juga menunjukkan `--freq 100` menghasilkan Fmax identik dengan `--freq 50` (69,44 MHz). Artinya placer tidak mengoptimasi terhadap target dan Fmax hanya cerminan hasil placement acak.
- Satu-satunya angka yang mencakup semua path adalah Vivado, 58,02 MHz, dan angka ini lebih rendah daripada seluruh 20 seed nextpnr.
- Fmax Vivado dihitung dari `1/(T−WNS)` pada target 50 MHz. Vivado berhenti mengoptimasi setelah target terpenuhi, sehingga angkanya batas bawah, bukan Fmax sebenarnya.
- Tidak ada validasi di board pada frekuensi di atas 50 MHz.

**Saran:** laporkan satu angka utama yang jelas (Vivado atau distribusi seed), jangan jadikan rentang nextpnr sebagai headline. Pertimbangkan uji board pada 55–60 MHz untuk validasi, atau tegaskan bahwa Fmax adalah estimasi saja.

### K2. [KRITIS] Pemilihan seed terbaik (3.6.3, 4.5.2, 4.5.3)
- Seed 15 menghasilkan nilai tertinggi (69,44 MHz) dari 20 seed, lalu dikunci di Makefile dan dipakai untuk bitstream final. Angka 69,44 kemudian muncul di Tabel 4.1 dan U11 seolah-olah angka desain.
- Inkonsistensi: 4.5.3 menulis "U11 memakai seed default yang tetap", sedangkan 4.5.2 menyatakan seed 15 dikunci.

**Saran:** laporkan distribusi (64,92 ± 2,73 MHz), jelaskan alasan memilih seed, dan seragamkan deskripsi U11.

### K3. [KRITIS] Tidak ada bukti kebenaran core RV32I secara umum (3.9, 4.4)
- Tidak ada riscv-tests, RISCOF, atau compliance test. Kebenaran fungsional hanya dibuktikan dengan program ad hoc: LED, OLED, UART, dan 200 operasi perkalian.
- Tidak ada pengujian sistematis untuk branch, load/store byte dan halfword, sign-extension, dan shift.
- RTL write-back sudah diubah (tri-state ke AND-OR), sehingga regresi terhadap core asli seharusnya dibuktikan.
- Klaim "Yosys menyelesaikan konflik driver dengan konstanta nol, sehingga `rd` selalu nol" (3.5.3, Bab V) tidak disertai bukti log atau netlist.

**Saran:** tambahkan compliance test RV32I (simulasi atau board), dan lampirkan bukti warning Yosys serta hasil simulasi sebelum dan sesudah modifikasi.

### K4. [KRITIS] Angka resource tidak konsisten antartool dan antartabel (4.5.1, 4.6)

| Sumber | LUT | Catatan |
|---|---|---|
| Yosys (Tabel 4.9, abstrak) | 2730 | Pre-PnR |
| nextpnr (4.5.1.1) | 4353 | Disebut sepintas, "tidak dipakai" |
| Vivado (Tabel 4.16) | 2378 | FF 1559, RAMB36 17 (vs 16) |

- UART+I2C: 283 LUT (Yosys, Tabel 4.11) vs 153 LUT (Vivado, 4.6.1).
- Selisih 2730 vs 4353 (+59%) hanya dijawab "cara penghitungannya berbeda". Ini tidak memadai.
- Tabel 4.15 membandingkan angka Yosys milik sendiri dengan angka Vivado milik penelitian lain.

**Saran:** tetapkan satu metode (disarankan post-implementation) dan gunakan konsisten di abstrak, Bab IV, dan Bab V. Jelaskan selisih 2730 vs 4353 secara teknis.

### K5. [KRITIS] Motivasi open-source toolchain lemah dan terbantah oleh hasil (1.1, 4.5.4, 4.6)
- Alasan di 1.1 hanya ukuran instalasi (64 GB vs 1,2 GB), tanpa sumber.
- Hasil yang dapat dipercaya (Fmax lengkap, power, pembanding) tetap bergantung pada Vivado, dan Vivado 2025.1 dipakai pada banyak bagian.
- Sebagian besar modifikasi RTL (tri-state, latch) hanyalah akibat pemilihan toolchain, sehingga bisa dipandang sebagai masalah yang dibuat sendiri.

**Saran:** perkuat argumen (biaya lisensi, reproducibility, akses tool, kebutuhan riset lab) dan jelaskan peran Vivado sebagai pembanding, bukan alur utama.

### K6. [KRITIS] Kontribusi tipis dan ketergantungan pada AI (3.3, lampiran)
- Modifikasi bersifat porting: modul memori, latch ke FF, tri-state ke OR, override parameter, dan penulisan ulang SPI.
- Subbab 3.3 menyebut Claude Code dipakai untuk modifikasi RTL, testbench, skrip, dan draf naskah. Penguji bisa meminta penjelasan baris demi baris.
- Komentar kode pada lampiran merujuk `CLAUDE.md` ("lihat CLAUDE.md bagian 'UART hardware'"), yaitu catatan internal yang bocor ke naskah.
- Subbab 1.6 dan pengantar Bab III menjanjikan subbab "penggunaan kecerdasan buatan", tetapi subbab itu tidak ada. Isinya hanya satu paragraf di ujung 3.3.

**Saran:** buat subbab tersendiri untuk penggunaan AI, bersihkan komentar kode, dan siapkan penjelasan lisan untuk setiap modifikasi RTL.

### K7. [KRITIS] Perbandingan tidak setara dan sebagian data tanpa sumber (4.6, Tabel 4.15 dan 4.16)
- Target clock berbeda (50 vs 100/20/20 MHz), FPGA berbeda (XC7A35T vs XC7Z010), dan rumus Fmax berbeda (58,02 vs 53,71 bila disamakan).
- Data PicoRV32, Zero-Riscy, dan RI5CY ("kelompok riset yang sama") tidak punya sitasi dan tidak dapat diverifikasi.
- Klaim "dynamic power paling kecil" sebagian besar efek clock 50 MHz, dan estimasinya vectorless dengan confidence rendah.
- Tujuan akhir yang dinyatakan di 1.1 dan Manfaat 1 adalah data untuk perbandingan IP di laboratorium, tetapi tidak ada CPI, CoreMark, atau Dhrystone. Perbandingan multi-cycle vs pipeline tanpa kinerja eksekusi hampir tidak bermakna (diakui di Saran 4).

**Saran:** beri sitasi pada data pembanding (laporan atau skripsi terkait), samakan target clock dan metode Fmax, atau kurangi klaim perbandingan menjadi deskriptif saja. Pertimbangkan mengukur CPI atau CoreMark.

---

## 3. Temuan teknis (sedang)

### T1. [SEDANG] Pembangkitan clock 50 MHz tidak dijelaskan (3.5.6)
Top module menerima `clk100`, tetapi tidak ada penjelasan MMCM, BUFG, atau pembagi. Bila memakai pembagi di fabric, itu berimplikasi pada CDC dan konstrain nextpnr. Naskah juga menyebut clock bit-bang I2C berubah "dari 12,5 MHz ke 50 MHz" (4.4), sehingga perlu dinyatakan jelas semua pengujian final dijalankan pada 50 MHz.

### T2. [SEDANG] Path kritis dan negedge dibiarkan (4.5.3, 4.5.4, Saran 1)
- FF negedge pada `AXI_SP32B1024` membatasi Fmax Vivado, dan perbaikannya (pindah ke rising edge) disarankan di Saran 1 tetapi tidak dikerjakan.
- Path kritis nextpnr (14,4 ns, 10,1 ns di antaranya routing) ada di `MULT.v`, modul yang tidak dipakai firmware default (`-march=rv32i`).
- `MULT.v` memakai 32% LUT core dan `IRQ.v` 12,8% LUT dengan interrupt yang tidak terpasang.

### T3. [SEDANG] Latch diganti FF mengubah timing (3.5.2)
Alamat yang sebelumnya transparan saat valid kini terlambat satu clock (dengan blocking assignment pada blok clocked). Dampak fungsional dan sinkronisasi dengan handshake tidak dianalisis, hanya disimpulkan "terbukti jalan".

### T4. [SEDANG] Akses alamat tak terpetakan menggantung bus (lampiran, 2.2.3, 3.4.3)
Komentar `mriscv.h` menyatakan akses ke ≥ 0x80000 menggantung bus tanpa trap sampai reset penuh, sedangkan 2.2.3 menjelaskan DECERR. Cacat robustness ini tidak dibahas di Bab III dan IV.

### T5. [SEDANG] UART receiver tanpa FIFO dan hasilnya disamarkan di ringkasan (4.3.1, Tabel 4.1, Bab V)
- Pada aliran kontinu 100% (1 stop bit), 52 dari 4080 byte hilang (Tabel 4.4). Tabel 4.1 dan Bab V tetap menulis "echo benar" tanpa menyebut kegagalan ini.
- Statistik `ovr` hanya tampil sampai 9, sehingga jumlah overrun sebenarnya tidak terukur.
- Penjelasan "firmware sedikit lebih lambat" meragukan, karena CPU 50 MHz seharusnya jauh lebih cepat daripada 86,8 µs per byte. Penyebab yang lebih mungkin adalah `uart_putc()` yang memblokir sambil polling TX busy sehingga RX tidak terbaca.
- `uart_set_div()` dapat berputar tanpa batas jika RX busy terus-menerus.

### T6. [SEDANG] SPI runtime loader (3.5.4, 3.7, 3.8.1, 4.2)
- Desain asli mriscv sudah memiliki SPI master untuk memprogram memori (1.1). Kebaruan loader terbatas pada penulisan ulang ke satu clock domain.
- Fungsi baca dihapus, dan testbench upstream gagal pada 10 dari 10 read frame (diterima begitu saja).
- Tidak ada verifikasi integritas upload: MISO nol, tanpa read-back atau checksum.
- Klaim SCLK maksimum ¼ clock core (12,5 MHz) tidak pernah diuji. Hanya 100 kHz yang dipakai, dengan laju efektif ±2,3 kB/s.
- Waveform 3.8.1 memakai address acak `0x0139408D` (di luar peta alamat), sehingga itu verifikasi frame, bukan verifikasi memuat program ke RAM.

### T7. [SEDANG] Kapasitas RAM 64 KB tidak diuji penuh (4.2)
Program terbesar hanya 3132 byte, padahal riwayat bug address decoder (4 KB, 32 KB, 64 KB) dan celah 0x8000–0xFFFF disinggung di 3.5.5 dan lampiran. Tidak ada uji pola memori atau program besar yang menyentuh seluruh RAM.

### T8. [SEDANG] Pengujian periferal kurang terukur (4.3, 4.4)
- U5–U8 dinilai "Berhasil" dari pengamatan visual dan foto tunggal, tanpa jumlah percobaan atau rubrik.
- Bit-bang OLED tidak membaca ACK (U8).
- I2C hanya diuji dengan satu slave (SSD1306). Mode read, repeated START, dan arbitration lost hanya di simulasi. Counter S (checksum buffer) hanya memeriksa konsistensi memori firmware, bukan tampilan layar.
- Stress test hanya 20 detik, tanpa soak berjam-jam.
- Encoder KY-040: tidak ada pembahasan debounce.

### T9. [SEDANG] U9 dan klaim Zmmul (1.4 butir 3, 3.4.2, 4.4)
Hanya 50 pasang operand dan hanya jalan bila firmware dikompilasi `-march=rv32i_zmmul`. Semua firmware lain memakai `rv32i`. Di sisi lain, Batasan 3 dan 2.2.1 menyebut RV32I (+Zmmul) dan RV32I saja secara berbeda-beda.

### T10. [SEDANG] Seven-segment hanya 2 dari 4 digit (4.4)
Dicatat "Berhasil" meski kriteria Tabel 3.10 adalah "digit yang tampil sesuai nilai harapan".

### T11. [SEDANG] Estimasi power (4.6.1)
Power 0,082 W bersifat vectorless dengan static dominan (0,073 W). Hampir tidak informatif sebagai hasil penelitian.

---

## 4. Inkonsistensi dan kerapian penulisan

- [RINGAN] **Sisa template belum diisi:** Halaman Persembahan ("contoh"), Kata Pengantar ("Contoh: Puji syukur…", "(pilih yang sesuai)", `<isi dengan nama orang lainnya>`, nama pembimbing kosong), Pernyataan Bebas Plagiasi (kolom kosong), dan catatan template di akhir Daftar Pustaka ("Catatan: Daftar pustaka adalah apa yang dirujuk…").
- [RINGAN] **Penamaan SPI membingungkan:** `spi_axi_master.v` menerima frame dari host (sisi SPI-slave) sekaligus menjadi master AXI, sedangkan `spi_axi_slave.v` disebut "SPI master interface". Beri penjelasan eksplisit.
- [SEDANG] **Level pengujian U9:** Tabel 4.1 menempatkannya di level Board, Tabel 3.10 menempatkannya sebagai simulasi pelengkap. Pisahkan hasil simulasi dan hasil board.
- [SEDANG] **Rumusan masalah 1 terlalu besar:** menggabungkan modifikasi RTL, kebenaran fungsional, Fmax, dan utilisasi. Jawabannya tersebar di 4.1, 4.4, dan 4.5. Pertimbangkan dipecah.
- [SEDANG] **Sitasi lemah atau kurang tepat:**
  - USD 0,1 menjadi USD 9–25 dikutip dari siaran pers [6].
  - Riset lab IC Design (1.1) tanpa sitasi.
  - [41] (Darvishi, timing pipeline) dipakai untuk klaim stokastik seed nextpnr.
  - [28] (TI KeyStone) dipakai untuk teori UART dan UART 16550.
  - [21] (paper desain) dipakai untuk definisi Fmax dan resource.
  - [27] (Vivado UG1037) dipakai untuk AXI, bukan spesifikasi ARM.
  - [9] (ISA v2.1) dipakai berdampingan dengan [1] (v20240411), dan Zmmul tidak ada di v2.1.
  - [16], [26] hanya repositori GitHub.
- [RINGAN] **Daftar Singkatan:** simbol dan definisi tampak bergeser satu baris pada hasil ekstraksi (mis. "ftarget = nilai Fmax ke-i"). Cek langsung di PDF.
- [RINGAN] **Angka per modul 4.5.1.2** (mis. MULT 32,0% LUT) berasal dari sintesis `keep_hierarchy` yang menurut naskah sendiri tidak boleh dibaca sebagai nilai absolut. Hindari mengulangnya di Bab V sebagai temuan utama.
- [RINGAN] **Tabel 3.10:** U11 (n = 5, seed sama) tidak bermakna sebagai skenario uji. Hasilnya pasti identik karena toolchain deterministik.

---

## 5. Pertanyaan yang mungkin muncul di sidang

1. Fmax yang mana yang bisa Anda pertanggungjawabkan, dan pernahkah board dijalankan di atas 50 MHz?
2. Mengapa seed 15 yang dipilih? Apakah itu tidak bias?
3. Jika hasil yang valid tetap membutuhkan Vivado, apa nilai tambah open-source toolchain?
4. Dari mana clock 50 MHz berasal, dan bagaimana konstrainnya?
5. Bagaimana membuktikan seluruh instruksi RV32I benar? Mengapa tidak memakai riscv-tests?
6. Bagian mana yang Anda kerjakan sendiri dibanding dibantu AI? Mohon jelaskan satu modul secara rinci.
7. Mengapa FF negedge dan path setengah periode dibiarkan, dan mengapa UART tanpa FIFO?
8. Mengapa membandingkan Fmax dan LUT dengan SoC lain yang berbeda FPGA dan target clock, tanpa CPI atau CoreMark?
9. Dari mana data PicoRV32, Zero-Riscy, dan RI5CY di Tabel 4.16?
10. Mengapa program uji hanya sekitar 3 KB, dan bagaimana memastikan seluruh 64 KB RAM bekerja?
11. Mengapa akses ke alamat tak terpetakan menggantung tanpa trap?
12. Kebaruan SPI loader dibanding SPI master bawaan mriscv apa?

---

## 6. Prioritas perbaikan

1. K1, K2, K4: satukan metode dan angka Fmax serta resource.
2. K3 dan T7: tambahkan compliance test dan uji RAM penuh.
3. K7: sitasi data pembanding dan samakan kondisi perbandingan.
4. K5 dan K6: perkuat motivasi dan tulis subbab penggunaan AI.
5. T5: tampilkan keterbatasan UART di ringkasan dan kesimpulan.
6. Bersihkan sisa template dan komentar `CLAUDE.md` pada lampiran.
