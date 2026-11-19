#!/usr/bin/env bash
# =============================================================================
# vivado_perbandingan.sh
# Data untuk tabel perbandingan permintaan dosen (format Tabel 4.6 skripsi
# Zero-Riscy/RI5CY): LUT, FF, DSP, BRAM36, WNS, Fmax, daya total on-chip,
# daya dinamis -- semuanya dari Vivado, pada RTL final ~/mriscv-spi.
#
# Alur: synth_design -> (laporan post-synth) -> opt -> place -> route
#       -> (laporan post-route) -> report_power (vectorless, default Vivado).
# Clock core = divcnt (toggle-FF dari clk100) -> generated clock 50 MHz.
# Fmax = 1 / (T - WNS) per clock, sama dengan cara skripsi pembanding.
#
# Skrip ini TIDAK mengubah repo mriscv-spi dan TIDAK menyentuh board.
# Pemakaian: bash vivado_perbandingan.sh      (~10 menit)
# =============================================================================
set -uo pipefail

VIVADO="${VIVADO:-$HOME/Xilinx/2025.1/Vivado/bin/vivado}"
REPO="${REPO:-$HOME/mriscv-spi}"
OUT="${OUT:-$PWD/vivado_perbandingan_$(date +%Y%m%d_%H%M%S)}"
PART="${PART:-xc7a35tcpg236-1}"
JOBS="${JOBS:-8}"

[ -x "$VIVADO" ] || { echo "Vivado tidak ditemukan: $VIVADO"; exit 1; }
[ -d "$REPO/rtl" ] || { echo "Repo tidak ditemukan: $REPO"; exit 1; }
mkdir -p "$OUT"
echo "Repo   : $REPO ($(git -C "$REPO" log --oneline -1 2>/dev/null), status rtl: $(git -C "$REPO" status --short rtl | wc -l) file berubah)"
echo "Output : $OUT"

# Daftar file sama dengan Makefile mriscv-spi (top + SP32B1024 + RTL_DIRS, tanpa *_tb.v)
RTL_DIRS="mriscv_axi/impl_axi mriscv_axi/axi4_interconnect mriscv_axi/AXI_SP32B1024
  mriscv_axi/spi_axi_master mriscv_axi/spi_axi_slave mriscv_axi/DAC_interface_AXI
  mriscv_axi/ADC_interface_AXI mriscv_axi/GPIO mriscv_axi/UART mriscv_axi/I2C mriscv_axi/util
  mriscvcore mriscvcore/ALU mriscvcore/DECO_INSTR mriscvcore/FSM mriscvcore/IRQ
  mriscvcore/MEMORY_INTERFACE mriscvcore/MULT mriscvcore/REG_FILE mriscvcore/UTILITIES"

