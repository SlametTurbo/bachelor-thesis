#!/usr/bin/env bash
# =============================================================================
# bitstream_boot_fw.sh
# Bitstream "siap jalan" untuk dokumentasi cepat: firmware (default encoder_oled)
# ditanam sebagai isi awal BRAM, core langsung jalan setelah konfigurasi FPGA.
# Tidak perlu Cheetah / upload SPI.
#
# Perbedaan dengan bitstream biasa (make synth) -- hanya di salinan RTL:
#   1. rtl/SP32B1024.v        : INIT_FILE default = <fw>.hex  ($readmemh -> INIT BRAM)
#   2. spi_axi_master.v       : core dilepas otomatis 15 cycle setelah reset global
#                               lepas (frame NOP SPI tetap bisa menahan/melepas core)
#   3. rtl/basys3_spi.xdc     : PULLUP pada spi_ceb, supaya pin SPI yang mengambang
#                               (Cheetah dicabut) tidak terbaca sebagai frame NOP
#                               yang menahan core lagi.
# Upload SPI lewat Cheetah tetap bisa dipakai di atas bitstream ini.
#
# Tidak mengubah apa pun di repo mriscv-spi: rtl/ disalin ke OUT/<fw>/.
# Yosys/nextpnr versi snap tidak dapat menulis ke /tmp atau folder tersembunyi
# di $HOME, jadi OUT harus folder biasa di dalam $HOME.
#
# Pemakaian:
#   bash bitstream_boot_fw.sh                         # encoder_oled, lalu flash ke board
#   bash bitstream_boot_fw.sh encoder_7seg            # firmware lain (nama .c di firmware/*/)
#   bash bitstream_boot_fw.sh encoder_oled oled_hw    # beberapa bitstream sekaligus (tanpa flash)
#   bash bitstream_boot_fw.sh ~/uji/led55.S           # berkas .c/.S sendiri (.S tanpa crt0)
#   FLASH=0   bash bitstream_boot_fw.sh               # bangun saja, tidak flash
#   PERSIST=1 bash bitstream_boot_fw.sh               # tulis ke QSPI flash board (tetap ada
#                                                     # setelah power-off; jumper JP1 = QSPI)
#   MARCH=rv32i_zmmul bash bitstream_boot_fw.sh x     # firmware yang memakai mul hardware
#   SIM=0     bash bitstream_boot_fw.sh               # lewati cek simulasi iverilog
#
# Flash ulang bitstream yang sudah jadi (tanpa sintesis lagi):
#   openFPGALoader -b basys3 OUT/<fw>/basys_boot_<fw>.bit
#
# Catatan: RAM diisi hanya saat konfigurasi. Tombol btnC me-reset core dan program
# mulai lagi dari 0x0, tetapi variabel global ber-initializer (.data) yang sudah
# diubah program tidak kembali ke nilai awal. Untuk start bersih: flash ulang.
# =============================================================================
set -uo pipefail

