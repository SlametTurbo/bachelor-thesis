// SP32B1024 untuk mode SPI: TANPA init (RAM kosong, diisi via SPI saat runtime)
module SP32B1024 #(parameter INIT_FILE = "/home/adhitiya/template_thesis_latex_dteti/boot_fw_20261113_190247/encoder_7seg/fw/encoder_7seg.hex")(
    output reg [31:0] Q, input CLK, input CEN, input WEN, input [13:0] A, input [31:0] D);
    reg [31:0] mem [0:16383];
    integer i;
    initial begin
        if (INIT_FILE != "") $readmemh(INIT_FILE, mem);
        else for (i=0;i<16384;i=i+1) mem[i]=32'h0;
    end
    always @(posedge CLK) if (CEN==1'b0) begin if (WEN==1'b0) mem[A]<=D; Q<=mem[A]; end
endmodule