S="$OUT/src"
mkdir -p "$S"
cp "$REPO/rtl/basys3_top.v" "$REPO/rtl/SP32B1024.v" "$REPO/rtl/basys3_spi.xdc" "$S/"
for d in $RTL_DIRS; do
    mkdir -p "$S/mriscv/$d"
    for f in "$REPO/rtl/mriscv/$d"/*.v; do
        case "$f" in *_tb.v) ;; *) cp "$f" "$S/mriscv/$d/";; esac
    done
done
find "$S" -name '*.v' | sort > "$OUT/files.txt"

cat > "$OUT/run.tcl" <<EOF
set_param general.maxThreads $JOBS
# Fmax per jalur: requirement 20 ns (siklus penuh) -> T >= 20 - slack;
# requirement 10 ns (rise->fall / fall->rise, FF negedge) -> T/2 >= 10 - slack -> T >= 20 - 2*slack
proc fmax_report {fn} {
    set f [open \$fn w]
    set best(full) 0.0; set best(half) 0.0; set wp(full) "-"; set wp(half) "-"; set ws(full) "-"; set ws(half) "-"
    set n(full) 0; set n(half) 0
    foreach p [get_timing_paths -setup -max_paths 20000 -nworst 1 -group clk_core] {
        set s [get_property SLACK \$p]; set r [get_property REQUIREMENT \$p]
        if {\$r > 15.0} { set k full; set need [expr {20.0 - \$s}] } else { set k half; set need [expr {20.0 - 2.0*\$s}] }
        incr n(\$k)
        if {\$need > \$best(\$k)} { set best(\$k) \$need; set ws(\$k) \$s; set wp(\$k) "[get_property STARTPOINT_PIN \$p] -> [get_property ENDPOINT_PIN \$p]" }
    }
    foreach k {full half} {
        if {\$best(\$k) > 0} { set fm [format %.2f [expr {1000.0/\$best(\$k)}]] } else { set fm "-" }
        puts \$f "\$k paths=\$n(\$k) worst_slack=\$ws(\$k) T_min=[format %.3f \$best(\$k)] Fmax=\$fm path=\$wp(\$k)"
    }
    close \$f
}
set fp [open "$OUT/files.txt"]; set files [split [string trim [read \$fp]] "\n"]; close \$fp
read_verilog \$files
read_xdc "$S/basys3_spi.xdc"
synth_design -top basys3_top -part $PART
create_generated_clock -name clk_core -source [get_ports clk100] -divide_by 2 [get_pins divcnt_reg/Q]
set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]
report_utilization -file "$OUT/util_synth.txt"
report_timing_summary -max_paths 10 -report_unconstrained -file "$OUT/timing_synth.txt"
report_power -file "$OUT/power_synth.txt"
fmax_report "$OUT/fmax_synth.txt"
opt_design
place_design
route_design
report_utilization -file "$OUT/util_route.txt"
report_utilization -hierarchical -file "$OUT/util_hier.txt"
report_timing_summary -max_paths 10 -report_unconstrained -file "$OUT/timing_route.txt"
report_power -file "$OUT/power_route.txt"
fmax_report "$OUT/fmax_route.txt"
report_power -hierarchical_depth 4 -file "$OUT/power_hier.txt"
report_clocks -file "$OUT/clocks.txt"
write_checkpoint -force "$OUT/routed.dcp"
EOF

echo "== Vivado (log: $OUT/vivado.log)"
t0=$(date +%s)
( cd "$OUT" && "$VIVADO" -mode batch -nojournal -log "$OUT/vivado.log" -source "$OUT/run.tcl" < /dev/null > /dev/null 2>&1 )
echo "   exit=$?  waktu=$(( $(date +%s) - t0 )) s"

# ---------------------------------------------------------------- ringkasan
python3 - "$OUT" <<'PY'
import sys, re, pathlib
out = pathlib.Path(sys.argv[1])
def rd(n):
    p = out / n
    return p.read_text(errors='replace') if p.exists() else ''
def util(txt, key):
    for l in txt.splitlines():
        c = [x.strip() for x in l.split('|')]
        if len(c) > 5 and c[1].rstrip('*').strip() == key:
            return c[2], c[-2]
    return '-', '-'
def clocks(txt):
    # Intra Clock Table: Clock WNS TNS ...
    res = {}
    m = re.search(r'Intra Clock Table\n-+\n\n(.*?)\n\n\n', txt, re.S)
    if m:
        for l in m.group(1).splitlines()[2:]:
            f = l.split()
            if len(f) >= 5 and f[0] in ('sys_clk', 'clk_core'):
                res[f[0]] = (f[1], f[5] if len(f) > 5 else '-')
    m = re.search(r'WNS\(ns\)\s+TNS\(ns\).*?\n[- ]+\n\s*(\S+)\s+\S+\s+\S+\s+\S+\s+(\S+)', txt, re.S)
    return res, (m.group(1), m.group(2)) if m else ('-', '-')
def power(txt):
    g = {}
    for k in ('Total On-Chip Power (W)', 'Dynamic (W)', 'Device Static (W)', 'Confidence Level'):
        m = re.search(r'\|\s*' + re.escape(k) + r'\s*\|\s*([^|]+?)\s*\|', txt)
        g[k] = m.group(1) if m else '-'
    return g
period = {'sys_clk': 10.0, 'clk_core': 20.0}
L = [f"# Data Perbandingan Vivado -- mriscv SoC ({out.name})", "",
     "| Tahap | Slice LUT | FF | BRAM36 (tile) | DSP | WNS total (ns) | WNS clk_core (ns) | Fmax clk_core (MHz) | Daya total (W) | Dinamis (W) | Statis (W) |",
     "|---|---|---|---|---|---|---|---|---|---|---|"]
for st in ('synth', 'route'):
    u = rd(f'util_{st}.txt'); t = rd(f'timing_{st}.txt'); p = power(rd(f'power_{st}.txt'))
    per, (wns, whs) = clocks(t)
    cw = per.get('clk_core', ('-',))[0]
    try: fmax = f"{1000/(period['clk_core']-float(cw)):.2f}"
    except ValueError: fmax = '-'
    lut, lutp = util(u, 'Slice LUTs') if 'Slice LUTs' in u else util(u, 'CLB LUTs')
    ff, ffp = util(u, 'Slice Registers') if 'Slice Registers' in u else util(u, 'CLB Registers')
    br, brp = util(u, 'Block RAM Tile'); ds, dsp = util(u, 'DSPs')
    L.append(f"| {st} | {lut} ({lutp}%) | {ff} ({ffp}%) | {br} ({brp}%) | {ds} | {wns} | {cw} | {fmax} | {p['Total On-Chip Power (W)']} | {p['Dynamic (W)']} | {p['Device Static (W)']} |")
L += ["", "WNS per clock (route): " + str(clocks(rd('timing_route.txt'))[0]),
      "Confidence level daya (route): " + power(rd('power_route.txt'))['Confidence Level'],
      "Timing: " + (re.search(r'(All user specified timing constraints are met\.|Timing constraints are not met\.)', rd('timing_route.txt')) or [None, '-'])[0] if rd('timing_route.txt') else '-',
      "CRITICAL WARNING: " + str(rd('vivado.log').count('\nCRITICAL WARNING')) + ", ERROR: " + str(rd('vivado.log').count('\nERROR'))]
L += ['', '## Fmax per jenis jalur (clk_core)'] + [f'{st}: ' + l for st in ('synth','route') for l in rd(f'fmax_{st}.txt').splitlines()]
(out / 'summary.md').write_text('\n'.join(L) + '\n')
print('\n'.join(L))
PY
