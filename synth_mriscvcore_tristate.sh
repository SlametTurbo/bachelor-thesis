#!/usr/bin/env bash
# =============================================================================
# synth_mriscvcore_tristate.sh
# Uji: apakah Yosys (synth_xilinx, pass "tribuf -logic") sanggup menangani
# jalur write-back rd bertipe tri-state pada mriscvcore versi upstream, tanpa
# modifikasi manual (OR + nilai 0) yang dilakukan di repo mriscv-spi.
#
# Tiga varian disintesis dengan opsi yang sama dengan openXC7.mk
# (synth_xilinx -flatten -abc9 -arch xc7; tanpa -noiopad karena opsi itu menolak semua tri-state), top = mriscvcore:
#   1. lokal       : RTL core di repo sekarang (rd digabung OR, nilai idle 0)
#   2. lokal_tri   : sama dengan (1), tetapi HANYA jalur rd dikembalikan ke
#                    tri-state seperti upstream (perbaikan CSR di UTILITY.v tetap).
#                    Ini varian utama: satu-satunya beda dengan (1) = tri-state.
#   3. upstream    : file asli onchipuis/mriscvcore (master), diunduh dari GitHub.
#                    Dilewati otomatis kalau tidak ada koneksi internet.
#
# Yang dilaporkan per varian: status sintesis, sel tri-state tersisa
# ($_TBUF_/$tribuf/TBUF/OBUFT/IOBUF), peringatan multiple driver / konflik /
# undriven, hasil pass "check", serta LUT (LUT1-6+INV) dan FF.
#
# Tidak mengubah repo mriscv-spi; semua output ke folder OUT.
#
# Pemakaian:
#   bash synth_mriscvcore_tristate.sh
#   REPO=~/mriscv-spi OUT=~/hasil_tri bash synth_mriscvcore_tristate.sh
# =============================================================================
set -uo pipefail

REPO="${REPO:-$HOME/mriscv-spi}"
OUT="${OUT:-$PWD/synth_tristate_$(date +%Y%m%d_%H%M%S)}"
CORE="$REPO/rtl/mriscv/mriscvcore"
UPSTREAM_RAW="https://raw.githubusercontent.com/onchipuis/mriscvcore/master"
FILES="mriscvcore.v ALU/ALU.v DECO_INSTR/DECO_INSTR.v FSM/FSM.v IRQ/IRQ.v
       MEMORY_INTERFACE/MEMORY_INTERFACE.v MULT/MULT.v REG_FILE/REG_FILE.v
       UTILITIES/UTILITY.v"

command -v yosys   >/dev/null || { echo "yosys tidak ditemukan di PATH"; exit 1; }
command -v python3 >/dev/null || { echo "python3 tidak ditemukan"; exit 1; }
mkdir -p "$OUT"
echo "Repo   : $REPO"
echo "Output : $OUT"

# ---------------------------------------------------------------- varian 1
mkdir -p "$OUT/src/lokal"
for f in $FILES; do mkdir -p "$OUT/src/lokal/$(dirname "$f")"; cp "$CORE/$f" "$OUT/src/lokal/$f"; done

# ---------------------------------------------------------------- varian 2
cp -r "$OUT/src/lokal" "$OUT/src/lokal_tri"
python3 - "$OUT/src/lokal_tri" <<'PY' || { echo "Gagal membuat varian lokal_tri (pola tidak cocok)"; exit 1; }
import sys, re, pathlib
root = pathlib.Path(sys.argv[1])
def sub(rel, old, new, count=1, regex=False):
    p = root / rel
    s = p.open(newline='', encoding='latin-1').read()   # byte apa adanya, CRLF tetap
    n = len(re.findall(old, s)) if regex else s.count(old)
    if n != count:
        sys.exit(f"{rel}: pola {old!r} ditemukan {n}x, harap {count}x")
    s = re.sub(old, new, s) if regex else s.replace(old, new)
    p.open('w', newline='', encoding='latin-1').write(s)
    print(f"  {rel}: {n} perubahan")
# mriscvcore.v: hapus wire rd_* dan OR, kembalikan semua .rd(rd_xxx) -> .rd(rd)
sub("mriscvcore.v", "wire [31:0] rd_alu, rd_mult, rd_util, rd_mem, rd_irq;\n", "")
sub("mriscvcore.v", "assign rd = rd_alu | rd_mult | rd_util | rd_mem | rd_irq;\n", "")
sub("mriscvcore.v", r"\.rd\(rd_(alu|mult|util|mem|irq)\)", ".rd(rd)", count=5, regex=True)
# nilai idle tiap unit: 0 -> z (persis seperti upstream)
sub("ALU/ALU.v",                           "is_rd_nr?OUT_Alu_rd:32'b0;", "is_rd_nr?OUT_Alu_rd:32'bz;")
sub("MEMORY_INTERFACE/MEMORY_INTERFACE.v", "rd_en?Rdataq:32'b0;",        "rd_en?Rdataq:32'bz;")
sub("IRQ/IRQ.v",                           "rd1={32{1'b0}};",            "rd1={32{1'bz}};")
sub("MULT/MULT.v",                         "is_oper?srd:32'h0;",         "is_oper?srd:32'hzzzzzzzz;")
sub("UTILITIES/UTILITY.v",                 "is_rd?rd_n:32'h0;",          "is_rd?rd_n:32'hzzzzzzzz;")
PY
diff -ru "$OUT/src/lokal" "$OUT/src/lokal_tri" > "$OUT/lokal_vs_lokal_tri.diff"

