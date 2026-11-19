#!/usr/bin/env bash
# =============================================================================
# vivado_board_tristate.sh
# Percobaan board: apakah mriscvcore dengan write-back bus rd TRI-STATE
# (tanpa modifikasi OR) berjalan di Basys3 bila diimplementasikan dengan Vivado.
# Pembanding untuk U2 (Bab IV), yang memakai Yosys + nextpnr-xilinx dan gagal.
#
# Dua bitstream dibuat dari RTL final ~/mriscv-spi (RAM 64 KB, 8 slave, 50 MHz):
#   ctrl : RTL apa adanya (rd digabung OR, nilai idle 0)          -> kontrol
#   tri  : sama persis, HANYA jalur rd dikembalikan ke tri-state  -> uji
#          (transformasi identik dengan varian lokal_tri pada
#           synth_mriscvcore_tristate.sh, jadi satu-satunya beda = tri-state)
#
# Alur Vivado per varian: synth_design -> opt -> place -> route -> bitstream.
# Clock core (divcnt, toggle-FF dari clk100) didefinisikan sebagai
# generated clock 50 MHz, sehingga laporan timing Vivado juga mencakup BRAM
# dan FF negedge (bahan tambahan untuk subbab Batasan Analisis Timing).
#
# Skrip ini TIDAK menyentuh board dan TIDAK mengubah repo mriscv-spi.
# Prosedur uji board dicetak di akhir dan ditulis ke $OUT/summary.md.
#
# Pemakaian:
#   bash vivado_board_tristate.sh                 # dua varian (~10-20 menit)
#   VARIANTS=tri bash vivado_board_tristate.sh    # satu varian saja
# =============================================================================
set -uo pipefail

VIVADO="${VIVADO:-$HOME/Xilinx/2025.1/Vivado/bin/vivado}"
REPO="${REPO:-$HOME/mriscv-spi}"
OUT="${OUT:-$PWD/vivado_board_$(date +%Y%m%d_%H%M%S)}"
PART="${PART:-xc7a35tcpg236-1}"
VARIANTS="${VARIANTS:-ctrl tri}"
JOBS="${JOBS:-8}"
RISCV_PREFIX="${RISCV_PREFIX:-riscv64-unknown-elf}"

[ -x "$VIVADO" ] || { echo "Vivado tidak ditemukan: $VIVADO"; exit 1; }
[ -d "$REPO/rtl" ] || { echo "Repo tidak ditemukan: $REPO"; exit 1; }
command -v python3 >/dev/null || { echo "python3 tidak ditemukan"; exit 1; }
mkdir -p "$OUT"
echo "Repo   : $REPO ($(git -C "$REPO" log --oneline -1 2>/dev/null))"
echo "Output : $OUT"

# ---------------------------------------------------------------- sumber RTL
# Daftar file sama dengan Makefile mriscv-spi (top + SP32B1024 + RTL_DIRS, tanpa *_tb.v)
RTL_DIRS="mriscv_axi/impl_axi mriscv_axi/axi4_interconnect mriscv_axi/AXI_SP32B1024
  mriscv_axi/spi_axi_master mriscv_axi/spi_axi_slave mriscv_axi/DAC_interface_AXI
  mriscv_axi/ADC_interface_AXI mriscv_axi/GPIO mriscv_axi/UART mriscv_axi/I2C mriscv_axi/util
  mriscvcore mriscvcore/ALU mriscvcore/DECO_INSTR mriscvcore/FSM mriscvcore/IRQ
  mriscvcore/MEMORY_INTERFACE mriscvcore/MULT mriscvcore/REG_FILE mriscvcore/UTILITIES"

