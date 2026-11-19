#!/usr/bin/env bash
# =============================================================================
# uji_latch_axi4.sh
# Membandingkan dua varian axi4_interconnect.v (Phase 1, "Convert to latched array"):
#
#   ff    : RTL sekarang, always @(posedge CLK)            -> flip-flop
#   latch : dua blok dikembalikan ke versi upstream onchipuis/mriscv
#           always @(m_axi_awvalid[..] or RST or m_axi_awaddr[..]) -> latch
#
# Hanya baris 186 dan 193 yang berbeda. Isi blok (if RST / else if valid) sama.
#
# Alur per varian, opsi sama dengan openXC7.mk + Makefile mriscv-spi:
#   1. yosys  synth_xilinx -flatten -abc9 -arch xc7 -top basys3_top
#   2. nextpnr-xilinx --freq 50 --seed N   (N dari SEEDS, default 15)
#   3. fasm2frames + xc7frames2bit untuk seed BIT_SEED -> bitstream
# Lalu summary.md membandingkan latch yang terbentuk, warning, utilisasi, Fmax.
#
# Tidak mengubah apa pun di repo mriscv-spi: folder rtl/ disalin ke OUT/<varian>.
# Yosys/nextpnr versi snap tidak dapat menulis ke /tmp atau folder tersembunyi
# di $HOME, jadi OUT harus folder biasa di dalam $HOME.
#
# Pemakaian:
#   bash uji_latch_axi4.sh                         # seed 15 saja (~beberapa menit)
#   SEEDS="$(seq 1 20)" bash uji_latch_axi4.sh     # sweep 20 seed, seperti seed_summary_ram64.md
#   REPO=~/mriscv-spi CHIPDB=~/chipdb OUT=~/hasil bash uji_latch_axi4.sh
#
# Uji board sesudahnya (bitstream ada di OUT/<varian>/basys_<varian>_s<seed>.bit):
#   openFPGALoader -b basys3 OUT/latch/basys_latch_s15.bit
#   lalu jalankan firmware uji yang sama dengan Bab IV (uart_stress, mul_test, ...).
# =============================================================================
set -uo pipefail

REPO="${REPO:-$HOME/mriscv-spi}"
CHIPDB="${CHIPDB:-$HOME/chipdb}"
OUT="${OUT:-$PWD/uji_latch_$(date +%Y%m%d_%H%M%S)}"
SEEDS="${SEEDS:-15}"
BIT_SEED="${BIT_SEED:-15}"
VARIANTS="${VARIANTS:-ff latch}"

PART=xc7a35tcpg236-1
DBPART=xc7a35tcpg236
FAMILY=artix7
TOP=basys3_top
XDC=rtl/basys3_spi.xdc
PRJXRAY_DB_DIR="${PRJXRAY_DB_DIR:-/snap/openxc7/current/opt/nextpnr-xilinx/external/prjxray-db}"
AXI=rtl/mriscv/mriscv_axi/axi4_interconnect/axi4_interconnect.v

for t in yosys nextpnr-xilinx fasm2frames xc7frames2bit python3; do
    command -v "$t" > /dev/null || { echo "$t tidak ditemukan di PATH"; exit 1; }
done
[[ -f "$CHIPDB/$DBPART.bin" ]] || { echo "chipdb tidak ada: $CHIPDB/$DBPART.bin"; exit 1; }
[[ -f "$REPO/$AXI" ]] || { echo "tidak ada: $REPO/$AXI"; exit 1; }
mkdir -p "$OUT"
echo "Repo   : $REPO"
echo "Output : $OUT"
echo "Seeds  : $(echo $SEEDS)   (bitstream: seed $BIT_SEED)"
( cd "$REPO" && git rev-parse --short HEAD 2>/dev/null && git status --short rtl 2>/dev/null ) \
    > "$OUT/repo_state.txt"

