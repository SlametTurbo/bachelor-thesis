#!/usr/bin/env bash
# =============================================================================
# bitstream_fw_bawaan.sh
# Membuat bitstream yang sudah berisi satu firmware di RAM (BRAM INIT), sehingga
# firmware langsung berjalan setelah flash JTAG tanpa upload melalui
# spi_axi_master (Cheetah tidak perlu dipasang).
#
# Perbedaan terhadap RTL mriscv-spi hanya tiga, semuanya pada salinan di OUT:
#   1. rtl/SP32B1024.v       : INIT_FILE default = <OUT>/<fw>.hex ($readmemh).
#   2. spi_axi_master.v      : PICORV_RST otomatis naik ke 1 sebanyak 15 cycle
#                              setelah RST global lepas (setelah BUS_RST juga
#                              lepas), jadi core keluar dari reset sendiri.
#                              Tombol btnC mengulang firmware dari awal.
#   3. rtl/basys3_spi.xdc    : PULLTYPE PULLUP pada spi_ceb. Tanpa ini, pin SPI yang
#                              mengambang (Cheetah dicabut) terbaca sebagai
#                              frame NOP/WRITE acak dan core ditahan lagi.
# Frame SPI tetap berfungsi seperti biasa (NOP 0 menahan core, NOP 1 melepas),
# jadi bitstream ini tetap bisa dipakai dengan make upload.
#
# Netlist core, bus, dan periferal tidak berubah. Placement dapat bergeser
# karena isi BRAM dan logika autostart berbeda, jadi Fmax dicek ulang
# (harus PASS at 50.00 MHz). Waktu yang diukur dengan rdcycle tidak bergantung
# pada placement.
#
# Tidak mengubah apa pun di repo mriscv-spi: firmware dikompilasi ke OUT/fw
# dan folder rtl/ disalin ke OUT. Yosys/nextpnr versi snap tidak dapat menulis
# ke /tmp atau folder tersembunyi di $HOME, jadi OUT harus folder biasa di $HOME.
#
# Pemakaian:
#   bash bitstream_fw_bawaan.sh oled_i2c_stress           # build saja
#   FLASH=1 bash bitstream_fw_bawaan.sh oled_i2c_stress   # build lalu flash
#   REPO=~/mriscv-spi SEED=15 OUT=~/hasil bash bitstream_fw_bawaan.sh uart_stress
#
# Flash manual sesudahnya:
#   openFPGALoader -b basys3 OUT/basys_<fw>.bit
# =============================================================================
set -uo pipefail

FW="${1:?Pemakaian: bash bitstream_fw_bawaan.sh <nama_firmware>}"
REPO="${REPO:-$HOME/mriscv-spi}"
CHIPDB="${CHIPDB:-$HOME/chipdb}"
OUT="${OUT:-$PWD/fw_bawaan_${FW}_$(date +%Y%m%d_%H%M%S)}"
SEED="${SEED:-15}"
FLASH="${FLASH:-0}"
MARCH="${MARCH:-rv32i}"

PART=xc7a35tcpg236-1
DBPART=xc7a35tcpg236
FAMILY=artix7
TOP=basys3_top
XDC=rtl/basys3_spi.xdc
PRJXRAY_DB_DIR="${PRJXRAY_DB_DIR:-/snap/openxc7/current/opt/nextpnr-xilinx/external/prjxray-db}"
SPIM=rtl/mriscv/mriscv_axi/spi_axi_master/spi_axi_master.v
RAMWORDS=16384

for t in make yosys nextpnr-xilinx fasm2frames xc7frames2bit python3; do
    command -v "$t" > /dev/null || { echo "$t tidak ditemukan di PATH"; exit 1; }
done
[[ -f "$CHIPDB/$DBPART.bin" ]] || { echo "chipdb tidak ada: $CHIPDB/$DBPART.bin"; exit 1; }
mkdir -p "$OUT/fw"
OUT="$(cd "$OUT" && pwd)"
echo "Repo     : $REPO"
echo "Firmware : $FW (MARCH=$MARCH)"
echo "Output   : $OUT"
( cd "$REPO" && git rev-parse --short HEAD 2>/dev/null && git status --short rtl firmware 2>/dev/null ) \
    > "$OUT/repo_state.txt"

