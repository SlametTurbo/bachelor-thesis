#!/usr/bin/env bash
# =============================================================================
# sim_onehot_rd.sh
# G6: uji empiris asumsi one-hot pada multiplexer AND-OR jalur write-back
# mriscvcore:   rd = rd_alu | rd_mult | rd_util | rd_mem | rd_irq
# Hasil OR hanya benar bila, saat register file ditulis (rdw_rsrn = 1),
# paling banyak SATU unit yang meloloskan datanya.
#
# Cara kerja:
#   1. Firmware dikompilasi langsung (flag sama dengan Makefile) ke folder OUT.
#   2. .bin -> .hex (satu word per baris, little-endian).
#   3. Testbench SoC (basys3_top, sama seperti basys3_top_*_tb.v) memuat
#      firmware lewat SPI loader, melepas CPU, lalu menjalankannya SIM_MS ms.
#   4. Pemeriksa di testbench memantau mriscvcore setiap posedge clk core.
#      Saat rdw_rsrn = 1 dihitung:
#        - gate aktif per unit (yang menentukan rd_x = data atau 0):
#            ALU  : ALU_inst.is_rd_nr      MULT : is_inst_mul (is_oper)
#            UTIL : is_rd_util             MEM  : is_rd_mem (rd_en)
#            IRQ  : rd_irq != 0 (unit tidak tersambung, harus selalu 0)
#        - jumlah rd_* yang bernilai bukan nol.
#      Pelanggaran = lebih dari satu gate aktif (cek utama), atau lebih dari
#      satu rd_* bukan nol (cek data; pelanggaran ini pasti merusak hasil).
#   5. Output UART firmware didekode di testbench (115200 8N1) sebagai
#      pemeriksaan bahwa firmware memang berjalan benar.
#
# Tidak mengubah apa pun di repo mriscv-spi; semua output ke folder OUT.
#
# Pemakaian:
#   bash sim_onehot_rd.sh
#   FW="mul_test i2c_test" SIM_MS=30 bash sim_onehot_rd.sh
#   REPO=~/mriscv-spi OUT=~/hasil_onehot bash sim_onehot_rd.sh
# =============================================================================
set -uo pipefail

REPO="${REPO:-$HOME/mriscv-spi}"
OUT="${OUT:-$PWD/sim_onehot_$(date +%Y%m%d_%H%M%S)}"
FW="${FW:-mul_test gpio_bank_test i2c_test uart_stress ledshow}"
SIM_MS="${SIM_MS:-20}"          # lama eksekusi firmware per run (ms waktu simulasi)
SW="${SW:-A5}"                  # nilai switch (hex) selama simulasi
MARCH="${MARCH:-rv32i}"
RISCV_PREFIX="${RISCV_PREFIX:-riscv64-unknown-elf}"

for t in iverilog vvp "$RISCV_PREFIX-gcc" "$RISCV_PREFIX-objcopy" python3; do
    command -v "$t" >/dev/null || { echo "$t tidak ditemukan di PATH"; exit 1; }
done
mkdir -p "$OUT/fw"
echo "Repo   : $REPO"
echo "Output : $OUT"
echo "FW     : $FW   (SIM_MS=$SIM_MS, SW=0x$SW, MARCH=$MARCH)"

# ---------------------------------------------------------------- sumber RTL
# Sama dengan RTL_DIRS + ADDITIONAL_SOURCES + TOP_VERILOG di Makefile repo.
M="$REPO/rtl/mriscv"
DIRS="$M/mriscv_axi/impl_axi $M/mriscv_axi/axi4_interconnect $M/mriscv_axi/AXI_SP32B1024
      $M/mriscv_axi/spi_axi_master $M/mriscv_axi/spi_axi_slave $M/mriscv_axi/DAC_interface_AXI
      $M/mriscv_axi/ADC_interface_AXI $M/mriscv_axi/GPIO $M/mriscv_axi/UART $M/mriscv_axi/I2C
      $M/mriscv_axi/util $M/mriscvcore $M/mriscvcore/ALU $M/mriscvcore/DECO_INSTR
      $M/mriscvcore/FSM $M/mriscvcore/IRQ $M/mriscvcore/MEMORY_INTERFACE $M/mriscvcore/MULT
      $M/mriscvcore/REG_FILE $M/mriscvcore/UTILITIES"
