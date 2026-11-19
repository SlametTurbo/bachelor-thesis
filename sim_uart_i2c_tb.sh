#!/usr/bin/env bash
# =============================================================================
# sim_uart_i2c_tb.sh
# Menjalankan uart_tb.v dan i2c_master_tb.v terhadap RTL mriscv-spi, lalu
# menyiapkan gambar waveform Subbab Verifikasi Simulasi (Bab III).
#
# Tidak mengubah apa pun di repo mriscv-spi. VCD dibuat lewat modul terpisah
# sehingga testbench tidak perlu disunting. Semua output ke folder OUT:
#   OUT/<tb>/<tb>.log, OUT/<tb>/<tb>.vcd, OUT/fig/<view>.pdf (+ .png pratinjau)
#
# Pemakaian:
#   bash sim_uart_i2c_tb.sh
#   REPO=~/mriscv-spi OUT=~/hasil bash sim_uart_i2c_tb.sh
# =============================================================================
set -uo pipefail

REPO="${REPO:-$HOME/mriscv-spi}"
OUT="${OUT:-$PWD/sim_uart_i2c_$(date +%Y%m%d_%H%M%S)}"
A="$REPO/rtl/mriscv/mriscv_axi"
V="$OUT/views"
mkdir -p "$OUT/fig" "$V"

for t in iverilog vvp gtkwave xvfb-run ps2pdf pdftocairo pdftotext pdfinfo pdfcrop pdftoppm bc; do
    command -v "$t" > /dev/null || { echo "$t tidak ditemukan di PATH"; exit 1; }
done

# run_tb NAMA_TB SUMBER...
run_tb() {
    local t=$1 d="$OUT/$1"; shift
    mkdir -p "$d"
    printf 'module zz_dump; initial begin $dumpfile("%s.vcd"); $dumpvars(0, %s); end endmodule\n' "$t" "$t" > "$d/zz_dump.v"
    iverilog -g2012 -s "$t" -s zz_dump -o "$d/sim.vvp" "$@" "$d/zz_dump.v" > "$d/iverilog.log" 2>&1 \
        || { cat "$d/iverilog.log"; echo "Kompilasi $t GAGAL"; exit 1; }
    ( cd "$d" && timeout 120 vvp -n sim.vvp < /dev/null > "$t.log" 2>&1 )
    echo "$t: ok=$(grep -c '^ok' "$d/$t.log") gagal=$(grep -c -E 'FAIL|TIMEOUT' "$d/$t.log")"
}
run_tb uart_tb       "$A/UART/uart_tb.v"      "$A/UART/uart.v"
run_tb i2c_master_tb "$A/I2C/i2c_master_tb.v" "$A/I2C/i2c_master.v"

# Latar putih dan garis hitam untuk cetak (sama dengan sim_upstream_tb.sh).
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
printf '0 S_IDLE\n1 S_START\n2 S_DATA\n3 S_STOP\n'                                 > "$V/uart_tx.txt"
printf '0 R_IDLE\n1 R_START\n2 R_DATA\n3 R_STOP\n'                                 > "$V/uart_rx.txt"
printf '0 S_IDLE\n1 S_START\n2 S_TX\n3 S_ACKR\n4 S_RX\n5 S_ACKT\n6 S_STOP\n'       > "$V/i2c.txt"

# export_view NAMA VCD T0_ps T1_ps (daftar sinyal format .gtkw dari stdin)
export_view() {
    local v=$1 vcd=$2 t0=$3 t1=$4 W H Y
    { echo "[size] 1000 600"; echo "[sst_expanded] 0"; echo "[signals_width] 130"; cat; } > "$V/$v.gtkw"
    rm -f "$V/$v.ps"
    { echo "gtkwave::setZoomRangeTimes $t0 $t1"
      echo "gtkwave::/File/Print_To_File PS {Letter (8.5\" x 11\")} Minimal $V/$v.ps"
      echo 'gtkwave::/File/Quit'; } > "$V/$v.tcl"
    timeout 120 xvfb-run -a gtkwave -r "$V/gtkwaverc" -S "$V/$v.tcl" "$vcd" "$V/$v.gtkw" < /dev/null > "$V/$v.log" 2>&1
    [[ -s $V/$v.ps ]] || { echo "$v: GTKWave gagal mencetak (lihat views/$v.log)"; return 1; }
    ps2pdf -dEPSCrop "$V/$v.ps" "$V/$v.raw.pdf"
    pdftocairo -pdf "$V/$v.raw.pdf" "$V/$v.norm.pdf"
    read -r W H < <(pdfinfo "$V/$v.norm.pdf" | awk '/Page size/{print $3, $5}')
    Y=$(pdftotext -bbox "$V/$v.norm.pdf" - | grep -o 'yMax="[0-9.]*"' | cut -d'"' -f2 | sort -g | tail -1)
    pdfcrop --bbox "0 $(echo "$H - $Y - 4" | bc) $W $H" "$V/$v.norm.pdf" "$OUT/fig/$v.pdf" > /dev/null
    pdftoppm -png -r 150 -singlefile "$OUT/fig/$v.pdf" "$OUT/fig/$v"
    rm -f "$V/$v.raw.pdf" "$V/$v.norm.pdf"
    echo "fig/$v.pdf"
}

# UART TX: 0xA5 (penulisan kedua 0x33 saat busy diabaikan). DIV 20.
T=uart_tb
export_view uart_tx "$OUT/$T/$T.vcd" 30000 480000 <<EOF
@28
$T.AWVALID
@22
$T.dut.wdata_byte[7:0]
@2024
^1 $V/uart_tx.txt
$T.dut.tstate[1:0]
@22
$T.dut.tbit[2:0]
@28
$T.TXD
EOF

# UART RX: 0x3C dari testbench, rx_valid turun setelah RXDATA dibaca. DIV 20.
export_view uart_rx "$OUT/$T/$T.vcd" 540000 1000000 <<EOF
@28
$T.RXD
@2024
^1 $V/uart_rx.txt
$T.dut.rstate[1:0]
@22
$T.dut.rbit[2:0]
@28
$T.dut.rx_valid
@22
$T.dut.rx_data[7:0]
EOF

# I2C: START + address 0x78 (write), ACK dengan clock stretching 2 us, DIV 31.
T=i2c_master_tb
export_view i2c_write "$OUT/$T/$T.vcd" 200000 26600000 <<EOF
@28
$T.dut.busy
$T.scl
$T.sda
@2024
^1 $V/i2c.txt
$T.dut.state[2:0]
@22
$T.dut.bitn[2:0]
@28
$T.stretch
EOF
