# Audit Bab 3 terhadap repo `~/mriscv-spi`

Tanggal audit: 2026-10-31
Naskah: `contents/chapter-3/chapter-3.tex` (nomor baris per tanggal audit)
Sumber pembanding: `~/mriscv-spi` (HEAD `6945684` + perubahan belum di-commit), `CLAUDE.md` repo, serta *upstream* `onchipuis/mriscv` dan `onchipuis/mriscvcore`.

Status: **belum ada perubahan pada naskah**. Kolom "Usulan" adalah rencana perbaikan.

Perubahan RTL sejak pengecekan sebelumnya hanya berupa komentar (`impl_axi.v`, `basys3_top.v`, `i2c_master.v`). Peta alamat, RAM 64 KB, dan *register map* tetap sesuai dengan naskah.

---

## A. Kesalahan fakta

### A1. Penyebab *trap* (3.4.2, baris 215)
- **Naskah:** *state trap* aktif "ketika ditemukan instruksi ilegal atau *bus error*".
- **Repo:** `rtl/mriscv/mriscvcore/FSM/FSM.v`
  - baris 51: `assign err = ~aligned_mem;` (akses memori tidak *aligned*)
  - baris 37: `is_illisn = &codif || (codif == 12'b000011110011)` (instruksi ilegal, termasuk kode EBREAK/CSRRW)
  - Tidak ada mekanisme *bus error*. `axi4_interconnect` tidak punya DECERR, dan akses ke alamat tak terpetakan menggantung bus, tidak memicu *trap*.
- **Usulan:** ganti "*bus error*" dengan "*misaligned memory access*".
- **Status: SELESAI (2026-10-31).** Baris 215 kini berbunyi "...ketika ditemukan instruksi ilegal atau \textit{misaligned memory access}." Catatan: istilah "*bus error*" bisa dibela dalam konteks POSIX (SIGBUS), tetapi di konteks AXI/RISC-V istilah itu berarti respons *error* bus (SLVERR/DECERR) atau *access fault*. Pengecekan *alignment* di `MEMORY_INTERFACE.v` (baris 227–263) terjadi sebelum transaksi AXI dimulai.

### A2. Arti sinyal DSE pada GPIO (3.4.3.2, baris 388 dan 434)
- **Naskah:** *bit* [1] disebut "sinyal DSE (*output enable*)". Di baris 434: "Sinyal DSE tidak dihubungkan ke pin *board*, sehingga *output* selalu dalam keadaan aktif."
- **Repo:**
  - `completogpio.v` baris ~298: `DSE=DS;`, yaitu nilai yang hanya disimpan lalu dikeluarkan.
  - `CLAUDE.md` (GPIO HAL): DSE = *drive strength enable*, warisan ASIC, dan selalu di-set 1 oleh HAL.
  - `datanw` langsung men-*drive* LED tanpa *gating* DSE.
- **Koreksi atas catatan ini:** "*drive strength enable*" hanyalah tebakan dari nama (CLAUDE.md). Dokumentasi *upstream* tidak menjelaskan arti DSE, dan komentar `mriscv.h` justru menulis "enable/DSE". Yang terbukti dari kode:
  - `flipsdataw.v` menyimpan `Wdata[1]` ke `DS`, lalu `completogpio.v` mengeluarkannya apa adanya (`DSE=DS`).
  - DSE tidak memengaruhi `datanw`.
  - Di `basys3_top.v` (baris 64 dan 82), `gpio_DSE` tidak disambung ke pin mana pun.
- **Status: SELESAI (2026-10-31).** Narasi DSE dihapus seluruhnya karena tidak berfungsi di desain ini dan artinya tidak dapat dibuktikan:
  - baris 388: kalimat tulis pin kini hanya menyebut *bit* [0] → `datanw`
  - baris 390: `flipsdataw` disebut "register yang menyimpan nilai *output* untuk satu pin"
  - baris 434: kalimat "Sinyal DSE tidak dihubungkan…" dihapus
  - Gambar 3.5 tetap menampilkan `Wdata[1:0]` dan `DSE[7:0]` (keputusan penulis).
- **Persiapan sidang:** HAL menulis `(v&1)|0x2`, jadi *bit* 1 selalu di-set. Bila ditanya, jawaban yang bisa dibuktikan: *bit* 1 adalah sinyal DSE peninggalan rancangan ASIC mriscv. Nilainya hanya disimpan di `completogpio.v`, tidak memengaruhi *output*, dan tidak disambungkan ke pin di *top module* FPGA.

