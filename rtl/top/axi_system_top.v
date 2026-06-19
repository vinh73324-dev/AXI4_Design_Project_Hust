`timescale 1ns / 1ps

//================================
// Ghép nối các module đã thiết kế
//================================

module axi_system_top #(
    parameter ADDR_WIDTH = 32,
    parameter DATA_WIDTH = 32
) (
    input  wire                   clk,
    input  wire                   resetn,

    //------------------------------------------------
    // User Interface (Điều khiển Master từ Testbench)
    //------------------------------------------------
    input  wire                   user_start,
    input  wire                   user_is_write,
    input  wire [ADDR_WIDTH-1:0]  user_addr,
    input  wire [7:0]             user_len,
    input  wire [2:0]             user_size,
    input  wire [1:0]             user_burst,
    
    input  wire [DATA_WIDTH-1:0]  user_wdata,
    input  wire [(DATA_WIDTH/8)-1:0] user_wstrb,
    output wire                   user_wdata_next,
    
    output wire [DATA_WIDTH-1:0]  user_rdata,
    output wire                   user_rdata_valid,
    
    output wire                   user_done,
    output wire [1:0]             user_resp
);

    // Dây kết nối Master -> Interconnect
    wire [ADDR_WIDTH-1:0]  m_awaddr; wire [7:0] m_awlen; wire [2:0] m_awsize; wire [1:0] m_awburst; wire m_awvalid; wire m_awready;
    wire [DATA_WIDTH-1:0]  m_wdata; wire [(DATA_WIDTH/8)-1:0] m_wstrb; wire m_wlast; wire m_wvalid; wire m_wready;
    wire [1:0] m_bresp; wire m_bvalid; wire m_bready;
    wire [ADDR_WIDTH-1:0]  m_araddr; wire [7:0] m_arlen; wire [2:0] m_arsize; wire [1:0] m_arburst; wire m_arvalid; wire m_arready;
    wire [DATA_WIDTH-1:0]  m_rdata; wire [1:0] m_rresp; wire m_rlast; wire m_rvalid; wire m_rready;

    // Dây kết nối Interconnect -> RAM Slave
    wire [ADDR_WIDTH-1:0]  ram_awaddr; wire [7:0] ram_awlen; wire [2:0] ram_awsize; wire [1:0] ram_awburst; wire ram_awvalid; wire ram_awready;
    wire [DATA_WIDTH-1:0]  ram_wdata; wire [(DATA_WIDTH/8)-1:0] ram_wstrb; wire ram_wlast; wire ram_wvalid; wire ram_wready;
    wire [1:0] ram_bresp; wire ram_bvalid; wire ram_bready;
    wire [ADDR_WIDTH-1:0]  ram_araddr; wire [7:0] ram_arlen; wire [2:0] ram_arsize; wire [1:0] ram_arburst; wire ram_arvalid; wire ram_arready;
    wire [DATA_WIDTH-1:0]  ram_rdata; wire [1:0] ram_rresp; wire ram_rlast; wire ram_rvalid; wire ram_rready;

    // Dây kết nối Interconnect -> FIFO Peripheral
    wire [ADDR_WIDTH-1:0]  fifo_awaddr; wire [7:0] fifo_awlen; wire [2:0] fifo_awsize; wire [1:0] fifo_awburst; wire fifo_awvalid; wire fifo_awready;
    wire [DATA_WIDTH-1:0]  fifo_wdata; wire [(DATA_WIDTH/8)-1:0] fifo_wstrb; wire fifo_wlast; wire fifo_wvalid; wire fifo_wready;
    wire [1:0] fifo_bresp; wire fifo_bvalid; wire fifo_bready;
    wire [ADDR_WIDTH-1:0]  fifo_araddr; wire [7:0] fifo_arlen; wire [2:0] fifo_arsize; wire [1:0] fifo_arburst; wire fifo_arvalid; wire fifo_arready;
    wire [DATA_WIDTH-1:0]  fifo_rdata; wire [1:0] fifo_rresp; wire fifo_rlast; wire fifo_rvalid; wire fifo_rready;

    // Tín hiệu lựa chọn
    wire aw_sel_ram, aw_sel_fifo, aw_sel_err;
    wire ar_sel_ram, ar_sel_fifo, ar_sel_err;

    // Khởi tạo Master
    axi_master_ctrl #(
        .ADDR_WIDTH(ADDR_WIDTH), .DATA_WIDTH(DATA_WIDTH)
    ) u_master (
        .clk(clk), .resetn(resetn),
        .user_start(user_start), .user_is_write(user_is_write),
        .user_addr(user_addr), .user_len(user_len), .user_size(user_size), .user_burst(user_burst),
        .user_wdata(user_wdata), .user_wstrb(user_wstrb), .user_wdata_next(user_wdata_next),
        .user_rdata(user_rdata), .user_rdata_valid(user_rdata_valid),
        .user_done(user_done), .user_resp(user_resp),
        // Các cổng AXI của Master
        .awaddr(m_awaddr), .awlen(m_awlen), .awsize(m_awsize), .awburst(m_awburst), .awvalid(m_awvalid), .awready(m_awready),
        .wdata(m_wdata), .wstrb(m_wstrb), .wlast(m_wlast), .wvalid(m_wvalid), .wready(m_wready),
        .bresp(m_bresp), .bvalid(m_bvalid), .bready(m_bready),
        .araddr(m_araddr), .arlen(m_arlen), .arsize(m_arsize), .arburst(m_arburst), .arvalid(m_arvalid), .arready(m_arready),
        .rdata(m_rdata), .rresp(m_rresp), .rlast(m_rlast), .rvalid(m_rvalid), .rready(m_rready)
    );

    //-----------------------------------------
    // Khởi tạo Interconnect
    //-----------------------------------------
    // Giải mã kênh ghi
    address_decoder #(.ADDR_WIDTH(ADDR_WIDTH)) u_aw_dec (
        .addr_in(m_awaddr), .sel_ram(aw_sel_ram), .sel_fifo(aw_sel_fifo), .sel_error(aw_sel_err)
    );
    
    write_router #(.ADDR_WIDTH(ADDR_WIDTH), .DATA_WIDTH(DATA_WIDTH)) u_w_router (
        .sel_ram(aw_sel_ram), .sel_fifo(aw_sel_fifo),
        // Từ Master
        .master_awaddr(m_awaddr), .master_awlen(m_awlen), .master_awsize(m_awsize), .master_awburst(m_awburst), .master_awvalid(m_awvalid), .master_awready(m_awready),
        .master_wdata(m_wdata), .master_wstrb(m_wstrb), .master_wlast(m_wlast), .master_wvalid(m_wvalid), .master_wready(m_wready),
        .master_bresp(m_bresp), .master_bvalid(m_bvalid), .master_bready(m_bready),
        // Tới RAM
        .ram_awaddr(ram_awaddr), .ram_awlen(ram_awlen), .ram_awsize(ram_awsize), .ram_awburst(ram_awburst), .ram_awvalid(ram_awvalid), .ram_awready(ram_awready),
        .ram_wdata(ram_wdata), .ram_wstrb(ram_wstrb), .ram_wlast(ram_wlast), .ram_wvalid(ram_wvalid), .ram_wready(ram_wready),
        .ram_bresp(ram_bresp), .ram_bvalid(ram_bvalid), .ram_bready(ram_bready),
        // Tới FIFO
        .fifo_awaddr(fifo_awaddr), .fifo_awlen(fifo_awlen), .fifo_awsize(fifo_awsize), .fifo_awburst(fifo_awburst), .fifo_awvalid(fifo_awvalid), .fifo_awready(fifo_awready),
        .fifo_wdata(fifo_wdata), .fifo_wstrb(fifo_wstrb), .fifo_wlast(fifo_wlast), .fifo_wvalid(fifo_wvalid), .fifo_wready(fifo_wready),
        .fifo_bresp(fifo_bresp), .fifo_bvalid(fifo_bvalid), .fifo_bready(fifo_bready)
    );

    // Giải mã kênh đọc
    address_decoder #(.ADDR_WIDTH(ADDR_WIDTH)) u_ar_dec (
        .addr_in(m_araddr), .sel_ram(ar_sel_ram), .sel_fifo(ar_sel_fifo), .sel_error(ar_sel_err)
    );
    
    // Truyền tín hiệu AR tới các Slave (Tương tự AW router nhưng chỉ có kênh AR)
    assign ram_araddr  = m_araddr;
    assign ram_arlen   = m_arlen;
    assign ram_arsize  = m_arsize;
    assign ram_arburst = m_arburst;
    assign ram_arvalid = ar_sel_ram ? m_arvalid : 1'b0;
    
    assign fifo_araddr  = m_araddr;
    assign fifo_arlen   = m_arlen;
    assign fifo_arsize  = m_arsize;
    assign fifo_arburst = m_arburst;
    assign fifo_arvalid = ar_sel_fifo ? m_arvalid : 1'b0;
    
    assign m_arready = ar_sel_fifo ? fifo_arready : (ar_sel_ram ? ram_arready : m_arvalid);

    read_data_mux #(.DATA_WIDTH(DATA_WIDTH)) u_r_mux (
        .sel_ram(ar_sel_ram), .sel_fifo(ar_sel_fifo),
        // Từ RAM
        .ram_rdata(ram_rdata), .ram_rresp(ram_rresp), .ram_rlast(ram_rlast), .ram_valid(ram_rvalid), .ram_rready(ram_rready),
        // Từ FIFO
        .fifo_rdata(fifo_rdata), .fifo_rresp(fifo_rresp), .fifo_rlast(fifo_rlast), .fifo_valid(fifo_rvalid), .fifo_rready(fifo_rready),
        // Tới Master
        .master_rdata(m_rdata), .master_rresp(m_rresp), .master_rlast(m_rlast), .master_rvalid(m_rvalid), .master_rready(m_rready)
    );

    //-----------------------------------------
    // Khởi tạo RAM Slave Controller
    //-----------------------------------------
    axi_slave_controller #(
        .ADDR_WIDTH(ADDR_WIDTH), .DATA_WIDTH(DATA_WIDTH)
    ) u_ram_slave (
        .ACLK(clk), .ARESETn(resetn),
        .AWADDR(ram_awaddr), .AWLEN(ram_awlen), .AWSIZE(ram_awsize), .AWBURST(ram_awburst), .AWVALID(ram_awvalid), .AWREADY(ram_awready),
        .WDATA(ram_wdata), .WSTRB(ram_wstrb), .WLAST(ram_wlast), .WVALID(ram_wvalid), .WREADY(ram_wready),
        .BRESP(ram_bresp), .BVALID(ram_bvalid), .BREADY(ram_bready),
        .ARADDR(ram_araddr), .ARLEN(ram_arlen), .ARSIZE(ram_arsize), .ARBURST(ram_arburst), .ARVALID(ram_arvalid), .ARREADY(ram_arready),
        .RDATA(ram_rdata), .RRESP(ram_rresp), .RLAST(ram_rlast), .RVALID(ram_rvalid), .RREADY(ram_rready)
    );

    //-----------------------------------------
    // Khởi tạo FIFO Peripheral Slave
    //-----------------------------------------
    fifo_peripheral #(
        .ADDR_WIDTH(ADDR_WIDTH), .DATA_WIDTH(DATA_WIDTH), .FIFO_DEPTH(16)
    ) u_fifo_slave (
        .clk(clk), .resetn(resetn),
        .awaddr(fifo_awaddr), .awlen(fifo_awlen), .awsize(fifo_awsize), .awburst(fifo_awburst), .awvalid(fifo_awvalid), .awready(fifo_awready),
        .wdata(fifo_wdata), .wstrb(fifo_wstrb), .wlast(fifo_wlast), .wvalid(fifo_wvalid), .wready(fifo_wready),
        .bresp(fifo_bresp), .bvalid(fifo_bvalid), .bready(fifo_bready),
        .araddr(fifo_araddr), .arlen(fifo_arlen), .arsize(fifo_arsize), .arburst(fifo_arburst), .arvalid(fifo_arvalid), .arready(fifo_arready),
        .rdata(fifo_rdata), .rresp(fifo_rresp), .rlast(fifo_rlast), .rvalid(fifo_rvalid), .rready(fifo_rready)
    );

endmodule
