`timescale 1ns/1ps
module boot_tb; reg [7:0] swv = 0;
    reg clk100 = 0; always #5 clk100 = ~clk100;
    wire scl, sda; pullup(scl); pullup(sda);
    wire [7:0] led; wire [6:0] seg; wire [3:0] an; wire dp, miso, txd, trapled;
    basys3_top dut(.clk100(clk100), .btnC(1'b0), .sw(swv), .led(led), .seg(seg), .dp(dp), .an(an),
        .spi_sclk(1'b0), .spi_ceb(1'b1), .spi_mosi(1'b0), .spi_miso(miso),
        .uart_txd(txd), .uart_rxd(1'b1), .enc_clk(1'b1), .enc_dt(1'b1),
        .oled_scl(scl), .oled_sda(sda), .led_trap(trapled));
    integer nwr = 0; time t_rel = 0;
    always @(posedge dut.u_impl.PICORV_RST) if (t_rel == 0) t_rel = $time;
    always @(posedge dut.clk)
        if (dut.u_impl.mriscvcore_inst.AWvalid && dut.u_impl.mriscvcore_inst.AWready
            && dut.u_impl.mriscvcore_awaddr >= 32'h10000) begin
            if (nwr < 3) $display("   tulis periferal @0x%05h data 0x%08h (t=%0t ns)",
                dut.u_impl.mriscvcore_awaddr, dut.u_impl.mriscvcore_inst.Wdata, $time);
            nwr = nwr + 1;
        end
    initial begin
        while ($time < 3000000 && nwr < 20 && trapled !== 1'b1) #1000;
        $display("   core lepas reset: %s, trap: %0d, tulis periferal: %0d",
            t_rel ? "ya" : "TIDAK", trapled, nwr);
        if (t_rel && trapled === 1'b0 && nwr > 0) $display("SIM_LULUS");
        for (integer k=0;k<16;k=k+1) begin swv = k<<4; #200000; $display("   sel %0d: dbg=%02h", k, dut.led); end
        $finish;
    end
endmodule