# Sumber sama dengan RTL_DIRS + ADDITIONAL_SOURCES di Makefile, tanpa *_tb.v.
SRCS="rtl/SP32B1024.v"
for d in mriscv_axi/impl_axi mriscv_axi/axi4_interconnect mriscv_axi/AXI_SP32B1024 \
         mriscv_axi/spi_axi_master mriscv_axi/spi_axi_slave mriscv_axi/DAC_interface_AXI \
         mriscv_axi/ADC_interface_AXI mriscv_axi/GPIO mriscv_axi/UART mriscv_axi/I2C \
         mriscv_axi/util mriscvcore mriscvcore/ALU mriscvcore/DECO_INSTR mriscvcore/FSM \
         mriscvcore/IRQ mriscvcore/MEMORY_INTERFACE mriscvcore/MULT mriscvcore/REG_FILE \
         mriscvcore/UTILITIES; do
    for f in "$REPO/rtl/mriscv/$d"/*.v; do [[ $f == *_tb.v ]] || SRCS="$SRCS ${f#"$REPO"/}"; done
done

# ---------------------------------------------------------------------------
# 1. Siapkan salinan RTL per varian
# ---------------------------------------------------------------------------
for v in $VARIANTS; do
    mkdir -p "$OUT/$v"
    cp -r "$REPO/rtl" "$OUT/$v/rtl"
done

if [[ " $VARIANTS " == *" latch "* ]]; then
    # Ganti dua baris always dengan bentuk upstream. Akhir baris (CRLF) dipertahankan.
    python3 - "$OUT/latch/$AXI" << 'PY' || { echo "Gagal membuat varian latch"; exit 1; }
import sys
p = sys.argv[1]
b = open(p, 'rb').read().split(b'\n')
UP = {
    186: b"\t\t\talways @(m_axi_awvalid[unpk_idx] or RST or m_axi_awaddr[((sword)*unpk_idx+(sword-1)):((sword)*unpk_idx)]) begin",
    193: b"\t\t\talways @(m_axi_arvalid[unpk_idx] or RST or m_axi_araddr[((sword)*unpk_idx+(sword-1)):((sword)*unpk_idx)]) begin",
}
for n, new in UP.items():
    old = b[n - 1]
    cr = b'\r' if old.endswith(b'\r') else b''
    assert old.rstrip(b'\r') == b"\t\t\talways @(posedge CLK) begin", (n, old)
    b[n - 1] = new + cr
open(p, 'wb').write(b'\n'.join(b))
print("varian latch: baris 186 dan 193 diganti ke bentuk upstream")
PY
    diff "$REPO/$AXI" "$OUT/latch/$AXI" > "$OUT/latch/axi4_interconnect.diff"
    echo "  diff varian latch terhadap repo:"; sed 's/^/    /' "$OUT/latch/axi4_interconnect.diff"
fi

# ---------------------------------------------------------------------------
# 2. Sintesis, P&R, bitstream
# ---------------------------------------------------------------------------
for v in $VARIANTS; do
    D="$OUT/$v"
    echo "== [$v] Yosys ..."
    # Perintah sama dengan openXC7.mk; 'tee stat' sesudah write_json tidak mengubah netlist.
    ( cd "$D" && yosys -l synth.log \
        -p "synth_xilinx -flatten -abc9 -arch xc7 -top $TOP; write_json basys.json; tee -q -o stat.txt stat" \
        rtl/basys3_top.v $SRCS > /dev/null 2>&1 )
    if [[ ! -s "$D/basys.json" ]]; then
        echo "   Yosys GAGAL, lihat $D/synth.log"; continue
    fi
    grep -c "Latch inferred" "$D/synth.log" | xargs echo "   Latch inferred:"

    for s in $SEEDS; do
        echo "== [$v] nextpnr seed $s ..."
        ( cd "$D" && nextpnr-xilinx --chipdb "$CHIPDB/$DBPART.bin" --xdc "$XDC" \
            --json basys.json --fasm "basys_s$s.fasm" --freq 50 --seed "$s" \
            > "pnr_s$s.log" 2>&1 )
        rc=$?
        f=$(grep -E "Max frequency for clock +'clk'" "$D/pnr_s$s.log" | tail -1 | sed -E 's/.*: ([0-9.]+) MHz.*/\1/')
        echo "   exit $rc, Fmax clk = ${f:-?} MHz"
    done

    if [[ -s "$D/basys_s$BIT_SEED.fasm" ]]; then
        echo "== [$v] bitstream seed $BIT_SEED ..."
        ( cd "$D" && fasm2frames --part "$PART" --db-root "$PRJXRAY_DB_DIR/$FAMILY" \
              "basys_s$BIT_SEED.fasm" > "basys_s$BIT_SEED.frames" 2> fasm2frames.log \
          && xc7frames2bit --part_file "$PRJXRAY_DB_DIR/$FAMILY/$PART/part.yaml" \
              --part_name "$PART" --frm_file "basys_s$BIT_SEED.frames" \
              --output_file "basys_${v}_s$BIT_SEED.bit" > xc7frames2bit.log 2>&1 )
        [[ -s "$D/basys_${v}_s$BIT_SEED.bit" ]] && echo "   -> $D/basys_${v}_s$BIT_SEED.bit" \
            || echo "   bitstream GAGAL, lihat $D/fasm2frames.log dan xc7frames2bit.log"
    else
        echo "== [$v] tidak ada FASM seed $BIT_SEED, bitstream dilewati (tambahkan $BIT_SEED ke SEEDS?)"
    fi
