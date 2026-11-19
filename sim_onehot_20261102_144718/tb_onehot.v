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