### A3. Sintesis *standalone* UART/I2C belum ada datanya (3.5.2, baris 611)
- **Naskah:** "setiap modul disintesis secara *standalone* dengan `synth_xilinx` pada Yosys untuk mengetahui jumlah LUT dan FF".
- **Repo:** tidak ada log atau angka sintesis *standalone* untuk `uart.v` maupun `i2c_master.v`. Yang ada hanya utilisasi keseluruhan per tahap (hitungan nextpnr): 4053 LUT / 1536 FF (tanpa I2C), lalu 4276 / 1636 (+I2C), lalu 4431 / 1696 (UART gabungan).
- **Usulan:** pilih salah satu:
  - jalankan `yosys -p "synth_xilinx -top uart"` dan `-top i2c_master` lalu simpan lognya; atau
  - hapus "cara pertama" dari naskah.
- **Status: DATA SUDAH ADA (2026-10-31).** Sintesis *standalone* dijalankan dengan `synth_standalone_periph.sh`.
  - Output: `synth_standalone_20261031_154210/` (summary.md, *_stat.txt, *.log)
  - Opsi: Yosys 0.38, `synth_xilinx -flatten -abc9 -noiopad -arch xc7`
  - Parameter sama dengan `impl_axi.v`
  - Repo: commit `6945684` + perubahan belum di-commit (hanya komentar)
  - Tidak ada *warning* sintesis

  | Modul | LUT2–6 | INV | LUT total | FF | CARRY4 | MUXF7/8 | LUTRAM | BRAM |
  |---|---:|---:|---:|---:|---:|---:|---:|---:|
  | `uart` | 140 | 21 | 161 | 161 (146 FDRE + 15 FDSE) | 19 | 0 | 0 | 0 |
  | `i2c_master` | 103 | 19 | 122 | 100 (93 FDRE + 7 FDSE) | 10 | 6 | 0 | 0 |
  | desain penuh (seed17 log, RAM 64 KB) | 2555 | 175 | 2730 | 1655 | 252 | 0 | 9 | 16 |

  Kedua periferal bersama-sama memakai 283 LUT (sekitar 10,4% dari 2730) dan 261 FF (sekitar 15,8% dari 1655), tanpa BRAM. Konvensi LUT (dengan atau tanpa INV) harus dipilih dan disebutkan di Bab 4.
- **Sisa pekerjaan:** kalimat kedua di baris 611 ("utilisasi keseluruhan … dibandingkan dengan konfigurasi sebelumnya") masih perlu:
  1. menyatakan bahwa angka diambil dari statistik Yosys, bukan nextpnr; dan
  2. mendefinisikan *baseline* dengan kapasitas RAM yang sama.

  Alternatif: kalimat itu diganti dengan perbandingan langsung angka *standalone* terhadap desain penuh.
- **Status: SELESAI (2026-10-31), cara 1.** Kalimat kedua di baris 611 kini berbunyi: "Kedua, jumlah LUT dan FF tiap modul dibandingkan dengan utilisasi desain penuh berdasarkan statistik Yosys untuk mengetahui proporsi *resource* yang dipakai oleh periferal."
- **Keputusan konvensi untuk Bab 4:** LUT ditulis sebagai satu angka total yang sudah mencakup INV, tanpa menyebut INV secara terpisah:
  - `uart` = 161 LUT / 161 FF
  - `i2c_master` = 122 LUT / 100 FF
  - desain penuh = 2730 LUT / 1655 FF / 16 RAMB36

  Angka lama 2555 LUT (tanpa INV) jangan dipakai lagi.

---

## B. Inkonsistensi dengan repo

### B1. `spi_axi_master.v` (dan beberapa modul lain) bukan modul *repository* murni
- **Naskah:** Gambar 3.3 (legenda baris 193) menandai `spi_axi_master` sebagai "modul *repository* mriscv". Baris 210 menyebut lima *slave* pertama berasal dari *repository* kecuali `SP32B1024.v`.
- **Repo (`CLAUDE.md`, "JANGAN DIRUSAK" no. 4):** `spi_axi_master.v` ditulis ulang menjadi *single clock domain* (445 → 101 baris). Modul lain yang dimodifikasi:
  - `spi_axi_slave.v`: perbaikan bug `rready` sebelum `arvalid`
  - `AXI_SP32B1024.v`: alamat `[13:0]`
  - `MEMORY_INTERFACE.v`, `ALU.v`, `mriscvcore.v`: *tri-state* diganti nilai 0/OR
