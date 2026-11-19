#!/usr/bin/env bash
# =============================================================================
# synth_resource_per_modul.sh
# Rincian resource utilization per modul untuk Bab IV (Yosys synth_xilinx).
#
# Tiga kali sintesis, opsi sama dengan openXC7.mk (-flatten -abc9 -arch xc7):
#   flat  : basys3_top tanpa hierarki, pembanding terhadap angka desain akhir.
#   blok  : basys3_top, tiap blok SoC dipertahankan (keep_hierarchy).
#   core  : mriscvcore standalone, tiap submodul dipertahankan.
#
# keep_hierarchy mencegah optimasi lintas batas modul, sehingga jumlah per
# modul bisa lebih besar daripada hasil flat. Selisihnya ditulis di summary.md.
#
# LUT = LUT1-6 + INV. Keluaran sintesis tidak memuat LUT1, sehingga angkanya
# sama dengan LUT2-6 + INV yang dipakai Tabel Utilisasi di Bab IV.
# Tidak mengubah apa pun di repo mriscv-spi. Semua output ke folder OUT.
# Yosys versi snap tidak dapat menulis ke /tmp atau folder tersembunyi di
# $HOME, jadi OUT harus berada di folder biasa di dalam $HOME.
#
# Pemakaian:
#   bash synth_resource_per_modul.sh
#   REPO=~/mriscv-spi OUT=~/hasil bash synth_resource_per_modul.sh
# =============================================================================
set -uo pipefail

REPO="${REPO:-$HOME/mriscv-spi}"
OUT="${OUT:-$PWD/synth_resource_$(date +%Y%m%d_%H%M%S)}"
M="$REPO/rtl/mriscv"

for t in yosys python3; do
    command -v "$t" > /dev/null || { echo "$t tidak ditemukan di PATH"; exit 1; }
done
mkdir -p "$OUT"
echo "Repo   : $REPO"
echo "Output : $OUT"

