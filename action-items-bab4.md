# Action items penyusunan Bab 4

Dibuat: 2026-11-02
Acuan struktur: `main-1.pdf` (template DTETI), Bab IV halaman 13.
> **2026-11-05:** U2 (pembanding tri-state) dan simulasinya dihapus dari naskah. ID di naskah dinomori ulang: U3–U13 di file ini = U2–U12 di naskah.

> **2026-11-10:** Hasil simulasi (`spi_axi_master_tb`, peta alamat 38/38, `Tab: Verifikasi UART I2C`, beban *firmware* I2C 79%, simulasi `mul_test.c`) dipindah dari Bab IV ke Bab III 3.8 Verifikasi Simulasi (`sec:verifikasi-simulasi`), isi belum diringkas. Subbab "Pelengkap Simulasi" di Bab IV tidak ada lagi, 4.2 tanpa anak subbab, dan 4.3 hanya 4.3.1 U3 dan 4.3.2 U4.

> **2026-11-10:** Paragraf penutup per tujuan (B4) ditulis, dan `Tab: Perbandingan Kuantitatif` ditambahkan di 4.6 dari publikasi Bab II. Skripsi Muhajir dan William tidak dipakai sebagai pembanding atas keputusan penulis.

Sumber data: repo `~/mriscv-spi`, `audit-bab3-vs-mriscv-spi.md`, dan folder hasil uji di root repo ini.

## Yang diminta template untuk Bab IV

- Ada paragraf pembuka, lalu setiap subbab menjawab satu tujuan tertentu ("Pembahasan Tujuan N dengan Hasil Penelitian M"). Judul subbab diganti sesuai isinya.
- Satu tujuan boleh dijawab oleh lebih dari satu subbab.
- Subbab terakhir adalah "Perbandingan Hasil Penelitian dengan Hasil Terdahulu", sebaiknya dalam bentuk tabel.
- Bab V (Tambahan) bersifat opsional, dipakai kalau pembahasan satu tujuan terlalu panjang.
- Bab VI menjawab setiap rumusan masalah dan tujuan berdasarkan data Bab IV.

## Peta rumusan masalah, tujuan, dan subbab Bab 4

Draf rumusan masalah dan tujuan sudah ada di `contents/chapter-1/chapter-1.tex` (Subbab 1.2 dan 1.3, label `sec:tujuan-penelitian`).

| No | Rumusan masalah (ringkas) | Tujuan | Subbab Bab 4 |
|---|---|---|---|
| 1 | Modifikasi RTL mriscv agar tersintesis dan berjalan di Artix-7 dengan *open-source toolchain* | T1: memodifikasi RTL dan menjalankannya di Basys3 | 4.1 |
| 2 | Memuat program tanpa sintesis ulang | T2: SPI *runtime loader*, *firmware bare-metal*, HAL | 4.2 |
| 3 | Menambah UART dan I2C lewat AXI4-Lite tanpa mengubah *core* | T3: merancang dan mengintegrasikan UART dan I2C | 4.3 |
| 4 | Kebenaran fungsional, *Fmax*, *resource utilization* | T4: evaluasi implementasi | 4.4 (fungsional), 4.5 (*Fmax* dan *resource*) |
| | | | 4.6 Perbandingan dengan penelitian terdahulu |

## Kerangka Bab 4 (sudah diterapkan di `chapter-4.tex`)

Isi lama dipindahkan tanpa diubah. Yang berubah hanya urutan, beberapa judul, paragraf pembuka, satu kalimat rujukan di 4.1.7, kalimat pengantar 4.3, dan komentar `% TODO`. Label `\label` tidak diubah, jadi semua `\ref` tetap jalan.

```
4.1 Modifikasi RTL untuk Implementasi pada FPGA            (T1, dulu 4.4)
    4.1.1 Modifikasi SP32B1024.v
    4.1.2 Modifikasi Latch pada axi4_interconnect.v
    4.1.3 Konstruksi Negedge pada AXI_SP32B1024.v            (judul diformalkan)
    4.1.4 Penggantian Tri-state pada Write-back Path mriscvcore.v (judul diformalkan)
    4.1.5 Override Parameter addr_mask dan addr_use          (judul diformalkan)
    4.1.6 Penulisan Ulang spi_axi_master.v menjadi Single Clock Domain
    4.1.7 Hasil Sintesis dan Implementasi pada Board         (dulu 4.1)
4.2 Mekanisme Program Loading dan Pengembangan Firmware    (T2)
4.3 Penambahan Periferal UART dan I2C Controller           (T3)
    4.3.1 Integrasi ke Bus AXI4-Lite
    4.3.2 Implementasi UART
    4.3.3 Implementasi I2C Controller
    4.3.4 Hasil Verifikasi Simulasi dan Hardware
    4.3.5 Hang pada uart_puts() akibat Linker Script
4.4 Hasil Pengujian Fungsional pada Hardware               (T4, dulu 4.3)
4.5 Maximum Operating Frequency (Fmax) dan Resource Utilization (T4)
    4.5.1 Resource Utilization Desain Akhir                  (baru, 2026-11-02)
    4.5.2 Resource Utilization Periferal UART dan I2C        (dulu bagian dari subbab periferal)
    4.5.3 Eksperimen A: Repeatability                        (masih data lama, E20)
    4.5.4 Eksperimen B: Sensitivitas Seed                    (data 64 KB, 20 seed)
    4.5.5 Batasan Analisis Timing                            (baru, C14)
4.6 Perbandingan dengan Penelitian Terdahulu
```