- **Usulan:**
  - Beri `spi_axi_master` gaya legenda tersendiri ("modul *repository* yang ditulis ulang"), atau tambahkan catatan di teks.
  - Sebutkan di 3.4.1 bahwa beberapa modul *repository* dimodifikasi, dengan rujukan ke Bab 4.
- **Verifikasi `spi_axi_master.v` (2026-10-31, diff ke *upstream* `onchipuis/mriscv`):** ini bukan modifikasi kecil.
  - *Upstream*: 445 baris, dua domain *clock* (6 blok `always @(posedge SCLK)` + blok `posedge CLK` + blok kombinasional `always @(state)`).
  - Sekarang: 101 baris, semua `posedge CLK`, SCLK/CEB/DATA di-*oversample*. Header file menulis "DITULIS ULANG: single-clock (domain CLK), FPGA-routable".
  - Yang dipertahankan: *port* (identik), format *frame* `{instr[1:0], addr[31:0], data[31:0]}`, dan perilaku `PICORV_RST`.
  - Usulan kalimat: "`spi_axi_master.v` berasal dari *repository* mriscv, tetapi logika internalnya ditulis ulang menjadi *single clock domain* dengan *port* yang tetap sama."
- **Diff modul *slave* ke *upstream* (2026-10-31):**
  - `AXI_SP32B1024.v`: hanya lebar alamat `[9:0]` → `[13:0]`.
  - `spi_axi_slave.v`: satu baris, `if (rready)` → `if (rvalid && rready)`. Perbaikan *hang* CPU saat membaca *slave* ke-4.
  - DAC, ADC, `completogpio.v`, dan `flipsdataw.v`: identik dengan *upstream*.
- **Status: SELESAI (2026-10-31), keputusan penulis:**
  - Gambar 3.3 dan kalimat `spi_axi_master.v` (poin 1 dan 2) **tidak diubah**.
  - Baris 210 ditambah kalimat: "Beberapa modul dari *repository* tersebut dimodifikasi agar dapat disintesis dan berjalan pada FPGA." Kalimat ini ditaruh setelah kalimat `SP32B1024.v`, tanpa rujukan ke Bab 4.
- **Persiapan sidang:** bila ditanya modul mana yang dimodifikasi, jawabannya adalah daftar diff di atas, ditambah `spi_axi_master.v` (ditulis ulang, *port* sama) dan modul *core* (lihat B3).

### B2. Alasan modifikasi *interconnect* (3.3 butir 2, baris 73)
- **Naskah:** "penyesuaian struktur modul *interconnect* untuk memastikan *timing* yang andal dan menghindari *timing violation*".
- **Repo (diff ke *upstream*):** `axi4_interconnect.v` baris 186 dan 193. Blok `always @(m_axi_awvalid[..] or RST or m_axi_awaddr[..])` (dan versi `ar`-nya) punya *sensitivity list* yang tidak lengkap sehingga menghasilkan *latch*. Blok itu diganti `always @(posedge CLK)`, sehingga *decode* alamat menjadi *registered*.
- **Usulan:** ubah alasannya menjadi menghilangkan *latch* akibat *sensitivity list* yang tidak lengkap dengan menjadikan *decode* alamat *registered*. Ini selaras dengan butir 1 Alur yang sudah menyebut "struktur *latch*". Teks lama yang dikomentari di baris 626 bisa dijadikan acuan.
- **Koreksi audit (2026-10-31):** *latch* pada *upstream* **bukan** akibat *sensitivity list* yang tidak lengkap. *Sensitivity list*-nya lengkap. *Latch* terbentuk karena tidak ada cabang `else` (alamat ditahan saat `awvalid=0`), dan disengaja oleh perancang *upstream* (komentar "*Convert to latched array*"). Alasan di naskah ("memastikan *timing* yang andal dan menghindari *timing violation*") sudah tepat.
- **Status: SELESAI (2026-10-31), keputusan penulis: kalimat baris 73 dibiarkan apa adanya.**