S="$OUT/src/ctrl"
mkdir -p "$S"
cp "$REPO/rtl/basys3_top.v" "$REPO/rtl/SP32B1024.v" "$REPO/rtl/basys3_spi.xdc" "$S/"
for d in $RTL_DIRS; do
    mkdir -p "$S/mriscv/$d"
    for f in "$REPO/rtl/mriscv/$d"/*.v; do
        case "$f" in *_tb.v) ;; *) cp "$f" "$S/mriscv/$d/";; esac
    done
done

cp -r "$S" "$OUT/src/tri"
python3 - "$OUT/src/tri/mriscv/mriscvcore" <<'PY' || { echo "Gagal membuat varian tri (pola tidak cocok)"; exit 1; }
import sys, re, pathlib
root = pathlib.Path(sys.argv[1])
def sub(rel, old, new, count=1, regex=False):
    p = root / rel
    s = p.open(newline='', encoding='latin-1').read()
    n = len(re.findall(old, s)) if regex else s.count(old)
    if n != count:
        sys.exit(f"{rel}: pola {old!r} ditemukan {n}x, harap {count}x")
    s = re.sub(old, new, s) if regex else s.replace(old, new)
    p.open('w', newline='', encoding='latin-1').write(s)
    print(f"  tri: {rel}: {n} perubahan")
sub("mriscvcore.v", "wire [31:0] rd_alu, rd_mult, rd_util, rd_mem, rd_irq;\n", "")
sub("mriscvcore.v", "assign rd = rd_alu | rd_mult | rd_util | rd_mem | rd_irq;\n", "")
sub("mriscvcore.v", r"\.rd\(rd_(alu|mult|util|mem|irq)\)", ".rd(rd)", count=5, regex=True)
sub("ALU/ALU.v",                           "is_rd_nr?OUT_Alu_rd:32'b0;", "is_rd_nr?OUT_Alu_rd:32'bz;")
sub("MEMORY_INTERFACE/MEMORY_INTERFACE.v", "rd_en?Rdataq:32'b0;",        "rd_en?Rdataq:32'bz;")
sub("IRQ/IRQ.v",                           "rd1={32{1'b0}};",            "rd1={32{1'bz}};")
sub("MULT/MULT.v",                         "is_oper?srd:32'h0;",         "is_oper?srd:32'hzzzzzzzz;")
sub("UTILITIES/UTILITY.v",                 "is_rd?rd_n:32'h0;",          "is_rd?rd_n:32'hzzzzzzzz;")
PY
diff -ru "$OUT/src/ctrl" "$OUT/src/tri" > "$OUT/ctrl_vs_tri.diff"
echo "Beda ctrl vs tri: $(grep -c '^[-+][^-+]' "$OUT/ctrl_vs_tri.diff") baris (lihat ctrl_vs_tri.diff)"

# ---------------------------------------------------------------- firmware kontrol
# test_tristate.c sama dengan uji U2: hanya led_set(0xAA), tanpa lw.
FW="$OUT/fw"; mkdir -p "$FW"
cat > "$FW/test_tristate.c" <<'CEOF'
#include "mriscv.h"
int main(void) {
    led_set(0xAA);   /* langsung tulis konstanta ke LED, TANPA sw+lw RAM */
    for(;;){}
}
CEOF
if command -v "$RISCV_PREFIX-gcc" >/dev/null; then
    "$RISCV_PREFIX-gcc" -march=rv32i -mabi=ilp32 -nostdlib -nostartfiles -ffreestanding -Os -Wall \
        -I"$REPO/firmware/include" -T "$REPO/firmware/startup/link_c.ld" \
        "$REPO/firmware/startup/crt0.S" "$FW/test_tristate.c" -o "$FW/test_tristate.elf" \
    && "$RISCV_PREFIX-objcopy" -O binary "$FW/test_tristate.elf" "$FW/test_tristate.bin" \
    && "$RISCV_PREFIX-objdump" -d "$FW/test_tristate.elf" > "$FW/test_tristate.dump" \
    && echo "Firmware kontrol: $FW/test_tristate.bin ($(wc -c < "$FW/test_tristate.bin") byte, lw di main: $(sed -n '/<main>:/,/^$/p' "$FW/test_tristate.dump" | grep -c '	lw	'))"
else
    echo "[!] $RISCV_PREFIX-gcc tidak ada, firmware kontrol dilewati"
fi

# ---------------------------------------------------------------- Vivado
for v in $VARIANTS; do
    d="$OUT/$v"; s="$OUT/src/$v"; mkdir -p "$d"
    find "$s" -name '*.v' | sort > "$d/files.txt"
    cat > "$d/run.tcl" <<EOF
set_param general.maxThreads $JOBS
set fp [open "$d/files.txt"]; set files [split [string trim [read \$fp]] "\n"]; close \$fp
read_verilog \$files
read_xdc "$s/basys3_spi.xdc"
synth_design -top basys3_top -part $PART
# clock core = divcnt (toggle-FF dari clk100) -> 50 MHz
create_generated_clock -name clk_core -source [get_ports clk100] -divide_by 2 [get_pins divcnt_reg/Q]
set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]
report_utilization -file "$d/util_synth.txt"
opt_design
place_design
route_design
report_utilization -file "$d/util_route.txt"
report_utilization -hierarchical -file "$d/util_hier.txt"
report_timing_summary -max_paths 10 -report_unconstrained -file "$d/timing.txt"
report_clocks -file "$d/clocks.txt"
report_drc -file "$d/drc.txt"
write_checkpoint -force "$d/routed.dcp"
write_bitstream -force "$OUT/vivado_$v.bit"
EOF
    echo "== Vivado: $v (log: $d/vivado.log)"
    t0=$(date +%s)
    ( cd "$d" && "$VIVADO" -mode batch -nojournal -log "$d/vivado.log" -source "$d/run.tcl" < /dev/null > /dev/null 2>&1 )
    echo "   exit=$?  waktu=$(( $(date +%s) - t0 )) s  bitstream: $([ -f "$OUT/vivado_$v.bit" ] && echo ada || echo TIDAK ADA)"