# ---------------------------------------------------------------------------
# 1. Kompilasi firmware ke OUT/fw, lalu ubah .bin menjadi hex 32-bit per baris
# ---------------------------------------------------------------------------
echo "== Kompilasi firmware ..."
make -C "$REPO" --no-print-directory build FW="$FW" MARCH="$MARCH" BUILD_FW="$OUT/fw" \
    > "$OUT/fw/build.log" 2>&1 || { cat "$OUT/fw/build.log"; echo "Kompilasi GAGAL"; exit 1; }
[[ -s "$OUT/fw/$FW.bin" ]] || { echo "tidak ada $OUT/fw/$FW.bin"; exit 1; }

python3 - "$OUT/fw/$FW.bin" "$OUT/$FW.hex" "$RAMWORDS" << 'PY' || exit 1
import sys
src, dst, n = sys.argv[1], sys.argv[2], int(sys.argv[3])
b = open(src, 'rb').read()
b += b'\0' * (-len(b) % 4)
w = [int.from_bytes(b[i:i + 4], 'little') for i in range(0, len(b), 4)]
if len(w) > n:
    sys.exit(f'firmware {len(w)} word melebihi RAM {n} word')
open(dst, 'w').write(''.join(f'{x:08x}\n' for x in w + [0] * (n - len(w))))
print(f'   {len(w)} word ({len(b)} byte) -> {dst}')
PY

# ---------------------------------------------------------------------------
# 2. Salin RTL lalu terapkan dua perubahan
# ---------------------------------------------------------------------------
cp -r "$REPO/rtl" "$OUT/rtl"
python3 - "$OUT" "$OUT/$FW.hex" "$SPIM" << 'PY' || { echo "Gagal menyiapkan RTL"; exit 1; }
import sys
out, hexf, spim = sys.argv[1:4]

def ganti(path, pasangan):
    s = open(path).read()
    for lama, baru in pasangan:
        assert s.count(lama) == 1, (path, lama)
        s = s.replace(lama, baru)
    open(path, 'w').write(s)

ganti(f'{out}/rtl/SP32B1024.v', [
    ('parameter INIT_FILE = ""', f'parameter INIT_FILE = "{hexf}"'),
])
ganti(f'{out}/{spim}', [
    ('    reg             picorv_rst_r = 0;\n',
     '    reg             picorv_rst_r = 0;\n'
     '    reg [3:0]       boot_cnt = 0;      // fw_bawaan: autostart core\n'),
    ('            sft<=0; bitcnt<=0; picorv_rst_r<=0; do_write<=0;\n',
     '            sft<=0; bitcnt<=0; picorv_rst_r<=0; do_write<=0; boot_cnt<=0;\n'),
    ('            do_write <= 1\'b0;\n',
     '            do_write <= 1\'b0;\n'
     '            if (boot_cnt != 4\'hF) begin           // fw_bawaan: lepas core sekali\n'
     '                boot_cnt <= boot_cnt + 1\'b1;\n'
     '                if (boot_cnt == 4\'hE) picorv_rst_r <= 1\'b1;\n'
     '            end\n'),
])
# Tanpa Cheetah, pin SPI mengambang: spi_ceb bisa terbaca low (CS aktif) dan
# derau pada SCLK/MOSI terbaca sebagai frame NOP 0 (core ditahan lagi) atau
# frame WRITE acak (isi RAM tertimpa). Pull-up menjaga CS tetap tidak aktif.
# nextpnr-xilinx hanya mengenal PULLTYPE; 'PULLUP true' diabaikan diam-diam
# (cek: grep PULLTYPE basys.fasm). Pin lain sengaja tidak diubah.
ganti(f'{out}/rtl/basys3_spi.xdc', [
    ('{ PACKAGE_PIN J2 IOSTANDARD LVCMOS33 } [get_ports spi_ceb]',
     '{ PACKAGE_PIN J2 IOSTANDARD LVCMOS33 PULLTYPE PULLUP } [get_ports spi_ceb]'),
])
print('   SP32B1024.v, spi_axi_master.v, dan PULLUP spi_ceb disiapkan')
PY
diff -u "$REPO/rtl/SP32B1024.v" "$OUT/rtl/SP32B1024.v" > "$OUT/rtl.diff"
diff -u "$REPO/$SPIM" "$OUT/$SPIM" >> "$OUT/rtl.diff"
diff -u "$REPO/rtl/basys3_spi.xdc" "$OUT/rtl/basys3_spi.xdc" >> "$OUT/rtl.diff"