### B3. Daftar modul yang *tri-state*-nya diganti (3.3 butir 2, baris 73)
- **Naskah:** hanya menyebut "*write-back path* register di dalam `mriscvcore` dan ALU".
- **Repo (diff ke *upstream* `mriscvcore`):**
  - `mriscvcore.v`: `.rd(rd)` bersama diganti `rd_alu`, `rd_mult`, `rd_util`, `rd_mem`, `rd_irq`, lalu `assign rd = rd_alu | rd_mult | rd_util | rd_mem | rd_irq;` (sesuai naskah)
  - `ALU.v` baris 382: `32'bz` menjadi `32'b0` (sesuai naskah)
  - `MEMORY_INTERFACE.v` baris 336 (*upstream*): `rd_en?Rdataq:32'bz` juga diubah, **belum disebut** di naskah
  - `axi4_interconnect.v` masih memakai `1'bz` dan sengaja **tidak** diubah, karena Yosys (`synth_xilinx`, *pass* TRIBUF) mengonversinya otomatis (0 TBUF di *netlist*)
- **Usulan:** tambahkan `MEMORY_INTERFACE.v`. Pertimbangkan juga satu kalimat bahwa *tri-state* di *interconnect* dibiarkan karena ditangani Yosys (lihat teks yang dikomentari di baris 702).
- **Koreksi cakupan:** diff lengkap ke *upstream* `onchipuis/mriscvcore` menunjukkan **kelima** unit diubah dari nilai *idle* `z` ke `0`, bukan hanya ALU dan MEMORY_INTERFACE:

  | File | *Upstream* | Sekarang |
  |---|---|---|
  | `ALU.v:382` | `32'bz` | `32'b0` |
  | `MEMORY_INTERFACE.v:336` | `32'bz` | `32'b0` |
  | `MULT.v:197` | `32'hzzzzzzzz` | `32'h0` |
  | `UTILITY.v:78` | `32'hzzzzzzzz` | `32'h0` |
  | `IRQ.v:228` | `rd1={32{1'bz}}` | `rd1={32{1'b0}}` |

  Ditambah `mriscvcore.v`, yang menggabungkan kelimanya dengan OR. `UTILITY.v` juga membawa perbaikan CSR (`rdcycle`/`rdinstret`), yang tidak berkaitan dengan *tri-state*.
- **Uji empiris (2026-10-31): modifikasi manual TERBUKTI PERLU.**
  - Script: `synth_mriscvcore_tristate.sh`. Output: `synth_tristate_20261031_161539/`.
  - Opsi: Yosys 0.38, `synth_xilinx -flatten -abc9 -arch xc7 -top mriscvcore` (sama dengan alur utama).

  | Varian | *Warning* "multiple conflicting drivers" | LUT | FF |
  |---|---:|---:|---:|
  | `lokal` (OR + 0, repo sekarang) | 0 | 1983 | 1002 |
  | `lokal_tri` (hanya jalur `rd` dikembalikan ke *tri-state*) | 32 (semua *bit* `REG_FILE_inst.MEM_FILE.data_a`) | 546 | 268 |
  | `upstream` (file asli) | 32 (sama) | 543 | 268 |

  - *Pass* `tribuf -logic` gagal menggabungkan lima *driver* `rd` menjadi satu, sehingga data *write-back* ke *register file* menjadi konflik.
  - Akibatnya Yosys membuang sekitar 73% LUT dan FF *core*. *Netlist* yang dihasilkan tidak fungsional, meski sintesisnya tidak *error*.
  - Ini berbeda dengan `axi4_interconnect.v`: di sana *tri-state* ditangani Yosys tanpa konflik (desain penuh 0 TBUF dan berjalan di *board*).
  - Catatan: percobaan pertama (`synth_tristate_20261031_161202/`) tidak valid karena memakai `-noiopad`. Opsi itu membuat Yosys menolak semua *tri-state* ("*Tristate buffers are unsupported without the '-iopad' option*").