done

# ---------------------------------------------------------------- ringkasan
util() { # file kolom -> angka
    [ -f "$1" ] || { echo "-"; return; }
    awk -F'|' -v k="$2" '$2 ~ "^ "k"[* ]" {gsub(/ /,"",$3); print $3; exit}' "$1"
}
tim() { # timing.txt -> "WNS WHS"
    [ -f "$1" ] || { echo "- -"; return; }
    awk '/WNS\(ns\) +TNS\(ns\)/{getline; getline; print $1, $5; exit}' "$1"
}
{
echo "# Percobaan Board Vivado: rd Tri-state vs OR ($(date '+%F %T'))"
echo
echo "RTL: $REPO ($(git -C "$REPO" log --oneline -1 2>/dev/null)). Vivado: $("$VIVADO" -version 2>/dev/null | head -1). Part: $PART."
echo
echo "| Varian | Bitstream | Slice LUT | FF | BRAM tile | DSP | WNS (ns) | WHS (ns) | Tricell→logic | CRITICAL WARNING | ERROR |"
echo "|---|---|---|---|---|---|---|---|---|---|---|"
for v in $VARIANTS; do
    d="$OUT/$v"; read wns whs <<<"$(tim "$d/timing.txt")"
    printf '| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |\n' "$v" \
        "$([ -f "$OUT/vivado_$v.bit" ] && echo "vivado_$v.bit" || echo GAGAL)" \
        "$(util "$d/util_route.txt" 'Slice LUTs')" "$(util "$d/util_route.txt" 'Slice Registers')" \
        "$(util "$d/util_route.txt" 'Block RAM Tile')" "$(util "$d/util_route.txt" 'DSPs')" \
        "$wns" "$whs" \
        "$(grep -c 'Synth 8-5799' "$d/vivado.log" 2>/dev/null)" \
        "$(grep -c '^CRITICAL WARNING' "$d/vivado.log" 2>/dev/null)" \
        "$(grep -c '^ERROR' "$d/vivado.log" 2>/dev/null)"
done
for v in $VARIANTS; do
    d="$OUT/$v"
    echo; echo "## $v: CRITICAL WARNING / ERROR (dikelompokkan)"; echo '```'
    grep -E '^(CRITICAL WARNING|ERROR)' "$d/vivado.log" 2>/dev/null \
        | sed -E "s#$OUT/##g; s/_insti_[0-9]+/_insti_N/g; s/\[[0-9]+\]//g" | sort | uniq -c | sort -rn | head -20
    echo '```'
    echo "Timing: $(grep -m1 -E 'All user specified timing constraints are met|Timing constraints are not met' "$d/timing.txt" 2>/dev/null)"
done
cat <<EOF

## Prosedur uji board (isi kolom Hasil)

Kabel: Basys3 via USB (JTAG + UART), Cheetah ke Pmod SPI seperti biasa. Terminal serial 115200 8N1.
Jalankan dulu varian **ctrl** (harus semuanya lulus, membuktikan alur Vivado + board benar), baru **tri**.

\`\`\`bash
openFPGALoader -b basys3 $OUT/vivado_<ctrl|tri>.bit
python3 $REPO/tools/cheetah_mriscv.py --bitrate 100 upload $FW/test_tristate.bin   # 1
make -C $REPO prog FW=ledshow                                                      # 2
make -C $REPO prog FW=mul_test                                                     # 3 (baca UART)
make -C $REPO prog FW=uart_stress                                                  # 4 (UART, ~20 s)
\`\`\`

| # | Firmware | Harapan bila rd utuh | Harapan bila rd = 0 (seperti Yosys) | Hasil ctrl | Hasil tri |
|---|---|---|---|---|---|
| 1 | test_tristate | LED = 10101010, LD15 mati | LED mati semua | | |
| 2 | ledshow | pola LED berjalan | LED mati / diam | | |
| 3 | mul_test | UART "MUL TEST: ... LULUS", 200/200 | tidak ada output UART | | |
| 4 | uart_stress | baris counter mengalir tanpa corrupt | tidak ada output UART | | |

Catat juga: LD15 (trap) menyala atau tidak, dan foto/screenshot untuk naskah.
EOF
} > "$OUT/summary.md"
cat "$OUT/summary.md"