Cadangan sebelum perubahan: `backup/2026-11-02/chapter-1.before-rumusan.tex`, `backup/2026-11-02/chapter-4.before-kerangka.tex`, dan `backup/2026-11-02/chapter-4.before-sinkron-angka-45.tex` (sebelum 4.5 ditulis ulang).

## Kerangka Bab 4 versi pengujian (hibrida, disetujui penulis 2026-11-05, DITERAPKAN ke `chapter-4.tex` 2026-11-05)

Arahan dosen: Bab IV hanya membahas hasil pengujian implementasi, simulasi sebagai pelengkap. Subbab utama tetap per tujuan (syarat template), isinya hanya pengujian U1–U13 dari Tabel Skenario Pengujian di Bab III 3.7.1 (`Tab: Skenario Pengujian`). Pola tiap uji: tujuan uji → skenario → kriteria → hasil (foto/screenshot/angka) → pembahasan → (pelengkap simulasi).

```
Pengantar + tabel ringkasan hasil U1–U13 (ID, uji, tujuan, level, hasil)
4.1 Pengujian Implementasi RTL pada Board (T1)
    4.1.1 U1 Implementasi RTL termodifikasi       ← isi 4.1.1 sekarang (alur toolchain dipangkas, sudah ada di Bab III)
    4.1.2 U2 Pembanding tanpa modifikasi tri-state ← isi 4.1.2 sekarang. Pelengkap: riscv-tests, one-hot (DITAHAN, belum diringkas)
4.2 Pengujian Program Loading (T2)
    U3 ← paragraf upload 4.2 + waktu upload terukur (BELUM ADA). Pelengkap: waveform frame SPI
    Keluar ke Bab III 3.6: ukuran HAL 169 byte, -lgcc
4.3 Pengujian Periferal UART dan I2C (T3)
    4.3.1 U4 UART  ← baris board Tabel Verifikasi + uart_stress, uart_baud. Screenshot terminal (BELUM ADA)
    4.3.2 U5 I2C   ← baris board + oled_i2c_stress per DIV (D18). Foto OLED (BELUM ADA)
    Pelengkap: baris simulasi Tabel Verifikasi (unit + SoC) jadi ringkasan, peta alamat 38/38
4.4 Pengujian Fungsional Sistem (T4)
    U6 LED/switch, U7 seven-segment, U8 encoder, U9 OLED bit-bang, U10 mul_test (pindah dari 4.2). Foto board (BELUM ADA)
4.5 Pengujian Kinerja (T4)
    4.5.1 U11 Resource utilization
    4.5.2 U12 Repeatability (E20)
    4.5.3 U13 Sensitivitas seed
    4.5.4 Batasan analisis timing (pembahasan)
4.6 Perbandingan dengan Penelitian Terdahulu
```

