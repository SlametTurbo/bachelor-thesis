#!/usr/bin/env bash
# =============================================================================
# sim_upstream_tb.sh
# Menjalankan testbench BAWAAN upstream onchipuis/mriscv (+ submodule
# mriscvcore) terhadap RTL mriscv-spi, lalu menyiapkan gambar waveform Bab 4.
#
# Yang dijalankan:
#   A. mriscvcore_tb.v + riscv-tests rv32ui/rv32um (alur Makefile upstream
#      mriscvcore: firmware/start.S + tests/*.S -> firmware.hex), dua kali:
#        - core LOKAL   (write-back AND-OR, ~/mriscv-spi)
#        - core UPSTREAM (write-back tri-state, onchipuis/mriscvcore @ commit
#          yang dirujuk submodule mriscv)
#      lalu trace transaksi bus (mode VERBOSE testbench) kedua versi dibandingkan.
#   B. spi_axi_master_tb.v, spi_axi_slave_tb.v, completogpio_tb.v (upstream,
#      tidak diubah) terhadap RTL lokal, dengan dump VCD lewat modul terpisah.
#
# Tidak mengubah apa pun di repo mriscv-spi. Semua output ke folder OUT.
# Testbench upstream lain tidak ikut: ALU_tb, MULT_tb, DECO_INSTR_tb gagal
# compile bahkan terhadap RTL upstream (port usang), ADC_interface_AXI_tb
# syntax error, AXI_SP32B1024_tb butuh netlist SDF, axi4_interconnect_tb butuh
# data.txt, impl_axi_tb memakai peta alamat lama (ditandai USANG di repo).
#
# Gambar (EXPORT=1): GTKWave dijalankan tanpa layar (xvfb-run), dicetak ke PS,
# dikonversi ke PDF vektor, lalu di-crop. Hasil di OUT/fig/<view>.pdf (+ .png
# pratinjau). Untuk membuka view secara interaktif:
#   bash OUT/buka.sh                 # daftar view
#   bash OUT/buka.sh core_writeback  # buka GTKWave pada jendela waktu yang sama
#   bash OUT/buka.sh --ekspor core_writeback   # ekspor ulang satu view
#
# Pemakaian:
#   bash sim_upstream_tb.sh
#   EXPORT=0 bash sim_upstream_tb.sh            # simulasi saja, tanpa gambar
#   REPO=~/mriscv-spi OUT=~/hasil bash sim_upstream_tb.sh
#   UPSTREAM_DIR=~/mriscvcore-upstream bash sim_upstream_tb.sh
# =============================================================================
set -uo pipefail

REPO="${REPO:-$HOME/mriscv-spi}"
OUT="${OUT:-$PWD/sim_upstream_$(date +%Y%m%d_%H%M%S)}"
UPSTREAM_DIR="${UPSTREAM_DIR:-$HOME/mriscvcore-upstream}"
UPSTREAM_URL="${UPSTREAM_URL:-https://github.com/onchipuis/mriscvcore.git}"
# Commit yang dirujuk submodule mriscvcore di onchipuis/mriscv (62c09e4).
# Beda dengan HEAD mriscvcore (3ef3355) hanya satu baris Makefile.
UPSTREAM_COMMIT="${UPSTREAM_COMMIT:-1e94fa95bcdddb889be205ed661b9addff1221a4}"
RISCV_PREFIX="${RISCV_PREFIX:-riscv64-unknown-elf}"
EXPORT="${EXPORT:-1}"

need() { for t in "$@"; do command -v "$t" >/dev/null || { echo "$t tidak ditemukan di PATH"; exit 1; }; done; }
need iverilog vvp git od awk "$RISCV_PREFIX-gcc" "$RISCV_PREFIX-objcopy" "$RISCV_PREFIX-objdump"
if [[ $EXPORT == 1 ]]; then
    need gtkwave xvfb-run ps2pdf pdftocairo pdftotext pdfinfo pdfcrop pdftoppm bc
fi

M="$REPO/rtl/mriscv"
mkdir -p "$OUT"/{core,fig,views}
echo "Repo     : $REPO"
echo "Upstream : $UPSTREAM_DIR @ ${UPSTREAM_COMMIT:0:7}"
echo "Output   : $OUT"