# Sumber sama dengan RTL_DIRS + ADDITIONAL_SOURCES di Makefile, tanpa *_tb.v.
SRCS="rtl/SP32B1024.v"
for d in mriscv_axi/impl_axi mriscv_axi/axi4_interconnect mriscv_axi/AXI_SP32B1024 \
         mriscv_axi/spi_axi_master mriscv_axi/spi_axi_slave mriscv_axi/DAC_interface_AXI \
         mriscv_axi/ADC_interface_AXI mriscv_axi/GPIO mriscv_axi/UART mriscv_axi/I2C \
         mriscv_axi/util mriscvcore mriscvcore/ALU mriscvcore/DECO_INSTR mriscvcore/FSM \
         mriscvcore/IRQ mriscvcore/MEMORY_INTERFACE mriscvcore/MULT mriscvcore/REG_FILE \
         mriscvcore/UTILITIES; do
    for f in "$OUT/rtl/mriscv/$d"/*.v; do [[ $f == *_tb.v ]] || SRCS="$SRCS ${f#"$OUT"/}"; done
done

# ---------------------------------------------------------------------------
# 3. Sintesis, P&R, bitstream (opsi sama dengan openXC7.mk + Makefile)
# ---------------------------------------------------------------------------
cd "$OUT" || exit 1
echo "== Yosys ..."
yosys -l synth.log -p "synth_xilinx -flatten -abc9 -arch xc7 -top $TOP; write_json basys.json" \
    rtl/basys3_top.v $SRCS > /dev/null 2>&1
[[ -s basys.json ]] || { echo "Yosys GAGAL, lihat $OUT/synth.log"; exit 1; }

echo "== nextpnr-xilinx seed $SEED ..."
nextpnr-xilinx --chipdb "$CHIPDB/$DBPART.bin" --xdc "$XDC" --json basys.json \
    --fasm basys.fasm --freq 50 --seed "$SEED" > pnr.log 2>&1 \
    || { tail -20 pnr.log; echo "nextpnr GAGAL"; exit 1; }
FMAX=$(grep -E "Max frequency for clock +'clk'" pnr.log | tail -1)
echo "   ${FMAX#Info: }"

echo "== Bitstream ..."
fasm2frames --part "$PART" --db-root "$PRJXRAY_DB_DIR/$FAMILY" basys.fasm > basys.frames 2> fasm2frames.log \
  && xc7frames2bit --part_file "$PRJXRAY_DB_DIR/$FAMILY/$PART/part.yaml" --part_name "$PART" \
       --frm_file basys.frames --output_file "basys_$FW.bit" > xc7frames2bit.log 2>&1
[[ -s "basys_$FW.bit" ]] || { echo "Bitstream GAGAL, lihat fasm2frames.log dan xc7frames2bit.log"; exit 1; }
echo "   -> $OUT/basys_$FW.bit"
echo "   pull-up di FASM: $(grep -c PULLTYPE.PULLUP basys.fasm) (harus 1, spi_ceb)"
[[ "$FMAX" == *PASS* ]] || echo "   PERINGATAN: Fmax tidak PASS pada 50 MHz, coba SEED lain sebelum dipakai."

if [[ "$FLASH" == 1 ]]; then
    echo "== Flash ..."
    openFPGALoader -b basys3 "basys_$FW.bit"
fi
echo "Selesai."