# ---------------------------------------------------------------- varian 3
VARIANTS="lokal lokal_tri"
mkdir -p "$OUT/src/upstream"
ok=1
for f in $FILES; do
    mkdir -p "$OUT/src/upstream/$(dirname "$f")"
    if ! curl -fsS -m 30 "$UPSTREAM_RAW/$f" -o "$OUT/src/upstream/$f"; then ok=0; break; fi
done
if [[ $ok == 1 ]]; then
    VARIANTS="$VARIANTS upstream"
    diff -ru "$OUT/src/upstream" "$OUT/src/lokal" > "$OUT/upstream_vs_lokal.diff"
else
    echo "Peringatan: gagal mengunduh upstream, varian 'upstream' dilewati."
fi

# ---------------------------------------------------------------- sintesis
synth() {
    local v=$1 srcs=""
    for f in $FILES; do srcs="$srcs $OUT/src/$v/$f"; done
    echo "== Sintesis varian $v ..."
    yosys -l "$OUT/$v.log" -p "
        read_verilog $srcs
        synth_xilinx -flatten -abc9 -arch xc7 -top mriscvcore
        tee -o $OUT/${v}_stat.txt stat
        tee -o $OUT/${v}_check.txt check
    " > /dev/null 2>&1
    echo $? > "$OUT/${v}.rc"
}
for v in $VARIANTS; do synth "$v"; done

# ---------------------------------------------------------------- ringkasan
count_cells() {   # $1 = file stat, $2 = regex nama sel
    awk -v re="$2" '/Printing statistics/{delete c} NF==2 && $2 ~ /^[0-9]+$/ && $1 ~ re {c[$1]+=$2}
                    END{t=0; for(k in c) t+=c[k]; print t+0}' "$1" 2>/dev/null || echo "-"
}
grepc() { grep -ciE "$1" "$2" 2>/dev/null || true; }

{
    echo "# Uji tri-state jalur write-back mriscvcore (Yosys synth_xilinx)"
    echo
    echo "- Tanggal: $(date '+%Y-%m-%d %H:%M')"
    echo "- Yosys: $(yosys -V)"
    echo "- Opsi: \`synth_xilinx -flatten -abc9 -arch xc7 -top mriscvcore\`"
    echo "- Repo: \`$REPO\` (commit $(git -C "$REPO" rev-parse --short HEAD 2>/dev/null || echo '?'))"
    echo
    echo "| Varian | Sintesis | Sel tri-state tersisa | Warning multi-driver/konflik | Warning undriven | Masalah \`check\` | LUT | FF |"
    echo "|---|---|---:|---:|---:|---:|---:|---:|"
    for v in $VARIANTS; do
        rc=$(cat "$OUT/$v.rc")
        st=$([[ $rc == 0 ]] && echo "OK" || echo "GAGAL (rc=$rc)")
        tri=$(count_cells "$OUT/${v}_stat.txt" '^([$]_TBUF_|[$]tribuf|TBUF|OBUFT|IOBUF)')
        md=$(grepc 'multiple conflicting drivers|driver-driver conflict|multiple drivers' "$OUT/$v.log")
        ud=$(grepc 'undriven|has no driver|is used but has no driver' "$OUT/$v.log")
        chk=$(grep -oE 'Found and reported [0-9]+ problems' "$OUT/${v}_check.txt" 2>/dev/null | grep -oE '[0-9]+' | tail -1)
        lut=$(count_cells "$OUT/${v}_stat.txt" '^(LUT[1-6]|INV)$')
        ff=$(count_cells "$OUT/${v}_stat.txt" '^FD')
        echo "| \`$v\` | $st | $tri | $md | $ud | ${chk:--} | $lut | $ff |"
    done
    echo
    echo "## Cara membaca"
    echo
    echo "- **Yosys menangani tri-state** bila varian \`lokal_tri\` (dan \`upstream\`)"
    echo "  sintesisnya OK, sel tri-state tersisa = 0, tanpa warning multi-driver,"
    echo "  dan \`check\` 0 masalah. LUT/FF yang mirip dengan \`lokal\` menandakan"
    echo "  Yosys menghasilkan struktur mux yang setara."
    echo "- **Yosys tidak menangani** bila ada sel tri-state tersisa, warning"
    echo "  multi-driver/konflik, atau sintesis gagal."
    echo "- Uji ini hanya membuktikan hasil sintesis secara struktural. Kesetaraan"
    echo "  fungsi perlu simulasi SoC (mis. testbench basys3_top_*) dengan core"
    echo "  varian \`lokal_tri\`."
    echo
    echo "## Kutipan warning terkait tri-state/driver"
    for v in $VARIANTS; do
        echo
        echo "### $v"
        echo '```'
        grep -iE 'tribuf|tri-state|tristate|conflicting|multiple driver|undriven|no driver' "$OUT/$v.log" | sort | uniq -c | head -20 || true
        echo '```'
    done
    echo
    echo "File: \`lokal_vs_lokal_tri.diff\` (bukti varian 2 hanya mengubah jalur rd),"
    echo "\`upstream_vs_lokal.diff\`, \`<varian>.log\`, \`<varian>_stat.txt\`, \`<varian>_check.txt\`."
} > "$OUT/summary.md"

echo
cat "$OUT/summary.md"
echo
echo "Selesai. Output: $OUT"