# ------------------------------------------------------------ upstream core
if [[ ! -d $UPSTREAM_DIR/.git ]]; then
    echo "== Clone $UPSTREAM_URL ..."
    git clone --quiet "$UPSTREAM_URL" "$UPSTREAM_DIR" || { echo "Clone gagal"; exit 1; }
fi
git -C "$UPSTREAM_DIR" checkout --quiet "$UPSTREAM_COMMIT" 2>/dev/null || {
    git -C "$UPSTREAM_DIR" fetch --quiet origin && git -C "$UPSTREAM_DIR" checkout --quiet "$UPSTREAM_COMMIT"; } || {
    echo "Checkout $UPSTREAM_COMMIT gagal"; exit 1; }
for f in firmware/start.S firmware/sections.lds firmware/custom_ops.S mriscvcore_tb.v tests/riscv_test.h; do
    [[ -f $UPSTREAM_DIR/$f ]] || { echo "$UPSTREAM_DIR/$f tidak ada"; exit 1; }
done

# ------------------------------------------------------------ sumber RTL
# Sama dengan RTL_DIRS + ADDITIONAL_SOURCES di Makefile repo (tanpa top board).
CORE_DIRS="$M/mriscvcore $M/mriscvcore/ALU $M/mriscvcore/DECO_INSTR $M/mriscvcore/FSM
           $M/mriscvcore/IRQ $M/mriscvcore/MEMORY_INTERFACE $M/mriscvcore/MULT
           $M/mriscvcore/REG_FILE $M/mriscvcore/UTILITIES"
AXI_DIRS="$M/mriscv_axi/impl_axi $M/mriscv_axi/axi4_interconnect $M/mriscv_axi/AXI_SP32B1024
          $M/mriscv_axi/spi_axi_master $M/mriscv_axi/spi_axi_slave $M/mriscv_axi/DAC_interface_AXI
          $M/mriscv_axi/ADC_interface_AXI $M/mriscv_axi/GPIO $M/mriscv_axi/UART $M/mriscv_axi/I2C
          $M/mriscv_axi/util"