- **Implikasi untuk naskah (baris 73):** alasan modifikasi tetap sah. Daftar modul perlu dilengkapi: `mriscvcore.v` beserta kelima unit (ALU, MEMORY_INTERFACE, MULT, UTILITY, IRQ). Hasil uji ini bisa dijadikan bukti di Bab 4. Teks yang dikomentari di baris 678–702 sudah memuat narasi yang sejalan.
- **Status: SELESAI (2026-10-31), keputusan penulis:**
  - Kalimat baris 73 dibiarkan apa adanya.
  - Pembahasan *tri-state* yang ditangani otomatis oleh *synthesizer* (`axi4_interconnect.v`) dihapus:
    - Bab 4: subbab "*Tri-state* pada `axi4_interconnect.v`: Ditangani Otomatis oleh Yosys (TRIBUF)" (`subsec:tristate-axi4`) dihapus.
    - Bab 4, Tabel Ringkasan Pemeriksaan Modifikasi RTL baris 2: frasa "konstruksi asli terbukti tetap dapat disintesis Yosys" dihapus, rujukan diganti ke `subsec:latch-axi4`.
    - Bab 4, Kesimpulan `subsec:tristate-core`: kalimat pembanding dengan *interconnect* diganti "Pola *tri-state* lintas-modul … tidak tertangani oleh *pass* TRIBUF pada Yosys."
    - Bab 4, paragraf `subsec:addr-mask`: rujukan "Subbab tristate-axi4–tristate-core" diganti menjadi `tristate-core` saja. Komentar baris 79 juga ikut disesuaikan.
    - Bab 3: paragraf komentar "% Menariknya, pada modul axi4_interconnect.v …" dihapus.
  - Cadangan: `chapter-3.before-tristate-removal.tex` dan `chapter-4.before-tristate-removal.tex` di *scratchpad* sesi.
- **Catatan untuk sinkronisasi Bab 4:** Kesimpulan `subsec:tristate-core` menyebut kegagalan *tri-state* sebagai *silent failure* yang "lolos" dari Yosys. Uji 2026-10-31 menunjukkan Yosys **memang mengeluarkan** 32 *warning* "*multiple conflicting drivers*" saat sintesis, meskipun *pass* `check` di akhir melaporkan 0 masalah. Frasa "*silent failure*" perlu diperhalus.


### B4. openXC7 di Tabel 3.2 (baris 37)
- **Naskah:** "openXC7 Toolchain" berfungsi "mengonversi hasil *place-and-route* menjadi *bitstream file*", disejajarkan dengan Yosys dan nextpnr-xilinx.
- **Repo (`CLAUDE.md`):** openXC7 adalah paket lengkap: Yosys + nextpnr-xilinx + fasm2frames + xc7frames2bit.
- **Usulan:** pilih salah satu:
  - ganti baris itu menjadi "fasm2frames dan xc7frames2bit (bagian dari openXC7)"; atau
  - jelaskan openXC7 sebagai paket *toolchain* yang memuat Yosys, nextpnr-xilinx, dan konverter *bitstream*.
- **SELESAI (2026-10-31, opsi B):** baris 3 Tabel 3.2 sekarang berbunyi "Paket \textit{toolchain open-source} untuk FPGA Xilinx 7-series yang memuat Yosys dan nextpnr-xilinx, serta fasm2frames dan xc7frames2bit yang mengonversi hasil \textit{place-and-route} menjadi \textit{bitstream file}". Baris Yosys (1) dan nextpnr-xilinx (2) tetap ada. Kompilasi bersih, tabel tetap muat satu halaman.

---

## C. Batasan metodologi 3.5 yang belum disebut

### C1. Fmax bukan *sign-off timing* (3.5.2, baris 607)
- **Naskah:** rata-rata dan standar deviasi Fmax dibandingkan dengan target frekuensi "untuk menentukan *safety margin* desain".
- **Repo (`CLAUDE.md`, "Keterbatasan STA nextpnr-xilinx"; `Makefile` baris 46–47):**
  1. `--freq 50` selalu aktif (`PNR_FREQ ?= 50`), sehingga *placer* berhenti mengoptimasi setelah target 50 MHz tercapai. Fmax yang dilaporkan bukan nilai maksimum yang mungkin dicapai.
  2. *Port* BRAM (RAMB36) dan *port* tulis LUTRAM bertipe `TMG_IGNORE` dan tidak dianalisis.
  3. Semua FF dimodelkan *rising edge*. Akibatnya 47 FF *negedge* di `AXI_SP32B1024` dicek dengan satu periode penuh, padahal hanya punya setengah periode.
