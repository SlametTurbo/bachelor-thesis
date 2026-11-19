# Action items Bab III

Hasil perbandingan Bab III terhadap skripsi William dan Muhajir (Achmad Muhajir), 2026-11-10.
Kedua skripsi hanya dipakai sebagai contoh format dan tidak dikutip.
Perbandingan dilakukan dari teks PDF, sehingga isi gambar hanya diketahui dari keterangannya.

Keputusan: sistem operasi yang ditulis di naskah adalah **Ubuntu 26.04 LTS**.

## Perbandingan

| Aspek | Muhajir | William | Bab III naskah (sebelum revisi) |
|---|---|---|---|
| Panjang | 32 halaman | 16 halaman | 27 halaman |
| Urutan | Alat, metode, alur, hierarki, modifikasi, tahapan *build*, skenario, keterbatasan, AI | Alat, arsitektur, hierarki, alur, pengujian, analisis | Alat, metode, alur, hierarki, modifikasi, *program loading*, analisis |
| Daftar alat | 8 alat, termasuk sensor, OLED, kabel | 4 alat, dengan spesifikasi laptop | 3 alat, tanpa KY-040 dan OLED |
| Versi *software* | Sebagian | Ada | Tidak ada (ada di Bab II) |
| Diagram alur penelitian | Ada (Gambar 3.8) | Ada (Gambar 3.11) | Tidak ada |
| Tahapan *build* dan *deployment* | 3.6, enam subbab berdiagram | *Environment setup* (3.1.3) | Tidak ada |
| Arsitektur | Hierarki dan blok Verilog | Blok SoC, FSM *bridge*, alur *core* ke register | Hierarki, blok modul, *register map*, tanpa diagram FSM |
| Modifikasi | Di Bab III, kode sebagai gambar bernomor | Di Bab IV sebagai "Tantangan" | Di Bab III, 11 *listing* tanpa nomor |
| Skenario uji | Tabel 3 jenis | 4 skenario naratif | Tabel 12 skenario dengan kriteria |
| Metode analisis | Sintesis dan validasi | Utilisasi, *timing*, daya | *Fmax*, *repeatability*, *seed*, batas analisis *timing* |
| Pernyataan penggunaan AI | Ada (3.9) | Ada (di dalam 3.4) | Tidak ada |

## Daftar kerja

- [x] 1. Diagram alur pada subbab Alur Tugas Akhir.
- [x] 2. Subbab tahapan implementasi, dari sintesis sampai pemrograman *board*, memakai draf `contents/chapter-3/catatan_instalasi_untuk_bab3.tex`. Ditempatkan setelah Rancangan Modifikasi RTL.
- [x] 3. Tabel alat: tambah KY-040, SSD1306, kabel, dan spesifikasi komputer.
- [x] 4. Tabel *software*: tambah Python, nama *serial terminal*, dan nomor versi. Versi dipindah dari Bab II.
- [x] 5. Sitasi atau URL *repository* mriscv.
- [x] 6. Diagram *state* `FSM.v`.

## Daftar kerja tahap kedua

- [x] 1. Diagram blok `spi_axi_master.v`.
- [x] 2. Gambar format *frame* SPI dan urutan *upload*.
- [x] 3. Diagram koneksi dan tabel pin (Pmod JA dan pin SPI belum disebut).
- [x] 4. Rumus analisis kuantitatif: rata-rata, standar deviasi sampel, *safety margin*, dan persentase utilisasi.
- [x] 5. Alur kompilasi *firmware* dari C sampai `make prog`.
- [x] 6. Hasil simulasi (`spi_axi_master_tb`, peta alamat 38/38, `Tab: Verifikasi UART I2C`, beban *firmware* I2C 79%, simulasi `mul_test.c`) dipindah dari Bab IV ke Bab III 3.8 Verifikasi Simulasi (`sec:verifikasi-simulasi`), isi belum diringkas (2026-11-10). Metode Analisis kini 3.9, pernyataan AI kini 3.10. Cadangan: `backup/2026-11-10/chapter-{1,3,4}.before-pindah-simulasi.tex`.
- [x] 7. *Waveform* `uart_tb.v` (TX, RX) dan `i2c_master_tb.v` (START, *address*, *clock stretching*) ditambahkan ke 3.8.2 (2026-11-10). Sumber: `sim_uart_i2c_tb.sh`, 24 dan 20 pemeriksaan lulus pada RTL terbaru.
- [x] 8. GTKWave di tabel *software*, tahap simulasi di Gambar alur, cara menjalankan simulasi di 3.8, dan "bila" menjadi "jika" (2026-11-10).

## Pertimbangan, belum dikerjakan

- [ ] **Uji kepatuhan RV32I dengan riscv-tests.** Saat ini hanya instruksi perkalian yang punya skenario khusus, sehingga penguji bisa bertanya bagaimana seluruh instruksi RV32I dibuktikan benar. Hasil 41/41 (identik dengan *core* upstream) pernah ditulis di 4.1.2, lalu dihapus bersama U2 lama atas keputusan penulis pada 2026-11-05. Memasukkannya lagi berarti membalik keputusan itu. Alternatifnya, simpan sebagai bahan jawaban sidang (cadangan: `backup/2026-11-05/chapter-4.before-hapus-u2.tex`).
- [ ] **Alur satu transaksi dari *core* ke register periferal**, seperti 3.3.3 William. Cukup satu contoh, misalnya penulisan ke LED.
- [ ] **Nomor dan *caption* untuk seluruh *listing*** agar bisa dirujuk dari teks.
- [x] **Pernyataan penggunaan AI.** Ditulis sebagai subbab 3.9 (2026-11-10). Baru menyebut Claude, tambahkan *tool* lain jika ada.

## Tidak perlu ditiru

- Estimasi daya William, karena Bab I sudah mengecualikannya.
- Subbab keterbatasan Muhajir, karena sudah tercakup di Batasan Penelitian dan Analisis Kuantitatif.
- Pemindahan modifikasi ke Bab IV seperti William. Pembagian Bab III dan IV disengaja mengikuti arahan dosen.