CORE_SRCS=""
for d in $CORE_DIRS; do for f in "$d"/*.v; do [[ $f == *_tb.v ]] || CORE_SRCS="$CORE_SRCS $f"; done; done
ALL_SRCS="$REPO/rtl/SP32B1024.v $CORE_SRCS"
for d in $AXI_DIRS; do for f in "$d"/*.v; do [[ $f == *_tb.v ]] || ALL_SRCS="$ALL_SRCS $f"; done; done
UP_SRCS=$(find "$UPSTREAM_DIR" -name '*.v' ! -name '*_tb.v' ! -path '*/tests/*' ! -path '*/firmware/*' | sort | tr '\n' ' ')

# ============================================================ A. riscv-tests
FW="$OUT/core/fw"; mkdir -p "$FW"
echo "== riscv-tests: assemble ..."
cc() { "$RISCV_PREFIX-gcc" -march=rv32im -mabi=ilp32 "$@"; }
if ! cc -c -o "$FW/start.o" "$UPSTREAM_DIR/firmware/start.S" -I"$UPSTREAM_DIR/firmware" > "$FW/gcc.log" 2>&1; then
    cat "$FW/gcc.log"; echo "start.S gagal di-assemble"; exit 1
fi
OBJS=""
for s in "$UPSTREAM_DIR"/tests/*.S; do
    n=$(basename "$s" .S)
    cc -c -o "$FW/$n.o" -I"$UPSTREAM_DIR/tests" -DTEST_FUNC_NAME="$n" -DTEST_FUNC_TXT="\"$n\"" \
        -DTEST_FUNC_RET="${n}_ret" "$s" >> "$FW/gcc.log" 2>&1 || { cat "$FW/gcc.log"; echo "$n.S gagal"; exit 1; }
    OBJS="$OBJS $FW/$n.o"
done
cc -Os -ffreestanding -nostdlib -o "$FW/firmware.elf" \
    -Wl,-Bstatic,-T,"$UPSTREAM_DIR/firmware/sections.lds",--strip-debug,--no-warn-rwx-segments \
    "$FW/start.o" $OBJS -lgcc >> "$FW/gcc.log" 2>&1 || { cat "$FW/gcc.log"; echo "Link gagal"; exit 1; }
"$RISCV_PREFIX-objcopy" -O binary "$FW/firmware.elf" "$FW/firmware.bin"
# .bin -> .hex: satu word 32-bit per baris (little-endian), dipad ke 16384 word
# (memori testbench 64 KB). Pengganti firmware/makehex.py upstream.
od -An -v -tx4 -w4 "$FW/firmware.bin" | tr -d ' ' | awk '{print} END{for(i=NR;i<16384;i++) print "00000000"}' > "$FW/firmware.hex"
"$RISCV_PREFIX-objdump" -d "$FW/firmware.elf" > "$FW/firmware.dis"
N_TESTS=$(ls "$UPSTREAM_DIR"/tests/*.S | wc -l)
echo "   $N_TESTS test, $(stat -c %s "$FW/firmware.bin") byte"

# Jalankan mriscvcore_tb untuk satu varian core. $1=nama $2=tb $3=sumber
run_core() {
    local name=$1 tb=$2 srcs=$3 d="$OUT/core/$1"
    mkdir -p "$d"; cp "$FW/firmware.hex" "$d/"
    echo "== core $name: simulasi ..."
    iverilog -g2012 -s mriscvcore_tb -o "$d/sim.vvp" "$tb" $srcs > "$d/iverilog.log" 2>&1 \
        || { cat "$d/iverilog.log"; echo "Kompilasi core $name GAGAL"; return 1; }
    iverilog -g2012 -DVERBOSE -s mriscvcore_tb -o "$d/sim_verbose.vvp" "$tb" $srcs >> "$d/iverilog.log" 2>&1
    ( cd "$d" && vvp -n sim.vvp +vcd > sim.log 2>&1 && vvp -n sim_verbose.vvp > verbose.log 2>&1 )
    grep -E '^(RD|WR):' "$d/verbose.log" > "$d/trace.txt"
    # Model memori testbench mencatat setiap transaksi 2x (juga pada core
    # upstream), sehingga tiap karakter firmware tercetak ganda. Pasangan huruf
    # dirapatkan; baris pesan testbench sendiri (tidak ganda) dibuang.
    grep -vE 'VCD info|WARNING|OUT-OF-BOUNDS|\$finish|^$' "$d/sim.log" | sed 's/\(.\)\1/\1/g' > "$d/output.txt"
}
run_core lokal    "$M/mriscvcore/mriscvcore_tb.v"        "$CORE_SRCS"
run_core upstream "$UPSTREAM_DIR/mriscvcore_tb.v"        "$UP_SRCS"

# ============================================================ B. periferal
# $1=nama tb (tanpa .v) $2=folder relatif dari mriscv_axi
run_periph() {
    local t=$1 d="$OUT/$1"
    mkdir -p "$d"
    printf 'module zz_dump; initial begin $dumpfile("%s.vcd"); $dumpvars(0, %s); end endmodule\n' "$t" "$t" > "$d/zz_dump.v"
    echo "== $t: simulasi ..."
    iverilog -g2012 -s "$t" -s zz_dump -o "$d/sim.vvp" "$M/mriscv_axi/$2/$t.v" $ALL_SRCS "$d/zz_dump.v" > "$d/iverilog.log" 2>&1 \
        || { cat "$d/iverilog.log"; echo "Kompilasi $t GAGAL"; return 1; }
    ( cd "$d" && timeout 120 vvp -n sim.vvp < /dev/null > sim.log 2>&1 )
}
run_periph spi_axi_master_tb spi_axi_master
run_periph spi_axi_slave_tb  spi_axi_slave
run_periph completogpio_tb   GPIO

# ============================================================ C. view GTKWave
V="$OUT/views"
# Latar putih, garis hitam, nama sinyal tanpa hierarki (untuk cetak).
cat > "$V/gtkwaverc" <<'EOF'
splash_disable on
hier_max_level 1
use_big_fonts no
color_back     ffffff
color_baseline 000000
color_grid     d8d8d8
color_grid2    e8e8e8
color_high     000000
color_highfill c8d8f0
color_low      000000
color_1        000000
color_1fill    c8d8f0
color_0        000000
color_trans    000000
color_mid      606060
color_value    000000
color_vbox     000000
color_vtrans   000000
color_x        c00000
color_xfill    f0c0c0
color_u        c00000
color_ufill    f0c0c0
color_w        606060
color_wfill    e0e0e0
color_dash     606060
color_dashfill e0e0e0
color_umark    c00000
color_mark     0000c0
color_time     000000
color_timeb    ffffff
color_brkred   c00000
color_ltblue   4060c0
color_gmstrd   000000
color_grn      000000
color_mdgray   808080
color_dkgray   404040
color_dkblue   000080
color_normal   000000
color_white    ffffff
color_black    000000
color_ltgray   d0d0d0
EOF
# Translate filter: state FSM core (nama sesuai FSM.v) dan state spi_axi_master.
printf '0 S0\n1 S1\n2 S2\n3 S3\n4 S4\n5 SW0\n6 SW3\n' > "$V/fsm_core.txt"
printf '0 S_IDLE\n1 S_AW\n2 S_B\n' > "$V/fsm_spim.txt"
# Kode instruksi -> mnemonic, dari disassembly firmware riscv-tests. Filter
# memetakan KODE (bukan alamat), jadi target branch/jal ditulis sebagai offset
# relatif (.+N) karena kode yang sama di alamat lain menuju target yang lain.
"$RISCV_PREFIX-objdump" -d -M no-aliases,numeric "$FW/firmware.elf" | awk -F'\t' '
    function hex(s,   i, v) { v = 0; s = tolower(s)
        for (i = 1; i <= length(s); i++) v = v * 16 + index("0123456789abcdef", substr(s, i, 1)) - 1
        return v }
    /^ +[0-9a-f]+:\t[0-9a-f]{8} / {
        h = toupper($2); gsub(/ /, "", h); if (h in s) next; s[h] = 1
        pc = $1; gsub(/[ :]/, "", pc); op = $3; gsub(/ /, "", op); a = $4
        gsub(/ *#.*/, "", a); gsub(/ *<.*/, "", a); gsub(/ +/, "", a)
        if (op ~ /^(beq|bne|blt|bge|bltu|bgeu|jal)$/) {
            n = split(a, f, ","); d = hex(f[n]) - hex(pc)
            f[n] = (d >= 0 ? ".+" d : ".-" (-d)); a = f[1]; for (i = 2; i <= n; i++) a = a "," f[i]
        }
        print h " " op (a != "" ? " " a : "")
    }' > "$V/inst.txt"