Penerapan 2026-11-05 (cadangan `backup/2026-11-05/chapter-{3,4}.before-restruktur-hibrida.tex`):
- Pengantar Bab IV + longtable `Tab: Ringkasan Hasil Uji` (ID, pengujian, tujuan, *level*, hasil).
- 4.1: 4.1.1 U1, 4.1.2 U2 + 4.1.2.1 Pelengkap Simulasi (*one-hot*, *riscv-tests*, *waveform*, teks tidak diubah). Kalimat POR pindah ke U1.
- 4.2: 4.2.1 U3 (seluruh *firmware* U4–U10 dimuat lewat SPI), 4.2.2 Pelengkap Simulasi (`spi_axi_master_tb`, teks tidak diubah). Ukuran HAL 169 *byte* dan riwayat `-lgcc` dipindah ke Bab III 3.6.
- 4.3: 4.3.1 U4 (`Tab: Uji Board UART`), 4.3.2 U5 (`Tab: Uji Board I2C`, + paragraf DIV 403,2 kHz dan keterbatasan), 4.3.3 Pelengkap Simulasi (peta alamat 38/38 + `Tab: Verifikasi UART I2C` kini hanya baris unit/SoC). `oled_stress.c` dipindah ke U9.
- 4.4: tabel `Tab: Uji Fungsional` U6–U10 + paragraf U7, U9 (`ihold`), U10 (`mul_test` dari 4.2). Butir UART/I2C lama dihapus karena duplikat 4.3.
- 4.5: 4.5.1 U11 (4.5.1.1 Desain Akhir, 4.5.1.2 Periferal), 4.5.2 U12, 4.5.3 U13, 4.5.4 Batasan *timing*. "Eksperimen A/B" diganti "pengujian U12/U13". Label lama dipertahankan.
- TODO baru di naskah: `% TODO U3` (waktu *upload*), `% TODO F23` per uji (foto/*screenshot*), `% TODO D18`.

Status bukti per uji: U1 perlu E21 (bitstream final). U2, U13 lengkap. U3 kurang waktu upload. U4, U5 perlu ulang di bitstream final (E21) + screenshot/foto. U6–U9 perlu foto + E21. U10 lengkap (board 50 MHz). U11 kurang E22 (MULT). U12 menunggu E20.

---

## A. Prasyarat

- [x] **A1. Draf rumusan masalah dan tujuan di Bab 1** (2026-11-02). Teks template dan kotak contoh di 1.2 dan 1.3 diganti.
  - [ ] Perlu ditinjau penulis dan pembimbing. Kalau tujuan berubah, peta subbab di atas ikut berubah.
  - [ ] Latar Belakang (1.1) masih template. Perlu ditulis agar mendukung keempat rumusan, misalnya: belum ada *port* mriscv ke FPGA dengan *open-source toolchain*, `mriscv_vivado` memakai Vivado, dan memori serta *program loading* tidak tersedia di *repository*.
- [ ] **A2. Batasan Penelitian (1.4)** masih template. Kandidat isi: hanya Basys3/XC7A35T, ISA RV32I (+Zmmul), tanpa *interrupt* (IRQ tidak tersambung), *Fmax* dari nextpnr-xilinx bukan *timing sign-off*, dan periferal DAC/ADC/SPI *slave* tidak dipakai.

## B. Struktur Bab 4

- [x] **B3. Susun ulang subbab per tujuan** (lihat kerangka di atas).
- [x] **B3a. Paragraf pembuka** ditulis ulang untuk memetakan subbab ke tujuan. Angka RAM sengaja tidak disebut.
- [ ] **B4. Paragraf penutup per tujuan** di akhir 4.1, 4.2, 4.3, 4.4, dan 4.5. Tempatnya sudah ditandai `% TODO B4`. Ditulis setelah angka di bagian C final.
- [x] **B5. Gaya judul dan penekanan.** (2026-11-02: seluruh prosa Bab 4 dirapikan dengan humanizer. Cadangan: `backup/2026-11-02/chapter-4.before-humanizer.tex`.)
  - [x] Judul subbab yang bernada jurnalistik sudah diformalkan (2026-11-02).
  - [x] Kurangi `\textbf` untuk penekanan di badan teks (misalnya **keliru**, **wajib**, **tidak**, **dibatalkan**).
  - [x] Ganti "Menariknya" di 4.6.
  - [x] 4.1.4: kalimat "Investigasi ini mengoreksi status modifikasi … dari semula opsional" bernada catatan kerja. Tulis ulang sebagai hasil.
- [x] **B5a. Tabel ringkasan modifikasi RTL (dulu Tabel 4.1) dihapus** (2026-11-02). Tabelnya tidak cocok dengan subbab 4.1.x. Pengantar 4.1 kini berupa paragraf yang merujuk ke tiap subbab. Isi baris `bus_sync_sf.v` dipindah ke 4.1.6: modul ini tidak dipakai di desain akhir, terlihat dari log `synth_log_ram64_seed17.txt` baris 1126 "Removing unused module". Angka "152 baris" tidak bisa diverifikasi, jadi dibuang. Isi baris XDC dipindah ke 4.1.7 dan dikoreksi: isinya penetapan pin dan I/O standard, sedangkan `create_clock` diabaikan nextpnr. Cadangan: `backup/2026-11-02/chapter-4.before-hapus-tabel41.tex`.
- [x] **B5b. Subbab 4.1.3 (Konstruksi *Negedge* pada `AXI_SP32B1024.v`) dihapus atas permintaan penulis** (2026-11-02). Penomoran bergeser: *tri-state* jadi 4.1.3, `addr_mask` 4.1.4, `spi_axi_master` 4.1.5, hasil sintesis 4.1.6. Rujukan di item lain yang memakai nomor lama (C12, D15, D16) mengacu ke nomor sebelum perubahan ini. Tiga `\ref{subsec:negedge}` dirapikan, yaitu di pengantar 4.1, akhir 4.3.5, dan *resource* 4.5.1. Angka 48 FF *negedge* tetap ada di 4.5.1 dan 4.5.5. Cadangan: `backup/2026-11-02/chapter-4.before-hapus-413.tex`.
- [x] **B5c. Penyederhanaan Bab 4 (humanizer kedua, 2026-11-02).** Hasilnya 546 → 514 baris dan sekitar 16% lebih pendek. Yang dihapus dari 4.1.3: Langkah 1 (Yosys mode stat, 32 *warning*, 1689–1691 *cell*), blok biner `INIT_FILE`, dan pembahasan kelemahan desain uji kontrol. *Itemize* lima butir dampak *tri-state* dijadikan satu paragraf. Paragraf metodologi 4.1.4 digabung ke paragraf sebelumnya. Rincian ronde `oled_i2c_stress` (1.044 *byte*/*frame*, 16 *frame*, 512×2 transaksi) diringkas. `scan_cnt`/`an=` di butir *seven-segment* dihapus. Cadangan: `backup/2026-11-02/chapter-4.before-humanizer2.tex`.
- [x] **B5d. Bab 3 dirapikan dengan humanizer** (2026-11-02, aturan sama dengan Bab 4). Panjangnya 64,4 → 60,8 ribu karakter. Paragraf panjang dipecah (hierarki *slave*, `MULT.v`, *address map*, UART, I2C, analisis kuantitatif). Dua titik koma di Tabel Alat diganti. Butir 2 alur tugas akhir dikoreksi: "penyesuaian *interconnect* untuk menghindari *timing violation*" menjadi "penggantian *latch* dengan *flip-flop*", sesuai 4.1.2. Cadangan: `backup/2026-11-02/chapter-3.before-humanizer.tex`.
- [x] **B5e. Rancangan dipindah ke Bab III, Bab IV hanya hasil** (2026-11-02).
  - Bab III mendapat dua subbab baru: 3.5 Rancangan Modifikasi RTL (`SP32B1024`, *latch*, *tri-state*, `spi_axi_master`, konfigurasi parameter `axi4_interconnect`, *top module*/POR) dan 3.6 Rancangan *Program Loading* dan *Firmware* (*frame* SPI, *reset* NOP, HAL, SSD1306, opsi kompilasi). Listing HAL UART, *wired-AND*, HAL I2C, dan perhitungan DIV 403,2 kHz masuk ke 3.4.3.
  - Bab IV: 4.1 Hasil Modifikasi RTL (hasil sintesis, dampak *tri-state*, parameter *default* termasuk kasus `masters`/`slaves`). 4.2 hanya hasil (SCLK 100 kHz, ukuran HAL, `-lgcc`, `mul_test`). 4.3 berisi verifikasi peta alamat di pengantar, perbaikan *race* UART, hasil verifikasi (+ kinerja I2C), dan *hang*. Paragraf POR di 4.4 diganti satu kalimat yang merujuk ke 3.5.6.
  - Label baru: `sec:rancangan-modifikasi-rtl`, `subsec:rancangan-tristate`, `subsec:rancangan-param`, `subsec:rancangan-top`, `sec:rancangan-firmware`. Label `subsec:integrasi-uart-i2c` dan `subsec:impl-i2c` dihapus karena tidak dirujuk.
  - Cadangan: `backup/2026-11-02/chapter-{3,4}.before-pindah-rancangan.tex`.