SRCS="$REPO/rtl/basys3_top.v $REPO/rtl/SP32B1024.v"
for d in $DIRS; do
    for f in "$d"/*.v; do [[ $f == *_tb.v ]] || SRCS="$SRCS $f"; done
done

# ---------------------------------------------------------------- testbench
cat > "$OUT/tb_onehot.v" <<'EOF'
`timescale 1ns/1ps
module tb;
    reg clk100 = 0; always #5 clk100 = ~clk100;
    reg btnC = 0, spi_ceb = 1, spi_sclk = 0, spi_mosi = 0, enc_clk = 1, enc_dt = 1;
    reg [7:0] sw = 0;
    wire [7:0] led; wire [6:0] seg; wire dp; wire [3:0] an;
    wire spi_miso, uart_txd, led_trap, oled_scl, oled_sda;
    pullup (oled_scl); pullup (oled_sda);
    basys3_top dut(.clk100(clk100), .btnC(btnC), .sw(sw), .led(led), .seg(seg), .dp(dp), .an(an),
        .spi_sclk(spi_sclk), .spi_ceb(spi_ceb), .spi_mosi(spi_mosi), .spi_miso(spi_miso),
        .uart_txd(uart_txd), .uart_rxd(1'b1), .enc_clk(enc_clk), .enc_dt(enc_dt),
        .oled_scl(oled_scl), .oled_sda(oled_sda), .led_trap(led_trap));

    // SPI loader: sama persis dengan basys3_top_gpiobank_tb.v
    task spi_frame(input [1:0] instr, input [31:0] addr, input [31:0] data);
        reg [65:0] f; integer k;
        begin
            f = {instr, addr, data};
            spi_ceb = 0; repeat (16) @(posedge clk100);
            for (k = 65; k >= 0; k = k - 1) begin
                spi_mosi = f[k]; repeat (8) @(posedge clk100);
                spi_sclk = 1;    repeat (8) @(posedge clk100);
                spi_sclk = 0;
            end
            repeat (8) @(posedge clk100); spi_ceb = 1; repeat (32) @(posedge clk100);
        end
    endtask

    // ------------------------------------------------ pemeriksa one-hot
    `define CORE tb.dut.u_impl.mriscvcore_inst
    reg checking = 0;
    wire g_alu  = `CORE.ALU_inst.is_rd_nr;
    wire g_mul  = `CORE.is_inst_mul;
    wire g_util = `CORE.is_rd_util;
    wire g_mem  = `CORE.is_rd_mem;
    wire g_irq  = |`CORE.rd_irq;
    wire d_alu = |`CORE.rd_alu, d_mul = |`CORE.rd_mult, d_util = |`CORE.rd_util,
         d_mem = |`CORE.rd_mem, d_irq = |`CORE.rd_irq;
    wire [2:0] ng = g_alu + g_mul + g_util + g_mem + g_irq;
    wire [2:0] nd = d_alu + d_mul + d_util + d_mem + d_irq;

    integer n_wb = 0, n_wb_rd = 0, n_gate_multi = 0, n_data_multi = 0, n_gate_none = 0, n_x = 0;
    integer n_alu = 0, n_mul = 0, n_util = 0, n_mem = 0, n_irq = 0, shown = 0;
    always @(posedge `CORE.clk) if (checking) begin
        if (`CORE.rdw_rsrn === 1'bx) n_x = n_x + 1;
        else if (`CORE.rdw_rsrn) begin
            n_wb = n_wb + 1;
            if (`CORE.rdi != 0) n_wb_rd = n_wb_rd + 1;
            if (ng > 1) n_gate_multi = n_gate_multi + 1;
            if (nd > 1) n_data_multi = n_data_multi + 1;
            if (ng == 0) n_gate_none = n_gate_none + 1;
            if (ng == 1) begin
                if (g_alu) n_alu = n_alu + 1;  if (g_mul) n_mul = n_mul + 1;
                if (g_util) n_util = n_util + 1; if (g_mem) n_mem = n_mem + 1;
                if (g_irq) n_irq = n_irq + 1;
            end
            if ((ng > 1 || nd > 1) && shown < 10) begin
                shown = shown + 1;
                $display("PELANGGARAN t=%0t pc=%h inst=%h rdi=%0d gate[alu,mul,util,mem,irq]=%b%b%b%b%b rd_alu=%h rd_mult=%h rd_util=%h rd_mem=%h rd_irq=%h",
                    $time, `CORE.pc, `CORE.inst, `CORE.rdi, g_alu, g_mul, g_util, g_mem, g_irq,
                    `CORE.rd_alu, `CORE.rd_mult, `CORE.rd_util, `CORE.rd_mem, `CORE.rd_irq);
            end
        end
    end

    // ------------------------------------------------ dekoder UART TX 115200 8N1
    localparam real BIT_NS = 1.0e9 / 115200.0;
    integer ufd, b; reg [7:0] ch;
    initial begin
        ufd = $fopen("uart.txt", "w");
        wait (checking);
        forever begin
            @(negedge uart_txd);
            #(BIT_NS * 1.5);
            for (b = 0; b < 8; b = b + 1) begin ch[b] = uart_txd; #(BIT_NS); end
            $fwrite(ufd, "%c", ch); $fflush(ufd);
        end
    end

    // ------------------------------------------------ alur uji
    integer words, sim_ms, swv, i;
    reg [31:0] img [0:16383];
    initial begin
        if (!$value$plusargs("WORDS=%d", words)) words = 64;
        if (!$value$plusargs("SIM_MS=%d", sim_ms)) sim_ms = 20;
        if (!$value$plusargs("SW=%h", swv)) swv = 0;
        sw = swv[7:0];
        for (i = 0; i < 16384; i = i + 1) img[i] = 0;
        $readmemh("fw.hex", img, 0, words - 1);
        #800000;                                    // POR ~0.65 ms
        spi_frame(2'b00, 0, 0);                     // tahan CPU
        for (i = 0; i < words; i = i + 1) spi_frame(2'b10, i, img[i]);
        spi_frame(2'b00, 0, 1);                     // lepas CPU
        checking = 1;
        for (i = 0; i < sim_ms && !led_trap; i = i + 1) #1000000;
        #1000;
        $display("RESULT wb=%0d wb_rd=%0d gate_multi=%0d data_multi=%0d gate_none=%0d rdw_x=%0d alu=%0d mul=%0d util=%0d mem=%0d irq=%0d trap=%0b led=%h",
            n_wb, n_wb_rd, n_gate_multi, n_data_multi, n_gate_none, n_x,
            n_alu, n_mul, n_util, n_mem, n_irq, led_trap, led);
        $fclose(ufd);
        $finish;
    end
endmodule
EOF

echo "== Kompilasi testbench ..."
if ! iverilog -g2012 -s tb -o "$OUT/tb.vvp" "$OUT/tb_onehot.v" $SRCS > "$OUT/iverilog.log" 2>&1; then
    cat "$OUT/iverilog.log"; echo "Kompilasi testbench GAGAL"; exit 1
fi

# ---------------------------------------------------------------- per firmware
CFLAGS="-march=$MARCH -mabi=ilp32 -nostdlib -nostartfiles -ffreestanding -Os -Wall -I$REPO/firmware/include"
RESULTS=""
for fw in $FW; do
    src=$(ls "$REPO"/firmware/*/"$fw".c 2>/dev/null | head -1)
    if [[ -z $src ]]; then echo "Lewati $fw: $fw.c tidak ditemukan"; continue; fi
    d="$OUT/run_$fw"; mkdir -p "$d"
    echo "== $fw: kompilasi firmware ..."
    if ! "$RISCV_PREFIX-gcc" $CFLAGS -T "$REPO/firmware/startup/link_c.ld" \
            "$REPO/firmware/startup/crt0.S" "$src" -o "$OUT/fw/$fw.elf" > "$d/gcc.log" 2>&1; then
        cat "$d/gcc.log"; echo "Lewati $fw: kompilasi gagal"; continue
    fi
    "$RISCV_PREFIX-objcopy" -O binary "$OUT/fw/$fw.elf" "$OUT/fw/$fw.bin"
    python3 -c "import struct,sys;d=open(sys.argv[1],'rb').read();d+=b'\0'*(-len(d)%4);print('\n'.join('%08x'%struct.unpack('<I',d[i:i+4])[0] for i in range(0,len(d),4)))" \
        "$OUT/fw/$fw.bin" > "$d/fw.hex"
    words=$(wc -l < "$d/fw.hex")
    echo "== $fw: simulasi ($words word, $SIM_MS ms) ..."
    ( cd "$d" && vvp -n "$OUT/tb.vvp" +WORDS="$words" +SIM_MS="$SIM_MS" +SW="$SW" > sim.log 2>&1 )
    r=$(grep '^RESULT' "$d/sim.log" | sed 's/^RESULT //')
    [[ -z $r ]] && r="(simulasi tidak selesai, lihat run_$fw/sim.log)"
    echo "   $r"
    RESULTS="$RESULTS$fw|$words|$r"$'\n'