# view NAMA VCD T0_ps T1_ps LEBAR_px  (daftar sinyal format .gtkw dari stdin)
# Jendela waktu disimpan dalam ps; buka.sh mengonversinya ke satuan $timescale
# VCD (testbench SPI memakai 1ns, core dan GPIO 1ps). LEBAR_px menentukan
# perbandingan teks : lebar siklus pada PDF (lebih lebar = teks lebih kecil).
VIEWS=""
view() {
    local name=$1 vcd=$2 t0=$3 t1=$4 width=$5
    { echo "[size] $width 600"; echo "[sst_expanded] 0"; echo "[signals_width] 130"; cat; } > "$V/$name.gtkw"
    echo "$vcd" > "$V/$name.vcdpath"
    echo "$t0 $t1" > "$V/$name.times_ps"
    VIEWS="$VIEWS $name"
}
C=mriscvcore_tb.mriscvcore_inst

# Ukuran teks pada PS dari GTKWave tetap (~10,8 pt pada halaman 648 pt), tidak
# bergantung lebar jendela. Nilai hex 8 digit butuh ~44 pt, jadi jendela
# dengan nilai yang hanya bertahan 1 siklus dibatasi ~12 siklus. Teks PS tetap
# ~7 pt di \textwidth, jadi jendela dibuat sependek mungkin (<= ~16 siklus) dan
# gambar yang panjang dipecah.
#
# 1. Write-back AND-OR (core lokal), awal mul_test: addi (2 siklus rd_alu = x
#    saat rdw_rsrn = 0, lalu write-back ALU) -> lui (write-back UTIL). Tepat
#    satu rd_* bukan nol saat rdw_rsrn = 1.
view core_writeback "$OUT/core/lokal/mriscvcore_tb.vcd" 1508320000 1508500000 1000 <<EOF
@28
mriscvcore_tb.clk
@2024
^1 $V/fsm_core.txt
$C.FSM_inst.state[3:0]
@2022
^2 $V/inst.txt
$C.inst[31:0]
@22
$C.rd_alu[31:0]
$C.rd_util[31:0]
$C.rd_mult[31:0]
$C.rd_mem[31:0]
$C.rd[31:0]
@28
$C.rdw_rsrn
@24
$C.rdi[4:0]
EOF

