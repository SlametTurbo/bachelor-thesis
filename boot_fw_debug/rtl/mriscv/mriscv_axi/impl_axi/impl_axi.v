`timescale 1ns/1ns

module impl_axi(
    // General
    input             CLK,
    input             RST,
    // Indeks master/slave di bawah 0-based = indeks m_axi_*/s_axi_*[n] dan
    // tabel peta alamat (localparam addr_use). Slave n = byte base n<<16.
    // Master 0 (mriscvcore), trap
    output            trap,
    // Master 1 (spi_axi_master), SPI Slave Interface (loader)
    input             spi_axi_master_CEB, 
    input             spi_axi_master_SCLK, 
    input             spi_axi_master_DATA, 
    output             spi_axi_master_DOUT,
    // Slave 0 (AXI_SP32B1024, SRAM byte 0x00000), NOTHING
    // Slave 1 (DAC_interface_AXI, byte 0x10000), DAC Interface
    output [11:0]     DAC_interface_AXI_DATA,
    // Slave 2 (ADC_interface_AXI, byte 0x20000), ADC Interface
    input             ADC_interface_AXI_BUSY,
    input  [9:0]     ADC_interface_AXI_DATA,
    // Slave 3 (completogpio, byte 0x30000), GPIO bank 1 Control Pins
    input  [7:0]     completogpio_pindata,
    output [7:0]     completogpio_Rx,
    output [7:0]     completogpio_Tx,
    output [7:0]     completogpio_datanw,
    output [7:0]     completogpio_DSE,
    // Slave 4 (spi_axi_slave, byte 0x40000), SPI Master Interface
    output             spi_axi_slave_CEB,
    output             spi_axi_slave_SCLK,
    output             spi_axi_slave_DATA,
    // Slave 5 (uart, byte 0x50000), UART TX+RX satu slave (nama port lama dipertahankan)
    output             uart_tx_TXD,
    input              uart_rx_RXD,
    // Slave 6 (completogpio #2, byte 0x60000), GPIO bank 2 (encoder + OLED I2C)
    input  [7:0]     completogpio2_pindata,
    output [7:0]     completogpio2_datanw,
    // Slave 7 (i2c_master, byte 0x70000), I2C master open-drain (*_O=1 artinya lepas)
    input              i2c_SCL_I,
    input              i2c_SDA_I,
    output             i2c_SCL_O,
    output             i2c_SDA_O,
    // DEBUG: pilih sinyal internal untuk LED/7-seg
    input  [3:0]       dbg_sel,
    output reg [7:0]   dbg
    );
    
    // Internals
    // Picorv RST
    wire PICORV_RST;

    // Reset fabric bus (interconnect + semua slave). Isinya RST global, DITAMBAH
    // pulsa pendek tepat saat CPU masuk reset (PICORV_RST 1->0). Tanpa pulsa ini,
    // kalau CPU di-reset/trap di tengah transaksi AXI, interconnect (rtrans/wtrans,
    // round-robin) dan slave (FSM GPIO/UART, flag SRAM) bisa tertahan menunggu
    // handshake dari CPU yang sudah diam -> master SPI tidak pernah dapat bus dan
    // semua upload berikutnya gagal diam-diam sampai reset penuh.
    // Aman untuk loader: host selalu kirim NOP data=0 (tahan CPU) DULU, frame
    // WRITE berikutnya baru datang >=66 bit SPI kemudian (ribuan siklus), jauh
    // setelah pulsa 4 siklus ini selesai. spi_axi_master SENGAJA tidak ikut
    // (dia yang memegang PICORV_RST). Efek samping: output GPIO (LED) ikut nol
    // setiap kali CPU masuk reset.
    reg       picorv_rst_q = 1'b0;
    reg [2:0] busrst_cnt   = 3'd0;
    reg       busrst_n_r   = 1'b0;
    always @(posedge CLK) begin
        if (RST == 1'b0) begin
            picorv_rst_q <= 1'b0;
            busrst_cnt   <= 3'd0;
            busrst_n_r   <= 1'b0;
        end else begin
            picorv_rst_q <= PICORV_RST;
            if (picorv_rst_q & ~PICORV_RST)
                busrst_cnt <= 3'd4;
            else if (busrst_cnt != 3'd0)
                busrst_cnt <= busrst_cnt - 1'b1;
            // teregister supaya bebas glitch (DAC/ADC pakai reset async)
            busrst_n_r <= (busrst_cnt == 3'd0) & ~(picorv_rst_q & ~PICORV_RST);
        end
    end
    wire BUS_RST = RST & busrst_n_r;
    
    // ALL-AXI and its distribution
    // MEMORY MAP SPEC
    localparam                sword = 32;
    localparam              masters = 2;
    localparam              slaves = 8;
    // Peta alamat (2026-10-30): slave n di byte base n<<16 (word base n<<14), jadi
    // digit hex ke-5 byte address = nomor slave, 4 digit bawah = offset register.
    // Base tiap slave bisa dimuat satu instruksi `lui` (imm = n<<4).
    // Mask PENUH jendela 64 KB (word 0x3FFF): decoder cuma membandingkan bit
    // [31:14], akses di dalam jendela tidak pernah menggantung bus (tidak ada
    // DECERR), tapi register ter-alias berulang di seluruh jendela karena slave
    // hanya memakai bit alamat rendah (GPIO [2:0], UART/I2C [1:0], DAC/ADC/SPI
    // tidak memakai alamat). SRAM mengisi penuh slot 0 (64 KB, sejak 2026-10-30;
    // dulu 32 KB mask 0x1FFF dengan celah byte 0x8000-0xFFFF), jadi yang tidak
    // terpetakan tinggal word >= 0x20000 (byte >= 0x80000).
    //   idx  periferal        word base   byte base
    //   0    SRAM 64 KB       0x00000     0x00000  (A[13:0] = 16384 word)
    //   1    DAC              0x04000     0x10000
    //   2    ADC              0x08000     0x20000
    //   3    GPIO bank 1      0x0C000     0x30000  (+4*pin)
    //   4    spi_axi_slave    0x10000     0x40000
    //   5    UART TX+RX       0x14000     0x50000  (TXDATA,RXDATA,STATUS,BAUDDIV)
    //   6    GPIO bank 2      0x18000     0x60000  (+4*pin, encoder + OLED)
    //   7    I2C master       0x1C000     0x70000  (DATA,CMD,STATUS,DIV)
    // Slot 0 maksimal 64 KB; SRAM lebih besar butuh peta baru.
    localparam [slaves*sword-1:0] addr_mask = {32'h00003FFF,32'h00003FFF,32'h00003FFF,32'h00003FFF,32'h00003FFF,32'h00003FFF,32'h00003FFF,32'h00003FFF};
    localparam [slaves*sword-1:0] addr_use  = {32'h0001C000,32'h00018000,32'h00014000,32'h00010000,32'h0000C000,32'h00008000,32'h00004000,32'h00000000};
    //                                         slave 7      slave 6      slave 5      slave 4      slave 3      slave 2      slave 1      slave 0
    
    // AXI4-lite master memory interfaces

    wire [masters-1:0]       m_axi_awvalid;
    wire [masters-1:0]       m_axi_awready;
    wire [masters*sword-1:0] m_axi_awaddr;
    wire [masters*3-1:0]     m_axi_awprot;

    wire [masters-1:0]       m_axi_wvalid;
    wire [masters-1:0]       m_axi_wready;
    wire [masters*sword-1:0] m_axi_wdata;
    wire [masters*4-1:0]     m_axi_wstrb;

    wire [masters-1:0]       m_axi_bvalid;
    wire [masters-1:0]       m_axi_bready;

    wire [masters-1:0]       m_axi_arvalid;
    wire [masters-1:0]       m_axi_arready;
    wire [masters*sword-1:0] m_axi_araddr;
    wire [masters*3-1:0]     m_axi_arprot;

    wire [masters-1:0]       m_axi_rvalid;
    wire [masters-1:0]       m_axi_rready;
    wire [masters*sword-1:0] m_axi_rdata;

    // AXI4-lite slave memory interfaces

    wire [slaves-1:0]       s_axi_awvalid;
    wire [slaves-1:0]       s_axi_awready;
    wire [slaves*sword-1:0] s_axi_awaddr;
    wire [slaves*3-1:0]     s_axi_awprot;

    wire [slaves-1:0]       s_axi_wvalid;
    wire [slaves-1:0]       s_axi_wready;
    wire [slaves*sword-1:0] s_axi_wdata;
    wire [slaves*4-1:0]     s_axi_wstrb;

    wire [slaves-1:0]       s_axi_bvalid;
    wire [slaves-1:0]       s_axi_bready;

    wire [slaves-1:0]       s_axi_arvalid;
    wire [slaves-1:0]       s_axi_arready;
    wire [slaves*sword-1:0] s_axi_araddr;
    wire [slaves*3-1:0]     s_axi_arprot;

    wire [slaves-1:0]       s_axi_rvalid;
    wire [slaves-1:0]       s_axi_rready;
    wire [slaves*sword-1:0] s_axi_rdata;

    // THE CONCENTRATION

    wire [sword-1:0] m_axi_awaddr_o [0:masters-1];
    wire [3-1:0]     m_axi_awprot_o [0:masters-1];
    wire [sword-1:0] m_axi_wdata_o [0:masters-1];
    wire [4-1:0]     m_axi_wstrb_o [0:masters-1];
    wire [sword-1:0] m_axi_araddr_o [0:masters-1];
    wire [3-1:0]     m_axi_arprot_o [0:masters-1];
    wire [sword-1:0] m_axi_rdata_o [0:masters-1];
    wire [sword-1:0] s_axi_awaddr_o [0:slaves-1];
    wire [3-1:0]     s_axi_awprot_o [0:slaves-1];
    wire [sword-1:0] s_axi_wdata_o [0:slaves-1];
    wire [4-1:0]     s_axi_wstrb_o [0:slaves-1];
    wire [sword-1:0] s_axi_araddr_o [0:slaves-1];
    wire [3-1:0]     s_axi_arprot_o [0:slaves-1];
    wire [sword-1:0] s_axi_rdata_o [0:slaves-1];

    wire  [sword-1:0] addr_mask_o [0:slaves-1];
    wire  [sword-1:0] addr_use_o [0:slaves-1];
    genvar k;
    generate
        for(k = 0; k < masters; k=k+1) begin
            assign m_axi_awaddr[(k+1)*sword-1:k*sword] = m_axi_awaddr_o[k];
            assign m_axi_awprot[(k+1)*3-1:k*3] = m_axi_awprot_o[k];
            assign m_axi_wdata[(k+1)*sword-1:k*sword] = m_axi_wdata_o[k];
            assign m_axi_wstrb[(k+1)*4-1:k*4] = m_axi_wstrb_o[k];
            assign m_axi_araddr[(k+1)*sword-1:k*sword] = m_axi_araddr_o[k];
            assign m_axi_arprot[(k+1)*3-1:k*3] = m_axi_arprot_o[k];
            assign m_axi_rdata_o[k] = m_axi_rdata[(k+1)*sword-1:k*sword];
        end
        for(k = 0; k < slaves; k=k+1) begin
            assign s_axi_awaddr_o[k] = s_axi_awaddr[(k+1)*sword-1:k*sword];
            assign s_axi_awprot_o[k] = s_axi_awprot[(k+1)*3-1:k*3];
            assign s_axi_wdata_o[k] = s_axi_wdata[(k+1)*sword-1:k*sword];
            assign s_axi_wstrb_o[k] = s_axi_wstrb[(k+1)*4-1:k*4];
            assign s_axi_araddr_o[k] = s_axi_araddr[(k+1)*sword-1:k*sword];
            assign s_axi_arprot_o[k] = s_axi_arprot[(k+1)*3-1:k*3];
            assign addr_mask_o[k] = addr_mask[(k+1)*sword-1:k*sword];
            assign addr_use_o[k] = addr_use[(k+1)*sword-1:k*sword];
            assign s_axi_rdata[(k+1)*sword-1:k*sword] = s_axi_rdata_o[k];
        end
    endgenerate
    
    // Slave 0 (AXI_SP32B1024), Memory Interface
    wire  [31:0]     AXI_SP32B1024_D;
    wire  [31:0]     AXI_SP32B1024_Q;
    wire  [13:0]     AXI_SP32B1024_A;
    wire             AXI_SP32B1024_CEN;
    wire             AXI_SP32B1024_WEN;
    
    // Instances
    
    // AXI INTERCONNECT, axi4_interconnect
    axi4_interconnect #(
        .masters(masters),
        .slaves(slaves),
        .addr_mask(addr_mask),
        .addr_use(addr_use)
    ) inst_axi4_interconnect
    (
        .CLK        (CLK),
        .RST    (BUS_RST),
        .m_axi_awvalid(m_axi_awvalid),
        .m_axi_awready(m_axi_awready),
        .m_axi_awaddr(m_axi_awaddr),
        .m_axi_awprot(m_axi_awprot),
        .m_axi_wvalid(m_axi_wvalid),
        .m_axi_wready(m_axi_wready),
        .m_axi_wdata(m_axi_wdata),
        .m_axi_wstrb(m_axi_wstrb),
        .m_axi_bvalid(m_axi_bvalid),
        .m_axi_bready(m_axi_bready),
        .m_axi_arvalid(m_axi_arvalid),
        .m_axi_arready(m_axi_arready),
        .m_axi_araddr(m_axi_araddr),
        .m_axi_arprot(m_axi_arprot),
        .m_axi_rvalid(m_axi_rvalid),
        .m_axi_rready(m_axi_rready),
        .m_axi_rdata(m_axi_rdata),
        .s_axi_awvalid(s_axi_awvalid),
        .s_axi_awready(s_axi_awready),
        .s_axi_awaddr(s_axi_awaddr),
        .s_axi_awprot(s_axi_awprot),
        .s_axi_wvalid(s_axi_wvalid),
        .s_axi_wready(s_axi_wready),
        .s_axi_wdata(s_axi_wdata),
        .s_axi_wstrb(s_axi_wstrb),
        .s_axi_bvalid(s_axi_bvalid),
        .s_axi_bready(s_axi_bready),
        .s_axi_arvalid(s_axi_arvalid),
        .s_axi_arready(s_axi_arready),
        .s_axi_araddr(s_axi_araddr),
        .s_axi_arprot(s_axi_arprot),
        .s_axi_rvalid(s_axi_rvalid),
        .s_axi_rready(s_axi_rready),
        .s_axi_rdata(s_axi_rdata)
    ); 
    
    // Master 0, processor
    // For everyone in this vast processor world, address increments in 4-terms
    // For us, only increment one
    // This is a fix for this issue (as expresed on the testbench)
    // This is a little workaround for the RAM
    // Akibatnya SELURUH bus (addr_use/addr_mask + semua slave) memakai WORD address:
    // byte address firmware = word address << 2 (mis. UART byte 0x50000 = word 0x14000).
    wire [31:0] mriscvcore_awaddr; assign m_axi_awaddr_o[0] = {2'b00, mriscvcore_awaddr[31:2]};
    wire [31:0] mriscvcore_araddr; assign m_axi_araddr_o[0] = {2'b00, mriscvcore_araddr[31:2]};
    mriscvcore mriscvcore_inst (
        .clk    (CLK            ),
        .rstn   (PICORV_RST),
        .trap   (trap           ),
        .AWvalid(m_axi_awvalid[0]),
        .AWready(m_axi_awready[0]),
        .AWdata (mriscvcore_awaddr),
        .AWprot (m_axi_awprot_o[0]),
        .Wvalid (m_axi_wvalid[0]),
        .Wready (m_axi_wready[0]),
        .Wdata  (m_axi_wdata_o[0]),
        .Wstrb  (m_axi_wstrb_o[0]),
        .Bvalid (m_axi_bvalid[0]),
        .Bready (m_axi_bready[0]),
        .ARvalid(m_axi_arvalid[0]),
        .ARready(m_axi_arready[0]),
        .ARdata (mriscvcore_araddr),
        .ARprot (m_axi_arprot_o[0]),
        .Rvalid (m_axi_rvalid[0]),
        .RReady (m_axi_rready[0]),
        .Rdata  (m_axi_rdata_o[0]),
        //.outirr (irq            ),
        .inirr  (32'd0          )
    );
    
    // Master 1, spi_axi_master
    spi_axi_master inst_spi_axi_master
    (
        .CEB(spi_axi_master_CEB), 
        .SCLK(spi_axi_master_SCLK), 
        .DATA(spi_axi_master_DATA), 
        .DOUT(spi_axi_master_DOUT), 
        .RST(RST), 
        .PICORV_RST(PICORV_RST), 
        .CLK(CLK), 
        .axi_awvalid(m_axi_awvalid[1]), 
        .axi_awready(m_axi_awready[1]), 
        .axi_awaddr(m_axi_awaddr_o[1]), 
        .axi_awprot(m_axi_awprot_o[1]), 
        .axi_wvalid(m_axi_wvalid[1]),
        .axi_wready(m_axi_wready[1]), 
        .axi_wdata(m_axi_wdata_o[1]), 
        .axi_wstrb(m_axi_wstrb_o[1]), 
        .axi_bvalid(m_axi_bvalid[1]), 
        .axi_bready(m_axi_bready[1]),
        .axi_arvalid(m_axi_arvalid[1]), 
        .axi_arready(m_axi_arready[1]), 
        .axi_araddr(m_axi_araddr_o[1]), 
        .axi_arprot(m_axi_arprot_o[1]), 
        .axi_rvalid(m_axi_rvalid[1]),
        .axi_rready(m_axi_rready[1]), 
        .axi_rdata(m_axi_rdata_o[1])
    );
    
    // Slave 0, AXI_SP32B1024
    AXI_SP32B1024 inst_AXI_SP32B1024(
        .CLK(CLK),
        .RST(BUS_RST),
        .axi_awvalid(s_axi_awvalid[0]),
        .axi_awready(s_axi_awready[0]),
        .axi_awaddr(s_axi_awaddr_o[0]),
        .axi_awprot(s_axi_awprot_o[0]),
        .axi_wvalid(s_axi_wvalid[0]),
        .axi_wready(s_axi_wready[0]),
        .axi_wdata(s_axi_wdata_o[0]),
        .axi_wstrb(s_axi_wstrb_o[0]),
        .axi_bvalid(s_axi_bvalid[0]),
        .axi_bready(s_axi_bready[0]),
        .axi_arvalid(s_axi_arvalid[0]),
        .axi_arready(s_axi_arready[0]),
        .axi_araddr(s_axi_araddr_o[0]),
        .axi_arprot(s_axi_arprot_o[0]),
        .axi_rvalid(s_axi_rvalid[0]),
        .axi_rready(s_axi_rready[0]),
        .axi_rdata(s_axi_rdata_o[0]),
        .Q(AXI_SP32B1024_Q),
        .CEN(AXI_SP32B1024_CEN),
        .WEN(AXI_SP32B1024_WEN),
        .A(AXI_SP32B1024_A),
        .D(AXI_SP32B1024_D)
    );
    // THIS IS A STANDARD CELL! YOU IDIOT!
    SP32B1024 SP32B1024_INT(
    .Q        (AXI_SP32B1024_Q),
    .CLK      (CLK),
    .CEN      (AXI_SP32B1024_CEN),
    .WEN      (AXI_SP32B1024_WEN),
    .A        (AXI_SP32B1024_A),
    .D        (AXI_SP32B1024_D)
    );
    
    // Slave 1, DAC_interface_AXI
    DAC_interface_AXI inst_DAC_interface_AXI(
        .CLK(CLK),
        .RST(BUS_RST),
        .AWVALID(s_axi_awvalid[1]),
        .WVALID(s_axi_wvalid[1]),
        .BREADY(s_axi_bready[1]),
        .AWADDR(s_axi_awaddr_o[1]),
        .WDATA(s_axi_wdata_o[1]),
        .WSTRB(s_axi_wstrb_o[1]),
        .AWREADY(s_axi_awready[1]),
        .WREADY(s_axi_wready[1]),
        .BVALID(s_axi_bvalid[1]),
        .ARVALID(s_axi_arvalid[1]),
        .RREADY(s_axi_rready[1]),
        .ARREADY(s_axi_arready[1]),
        .RVALID(s_axi_rvalid[1]),
        .RDATA(s_axi_rdata_o[1]),
        .DATA(DAC_interface_AXI_DATA)
    );
    
    // Slave 2, ADC_interface_AXI
    ADC_interface_AXI inst_ADC_interface_AXI(
        .CLK(CLK),
        .RST(BUS_RST),
        .AWVALID(s_axi_awvalid[2]),
        .WVALID(s_axi_wvalid[2]),
        .BREADY(s_axi_bready[2]),
        .AWADDR(s_axi_awaddr_o[2]),
        .WDATA(s_axi_wdata_o[2]),
        .WSTRB(s_axi_wstrb_o[2]),
        .AWREADY(s_axi_awready[2]),
        .WREADY(s_axi_wready[2]),
        .BVALID(s_axi_bvalid[2]),
        .ARADDR(s_axi_araddr_o[2]),
        .ARVALID(s_axi_arvalid[2]),
        .RREADY(s_axi_rready[2]),
        .ARREADY(s_axi_arready[2]),
        .RVALID(s_axi_rvalid[2]),
        .RDATA(s_axi_rdata_o[2]),
        .DATA(ADC_interface_AXI_DATA),
        .BUSY(ADC_interface_AXI_BUSY)
    );
    
    // Slave 3, completogpio (bank 1)
    completogpio inst_completogpio(
        .clock(CLK),
        .reset(BUS_RST),
        .WAddress(s_axi_awaddr_o[3]),
        .Wdata(s_axi_wdata_o[3]),
        .Rdata(s_axi_rdata_o[3]),
        .AWvalid(s_axi_awvalid[3]),
        .RAddress(s_axi_araddr_o[3]),
        .Wvalid(s_axi_wvalid[3]),
        .ARvalid(s_axi_arvalid[3]),
        .Rready(s_axi_rready[3]),
        .Bready(s_axi_bready[3]),
        .ARready(s_axi_arready[3]),
        .Rvalid(s_axi_rvalid[3]),
        .AWready(s_axi_awready[3]),
        .Wready(s_axi_wready[3]),
        .Bvalid(s_axi_bvalid[3]),
        .pindata(completogpio_pindata),
        .Rx(completogpio_Rx),
        .datanw(completogpio_datanw),
        .Tx(completogpio_Tx),
        .DSE(completogpio_DSE)
    );
    
    // Slave 4, spi_axi_slave
    spi_axi_slave inst_spi_axi_slave
    (
        .CEB(spi_axi_slave_CEB), 
        .SCLK(spi_axi_slave_SCLK), 
        .DATA(spi_axi_slave_DATA), 
        .RST(BUS_RST), 
        .CLK(CLK), 
        .axi_awvalid(s_axi_awvalid[4]), 
        .axi_awready(s_axi_awready[4]), 
        .axi_awaddr(s_axi_awaddr_o[4]), 
        .axi_awprot(s_axi_awprot_o[4]), 
        .axi_wvalid(s_axi_wvalid[4]),
        .axi_wready(s_axi_wready[4]), 
        .axi_wdata(s_axi_wdata_o[4]), 
        .axi_wstrb(s_axi_wstrb_o[4]), 
        .axi_bvalid(s_axi_bvalid[4]), 
        .axi_bready(s_axi_bready[4]),
        .axi_arvalid(s_axi_arvalid[4]), 
        .axi_arready(s_axi_arready[4]), 
        .axi_araddr(s_axi_araddr_o[4]), 
        .axi_arprot(s_axi_arprot_o[4]), 
        .axi_rvalid(s_axi_rvalid[4]),
        .axi_rready(s_axi_rready[4]),
        .axi_rdata(s_axi_rdata_o[4])
    );

    // Slave 5, uart: TX+RX satu slave, baud awal 115200 @ CLK_HZ=50MHz,
    // bisa diubah lewat register BAUDDIV (lihat uart.v). CLK_HZ WAJIB ikut clock core.
    uart #(
        .CLK_HZ(50_000_000),
        .BAUD(115200)
    ) inst_uart
    (
        .CLK(CLK),
        .RST(BUS_RST),
        .AWVALID(s_axi_awvalid[5]),
        .WVALID(s_axi_wvalid[5]),
        .BREADY(s_axi_bready[5]),
        .AWADDR(s_axi_awaddr_o[5]),
        .WDATA(s_axi_wdata_o[5]),
        .WSTRB(s_axi_wstrb_o[5]),
        .AWREADY(s_axi_awready[5]),
        .WREADY(s_axi_wready[5]),
        .BVALID(s_axi_bvalid[5]),
        .ARVALID(s_axi_arvalid[5]),
        .RREADY(s_axi_rready[5]),
        .ARADDR(s_axi_araddr_o[5]),
        .ARREADY(s_axi_arready[5]),
        .RVALID(s_axi_rvalid[5]),
        .RDATA(s_axi_rdata_o[5]),
        .TXD(uart_tx_TXD),
        .RXD(uart_rx_RXD)
    );

    // Slave 6, completogpio bank 2: encoder (pindata[1:0]) + OLED I2C (datanw[1:0])
    wire [7:0] gpio2_Rx, gpio2_Tx, gpio2_DSE;
    completogpio inst_completogpio2(
        .clock(CLK),
        .reset(BUS_RST),
        .WAddress(s_axi_awaddr_o[6]),
        .Wdata(s_axi_wdata_o[6]),
        .Rdata(s_axi_rdata_o[6]),
        .AWvalid(s_axi_awvalid[6]),
        .RAddress(s_axi_araddr_o[6]),
        .Wvalid(s_axi_wvalid[6]),
        .ARvalid(s_axi_arvalid[6]),
        .Rready(s_axi_rready[6]),
        .Bready(s_axi_bready[6]),
        .ARready(s_axi_arready[6]),
        .Rvalid(s_axi_rvalid[6]),
        .AWready(s_axi_awready[6]),
        .Wready(s_axi_wready[6]),
        .Bvalid(s_axi_bvalid[6]),
        .pindata(completogpio2_pindata),
        .Rx(gpio2_Rx),
        .datanw(completogpio2_datanw),
        .Tx(gpio2_Tx),
        .DSE(gpio2_DSE)
    );

    // Slave 7, i2c_master (level byte, 400 kHz @ CLK_HZ=50MHz -- lihat i2c_master.v)
    i2c_master #(
        .CLK_HZ(50_000_000),
        .I2C_HZ(400_000)
    ) inst_i2c_master
    (
        .CLK(CLK),
        .RST(BUS_RST),
        .AWVALID(s_axi_awvalid[7]),
        .WVALID(s_axi_wvalid[7]),
        .BREADY(s_axi_bready[7]),
        .AWADDR(s_axi_awaddr_o[7]),
        .WDATA(s_axi_wdata_o[7]),
        .WSTRB(s_axi_wstrb_o[7]),
        .AWREADY(s_axi_awready[7]),
        .WREADY(s_axi_wready[7]),
        .BVALID(s_axi_bvalid[7]),
        .ARVALID(s_axi_arvalid[7]),
        .RREADY(s_axi_rready[7]),
        .ARADDR(s_axi_araddr_o[7]),
        .ARREADY(s_axi_arready[7]),
        .RVALID(s_axi_rvalid[7]),
        .RDATA(s_axi_rdata_o[7]),
        .SCL_I(i2c_SCL_I),
        .SDA_I(i2c_SDA_I),
        .SCL_O(i2c_SCL_O),
        .SDA_O(i2c_SDA_O)
    );

    // ---------------- DEBUG capture (bitstream diagnosis) ----------------
    reg        got_first = 1'b0;
    reg [31:0] first_rdata = 32'h0, last_rdata = 32'h0;
    reg [31:0] first_araddr = 32'h0, last_araddr = 32'h0;
    reg [7:0]  nrd = 8'h0, nwr = 8'h0, nar = 8'h0;
    reg        seen_rel = 1'b0;
    always @(posedge CLK) begin
        if (RST == 1'b0) begin
            got_first <= 1'b0; first_rdata <= 32'h0; last_rdata <= 32'h0;
            first_araddr <= 32'hFFFFFFFF; last_araddr <= 32'hFFFFFFFF;
            nrd <= 8'h0; nwr <= 8'h0; nar <= 8'h0; seen_rel <= 1'b0;
        end else begin
            if (PICORV_RST) seen_rel <= 1'b1;
            if (m_axi_arvalid[0] & m_axi_arready[0]) begin
                last_araddr <= mriscvcore_araddr;
                if (nar == 8'h0) first_araddr <= mriscvcore_araddr;
                if (nar != 8'hFF) nar <= nar + 1'b1;
            end
            if (m_axi_rvalid[0] & m_axi_rready[0]) begin
                last_rdata <= m_axi_rdata_o[0];
                if (!got_first) begin first_rdata <= m_axi_rdata_o[0]; got_first <= 1'b1; end
                if (nrd != 8'hFF) nrd <= nrd + 1'b1;
            end
            if (m_axi_awvalid[0] & m_axi_awready[0] && nwr != 8'hFF) nwr <= nwr + 1'b1;
        end
    end
    always @(*) begin
        case (dbg_sel)
            4'd0:  dbg = completogpio_datanw;
            4'd1:  dbg = {RST, BUS_RST, PICORV_RST, seen_rel, trap, got_first, 2'b00};
            4'd2:  dbg = first_rdata[7:0];
            4'd3:  dbg = first_rdata[15:8];
            4'd4:  dbg = first_rdata[23:16];
            4'd5:  dbg = first_rdata[31:24];
            4'd6:  dbg = last_rdata[7:0];
            4'd7:  dbg = last_rdata[15:8];
            4'd8:  dbg = last_rdata[23:16];
            4'd9:  dbg = last_rdata[31:24];
            4'd10: dbg = last_araddr[7:0];
            4'd11: dbg = last_araddr[15:8];
            4'd12: dbg = nar;
            4'd13: dbg = nrd;
            4'd14: dbg = nwr;
            default: dbg = 8'hA5;
        endcase
    end
endmodule