- **Usulan:** tambahkan paragraf batasan analisis di 3.5.2, atau tulis ketiga poin ini di Bab 4/5 sebagai keterbatasan penelitian.
- **Koreksi angka:** dengan SRAM 64 KB (`A[13:0]`), log `synth_log_ram64_seed17.txt` mencatat **48** FF *negedge* (46 `FDRE_1` + 2 `FDSE_1`), bukan 47.
- **SELESAI (2026-10-31), revisi:** penulis tidak ingin paragraf baru. Keterbatasan diringkas menjadi satu kalimat di akhir paragraf Fmax 3.5.2: "Nilai *Fmax* tersebut bukan hasil *timing sign-off*, karena *place-and-route* dijalankan dengan target 50 MHz sehingga optimasi berhenti setelah target terpenuhi, *port* BRAM dan *port* tulis LUTRAM tidak disertakan dalam analisis *timing*, serta 48 *flip-flop negedge* pada `AXI_SP32B1024` diperiksa dengan anggaran waktu satu periode penuh, bukan setengah periode." Kalimat sebelumnya juga diubah dari "menentukan *safety margin*" menjadi "memperkirakan *safety margin*". Bab 4/5 belum menyebut keterbatasan ini (ditahan bersama D1).

---

## D. Bagian usang

### D1. Rujukan `\ref{subsec:sp32b1024}` (baris 210)
- Menunjuk ke Bab 4. Bab 4 belum disinkronkan: masih menyebut RAM 32 KB, `uart_tx`/`uart_rx` terpisah, 9 *slave*, dan angka *resource* lama.
- Angka terkini (64 KB, Yosys): 2555 LUT, 1655 FF, 16 RAMB36. *Seed* terkunci 15: Fmax rata-rata 64,92 MHz, maksimum 69,44 MHz (`results/logs/seed_summary_ram64.md`).

### D2. ISA disebut RV32I saja (Tabel 3.2 baris 40; 3.3 baris 69)
- *Core* sekarang RV32I + Zmmul (`mul_test` 200/200 lulus di *board*). Makefile mendukung `MARCH=rv32i_zmmul`, dengan *default* `rv32i`.
- Tidak salah, tetapi kurang lengkap. 3.4.2 sudah menjelaskan Zmmul.
- **Status (2026-10-31): dibiarkan**, keputusan penulis.

### D3. Hal di repo yang belum disebut Bab 3 (opsional)
- `BUS_RST` (setiap *upload* *firmware*) mengembalikan BAUDDIV ke 434 (115200) dan me-*reset* *output* GPIO.
- *Firmware* `firmware/apps/uart_baud.c` memilih *baud* lewat SW1:SW0 (115200 / 9600 / 230400 / 921600).
- Folder `rtl/mriscv/mriscv_axi/UART_TX/` dan `UART_RX/` masih ada sebagai riwayat, tetapi tidak diinstansiasi dan sudah dikeluarkan dari `RTL_DIRS`.

### D4. Teks yang dikomentari setelah 3.5 (baris 614–700)
- Tidak tampil di PDF, tetapi masih berisi narasi lama tentang modifikasi *interconnect*, *tri-state*, dan `mriscvcore`/ALU. Bisa dipakai sebagai bahan untuk B2/B3, lalu dibersihkan.
- **SELESAI (2026-10-31):** seluruh blok komentar setelah paragraf terakhir 3.5.2 dihapus (sebelumnya baris 612–700, hanya komentar dan baris kosong). Bab 3 kini 611 baris. Cadangan: `chapter-3.before-e1-d4.tex` di *scratchpad*.

---

## E. Perlu dicek ke sumber eksternal

### E1. "50 slot I/O" pada Basys3 (Tabel 3.1, baris 18)
- Tidak ada di repo. Kemasan XC7A35T-1CPG236C memiliki 106 *user I/O*. Basys3 menyediakan 4 Pmod (3 standar + 1 XADC/standar).
- **Usulan:** cocokkan dengan *reference manual* Digilent Basys3. Ganti angkanya, atau hapus bila tidak ada sumbernya.
- **SELESAI (2026-10-31):** "50 slot I/O" diganti "106 *user I/O*" (XC7A35T-CPG236 menurut tabel DS180/DigiKey), dan "4 konektor Pmod" ditambahkan ke daftar fitur *board* (manual Basys3: 3 Pmod standar + 1 Pmod XADC/standar; JA, JB, JC dipakai untuk SPI, *encoder*, dan OLED).

---

## F. Sudah sesuai (tidak perlu diubah)