# 2. Jendela yang sama pada core upstream (tri-state): rd = z saat tidak ada
#    unit yang menulis; pada versi lokal rd = 0. Siklus write-back identik.
view core_writeback_upstream "$OUT/core/upstream/mriscvcore_tb.vcd" 1508320000 1508500000 1000 <<EOF
@28
mriscvcore_tb.clk
@2024
^1 $V/fsm_core.txt
$C.FSM_inst.state[3:0]
@2022
^2 $V/inst.txt
$C.inst[31:0]
@22
$C.rd[31:0]
@28
$C.rdw_rsrn
@24
$C.rdi[4:0]
EOF

# 3. Transaksi AXI core: fetch sw (AR/R), lalu sw ke 0x10000000 (alamat output
#    karakter di testbench) lewat AW/W/B, sampai kembali ke S0 (8 siklus).
view core_axi "$OUT/core/lokal/mriscvcore_tb.vcd" 1505600000 1505760000 1000 <<EOF
@28
mriscvcore_tb.clk
@2024
^1 $V/fsm_core.txt
$C.FSM_inst.state[3:0]
@2022
^2 $V/inst.txt
$C.inst[31:0]
@28
$C.ARvalid
$C.ARready
@22
$C.ARdata[31:0]
@28
$C.Rvalid
$C.RReady
@22
$C.Rdata[31:0]
@28
$C.AWvalid
$C.AWready
@22
$C.AWdata[31:0]
@28
$C.Wvalid
$C.Wready
@22
$C.Wdata[31:0]
@28
$C.Bvalid
$C.Bready
EOF

# 4. spi_axi_master (program loading): awal frame SPI write 66 bit
#    ({instr 2, addr 32, data 32}, SCLK 20 ns): CEB turun di 2080 ns, 2 bit
#    instr + 14 bit pertama alamat. Akhir frame ada di 4b.
S=spi_axi_master_tb
view spi_master_write "$OUT/$S/$S.vcd" 2060000 2380000 1000 <<EOF
@28
$S.CEB
$S.SCLK
$S.DATA
@2024
^1 $V/fsm_spim.txt
$S.inst_spi_axi_master.st[1:0]
@28
$S.axi_awvalid
$S.axi_wvalid
$S.axi_bvalid
EOF

# 4b. Zoom akhir frame yang sama: CEB naik -> AXI write (alamat & data frame).
view spi_master_axi "$OUT/$S/$S.vcd" 3380000 3476000 1000 <<EOF
@28
$S.CLK
$S.CEB
@2024
^1 $V/fsm_spim.txt
$S.inst_spi_axi_master.st[1:0]
@28
$S.axi_awvalid
$S.axi_awready
@22
$S.axi_awaddr[31:0]
@28
$S.axi_wvalid
$S.axi_wready
@22
$S.axi_wdata[31:0]
@28
$S.axi_bvalid
$S.axi_bready
EOF

# 5. spi_axi_slave: satu AXI write -> word digeser keluar lewat SPI.
#    5a = awal (handshake AW/W, CEB turun), 5b = akhir (cap = word, B, CEB naik).
S=spi_axi_slave_tb
view spi_slave "$OUT/$S/$S.vcd" 250000 490000 1000 <<EOF
@28
$S.axi_awvalid
$S.axi_awready
$S.axi_wvalid
$S.axi_wready
@22
$S.axi_wdata[31:0]
@28
$S.axi_bvalid
$S.axi_bready
$S.CEB
$S.SCLK
$S.DATA
@22
$S.cap[31:0]
EOF

view spi_slave_end "$OUT/$S/$S.vcd" 1380000 1620000 1000 <<EOF
@28
$S.axi_awvalid
$S.axi_awready
$S.axi_wvalid
$S.axi_wready
@22
$S.axi_wdata[31:0]
@28
$S.axi_bvalid
$S.axi_bready
$S.CEB
$S.SCLK
$S.DATA
@22
$S.cap[31:0]
EOF