- [x] **B5f. Arahan dosen (2026-11-05): Bab IV hanya hasil implementasi, simulasi sebagai pelengkap.** Cerita *debugging* dipindah ke Bab III. Cadangan: `backup/2026-11-05/chapter-{3,4}.before-pindah-debugging.tex`.
  - 4.1.3 Parameter *default* → Bab III 3.5.5 (`subsec:rancangan-param`), sebagai alasan *override* eksplisit.
  - 4.3.1 *Race* UART → Bab III 3.4.3 UART (setelah paragraf *receiver*), lengkap dengan kedua *listing*.
  - *Hang* `uart_puts()` (*linker script*) → Bab III 3.6. Paragraf LED *trap* LD15 dan `BUS_RST` → Bab III 3.5.6.
  - Paragraf pembuka Bab IV dan pengantar 4.1 disesuaikan. Label lama (`subsec:addr-mask`, `subsec:impl-uart`, `subsec:bss-align`) ikut hilang karena tidak pernah dirujuk.
  - Konten simulasi (uji *one-hot*, *riscv-tests*, *waveform*) **ditahan dulu** sesuai keputusan penulis, belum diringkas.
  - ~~Sisa: 4.3 kini hanya punya satu subbab.~~ Selesai lewat restruktur hibrida 2026-11-05 (4.3.1 U4, 4.3.2 U5, 4.3.3 Pelengkap Simulasi).
  - Bukti *hardware* yang akan diambil penulis: foto *board*, *screenshot serial terminal*, angka terukur (waktu *upload*, *throughput* `uart_stress`, laju `oled_i2c_stress`). *Logic analyzer* belum tersedia.
- [ ] **B6. Bab V**: isi atau keluarkan dari `main.tex`. Masih teks template.
- [x] **B7. Penempatan 4.3.5** (2026-11-05: selesai, dipindah ke Bab III 3.6, lihat B5f) (*hang* `uart_puts()`). Penyebabnya *linker script* (*firmware*), jadi bisa juga masuk 4.2. Sudah ditandai `% PERTIMBANGKAN`.
- [x] **B8. Pengantar 4.3** (2026-11-02, bersama C8) masih menyebut "tiga modul … `uart_tx.v`, `uart_rx.v`". Lihat C8.

## C. Sinkronisasi ke desain final (RAM 64 KB, 8 *slave*, `uart.v`)

- [x] **C7.** (2026-11-02) Yang tersisa hanya kemunculan riwayat (4.1.5, Eksperimen A, batasan *timing*). Listing `SP32B1024.v` diganti ke 16384 *word*. "RAM 32 KB" masih muncul di 4.1.1, 4.1.5, tabel 4.5, dan tabel 4.6. Ganti dengan 64 KB, kecuali yang memang menceritakan riwayat.
- [x] **C8. Subbab 4.3 masih memakai desain lama:** (2026-11-02) Ditambah kalimat riwayat penggabungan TX/RX, verifikasi `impl_axi_addrmap_tb` 38/38, dan `uart_set_div()` di *listing* HAL.
  - `uart_tx.v` + `uart_rx.v`, 9 *slave* → `uart.v` gabungan, 8 *slave* (`impl_axi.v:84`).
  - *Listing* `addr_mask`/`addr_use` (peta `0x4000+`) → peta `n<<16` dengan *mask* `0x3FFF`, sesuai Tabel Peta Alamat di Bab 3.
  - *Listing* HAL: `0x10080`/`0x10084` → `UART_BASE 0x50000`, register TXD/RXR/STAT/BDIV (`firmware/include/mriscv.h:25,104-107`).
  - Narasi *race* `start_pulse` dan `rd_pop` masih valid (`rtl/mriscv/mriscv_axi/UART/uart.v:72,164-175`). Ganti rujukan nama *file*-nya saja.
  - Kasus *warning port width mismatch* saat `slaves` dinaikkan ke 6 adalah riwayat. Tulis sebagai riwayat atau sesuaikan.