done

# ---------------------------------------------------------------------------
# 3. Ringkasan
# ---------------------------------------------------------------------------
python3 - "$OUT" "$BIT_SEED" $VARIANTS -- $SEEDS << 'PY'
import os, re, sys, statistics as st
out, bit_seed = sys.argv[1], sys.argv[2]
i = sys.argv.index('--')
variants, seeds = sys.argv[3:i], sys.argv[i + 1:]

def rd(p):
    try: return open(p, errors='replace').read()
    except OSError: return ''

def cells(stat):
    c = {}
    for m in re.finditer(r'^\s+(\S+)\s+(\d+)\s*$', stat, re.M):
        c[m.group(1)] = int(m.group(2))
    return c

def util(log, name):
    m = re.findall(r'^Info:\s+%s:\s+(\d+)/\s*(\d+)' % re.escape(name), log, re.M)
    return int(m[-1][0]) if m else None

R = {}
for v in variants:
    d = os.path.join(out, v)
    syn, stat = rd(f'{d}/synth.log'), rd(f'{d}/stat.txt')
    c = cells(stat)
    lut = sum(c.get(f'LUT{k}', 0) for k in range(1, 7)) + c.get('INV', 0)
    ff = sum(n for k, n in c.items() if re.fullmatch(r'FD[A-Z]*', k))
    lat = {k: n for k, n in c.items() if k.startswith('LD') or 'latch' in k.lower()}
    inf = re.findall(r'Latch inferred for signal [`\\]?(\S+)', syn)
    warn = [l for l in syn.splitlines() if l.startswith('Warning:')]
    warn_axi = [l for l in warn if 'axi4_interconnect' in l or 'awaddr_g' in l or 'araddr_g' in l]
    r = dict(lut=lut, ff=ff, carry=c.get('CARRY4', 0), bram=c.get('RAMB36E1', 0) + c.get('RAMB18E1', 0),
             lat=lat, inf=inf, nwarn=len(warn), warn_axi=warn_axi, ok=bool(stat), pnr={})
    for s in seeds:
        log = rd(f'{d}/pnr_s{s}.log')
        f = re.findall(r"Max frequency for clock +'clk': ([0-9.]+) MHz \((PASS|FAIL)", log)
        err = [l for l in log.splitlines() if l.startswith('ERROR')]
        r['pnr'][s] = dict(fmax=float(f[-1][0]) if f else None, res=f[-1][1] if f else None,
                           err=err[:1], nwarn=sum(l.startswith('Warning:') for l in log.splitlines()),
                           lutx=util(log, 'SLICE_LUTX'), ffx=util(log, 'SLICE_FFX'))
    r['bit'] = os.path.exists(f'{d}/basys_{v}_s{bit_seed}.bit')
    R[v] = r