# 6. completogpio: write ABCDEFFF lalu read (0-30 ns, clock 2 ns). Stimulus
#    upstream tidak mengikuti handshake AXI secara ketat.
S=completogpio_tb
view gpio "$OUT/$S/$S.vcd" 0 30000 1000 <<EOF
@28
$S.clock
$S.reset
$S.AWvalid
$S.AWready
$S.Wvalid
$S.Wready
@22
$S.Wdata[31:0]
@28
$S.Bvalid
$S.Bready
$S.ARvalid
$S.ARready
$S.Rvalid
$S.Rready
@22
$S.Rdata[31:0]
$S.pindata[7:0]
$S.datanw[7:0]
$S.DSE[7:0]
EOF

# Pembuka/eksportir view. Ditulis ke OUT agar bisa dipakai ulang tanpa simulasi.
cat > "$OUT/buka.sh" <<'EOF'
#!/usr/bin/env bash
# bash buka.sh                    -> daftar view
# bash buka.sh <view>             -> buka GTKWave (interaktif) pada jendela waktu view
# bash buka.sh --ekspor <view>... -> cetak ulang ke fig/<view>.pdf + .png (tanpa layar)
set -uo pipefail
D="$(cd "$(dirname "$0")" && pwd)"; V="$D/views"
list() { for f in "$V"/*.gtkw; do basename "$f" .gtkw; done; }
# Tulis tcl zoom untuk view $1 (jendela ps -> satuan $timescale VCD). $2=ekspor?
# Saat ekspor, area cetak PS hanya ~87% lebar layar, jadi rentang zoom dilebarkan
# 1,15x agar gambar memuat tepat jendela di times_ps.
mktcl() {
    local v=$1 vcd k=1; vcd=$(cat "$V/$v.vcdpath")
    [[ ${2:-} == ekspor ]] && k=1.15
    awk -v tf="$V/$v.times_ps" -v k="$k" '
        /\$timescale/ { on = 1 } on { s = s " " $0 } /\$end/ && on { exit }
        END { gsub(/\$timescale|\$end|[ \t]/, "", s); match(s, /[0-9]+/)
              n = substr(s, RSTART, RLENGTH); u = substr(s, RSTART + RLENGTH)
              f["fs"] = 0.001; f["ps"] = 1; f["ns"] = 1e3; f["us"] = 1e6; f["ms"] = 1e9; f["s"] = 1e12
              getline line < tf; split(line, t, " ")
              printf "gtkwave::setZoomRangeTimes %.0f %.0f\n", t[1] / (n * f[u]), (t[1] + (t[2] - t[1]) * k) / (n * f[u]) }' "$vcd"
    if [[ ${2:-} == ekspor ]]; then
        printf 'gtkwave::/File/Print_To_File PS {Letter (8.5" x 11")} Minimal %s\n' "$V/$v.ps"
        echo 'gtkwave::/File/Quit'
    fi
}
if [[ $# -eq 0 ]]; then echo "View:"; list | sed 's/^/  /'; exit 0; fi
if [[ $1 == --ekspor ]]; then
    shift; [[ $# -eq 0 ]] && set -- $(list)
    for v in "$@"; do
        vcd=$(cat "$V/$v.vcdpath")
        rm -f "$V/$v.ps"; mktcl "$v" ekspor > "$V/${v}_export.tcl"
        timeout 120 xvfb-run -a gtkwave -r "$V/gtkwaverc" -S "$V/${v}_export.tcl" "$vcd" "$V/$v.gtkw" < /dev/null > "$V/$v.gtkwave.log" 2>&1
        [[ -s $V/$v.ps ]] || { echo "  $v: GTKWave gagal mencetak (lihat views/$v.gtkwave.log)"; continue; }
        ps2pdf -dEPSCrop "$V/$v.ps" "$V/$v.raw.pdf"
        pdftocairo -pdf "$V/$v.raw.pdf" "$V/$v.norm.pdf"          # buang /Rotate halaman
        read -r W H < <(pdfinfo "$V/$v.norm.pdf" | awk '/Page size/{print $3, $5}')
        Y=$(pdftotext -bbox "$V/$v.norm.pdf" - | grep -o 'yMax="[0-9.]*"' | cut -d'"' -f2 | sort -g | tail -1)
        pdfcrop --bbox "0 $(echo "$H - $Y - 4" | bc) $W $H" "$V/$v.norm.pdf" "$D/fig/$v.pdf" > /dev/null
        pdftoppm -png -r 150 -singlefile "$D/fig/$v.pdf" "$D/fig/$v"
        rm -f "$V/$v.raw.pdf" "$V/$v.norm.pdf"
        echo "  fig/$v.pdf"
    done
    exit 0
fi
v=$1; [[ -f $V/$v.gtkw ]] || { echo "View '$v' tidak ada"; list; exit 1; }
mktcl "$v" > "$V/${v}_open.tcl"
gtkwave -r "$V/gtkwaverc" -S "$V/${v}_open.tcl" "$(cat "$V/$v.vcdpath")" "$V/$v.gtkw"
EOF
chmod +x "$OUT/buka.sh"

if [[ $EXPORT == 1 ]]; then
    echo "== Ekspor gambar ..."
    bash "$OUT/buka.sh" --ekspor $VIEWS
fi

# ============================================================ ringkasan
L="$OUT/core/lokal"; U="$OUT/core/upstream"
ok()   { grep -c '\.\.OK' "$1/output.txt"; }
err()  { grep -c 'ERROR' "$1/output.txt"; }
done_() { grep -q '^DONE' "$1/output.txt" && echo ya || echo tidak; }
tend() { grep -oE '\$finish called at [0-9]+' "$1/sim.log" | grep -oE '[0-9]+$' | awk '{printf "%.2f", $1/1e6}'; }
ntr()  { wc -l < "$1/trace.txt"; }
TRACE_DIFF=$(diff "$L/trace.txt" "$U/trace.txt" | grep -c '^[<>]')
TB_SAME=$(diff <(tr -d '\r' < "$M/mriscvcore/mriscvcore_tb.v") <(tr -d '\r' < "$UPSTREAM_DIR/mriscvcore_tb.v") > /dev/null && echo identik || echo BERBEDA)
TESTS_SAME=$(diff -q <(cd "$M/mriscvcore/tests" && cat *.S *.h | tr -d '\r') <(cd "$UPSTREAM_DIR/tests" && cat *.S *.h | tr -d '\r') > /dev/null && echo identik || echo BERBEDA)
pres() { grep -E "$2" "$OUT/$1/sim.log" | tail -${3:-1}; }
{
    echo "# Testbench bawaan upstream mriscv pada RTL mriscv-spi"
    echo
    echo "- Tanggal: $(date '+%Y-%m-%d %H:%M')"
    echo "- $(iverilog -V 2>&1 | head -1)"
    echo "- Repo: \`$REPO\` (commit $(git -C "$REPO" rev-parse --short HEAD 2>/dev/null || echo '?')$(git -C "$REPO" diff --quiet 2>/dev/null || echo ', ada perubahan belum di-commit'))"
    echo "- Upstream core: onchipuis/mriscvcore @ \`${UPSTREAM_COMMIT:0:7}\` (\`$UPSTREAM_DIR\`)"
    echo "- Lokal vs upstream: \`tests/*.S\` $TESTS_SAME, \`mriscvcore_tb.v\` $TB_SAME"
    echo "- Firmware: $N_TESTS test riscv-tests (\`tests/*.S\` upstream) + \`firmware/start.S\` upstream, \`-march=rv32im\`, $(stat -c %s "$FW/firmware.bin") byte"
    echo
    echo "## A. riscv-tests pada mriscvcore"
    echo
    echo "| Core | Write-back | Test OK | Test ERROR | DONE | Transaksi bus (RD/WR) | Selesai (µs) |"
    echo "|---|---|---:|---:|---|---:|---:|"
    echo "| Lokal (\`~/mriscv-spi\`) | AND-OR | $(ok "$L") | $(err "$L") | $(done_ "$L") | $(ntr "$L") | $(tend "$L") |"
    echo "| Upstream | tri-state | $(ok "$U") | $(err "$U") | $(done_ "$U") | $(ntr "$U") | $(tend "$U") |"
    echo
    echo "**Trace bus lokal vs upstream:** $TRACE_DIFF baris berbeda dari $(ntr "$L") transaksi."
    echo
    echo "Catatan: model memori testbench (gaya picorv32) mencatat setiap transaksi dua kali, sehingga output karakter tampil ganda di \`sim.log\`. Pola ini sama pada core upstream, jadi bukan akibat modifikasi. \`output.txt\` adalah versi yang sudah dirapatkan."
    echo
    echo '```'
    tr '\n' ' ' < "$L/output.txt" | sed 's/  */ /g' | fold -s -w 100
    echo
    echo '```'
    echo
    echo "## B. Testbench periferal upstream (RTL lokal)"
    echo
    echo "| Testbench | Hasil |"
    echo "|---|---|"
    echo "| \`spi_axi_slave_tb\` | $(grep -c 'MATCH!' "$OUT/spi_axi_slave_tb/sim.log") MATCH, $(grep -c 'ERROR!' "$OUT/spi_axi_slave_tb/sim.log") ERROR; $(pres spi_axi_slave_tb 'All match|Mismatches') |"
    echo "| \`spi_axi_master_tb\` | $(grep -c 'MATCH!' "$OUT/spi_axi_master_tb/sim.log") MATCH, $(grep -c 'ERROR!' "$OUT/spi_axi_master_tb/sim.log") ERROR; $(pres spi_axi_master_tb 'Mismatches|All match') |"
    echo "| \`completogpio_tb\` | tanpa self-check; $(pres completogpio_tb 'finish called') |"
    echo
    echo "ERROR pada \`spi_axi_master_tb\` berasal dari frame SPI baca (instr 01) yang tidak didukung \`spi_axi_master.v\` versi repo ini (dirombak untuk loader Cheetah). Frame write lulus."
    echo
    echo "## C. Gambar"
    echo
    echo "| View | Isi | Jendela waktu |"
    echo "|---|---|---|"
    echo "| \`core_writeback\` | Write-back AND-OR core lokal: \`addi\` (2 siklus \`x\` saat \`rdw_rsrn\`=0, lalu ALU) → \`lui\` (UTIL) | 1508,32–1508,50 µs |"
    echo "| \`core_writeback_upstream\` | Jendela sama, core upstream tri-state: \`rd\` = z di luar write-back | 1508,32–1508,50 µs |"
    echo "| \`core_axi\` | Fetch \`sw\` (AR/R), \`sw\` ke 0x10000000 (AW/W/B), kembali ke S0 | 1505,60–1505,76 µs |"
    echo "| \`spi_master_write\` | Awal frame SPI write 66 bit (program loading): CEB turun, 16 bit pertama | 2,06–2,38 µs |"
    echo "| \`spi_master_axi\` | Zoom akhir frame: CEB naik → AXI write (alamat, data) | 3,380–3,476 µs |"
    echo "| \`spi_slave\` | Awal: AXI write diterima, CEB turun, bit pertama keluar | 0,25–0,49 µs |"
    echo "| \`spi_slave_end\` | Akhir: \`cap\` berisi word, \`bvalid\`, CEB naik | 1,38–1,62 µs |"
    echo "| \`gpio\` | \`completogpio_tb\`: write ABCDEFFF lalu read | 0–30 ns |"
    echo
    if [[ $EXPORT == 1 ]]; then
        echo "PDF ada di \`fig/\`, pratinjau PNG di sebelahnya. Salin PDF yang dipakai ke \`contents/chapter-4/\`, lalu:"
    else
        echo "Ekspor dilewati (EXPORT=0). Jalankan \`bash $OUT/buka.sh --ekspor\` untuk membuat PDF, lalu:"
    fi
    echo
    echo '```latex'
    echo '\begin{figure}[H]'
    echo '	\centering'
    echo '	\includegraphics[width=\textwidth]{contents/chapter-4/core_writeback.pdf}'
    echo '	\caption{...}'
    echo '	\label{Fig: ...}'
    echo '\end{figure}'
    echo '```'
    echo
    echo "Buka interaktif: \`bash $OUT/buka.sh <view>\`. Untuk mengubah sinyal, sunting \`views/<view>.gtkw\`; untuk jendela waktu, \`views/<view>.times_ps\` (dua angka, satuan ps). Lalu \`bash $OUT/buka.sh --ekspor <view>\`."
} > "$OUT/summary.md"

echo
cat "$OUT/summary.md"
echo
echo "Selesai. Output: $OUT"