- FSM tujuh *state* (S0_fetch, SW0_fetch_wait, S1_decode, S2_exec, S3_memory, SW3_mem_wait, S4_trap), tanpa *pipeline* dan tanpa *hazard control*.
- `MULT.v` memakai *Booth multiplier* iteratif, terhubung lewat `enable_exec` dan `done_exec`. *Firmware* *default* memakai `-march=rv32i`.
- `IRQ.v` tidak tersambung (`//.outirr`, `inirr = 0`).
- Nama sinyal Gambar 3.2 (`rd_*`, `codif`, `code`, `cmp`, `enable_pc`, `done_exec`).
- Peta alamat `n << 16`, *mask* `0x3FFF` untuk semua *slave*, *alias*, dan alamat ≥ `0x80000` tak terpetakan.
- SRAM 64 KB `A[13:0]`, *stack* di `0x10000`, *latch negedge*, *byte merge* `wstrb`, dan data baca valid 2 *cycle*.
- *Register* UART (TXDATA/RXDATA/STATUS/BAUDDIV): BAUDDIV ≥ 16, ditolak saat TX/RX sibuk, *firmware* membaca balik (`uart_set_div`), 434 *cycle* = 115.207 baud, dan sekitar 4.340 *cycle* per *byte*.
- *Register* I2C (DATA/CMD/STATUS/DIV): DIV ≥ 4, *default* 31, sekitar 400 kHz, *non-blocking*, *wired-AND*, dan *firmware* wajib menulis 1 ke GPIO *bank* 2 dulu (`i2c_hw_init`).
- GPIO *bank* 2: *pull-up* *encoder*, `enc_sw` tidak disambung. *Seven-segment* dua digit kanan sekitar 1,3 ms.
- Verifikasi level 2: *testbench* SoC memuat *firmware* lewat `spi_frame()`. LED *trap* LD15.
- Fmax dicetak dua kali oleh nextpnr, dan yang dipakai adalah laporan kedua. Hasil P&R bergantung pada *seed*.

---

## G. Catatan eksplorasi: B3b (OR + nol = *multiplexer* AND-OR)

Dicatat 2026-10-31. Belum ada perubahan naskah. Istilah "struktur *multiplexer*" di baris 73 **sudah benar** dan dipertahankan.

### G1. Ekuivalensi
- Setiap unit mengeluarkan `en ? data : 0`, setara dengan `en AND data`. Hasil semua unit lalu digabung: `rd = rd_alu | rd_mult | rd_util | rd_mem | rd_irq`.
- Struktur ini adalah *AND-OR multiplexer* (*one-hot multiplexer*): dipilih oleh *enable* per unit, bukan *select* biner.
- Nilai *idle* harus 0 karena 0 adalah elemen identitas OR (`x | 0 = x`).
- Bentuk *enable* per unit di repo:
  - ALU: `is_rd_nr` (`= en`, di-nol-kan untuk instruksi non-ALU)
  - MULT: `is_oper` (hanya kode `mul`/`mulh`/`mulhsu`/`mulhu`)
  - UTILITY: `is_rd` (per *opcode*)
  - MEMORY_INTERFACE: `rd_en` (aktif saat `en_read`)
  - IRQ: `rd1` (selalu 0 karena tidak tersambung)

### G2. Perbandingan dengan *tri-state upstream*

| Unit aktif | *Tri-state* (*upstream*) | AND-OR (sekarang) |
|---|---|---|
| Tidak ada | *Bus* `z` | `rd = 0` |
| Tepat satu | Data unit itu | Data unit itu |
| Lebih dari satu | Konflik, simulasi `x` | OR bitwise kedua data, tanpa tanda *error* |

Keduanya setara selama paling banyak satu unit aktif. Pada versi AND-OR, pelanggaran tidak terlihat (data salah tanpa jejak).

### G3. Asumsi kebenaran: *one-hot* saat *write-back*
- Saat `rdw_rsrn` aktif (`REG_FILE` menulis), paling banyak satu `rd_*` boleh bernilai bukan nol. Nilai di luar momen itu tidak berpengaruh.
- Dukungan saat ini: setiap unit men-*decode* kelas instruksinya sendiri. Bukti empiris: `mul_test` 200/200 dan regresi *firmware* di *board*.
- **Belum diverifikasi secara eksplisit.**