# Sumber sama dengan RTL_DIRS + ADDITIONAL_SOURCES di Makefile, tanpa *_tb.v.
# Path relatif terhadap repo dan satu read_verilog per berkas, seperti Makefile.
SRCS="rtl/basys3_top.v rtl/SP32B1024.v"
for d in mriscv_axi/impl_axi mriscv_axi/axi4_interconnect mriscv_axi/AXI_SP32B1024 \
         mriscv_axi/spi_axi_master mriscv_axi/spi_axi_slave mriscv_axi/DAC_interface_AXI \
         mriscv_axi/ADC_interface_AXI mriscv_axi/GPIO mriscv_axi/UART mriscv_axi/I2C \
         mriscv_axi/util mriscvcore mriscvcore/ALU mriscvcore/DECO_INSTR mriscvcore/FSM \
         mriscvcore/IRQ mriscvcore/MEMORY_INTERFACE mriscvcore/MULT mriscvcore/REG_FILE \
         mriscvcore/UTILITIES; do
    for f in "$M/$d"/*.v; do [[ $f == *_tb.v ]] || SRCS="$SRCS ${f#"$REPO"/}"; done
done

# Modul berparameter bernama $paramod$<hash>\nama setelah hierarchy, jadi yang
# dipertahankan dipilih dengan nama persis atau akhiran \nama. Pola *nama* tidak
# dipakai karena ikut menangkap submodul seperti ALU_add dan FSM_Booth.
keep() { for m in "$@"; do printf 'setattr -mod -set keep_hierarchy 1 %s $paramod*\\\\%s\n' "$m" "$m"; done; }

# run NAMA TOP OPSI_TAMBAHAN [modul yang dipertahankan...]
run() {
    local n=$1 top=$2 opt=$3; shift 3
    echo "== Sintesis $n ($top) ..."
    {
        for f in $SRCS; do echo "read_verilog $f"; done
        if [[ $# -gt 0 ]]; then
            echo "hierarchy -check -top $top"
            keep "$@"
        fi
        echo "synth_xilinx -flatten -abc9 $opt -arch xc7 -top $top"
        echo "tee -o $OUT/${n}_stat.txt stat"
    } > "$OUT/$n.ys"
    ( cd "$REPO" && yosys -q -l "$OUT/$n.log" -s "$OUT/$n.ys" ) > "$OUT/$n.stdout" 2>&1 \
        || { tail -5 "$OUT/$n.stdout"; echo "Sintesis $n GAGAL (lihat $n.log)"; exit 1; }
}

run flat basys3_top ""
run blok basys3_top "" mriscvcore axi4_interconnect AXI_SP32B1024 SP32B1024 spi_axi_master \
    spi_axi_slave DAC_interface_AXI ADC_interface_AXI completogpio uart i2c_master
run core mriscvcore "-noiopad" ALU DECO_INSTR FSM IRQ MEMORY_INTERFACE MULT REG_FILE UTILITY

OUT="$OUT" REPO="$REPO" python3 - <<'PY'
import os, re, subprocess
out, repo = os.environ["OUT"], os.environ["REPO"]

def kelas(c):
    if re.fullmatch(r"LUT[1-6]|INV", c): return "LUT"
    if c.startswith("FD"): return "FF"
    if c == "CARRY4": return "CARRY4"
    if re.match(r"RAM32M|RAM64M|RAM32X1D|RAM64X1D|SRL", c): return "LUTRAM"
    if re.match(r"RAMB(18|36)", c): return "BRAM"
    if c.startswith("DSP48"): return "DSP"
    return None

KOLOM = ["LUT", "FF", "CARRY4", "LUTRAM", "BRAM", "DSP"]

def baca(path):
    """Kembalikan {modul: {kelas: jumlah}}, instansi {modul: n}, dan total."""
    blok, nama = {}, None
    for l in open(path):
        m = re.match(r"\s*=== (.+) ===", l)
        if m:
            nama = m.group(1).strip(); blok[nama] = {}; continue
        m = re.match(r"\s+(\S+)\s+(\d+)\s*$", l)
        if m and nama: blok[nama][m.group(1)] = int(m.group(2))
    hier = blok.pop("design hierarchy", None)
    def ringkas(d):
        r = dict.fromkeys(KOLOM, 0)
        for c, n in d.items():
            k = kelas(c)
            if k: r[k] += n
        return r
    if hier is None:                       # hanya satu modul
        return {k: ringkas(v) for k, v in blok.items()}, {k: 1 for k in blok}, ringkas(next(iter(blok.values())))
    inst = {m: hier.get(m, 1) for m in blok}
    return {k: ringkas(v) for k, v in blok.items()}, inst, ringkas(hier)

def pendek(n):
    # $paramod$<hash>\nama atau $paramod\nama\PARAM=nilai menjadi nama
    return n.split("\\")[1] if n.startswith("$paramod") else n.lstrip("\\")

def tabel(path, top, label_top):
    mod, inst, total = baca(path)
    baris = []
    for n, r in mod.items():
        nama = label_top if pendek(n) == top else pendek(n)
        baris.append((nama, inst[n], {k: r[k] * inst[n] for k in KOLOM}))
    baris.sort(key=lambda b: -b[2]["LUT"])
    s = ["| Modul | Instansi | " + " | ".join(KOLOM) + " |", "|---|---:|" + "---:|" * len(KOLOM)]
    for nama, n, r in baris:
        s.append(f"| `{nama}` | {n} | " + " | ".join(str(r[k]) for k in KOLOM) + " |")
    s.append("| **Total** | | " + " | ".join(f"**{total[k]}**" for k in KOLOM) + " |")
    return "\n".join(s), total

flat = baca(f"{out}/flat_stat.txt")[2]
tb, tot_b = tabel(f"{out}/blok_stat.txt", "basys3_top", "basys3_top (top dan logika integrasi)")
tc, tot_c = tabel(f"{out}/core_stat.txt", "mriscvcore", "mriscvcore (logika di luar submodul)")
try:
    rev = subprocess.run(["git", "-C", repo, "rev-parse", "--short", "HEAD"], capture_output=True, text=True).stdout.strip()
    bersih = subprocess.run(["git", "-C", repo, "status", "--short", "rtl"], capture_output=True, text=True).stdout.strip() == ""
except OSError:
    rev, bersih = "?", False
ver = subprocess.run(["yosys", "-V"], capture_output=True, text=True).stdout.strip()

with open(f"{out}/summary.md", "w") as f:
    f.write("# Resource utilization per modul (Yosys synth_xilinx)\n\n")
    f.write(f"- Yosys: {ver}\n- Repo: `{repo}` (commit {rev}{'' if bersih else ', RTL ada perubahan belum di-commit'})\n")
    f.write("- Opsi: `synth_xilinx -flatten -abc9 -arch xc7`, blok terpilih dengan `keep_hierarchy`\n\n")
    f.write("## Blok SoC (`basys3_top`)\n\n" + tb + "\n\n")
    f.write("## Submodul `mriscvcore` (standalone, `-noiopad`)\n\n" + tc + "\n\n")
    f.write("## Selisih terhadap sintesis flat\n\n| | " + " | ".join(KOLOM) + " |\n|---|" + "---:|" * len(KOLOM) + "\n")
    f.write("| Flat `basys3_top` | " + " | ".join(str(flat[k]) for k in KOLOM) + " |\n")
    f.write("| Total dengan hierarki | " + " | ".join(str(tot_b[k]) for k in KOLOM) + " |\n")
    f.write("| Selisih | " + " | ".join(f"{tot_b[k] - flat[k]:+d}" for k in KOLOM) + " |\n\n")
    f.write("Selisih muncul karena `keep_hierarchy` mencegah optimasi lintas batas modul, ")
    f.write("misalnya input yang terikat konstan atau output yang tidak terpakai. ")
    f.write("Angka per modul menunjukkan proporsi antarblok dan tidak menggantikan angka desain akhir.\n")
PY
[[ -s $OUT/summary.md ]] || { echo "Ringkasan gagal dibuat"; exit 1; }
echo
cat "$OUT/summary.md"