- [x] **C9. Kontradiksi dengan Bab 3.** (2026-11-02) Paragraf keterbatasan ditulis ulang dan dipindah ke akhir 4.3.4. Keterbatasan di 4.5.3 menyebut *baud rate* UART "tetap, hanya lewat parameter sintesis". Bab 3 sudah menjelaskan register BAUDDIV yang bisa diubah saat *runtime* (`uart_baud.c`: 115200/9600/230400/921600). Hapus atau perbaiki kalimat itu.
- [x] **C10. Tabel *resource*** (2026-11-02) Tabel 4.5.1 kini Terpakai/Tersedia/Persentase. Tabel "Sebelum/Sesudah" dihapus dan diganti baris proporsi di tabel *standalone* (4.5.2). (konvensi: LUT Yosys sudah termasuk INV, ditulis satu angka):
  - Tabel *standalone*: `uart` 161 LUT / 161 FF / 19 CARRY4, `i2c_master` 122 LUT / 100 FF / 10 CARRY4 (`synth_standalone_20261031_154210/`).
  - Desain penuh: 2730 LUT / 1655 FF / 16 RAMB36 / 252 CARRY4 / 0 DSP48.
  - Proporsi periferal terhadap desain penuh: 283 LUT ≈ 10,4%, 261 FF ≈ 15,8%.
  - Utilisasi chip: 2730/20.800 LUT ≈ 13,1%, 16/50 RAMB36 = 32%.
  - Tabel "Sebelum/Sesudah": butuh *baseline* dengan kapasitas RAM yang sama. Kalau tidak ada, ganti dengan perbandingan *standalone* terhadap desain penuh, sesuai kalimat Bab 3 baris 611.
  - Sebutkan di teks bahwa angka diambil dari Yosys, bukan nextpnr. Nextpnr menghitung 4353 LUT karena LUT1 ikut dihitung.
- [~] **C11. Data *Fmax* belum konsisten dengan Bab 3.** (2026-11-02) Eksperimen B sudah diganti data 64 KB (20 *seed*). Std ditulis **2,73 (standar deviasi sampel)**, sama dengan konvensi tabel lama. `seed_summary_ram64.md` menulis 2,67 (populasi). Paragraf *seed* 13 = 60,87 dihapus. Eksperimen A masih data lama dan diberi keterangan eksplisit di teks, menunggu E20. Eksperimen A dan B memakai RAM 32 KB dan target *default* (`PASS at 12.00 MHz`). Bab 3 menyatakan target 50 MHz.
  - Eksperimen B → `~/mriscv-spi/results/logs/seed_summary_ram64.md`: n=20, rata-rata 64,92 MHz, standar deviasi 2,67, median 64,85, rentang 59,55 (*seed* 16) sampai 69,44 (*seed* 15), semua PASS pada 50 MHz. *Seed* 15 dikunci di Makefile.
  - Eksperimen A → jalankan ulang (E20).
  - Paragraf *seed* 13 = 60,87 MHz (konfigurasi antara) dihapus atau dijadikan catatan riwayat. Kalimat "tidak dapat dibandingkan langsung dengan Eksperimen A dan B" juga hilang dengan sendirinya.
