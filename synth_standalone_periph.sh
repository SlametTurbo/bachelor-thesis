#!/usr/bin/env bash
# =============================================================================
# synth_standalone_periph.sh
# Sintesis standalone modul periferal uart.v dan i2c_master.v dengan Yosys
# (synth_xilinx, opsi sama dengan openXC7.mk: -flatten -abc9 -arch xc7),
# lalu merangkum pemakaian LUT/FF/CARRY4/LUTRAM/BRAM ke summary.md.
# Sekaligus mengekstrak statistik Yosys desain penuh (basys3_top) dari log
# sintesis yang sudah ada, sebagai pembanding.
#
# Tidak mengubah apa pun di repo mriscv-spi; semua output ke folder OUT.
#
# Pemakaian:
#   bash synth_standalone_periph.sh
#   REPO=~/mriscv-spi OUT=~/hasil_synth bash synth_standalone_periph.sh
#   FULL_LOG=~/mriscv-spi/results/logs/synth_log_xxx.txt bash synth_standalone_periph.sh
# =============================================================================
set -euo pipefail

REPO="${REPO:-$HOME/mriscv-spi}"
OUT="${OUT:-$PWD/synth_standalone_$(date +%Y%m%d_%H%M%S)}"
FULL_LOG="${FULL_LOG:-$REPO/results/logs/synth_log_ram64_seed17.txt}"
AXI="$REPO/rtl/mriscv/mriscv_axi"

command -v yosys >/dev/null || { echo "yosys tidak ditemukan di PATH"; exit 1; }
mkdir -p "$OUT"
echo "Repo   : $REPO"
echo "Output : $OUT"
yosys -V | tee "$OUT/yosys_version.txt"

# Parameter disamakan dengan instansiasi di impl_axi.v
#   uart       #(.CLK_HZ(50_000_000), .BAUD(115200))
#   i2c_master #(.CLK_HZ(50_000_000), .I2C_HZ(400_000))
synth() {
    local top=$1 src=$2 params=$3
    echo "== Sintesis $top ..."
    # -noiopad: port modul tidak diberi IBUF/OBUF, karena di SoC modul ini
    # tersambung ke logika internal, bukan langsung ke pin.
    yosys -q -l "$OUT/$top.log" -p "
        read_verilog $src
        chparam $params $top
        synth_xilinx -flatten -abc9 -noiopad -arch xc7 -top $top
        tee -o $OUT/${top}_stat.txt stat
    "
}

synth uart       "$AXI/UART/uart.v"      "-set CLK_HZ 50000000 -set BAUD 115200"
synth i2c_master "$AXI/I2C/i2c_master.v" "-set CLK_HZ 50000000 -set I2C_HZ 400000"

# Ringkas blok "Printing statistics" terakhir pada sebuah log/stat Yosys.
# Kolom: LUT (LUT1-6 + INV), FF (semua FD*), CARRY4, MUXF7/8, LUTRAM (RAM32M/RAM64M/
# RAM32X1D/SRL*), BRAM (RAMB18/36).
summarize() {
    awk '
        /Printing statistics/ { inblk=1; delete c; next }   # ambil blok terakhir
        inblk && /^=== / { next }
        inblk && /Estimated number of LCs|^[0-9]+\.[0-9]+\. Executing/ { inblk=0 }
        inblk && NF==2 && $2 ~ /^[0-9]+$/ && $1 !~ /:/ { c[$1]+=$2 }
        END {
            for (k in c) {
                if (k ~ /^LUT[1-6]$/ || k=="INV") lut+=c[k]
                else if (k ~ /^FD/)               ff+=c[k]
                else if (k=="CARRY4")             carry+=c[k]
                else if (k ~ /^MUXF[78]$/)        muxf+=c[k]
                else if (k ~ /^(RAM32M|RAM64M|RAM32X1D|RAM64X1D|SRL)/) lram+=c[k]
                else if (k ~ /^RAMB(18|36)/)      bram+=c[k]
            }
            printf "%d|%d|%d|%d|%d|%d\n", lut, ff, carry, muxf, lram, bram
        }' "$1"
}

{
    echo "# Hasil sintesis standalone periferal (Yosys synth_xilinx)"
    echo
    echo "- Tanggal: $(date '+%Y-%m-%d %H:%M')"
    echo "- Yosys: $(yosys -V)"
    echo "- Opsi: \`synth_xilinx -flatten -abc9 -noiopad -arch xc7\`"
    echo "- Repo: \`$REPO\` (commit $(git -C "$REPO" rev-parse --short HEAD 2>/dev/null || echo '?')$(git -C "$REPO" diff --quiet 2>/dev/null || echo ', ada perubahan belum di-commit'))"
    echo
    echo "| Modul | LUT (LUT1-6+INV) | FF | CARRY4 | MUXF7/8 | LUTRAM/SRL | BRAM |"
    echo "|---|---:|---:|---:|---:|---:|---:|"
    for top in uart i2c_master; do
        IFS='|' read -r l f c m r b < <(summarize "$OUT/${top}_stat.txt")
        echo "| \`$top\` | $l | $f | $c | $m | $r | $b |"
    done
    if [[ -f "$FULL_LOG" ]]; then
        IFS='|' read -r l f c m r b < <(summarize "$FULL_LOG")
        echo "| desain penuh (\`basys3_top\`, dari $(basename "$FULL_LOG")) | $l | $f | $c | $m | $r | $b |"
    else
        echo
        echo "_Log desain penuh tidak ditemukan: $FULL_LOG_"
    fi
    echo
    echo "Catatan: baris desain penuh berasal dari log sintesis yang sudah ada"
    echo "(dengan IBUF/OBUF, tidak memakai -noiopad); angka LUT/FF tetap sebanding."
    echo "Rincian per jenis cell ada di \`uart_stat.txt\` dan \`i2c_master_stat.txt\`."
} > "$OUT/summary.md"

echo
cat "$OUT/summary.md"
echo
echo "Selesai. Log lengkap: $OUT/{uart,i2c_master}.log"