### G4. Alasan memilih OR, bukan *mux* biner (`case`)
- Perubahan ke *upstream* minimal: lima `z` diganti `0` plus satu baris OR, dan logika *enable* asli dipakai ulang. *Mux* biner butuh *select* ter-*encode* baru.
- Pemetaan ke FPGA efisien: OR 5 masukan per *bit* muat satu LUT, dan *gating* bisa diserap Yosys.
- Artix-7 tidak punya *buffer tri-state* internal. TBUF hanya ada di keluarga lama (Virtex/Virtex-II); 7-series hanya punya *tri-state* di IOB. *Tri-state* internal pasti berakhir sebagai *mux*. Uji `synth_mriscvcore_tristate.sh` menunjukkan Yosys gagal menyimpulkannya pada jalur `rd` yang melintasi *port* modul.

### G5. Untuk naskah dan sidang
- Opsional: tambahkan "(AND-OR)" setelah "struktur *multiplexer*" di baris 73.
- Pertanyaan yang mungkin muncul: "Bagaimana kalau dua unit aktif bersamaan?" Jawaban: hasilnya OR keduanya, jadi desain bergantung pada *decode* yang saling eksklusif. Hal ini dijamin oleh pembagian kelas instruksi per unit dan didukung pengujian *board*. Bila G6 sudah dijalankan, kutip hasilnya.
- **SELESAI (2026-10-31):** baris 73 kini berbunyi "...menjadi struktur \textit{multiplexer} AND-OR agar dapat disintesis...". Tanpa tanda kurung, karena kata ini menerangkan jenis *multiplexer*-nya. Sekalian di 2026-10-31: *header* "Byte Address" di tabel *register* UART/I2C diganti "Address".

### G6. Rencana eksplorasi (belum dikerjakan)
- Tambahkan pemeriksa *one-hot* pada *testbench* SoC yang ada (mis. `basys3_top_gpiobank_tb`, atau *testbench* dengan `mul_test`, `uart_*`, `i2c_test`).
- Pemeriksa menghitung siklus ketika `rdw_rsrn` aktif **dan** lebih dari satu `rd_*` bernilai bukan nol. Pemeriksaan tambahan: siklus ketika `rdw_rsrn` aktif dan semua `rd_*` nol, padahal instruksinya menulis register selain `x0`.
- Target hasil: 0 pelanggaran di semua *firmware* uji, sebagai bukti empiris untuk Bab 4.
- Bentuk pengerjaan: script terpisah yang dijalankan penulis. Repo `mriscv-spi` tidak diubah; *testbench* disalin ke folder sementara.
- **2026-11-02: script siap** (`sim_onehot_rd.sh` di root repo skripsi), belum dijalankan. Testbench generik `basys3_top` + SPI loader, pemeriksa di `tb.dut.u_impl.mriscvcore_inst` saat `rdw_rsrn`: gate `ALU_inst.is_rd_nr`, `is_inst_mul`, `is_rd_util`, `is_rd_mem`, `rd_irq`, dan jumlah `rd_*` bukan nol. Firmware *default*: mul_test, gpio_bank_test, i2c_test, uart_stress, ledshow. Kompilasi testbench sudah dicek (iverilog 12, semua referensi hierarki valid).
- **SELESAI (2026-11-02), hasil `sim_onehot_20261102_144718/`:** 5 firmware (mul_test, gpio_bank_test, i2c_test, uart_stress, ledshow), 20 ms simulasi masing-masing, total **346.937 write-back, 0 kali >1 gate aktif, 0 kali >1 rd_* bukan nol, 0 write-back tanpa gate**. Per unit (kasus satu gate): ALU 255.427, UTIL 50.263, MEM 41.047, MULT 200 (tepat 200 operasi mul_test), IRQ 0. Jumlah per unit = total write-back di setiap firmware. Tanpa trap; mul_test UART "MUL TEST: C8/C8 LULUS", LED 0; gpio_bank_test LED = SW (0xA5); uart_stress mencetak teks benar. Repo mriscv-spi commit 6945684 + perubahan belum di-commit. Batasan: empiris, hanya instruksi yang dieksekusi firmware uji.

---

## Prioritas perbaikan

1. A1, A2 (salah fakta, mudah diperbaiki)
2. A3, C1 (klaim metodologi yang bisa ditanyakan penguji)
3. B1–B4 (presisi deskripsi modifikasi)
4. D1 (sinkronisasi Bab 4, pekerjaan terpisah)
5. E1, D2–D4 (opsional atau perlu sumber)