done

# ---------------------------------------------------------------- ringkasan
val() { echo "$1" | grep -oE "(^| )$2=[^ ]+" | head -1 | cut -d= -f2; }
{
    echo "# Uji one-hot jalur write-back mriscvcore (G6)"
    echo
    echo "- Tanggal: $(date '+%Y-%m-%d %H:%M')"
    echo "- $(iverilog -V 2>&1 | head -1)"
    echo "- Repo: \`$REPO\` (commit $(git -C "$REPO" rev-parse --short HEAD 2>/dev/null || echo '?')$(git -C "$REPO" diff --quiet 2>/dev/null || echo ', ada perubahan belum di-commit'))"
    echo "- Lama eksekusi per firmware: $SIM_MS ms waktu simulasi (clock core 50 MHz), SW=0x$SW, MARCH=$MARCH"
    echo
    echo "| Firmware | Word | Write-back | (rd != x0) | >1 gate aktif | >1 rd_* bukan nol | Tanpa gate | ALU | MULT | UTIL | MEM | IRQ | Trap | LED |"
    echo "|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|---|"
    tot_wb=0; tot_g=0; tot_d=0
    while IFS='|' read -r fw words r; do
        [[ -z $fw ]] && continue
        if [[ $r != wb=* ]]; then echo "| \`$fw\` | $words | $r |||||||||||"; continue; fi
        echo "| \`$fw\` | $words | $(val "$r" wb) | $(val "$r" wb_rd) | $(val "$r" gate_multi) | $(val "$r" data_multi) | $(val "$r" gate_none) | $(val "$r" alu) | $(val "$r" mul) | $(val "$r" util) | $(val "$r" mem) | $(val "$r" irq) | $(val "$r" trap) | 0x$(val "$r" led) |"
        tot_wb=$((tot_wb + $(val "$r" wb))); tot_g=$((tot_g + $(val "$r" gate_multi))); tot_d=$((tot_d + $(val "$r" data_multi)))
    done <<< "$RESULTS"
    echo
    echo "**Total:** $tot_wb write-back, $tot_g kali lebih dari satu gate aktif, $tot_d kali lebih dari satu rd_* bukan nol."
    echo
    echo "## Cara membaca"
    echo
    echo "- **Asumsi one-hot terpenuhi** bila kolom \">1 gate aktif\" dan \">1 rd_* bukan nol\" bernilai 0 untuk semua firmware."
    echo "- \">1 gate aktif\" tetapi \">1 rd_* bukan nol\" = 0: dua unit meloloskan data bersamaan, tetapi salah satunya kebetulan bernilai 0 sehingga hasil OR tetap benar. Tetap dicatat sebagai pelanggaran asumsi."
    echo "- \">1 rd_* bukan nol\" > 0: nilai yang ditulis ke register salah. Detail (pc, inst, nilai tiap unit) ada di \`run_<fw>/sim.log\`, baris \`PELANGGARAN\`."
    echo "- \"Tanpa gate\": write-back saat tidak ada satu pun gate aktif, sehingga register diisi 0. Seharusnya 0; bila tidak, cek \`sim.log\`. (Hasil instruksi yang sah bernilai 0 tidak masuk kolom ini, karena yang dihitung gate, bukan data.)"
    echo "- Kolom ALU/MULT/UTIL/MEM/IRQ: jumlah write-back yang dilayani tiap unit (hanya kasus satu gate). IRQ harus 0."
    echo "- Trap = 0 dan output UART yang wajar menandakan firmware berjalan normal. \`mul_test\`: LED = jumlah vektor gagal (harus 0x00), output UART di \`run_mul_test/uart.txt\`."
    echo "- Batasan: hanya mencakup instruksi yang benar-benar dieksekusi firmware uji (bukti empiris, bukan bukti formal)."
    echo
    echo "## Output UART per firmware"
    for fw in $FW; do
        [[ -f "$OUT/run_$fw/uart.txt" ]] || continue
        echo
        echo "### $fw"
        echo '```'
        head -c 1500 "$OUT/run_$fw/uart.txt" | tr -d '\r' | cat -v
        echo
        echo '```'
    done
} > "$OUT/summary.md"

echo
cat "$OUT/summary.md"
echo
echo "Selesai. Output: $OUT"