REPO="${REPO:-$HOME/mriscv-spi}"
CHIPDB="${CHIPDB:-$HOME/chipdb}"
OUT="${OUT:-$PWD/boot_fw_$(date +%Y%m%d_%H%M%S)}"
SEED="${SEED:-15}"
FREQ="${FREQ:-50}"
FLASH="${FLASH:-1}"
PERSIST="${PERSIST:-0}"
MARCH="${MARCH:-rv32i}"
SIM="${SIM:-1}"              # 1 = cek iverilog dulu sebelum sintesis
SIM_US="${SIM_US:-3000}"     # batas waktu simulasi (us); POR saja ~655 us
SIM_MIN_WR="${SIM_MIN_WR:-20}"
RISCV_PREFIX="${RISCV_PREFIX:-riscv64-unknown-elf}"
FWS=("$@"); [[ ${#FWS[@]} -eq 0 ]] && FWS=(encoder_oled)

PART=xc7a35tcpg236-1
DBPART=xc7a35tcpg236
FAMILY=artix7
TOP=basys3_top
XDC=rtl/basys3_spi.xdc
PRJXRAY_DB_DIR="${PRJXRAY_DB_DIR:-/snap/openxc7/current/opt/nextpnr-xilinx/external/prjxray-db}"
SPIM=rtl/mriscv/mriscv_axi/spi_axi_master/spi_axi_master.v
RAM_WORDS=16384          # SP32B1024: reg [31:0] mem [0:16383] = 64 KB

for t in yosys nextpnr-xilinx fasm2frames xc7frames2bit python3 "$RISCV_PREFIX-gcc"; do
    command -v "$t" > /dev/null || { echo "$t tidak ditemukan di PATH"; exit 1; }
done
[[ "$SIM" == 1 ]] && for t in iverilog vvp; do
    command -v "$t" > /dev/null || { echo "$t tidak ditemukan (SIM=0 untuk melewati simulasi)"; exit 1; }
done
[[ "$FLASH" == 1 || "$PERSIST" == 1 ]] && { command -v openFPGALoader > /dev/null \
    || { echo "openFPGALoader tidak ditemukan (pakai FLASH=0 untuk bangun saja)"; exit 1; }; }
[[ -f "$CHIPDB/$DBPART.bin" ]] || { echo "chipdb tidak ada: $CHIPDB/$DBPART.bin"; exit 1; }
[[ -f "$REPO/$SPIM" ]] || { echo "repo tidak lengkap: $REPO/$SPIM"; exit 1; }
[[ "$OUT" == *" "* ]] && { echo "OUT tidak boleh mengandung spasi (path dipakai \$readmemh)"; exit 1; }

# Cari semua sumber dulu, supaya salah ketik ketahuan sebelum sintesis panjang dimulai.
# Argumen = nama .c di firmware/*/ ATAU path ke berkas .c / .S sendiri.
# Berkas .S dirakit TANPA crt0 (punya _start sendiri, dimuat di alamat 0).
declare -A SRC
NAMES=()
for fw in "${FWS[@]}"; do
    if [[ -f "$fw" && "$fw" == *.[cS] ]]; then
        s="$(cd "$(dirname "$fw")" && pwd)/$(basename "$fw")"
        fw="$(basename "${fw%.*}")"
    else
        s=$(ls "$REPO"/firmware/*/"$fw".c 2>/dev/null | head -1)
    fi
    if [[ -z "$s" ]]; then
        echo "Firmware '$fw' tidak ada. Tersedia:"
        ls "$REPO"/firmware/*/*.c | sed 's|.*/||; s/\.c$//' | tr '\n' ' '; echo
        exit 1
    fi
    SRC[$fw]="$s"; NAMES+=("$fw")
done
FWS=("${NAMES[@]}")

mkdir -p "$OUT"
OUT="$(cd "$OUT" && pwd)"
echo "Repo     : $REPO ($(git -C "$REPO" log --oneline -1 2>/dev/null))"
echo "Output   : $OUT"
echo "Firmware : ${FWS[*]}   (march $MARCH, seed $SEED, --freq $FREQ)"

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

BUILT=()
for fw in "${FWS[@]}"; do
    D="$OUT/$fw"
    mkdir -p "$D/fw"
    echo
    echo "=================== $fw ==================="

    # -------------------------------------------------------------- 1. firmware
    # Flag sama dengan Makefile mriscv-spi (target build).
    echo "== compile ${SRC[$fw]#"$REPO"/}"
    CRT="$REPO/firmware/startup/crt0.S"; [[ "${SRC[$fw]}" == *.S ]] && CRT=""
    "$RISCV_PREFIX-gcc" -march="$MARCH" -mabi=ilp32 -nostdlib -nostartfiles -ffreestanding -Os -Wall \
        -I"$REPO/firmware/include" -T "$REPO/firmware/startup/link_c.ld" \
        $CRT "${SRC[$fw]}" -o "$D/fw/$fw.elf" \
        || { echo "   compile GAGAL"; continue; }
    "$RISCV_PREFIX-objcopy" -O binary "$D/fw/$fw.elf" "$D/fw/$fw.bin"
    "$RISCV_PREFIX-objdump" -d "$D/fw/$fw.elf" > "$D/fw/$fw.dump"
    "$RISCV_PREFIX-size" "$D/fw/$fw.elf" | sed 's/^/   /'

    # .bin -> satu kata 32-bit little-endian per baris, dipad nol sampai 64 KB
    python3 - "$D/fw/$fw.bin" "$D/fw/$fw.hex" "$RAM_WORDS" << 'PY' || { echo "   konversi hex GAGAL"; continue; }
import sys, struct
src, dst, n = sys.argv[1], sys.argv[2], int(sys.argv[3])
b = open(src, 'rb').read()
b += b'\0' * (-len(b) % 4)
w = list(struct.unpack('<%dI' % (len(b) // 4), b))
if len(w) > n:
    sys.exit('firmware %d kata > RAM %d kata' % (len(w), n))
print('   %d byte = %d kata (%.1f%% RAM), sisanya nol' % (len(b), len(w), 100.0 * len(w) / n))
open(dst, 'w').write(''.join('%08x\n' % x for x in w + [0] * (n - len(w))))
PY

    # ------------------------------------------------------ 2. salinan RTL + patch
    rm -rf "$D/rtl"; cp -r "$REPO/rtl" "$D/rtl"
    python3 - "$D" "$D/fw/$fw.hex" "$SPIM" "$XDC" << 'PY' || { echo "   patch RTL GAGAL (RTL berubah? cek pola di skrip)"; continue; }
import sys, re
d, hexf, spim, xdc = sys.argv[1:5]

def patch(rel, pat, rep, count):
    p = f'{d}/{rel}'
    s = open(p, newline='').read()
    s2, k = re.subn(pat, rep, s)
    assert k == count, f'{rel}: pola {pat!r} cocok {k}x, harap {count}x'
    open(p, 'w', newline='').write(s2)

# 1. isi awal RAM
patch('rtl/SP32B1024.v', r'parameter INIT_FILE = ""', f'parameter INIT_FILE = "{hexf}"', 1)
# 2. core lepas reset sendiri 15 cycle setelah RST global lepas (BUS_RST sudah
#    lepas lebih dulu). Selama RST aktif core TETAP ditahan, supaya PC/FSM core
#    benar-benar di-reset. (Versi awal skrip memasang picorv_rst_r=1 permanen ->
#    core tidak pernah di-reset -> tidak jalan di board.)
patch(spim, r'(reg(\s+)picorv_rst_r = 0;)', r'\1\n    reg [3:0]\2boot_cnt = 0;      // boot_fw: autostart core', 1)
patch(spim, r'picorv_rst_r<=0; do_write<=0;', 'picorv_rst_r<=0; do_write<=0; boot_cnt<=0;', 1)
patch(spim, r"(\n(\s+)do_write <= 1'b0;)",
      r"\1\n\2if (boot_cnt != 4'hF) begin           // boot_fw: lepas core sekali"
      r"\n\2    boot_cnt <= boot_cnt + 1'b1;"
      r"\n\2    if (boot_cnt == 4'hE) picorv_rst_r <= 1'b1;"
      r"\n\2end", 1)
# 3. CS SPI ditarik ke atas saat Cheetah tidak terpasang
patch(xdc, r'(\{ PACKAGE_PIN J2 IOSTANDARD LVCMOS33) (\} \[get_ports spi_ceb\])', r'\1 PULLUP true \2', 1)
print('   patch: INIT_FILE, autostart core, PULLUP spi_ceb')
PY
    for f in rtl/SP32B1024.v "$SPIM" "$XDC"; do
        diff "$REPO/$f" "$D/$f"
    done > "$D/patch.diff"

    # ------------------------------------- 2b. simulasi cepat: core jalan sendiri?
    # basys3_top + RTL hasil patch di iverilog, tanpa Cheetah (CS SPI tinggi).
    # Lulus kalau core keluar reset sendiri, tidak trap, dan menulis ke periferal
    # (alamat byte >= 0x10000, di luar SRAM). Berhenti lebih awal setelah SIM_MIN_WR tulisan.
    if [[ "$SIM" == 1 ]]; then
        echo "== simulasi iverilog (maks $SIM_US us) ..."
        cat > "$D/boot_tb.v" << EOF
\`timescale 1ns/1ps
module boot_tb;
    reg clk100 = 0; always #5 clk100 = ~clk100;
    wire scl, sda; pullup(scl); pullup(sda);
    wire [7:0] led; wire [6:0] seg; wire [3:0] an; wire dp, miso, txd, trapled;
    basys3_top dut(.clk100(clk100), .btnC(1'b0), .sw(8'h00), .led(led), .seg(seg), .dp(dp), .an(an),
        .spi_sclk(1'b0), .spi_ceb(1'b1), .spi_mosi(1'b0), .spi_miso(miso),
        .uart_txd(txd), .uart_rxd(1'b1), .enc_clk(1'b1), .enc_dt(1'b1),
        .oled_scl(scl), .oled_sda(sda), .led_trap(trapled));
    integer nwr = 0; time t_rel = 0;
    always @(posedge dut.u_impl.PICORV_RST) if (t_rel == 0) t_rel = \$time;
    always @(posedge dut.clk)
        if (dut.u_impl.mriscvcore_inst.AWvalid && dut.u_impl.mriscvcore_inst.AWready
            && dut.u_impl.mriscvcore_awaddr >= 32'h10000) begin
            if (nwr < 3) \$display("   tulis periferal @0x%05h data 0x%08h (t=%0t ns)",
                dut.u_impl.mriscvcore_awaddr, dut.u_impl.mriscvcore_inst.Wdata, \$time);
            nwr = nwr + 1;
        end
    initial begin
        while (\$time < ${SIM_US}000 && nwr < ${SIM_MIN_WR} && trapled !== 1'b1) #1000;
        \$display("   core lepas reset: %s, trap: %0d, tulis periferal: %0d",
            t_rel ? "ya" : "TIDAK", trapled, nwr);
        if (t_rel && trapled === 1'b0 && nwr > 0) \$display("SIM_LULUS");
        \$finish;
    end
endmodule
EOF
        ( cd "$D" && iverilog -g2012 -s boot_tb -o boot_tb.vvp boot_tb.v rtl/basys3_top.v $SRCS \
              > sim.log 2>&1 && timeout 600 vvp -n boot_tb.vvp < /dev/null >> sim.log 2>&1 )
        grep -E '^   ' "$D/sim.log"
        if ! grep -q SIM_LULUS "$D/sim.log"; then
            echo "   SIMULASI GAGAL (lihat $D/sim.log), sintesis dilewati. SIM=0 untuk memaksa."
            continue
        fi
    fi

    # ------------------------------------------------- 3. sintesis, P&R, bitstream
    # Perintah sama dengan openXC7.mk (dan uji_latch_axi4.sh).
    echo "== Yosys ...  (log: $D/synth.log)"
    ( cd "$D" && yosys -l synth.log \
        -p "synth_xilinx -flatten -abc9 -arch xc7 -top $TOP; write_json basys.json; tee -q -o stat.txt stat" \
        rtl/basys3_top.v $SRCS > /dev/null 2>&1 )
    [[ -s "$D/basys.json" ]] || { echo "   Yosys GAGAL, lihat $D/synth.log"; continue; }
    grep -E '^\s+RAMB(36|18)E1\s+[0-9]+' "$D/stat.txt" | sed 's/^ */   BRAM: /'

    echo "== nextpnr-xilinx seed $SEED ...  (log: $D/pnr.log)"
    ( cd "$D" && nextpnr-xilinx --chipdb "$CHIPDB/$DBPART.bin" --xdc "$XDC" \
        --json basys.json --fasm basys.fasm --freq "$FREQ" --seed "$SEED" > pnr.log 2>&1 )
    [[ -s "$D/basys.fasm" ]] || { echo "   nextpnr GAGAL, lihat $D/pnr.log"; continue; }
    grep -E "Max frequency for clock +'clk'" "$D/pnr.log" | tail -1 | sed 's/^Info: */   /'

    # Bukti isi RAM benar-benar masuk bitstream: baris INIT_xx BRAM di FASM.
    ninit=$(grep -cE '\.INIT_[0-9A-F]{2}\[' "$D/basys.fasm")
    echo "   baris INIT BRAM di FASM: $ninit"
    [[ "$ninit" -gt 0 ]] || { echo "   PERINGATAN: tidak ada INIT BRAM, firmware tidak tertanam"; continue; }

    echo "== bitstream ..."
    BIT="$D/basys_boot_$fw.bit"
    ( cd "$D" && fasm2frames --part "$PART" --db-root "$PRJXRAY_DB_DIR/$FAMILY" \
          basys.fasm > basys.frames 2> fasm2frames.log \
      && xc7frames2bit --part_file "$PRJXRAY_DB_DIR/$FAMILY/$PART/part.yaml" \
          --part_name "$PART" --frm_file basys.frames --output_file "$BIT" > xc7frames2bit.log 2>&1 )
    [[ -s "$BIT" ]] || { echo "   bitstream GAGAL, lihat $D/fasm2frames.log dan xc7frames2bit.log"; continue; }
    rm -f "$D/basys.frames"          # ~puluhan MB, bisa dibuat ulang dari basys.fasm
    echo "   -> $BIT"
    BUILT+=("$BIT")
done

# ------------------------------------------------------------------ 4. flash
echo
if [[ ${#BUILT[@]} -eq 0 ]]; then
    echo "Tidak ada bitstream yang jadi."; exit 1
fi
printf 'Bitstream jadi:\n'; printf '  %s\n' "${BUILT[@]}"

if [[ ${#BUILT[@]} -gt 1 ]]; then
    echo "Lebih dari satu bitstream, tidak di-flash otomatis. Pilih salah satu:"
    echo "  openFPGALoader -b basys3 <file.bit>"
elif [[ "$PERSIST" == 1 ]]; then
    echo "== tulis ke QSPI flash board (tetap ada setelah power-off) ..."
    openFPGALoader -b basys3 -f "${BUILT[0]}"
elif [[ "$FLASH" == 1 ]]; then
    echo "== flash ke FPGA (SRAM, hilang saat power-off) ..."
    openFPGALoader -b basys3 "${BUILT[0]}"
else
    echo "FLASH=0: tidak di-flash. Jalankan:  openFPGALoader -b basys3 ${BUILT[0]}"
fi
