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