L = ['# Uji latch axi4_interconnect.v: upstream (latch) vs modifikasi (flip-flop)', '',
     f'Folder: `{out}`  ', f'Seed: {" ".join(seeds)}; bitstream dari seed {bit_seed}.', '']
if os.path.exists(f'{out}/latch/axi4_interconnect.diff'):
    L += ['Diff varian latch terhadap repo:', '', '```diff', rd(f'{out}/latch/axi4_interconnect.diff').rstrip(), '```', '']

L += ['## Sintesis Yosys', '', '| | ' + ' | '.join(variants) + ' |', '|---|' + '---|' * len(variants)]
def row(name, fn): L.append(f'| {name} | ' + ' | '.join(str(fn(R[v])) for v in variants) + ' |')
row('Sintesis berhasil', lambda r: 'ya' if r['ok'] else 'GAGAL')
row('LUT (LUT1-6 + INV)', lambda r: r['lut'])
row('FF (FD*)', lambda r: r['ff'])
row('CARRY4', lambda r: r['carry'])
row('BRAM (RAMB36/18)', lambda r: r['bram'])
row('Sel latch (LD*)', lambda r: ', '.join(f'{k} {n}' for k, n in r['lat'].items()) or '0')
row('"Latch inferred" (proc_dlatch)', lambda r: len(r['inf']))
row('Warning Yosys (total)', lambda r: r['nwarn'])
row('Warning Yosys terkait axi4_interconnect', lambda r: len(r['warn_axi']))
L.append('')
for v in variants:
    if R[v]['inf'] or R[v]['warn_axi']:
        L += [f'Rincian `{v}`:', '', '```']
        L += [f'Latch inferred: {x}' for x in sorted(set(R[v]['inf']))][:20]
        L += R[v]['warn_axi'][:20]
        L += ['```', '']

L += ['## Place and route nextpnr-xilinx (--freq 50)', '',
      '| Seed | ' + ' | '.join(f'{v} Fmax (MHz)' for v in variants) + ' |', '|---|' + '---|' * len(variants)]
for s in seeds:
    cellv = []
    for v in variants:
        p = R[v]['pnr'][s]
        cellv.append(f"{p['fmax']:.2f} {p['res']}" if p['fmax'] is not None else
                     ('GAGAL: ' + p['err'][0][:80] if p['err'] else 'tidak ada hasil'))
    L.append(f'| {s} | ' + ' | '.join(cellv) + ' |')
L.append('')
for v in variants:
    fx = [p['fmax'] for p in R[v]['pnr'].values() if p['fmax'] is not None]
    if len(fx) > 1:
        L.append(f'- `{v}`: n={len(fx)}, mean {st.mean(fx):.2f}, std {st.stdev(fx):.2f}, '
                 f'median {st.median(fx):.2f}, min {min(fx):.2f}, max {max(fx):.2f}')
    p = R[v]['pnr'].get(bit_seed) or {}
    L.append(f"- `{v}` seed {bit_seed}: SLICE_LUTX {p.get('lutx')}, SLICE_FFX {p.get('ffx')}, "
             f"warning nextpnr {p.get('nwarn')}, bitstream {'ada' if R[v]['bit'] else 'TIDAK ADA'}")
L += ['', '## Catatan baca', '',
      '- nextpnr-xilinx tidak menganalisis timing jalur yang melewati latch secara lengkap, jadi Fmax',
      '  varian latch tidak dapat dibaca sebagai jaminan timing. Selisih Fmax antarvarian pada satu seed',
      '  juga bercampur dengan variasi placement; bandingkan sebaran beberapa seed (SEEDS="$(seq 1 20)").',
      '- Kesimpulan fungsional tetap dari uji board: flash kedua bitstream dan jalankan firmware uji yang sama.', '']
open(f'{out}/summary.md', 'w').write('\n'.join(L))
print('\n'.join(L))
PY
echo
echo "Selesai. Ringkasan: $OUT/summary.md"
