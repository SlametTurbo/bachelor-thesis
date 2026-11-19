#!/usr/bin/env bash
# =============================================================================
# synth_vivado_tristate.sh
# Uji: apakah Vivado (synth_design) menangani write-back bus rd bertipe tri-state
# pada mriscvcore upstream tanpa modifikasi, berbeda dengan Yosys yang
# menyelesaikannya jadi konstanta 0 (lihat synth_mriscvcore_tristate.sh).
#
# Varian (top = mriscvcore, out-of-context, xc7a35tcpg236-1):
#   1. lokal    : RTL core di ~/mriscv-spi (rd digabung OR, nilai idle 0)
#   2. upstream : ~/mriscvcore-upstream HEAD (1e94fa9, rd tri-state asli)
#
# Dilaporkan: LUT/FF setelah synth_design dan opt_design, pesan Vivado yang
# menyebut tristate / multi-driven / MDRV, dan apakah opt_design gagal.
# Bila upstream menghasilkan LUT/FF sebanding dengan lokal, Vivado
# mengonversi tri-state internal menjadi logika (rd tidak dikonstankan).
#
# Tidak mengubah repo mana pun. Tidak butuh internet.
# Pemakaian:
#   bash synth_vivado_tristate.sh
# =============================================================================
set -uo pipefail

VIVADO="${VIVADO:-$HOME/Xilinx/2025.1/Vivado/bin/vivado}"
REPO="${REPO:-$HOME/mriscv-spi}"
UP="${UP:-$HOME/mriscvcore-upstream}"
OUT="${OUT:-$PWD/synth_vivado_tristate_$(date +%Y%m%d_%H%M%S)}"
PART="${PART:-xc7a35tcpg236-1}"
FILES="mriscvcore.v ALU/ALU.v DECO_INSTR/DECO_INSTR.v FSM/FSM.v IRQ/IRQ.v
       MEMORY_INTERFACE/MEMORY_INTERFACE.v MULT/MULT.v REG_FILE/REG_FILE.v
       UTILITIES/UTILITY.v"

[ -x "$VIVADO" ] || { echo "Vivado tidak ditemukan: $VIVADO"; exit 1; }
mkdir -p "$OUT/src/lokal" "$OUT/src/upstream"
echo "Output : $OUT"
echo "Upstream commit: $(git -C "$UP" log --oneline -1)"

for f in $FILES; do
    mkdir -p "$OUT/src/lokal/$(dirname "$f")" "$OUT/src/upstream/$(dirname "$f")"
    cp "$REPO/rtl/mriscv/mriscvcore/$f" "$OUT/src/lokal/$f" || exit 1
    git -C "$UP" show "HEAD:$f" > "$OUT/src/upstream/$f" || exit 1
done

for v in lokal upstream; do
    d="$OUT/$v"; mkdir -p "$d"
    cat > "$d/run.tcl" <<EOF
set src "$OUT/src/$v"
foreach f {$FILES} { read_verilog \$src/\$f }
synth_design -top mriscvcore -part $PART -mode out_of_context -flatten_hierarchy rebuilt
report_utilization -file $d/util_synth.txt
report_drc -file $d/drc_synth.txt
if {[catch {opt_design} msg]} { puts "OPT_DESIGN_GAGAL: \$msg" } else { report_utilization -file $d/util_opt.txt }
EOF
    echo "== Vivado: $v"
    ( cd "$d" && "$VIVADO" -mode batch -nojournal -log "$d/vivado.log" -source "$d/run.tcl" < /dev/null > /dev/null 2>&1 )
    echo "   exit=$?"
done

lutff() { # file -> "LUT FF"
    [ -f "$1" ] || { echo "- -"; return; }
    awk -F'|' '/^\| Slice LUTs/{l=$3} /^\| Slice Registers/{r=$3} END{gsub(/ /,"",l);gsub(/ /,"",r);print l, r}' "$1"
}
{
echo "# Vivado vs tri-state mriscvcore ($(date '+%F %T'))"
echo
echo "| Varian | LUT synth | FF synth | LUT opt | FF opt |"
echo "|---|---|---|---|---|"
for v in lokal upstream; do
    read ls fs <<<"$(lutff "$OUT/$v/util_synth.txt")"
    read lo fo <<<"$(lutff "$OUT/$v/util_opt.txt")"
    echo "| $v | $ls | $fs | $lo | $fo |"
done
for v in lokal upstream; do
    echo; echo "## Pesan relevan: $v"; echo '```'
    grep -E '^(CRITICAL WARNING|ERROR)|OPT_DESIGN_GAGAL|Synth 8-5799|multi-driven|MDRV' "$OUT/$v/vivado.log" \
        | sed -E "s#$OUT/src/##g; s/_insti_[0-9]+/_insti_N/g" | sort | uniq -c | head -40
    echo '```'
done
} > "$OUT/summary.md"
cat "$OUT/summary.md"