- [x] **C12.** (2026-11-02) Di 4.1.3, "47 *flip-flop negative-edge*" diganti **48** (46 `FDRE_1` + 2 `FDSE_1`, `synth_log_ram64_seed17.txt`).
- [x] **C13.** (2026-11-02) Persentase "≈30%" dihapus. Angka 651/248/103 masih yang lama, menunggu E22. `MULT.v` "651 LUT ≈ 30%" (4.5.1): sintesis ulang dengan konvensi yang sama (E22), lalu persentasenya dihitung terhadap 2730 LUT. **Selesai 2026-11-11:** angka 651 diganti 779/248/103 dari tabel submodul core (Tabel 4.6, Subsubbab 4.5.1.2 `subsec:resource-core`), proporsi 32,0% dihitung terhadap total tabel itu (2437 LUT), bukan terhadap 2730.
- [x] **C14. Batasan analisis *timing*** (2026-11-02, subbab baru 4.5.5) di 4.5: target 50 MHz menghentikan optimasi, *port* BRAM/LUTRAM `TMG_IGNORE`, dan 48 FF *negedge* dicek dengan satu periode penuh. Poin ini sudah ada di Bab 3 3.5.2. Bab 4 perlu membahas dampaknya, yaitu jalur *negedge* ke 16 BRAM dengan *fanout* 2× dibanding 32 KB. Tempatnya sudah ditandai `% TODO C14`.
- [x] **C15.** (2026-11-02) Baris *Fmax*/*resource* tidak ditambahkan karena data `mriscv_vivado` tidak tersedia. Tabel perbandingan 4.6: "BRAM 32 KB" → 64 KB, "UART TX/RX" → UART. Pertimbangkan menambah baris *Fmax* dan *resource*.

## D. Bukti yang sudah ada tetapi belum ditulis

- [~] **D15. Uji *tri-state* Yosys** (subbab sekarang 4.1.2) (2026-11-02: paragraf "Dampak terhadap fungsionalitas *core*" + Tabel Dampak *Tri-state* ditulis di 4.1.4, angka *standalone* 1983/1002 → 546/268 sudah masuk. Selisih *warning* terjawab: 64 = 32 *bit* × 2 jenis pesan. Sisa: frasa "*silent failure*" dan angka Langkah 1/2 yang berasal dari *run* lama.) (`synth_tristate_20261031_161539/summary.md`), masuk ke 4.1.4:
  - `lokal` (OR + 0): 1983 LUT / 1002 FF, 0 *warning*.
  - `lokal_tri` dan `upstream`: sekitar 546 / 268, sekitar 73% logika dibuang.
  - **Cek dulu jumlah *warning*:** `summary.md` mencatat 64, audit B3 mencatat 32 ("*multiple conflicting drivers*", semua *bit* `REG_FILE_inst.MEM_FILE.data_a`).
  - Narasi "Langkah 1/2" yang lama (1689–1691 *cell*, 128 *warning*) diganti atau diposisikan sebagai pengamatan pada desain penuh.
  - [x] Perhalus frasa "*silent failure*" (dihapus 2026-11-02), karena Yosys mengeluarkan *warning*. Yang lolos hanya *pass* `check`.
- [x] **D16. Uji *one-hot write-back*** (2026-11-05: ditulis di 4.1.2 + Tabel Uji *One-hot*, paragraf *positive control* lama diganti) (`sim_onehot_20261102_144718/summary.md`), masuk ke 4.1.4 (sekarang 4.1.2):
  - 5 *firmware*, 346.937 *write-back*, 0 kali >1 *gate* aktif, 0 kali >1 `rd_*` bukan nol, 0 *write-back* tanpa *gate*.
  - Per unit: ALU 255.427, UTIL 50.263, MEM 41.047, MULT 200, IRQ 0.
  - Batasan: empiris, hanya instruksi yang dieksekusi *firmware* uji.
  - Revisi paragraf "*Status pengujian lanjutan* … *positive control* … belum dilaporkan". Semua uji fungsional di 4.4 sudah berjalan pada RTL yang dipatch, jadi bisa dijadikan *positive control*.
- [x] **D17. USANG** (2026-11-05): Tabel 4.1 sudah dihapus (B5a), daftar modifikasi kini di Bab III 3.5, dan kalimat "enam modifikasi" tidak ada lagi di naskah. Isi lama untuk referensi:
  - Perubahan *tri-state* mencakup `mriscvcore.v` dan 5 unit: ALU, MEMORY_INTERFACE, MULT, UTILITY, IRQ (audit B3).
  - Tambahkan `spi_axi_slave.v` (`if (rready)` → `if (rvalid && rready)`) dan `AXI_SP32B1024.v` (alamat `[9:0]` → `[13:0]`).
  - Teks pengantar menyebut "enam modifikasi". Sesuaikan jumlahnya.
- [x] **D16b. *riscv-tests* dengan *testbench* bawaan *upstream*** (2026-11-05: ditulis di 4.1.2 + Gambar *waveform write-back* dan transaksi AXI) (`sim_upstream_tb.sh`, ditemukan 2026-11-03), masuk ke 4.1.4 (sekarang 4.1.2) di samping D16:
  - `mriscvcore_tb.v` + 41 *test* rv32ui/rv32um (alur `Makefile`/`firmware/` *upstream* mriscvcore @ `1e94fa9`): **41/41 OK** pada *core* lokal (AND-OR) dan *core upstream* (tri-state).
  - *Trace* bus RD/WR kedua versi identik (13.576 transaksi: 13.126 baca + 450 tulis, tercatat 2× jadi 27.152 baris), selesai pada waktu yang sama (1.832,82 µs). Artinya modifikasi *write-back* tidak mengubah perilaku *core* pada level bus.
  - Catatan untuk naskah: model memori *testbench* mencatat tiap transaksi 2×, sama pada *upstream*.
  - Batasan: simulasi `iverilog` memodelkan `z` dengan benar, jadi uji ini menunjukkan kesetaraan perilaku, bukan masalah sintesis tri-state (itu D15).
  - Gambar pendukung: `core_writeback` vs `core_writeback_upstream` (lihat F23).
- [ ] **D18.** TODO di 4.3.4: durasi atau jumlah ronde `oled_i2c_stress` yang diamati di *board*.
- [x] **D19.** (2026-11-05: selesai lewat Tabel Skenario Pengujian U1–U13 di Bab III 3.7.1, kalimat "lima sasaran" diganti "skenario U1 sampai U10") Jumlah sasaran uji: Bab 3 menyebut "lima sasaran", Bab 4 mendaftar enam (I2C *hardware* dipisah dari OLED). Samakan.

## E. Data yang perlu dijalankan penulis

Saya bisa menyiapkan *script*-nya.

- [x] **E20.** *Repeatability* n=5 pada desain 64 KB dengan `--freq 50`, dimulai dari `make clean` setiap *run*. Selesai 2026-11-26 pada salinan `git archive` HEAD 597c578: 5/5 run = 69,44 MHz, 2730 LUT, 1655 FF, 16 BRAM; json/fasm/frames identik byte demi byte (.bit beda hanya timestamp header). Working tree dengan header komentar uart.v/i2c_master.v memberi 2758 LUT / 63,47 MHz, jadi header jangan di-commit. Naskah: Tabel 4.12 hlm. 92.
- [x] **E21. Uji ulang di *board* dengan *bitstream* final** (`bitstreams/basys_50mhz_ram64_seed15.bit`). `seed_summary_ram64.md` mewajibkan uji *board* karena jalur *negedge* ke BRAM tidak masuk analisis *timing*. *Firmware* yang diuji: `uart_stress`, `mul_test`, `oled_i2c_stress`, *firmware* besar, dan `encoder_oled.c` (belum diuji ulang sejak jalur I2C diubah menjadi *wired-AND*).
- [x] **E22.** Diganti `synth_resource_per_modul.sh` (dijalankan user, hasil `synth_resource_20261110_234717/`): `mriscvcore` standalone `-noiopad` dengan `keep_hierarchy` per submodul. Total 2437 LUT/1428 FF, lebih besar 454 LUT/426 FF dari core flat 1983/1002, jadi dibaca sebagai proporsi. Baris flat skrip (2739 LUT) beda 9 LUT dari `make synth` (2730, dicek ulang 2026-11-11, `~/mriscv-spi/synth_log.txt`), pegangan tetap 2730. Tabel blok SoC tidak dipakai karena `axi4_interconnect` 1386 LUT tidak masuk akal (seluruh logika di luar core pada desain flat sekitar 756 LUT).
- [ ] (Opsional) Ukur ulang klaim HAL *header-only* "hemat 169 *byte*" (4.2) pada *toolchain* dan *firmware* sekarang.

## F. Penyajian

- [~] **F23. Gambar Bab 4.** Kandidat gambar:
  - foto *board*: LED, *seven-segment*, OLED (4.4)
  - *screenshot* *serial terminal* `uart_stress`/`uart_echo` (4.3.4 atau 4.4)
  - *waveform* simulasi UART TX atau transaksi I2C (4.3.4)
    - [x] 2026-11-10: sudah di Bab III 3.8.2 (`wave_uart_tx`, `wave_uart_rx`, `wave_i2c_write`, sumber `sim_uart_i2c_tb.sh`).
  - grafik batang *Fmax* per *seed* dengan garis 50 MHz (4.5.2)
  - *waveform* dari *testbench* bawaan *upstream* (2026-11-03, `bash sim_upstream_tb.sh` → `sim_upstream_<waktu>/fig/*.pdf`):
    `core_writeback` + `core_writeback_upstream` (4.1.4, AND-OR vs tri-state), `core_axi` (4.1),
    `spi_master_write` + `spi_master_axi` (4.2, *program loading*), `spi_slave` + `spi_slave_end`, `gpio` (opsional)
  - [x] 2026-11-05: `core_writeback`(+`_upstream`), `core_axi` masuk 4.1.2, `spi_master_write`/`spi_master_axi` masuk 4.2 (PDF di `contents/chapter-4/img/wave_*.pdf`). Grafik *Fmax* per *seed* (pgfplots) masuk 4.5.4. Sisa: foto *board* dan *screenshot serial terminal*.
  - Catatan: nomor gambar Bab 4 mulai dari 4.8 karena *counter figure* tidak di-*reset* per bab (`figurewithin=none` di `thesisdtetiugm.cls`), sedangkan tabel di-*reset*. Bawaan template, belum diubah.
- [ ] **F24.** Aturan gaya: tanpa titik koma dan em-dash, istilah teknis memakai `\textit{}`.
- [ ] **F25.** Setelah Bab 4 final: Bab VI per tujuan (T1–T4), lalu intisari dan *abstract*.

## Urutan pengerjaan yang disarankan

1. Tinjau draf rumusan masalah dan tujuan (A1), lalu Latar Belakang (A1) dan Batasan (A2).
2. Sinkronisasi angka (C7–C15).
3. Masukkan bukti baru (D15–D17).
4. Jalankan E20–E22, lalu isi hasilnya.
5. Gambar (F23), paragraf penutup per tujuan (B4), dan perapian gaya (B5).
6. Bab VI.

## Catatan 2026-11-11: target P&R 100 MHz

- User menjalankan P&R dengan `--freq 100 --seed 15` (log `~/mriscv-spi/synth100_log.txt`). Fmax tetap 69,44 MHz. Placement, routing, timing cost, dan critical path identik dengan target 50 MHz (dibandingkan baris per baris tanpa waktu proses, budget, dan histogram slack). nextpnr berhenti dengan `ERROR ... FAIL at 100.00 MHz`, tidak ada bitstream.
- Alasan "placer berhenti mengoptimasi setelah target 50 MHz tercapai" dihapus dari Bab III (paragraf sign-off di Analisis Kuantitatif) dan Bab IV (`subsec:batasan-timing`, kini "dua hal"). Bab IV mendapat paragraf temuan target 100 MHz. Bab III juga: "port tulis" menjadi *write port*. Backup: `backup/2026-11-11/chapter-{3,4}.before-batasan-timing.tex`.
- Sisa di repo mriscv-spi: `basys.fasm` dari run 100 MHz lebih baru dari `basys.json`, `basys.bit` tidak ada. Sebelum upload: `rm -f basys.fasm basys.frames && make synth`.

## Catatan 2026-11-11: placeholder foto (F23)

- Makro `\fotouji` di awal `chapter-4.tex`: menampilkan `contents/chapter-4/img/foto/<nama>.jpg` atau `.png` jika ada, kotak PLACEHOLDER merah jika belum.
- Nama berkas: `foto_u1_ledshow` (U1), `ss_uart_stress`, `ss_uart_baud` (U3), `foto_oled_hw`, `foto_oled_i2c_stress` (U4), `foto_switch_led` (U5), `foto_sevensegment` (U6), `foto_encoder_7seg` (U7, belum ada, encoder tidak dibawa), `foto_oled_bitbang` (U8).
- Backup: `backup/2026-11-11/chapter-4.before-placeholder-foto.tex`.
- 2026-11-11: slot `ss_uart_stress`/`ss_uart_baud` dihapus. U3 kini memakai log teks (`~/log_uart/uart_stress.log`, `cek_uart_stress.py`): 3443 baris/20 s, 0 rusak, 0 counter terlewat, counter 0x259-0xFCB, 98,6% throughput teoretis. Angka lama 3202 (bitstream sebelum 64 KB) diganti di ringkasan U3, Tabel Uji Board UART, dan paragraf penutup 4.3. `basys.bit` 15:43 identik dengan arsip `basys_50mhz_ram64_seed15.bit` kecuali 7 byte tanggal/jam di header. Sisa U3: log `uart_hello`, `uart_echo` (+`?`), `uart_baud` per baud.
- 2026-11-11 17:01: `uart_hello` direkam ke `uart_stress.log` sehingga log stress (3443 baris) tertimpa. Berkas diganti nama ke `~/log_uart/uart_hello.log` (8 baris "Hello UART @ mriscv", semua benar, 20 s). Angka 3443 di naskah tetap (sudah diperiksa sebelum tertimpa), tetapi log mentahnya perlu direkam ulang sebagai bukti.
- 2026-11-11 17:07: log `uart_stress` direkam ulang: 3428 baris, 0 rusak, 0 terlewat, counter 0x271-0xFD4, 98,2%. Naskah diperbarui ke angka ini (log tersimpan). `cek_uart_stress.py` kini mengenali log stress, hello, dan mul_test secara otomatis. `uart_hello.log`: 8 baris diperiksa, lulus.
- 2026-11-11 17:25: `mul_test.log` pada bitstream final: 6 ringkasan 200/200 dalam 20 s, 0 FAIL. Paragraf U9 diperbarui dengan cuplikan log. (Rekaman 17:22 berisi uart_hello karena upload belum masuk, sudah ditimpa.)
- 2026-11-11 17:32: `uart_echo` diuji dengan `uji_uart_echo.py` (log `~/log_uart/uart_echo_{satu,burst_2stop,burst}.log` + `.bin`). Satu-per-satu dan kontinu 2 stop bit: 4080/4080, ovr=0 ferr=0. Kontinu 1 stop bit: 52 hilang (tiap 76-77 byte), 0 berubah, ovr>=9, ferr=0. Masuk Bab IV sebagai Tabel 4.3 `Tab: Uji UART Echo` + paragraf, dan kalimat kuantitatif di paragraf keterbatasan 4.3. Sisa U3: `uart_baud`.

- 2026-11-11: uart_baud.c diuji ulang pada bitstream final dengan uji_uart_baud.py, keempat baud LULUS
  (~/log_uart/uart_baud_{115200,9600,230400,921600}.log). Tabel `Tab: Uji UART Baud` ditambahkan di U3,
  TODO F23 log uart_baud dihapus. U3 kini lengkap pada bitstream final.

- 2026-11-11 18:10: 4 foto dipasang (salinan dari unggahan penulis, nama asli tetap ada): ledshow.jpeg → foto_u1_ledshow,
  uart-hello.jpeg (isinya OLED "Hello World", diputar 90°) → foto_oled_hw, hw-stress.jpeg → foto_oled_i2c_stress,
  switch-oled.jpeg → foto_switch_led. Teks: deskripsi foto U1 (LED 0x16 + seven-segment) dan layar status stress
  (RND 0016 = 22 ronde, NAK/ERR 0, sebagian D18). Sisa placeholder: foto_sevensegment, foto_encoder_7seg, foto_oled_bitbang.
  Backup: backup/2026-11-11/chapter-4.before-foto.tex.
- 2026-11-11 18:25: sevensegment.jpeg → foto_sevensegment (counter 0xCF), oled-stress.jpeg (diputar 90°) → foto_oled_bitbang
  (RND 0001, FRM 0x27 = 39, ERR 0). Paragraf U6/U8 diberi deskripsi foto. Sisa placeholder: foto_encoder_7seg (U7).
  Backup: backup/2026-11-11/chapter-4.before-foto2.tex. foto_switch_led dan foto_sevensegment kemudian diputar ke landscape.
- 2026-11-11: Bab Kesimpulan dan Saran (chapter-6.tex, tercetak sebagai BAB V karena chapter-5 dinonaktifkan, sesuai Sistematika
  Penulisan) ditulis: 4 butir kesimpulan per tujuan + 5 saran (timing negedge/BRAM, FIFO RX + interrupt inirr, bootloader UART,
  CoreMark/daya, alur ASIC OpenLane/SKY130). TODO E20 ditandai di butir 4c. Sisa F25: intisari dan abstract.
  Backup: backup/2026-11-11/chapter-6.before-kesimpulan.tex.
- 2026-11-11: kalimat "kebenaran desain pada 50 MHz dikonfirmasi ... bitstream final" dihapus dari butir 4d Kesimpulan (permintaan penulis).
  Intisari dan Abstract ditulis (3 paragraf, masing-masing 1 halaman, kata kunci: RISC-V, System-on-Chip, FPGA,
  open-source toolchain, AXI4-Lite). Backup: backup/2026-11-11/{intisari,abstract}.before-isi.tex. F25 selesai (draf).

- 2026-11-23: E21 ditutup. Uji board pada bitstream final dilakukan 2026-11-11 (log ~/log_uart, foto F23); penulis menyatakan aman. Komentar TODO E21 di chapter-4.tex dibersihkan.
