`timescale 1ns / 1ps

module axi_master_ctrl #(
    parameter ADDR_WIDTH = 32,
    parameter DATA_WIDTH = 32
) (
    input  wire                   clk,
    input  wire                   resetn,
    
    //-----------------------------------------
    // Giao diện người dùng đơn giản
    //-----------------------------------------
    input  wire                   user_start,
    input  wire                   user_is_write, // 1: Giao dịch Ghi, 0: Giao dịch Đọc
    input  wire [ADDR_WIDTH-1:0]  user_addr,
    input  wire [7:0]             user_len,
    input  wire [2:0]             user_size,
    input  wire [1:0]             user_burst,
    
    input  wire [DATA_WIDTH-1:0]  user_wdata,
    input  wire [(DATA_WIDTH/8)-1:0] user_wstrb,
    output wire                   user_wdata_next, // Yêu cầu cấp data cho beat tiếp theo
    
    output wire [DATA_WIDTH-1:0]  user_rdata,
    output wire                   user_rdata_valid,
    
    output wire                   user_done,
    output wire [1:0]             user_resp,
    
    //-----------------------------------------
    // Kênh Ghi (AW, W, B)
    //-----------------------------------------
    output wire [ADDR_WIDTH-1:0]  awaddr,
    output wire [7:0]             awlen,
    output wire [2:0]             awsize,
    output wire [1:0]             awburst,
    output wire                   awvalid,
    input  wire                   awready,
    
    output wire [DATA_WIDTH-1:0]  wdata,
    output wire [(DATA_WIDTH/8)-1:0] wstrb,
    output wire                   wlast,
    output wire                   wvalid,
    input  wire                   wready,
    
    input  wire [1:0]             bresp,
    input  wire                   bvalid,
    output wire                   bready,
    
    //-----------------------------------------
    // Kênh Đọc (AR, R)
    //-----------------------------------------
    output wire [ADDR_WIDTH-1:0]  araddr,
    output wire [7:0]             arlen,
    output wire [2:0]             arsize,
    output wire [1:0]             arburst,
    output wire                   arvalid,
    input  wire                   arready,
    
    input  wire [DATA_WIDTH-1:0]  rdata,
    input  wire [1:0]             rresp,
    input  wire                   rlast,
    input  wire                   rvalid,
    output wire                   rready
);

    wire start_write = user_start && user_is_write;
    wire start_read  = user_start && !user_is_write;

    wire write_done;
    wire [1:0] write_resp;
    
    wire read_done;
    wire [1:0] read_resp;

    // Output cho user
    assign user_done = user_is_write ? write_done : read_done;
    assign user_resp = user_is_write ? write_resp : read_resp;

    // Khởi tạo Master Write FSM
    axi_master_write #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH)
    ) u_master_write (
        .clk(clk), .resetn(resetn),
        .start_write(start_write),
        .target_addr(user_addr), .burst_len(user_len), .burst_size(user_size), .burst_type(user_burst),
        .write_data_in(user_wdata), .write_strb_in(user_wstrb), .write_data_next(user_wdata_next),
        .write_done(write_done), .write_resp(write_resp),
        .awaddr(awaddr), .awlen(awlen), .awsize(awsize), .awburst(awburst), .awvalid(awvalid), .awready(awready),
        .wdata(wdata), .wstrb(wstrb), .wlast(wlast), .wvalid(wvalid), .wready(wready),
        .bresp(bresp), .bvalid(bvalid), .bready(bready)
    );

    // Khởi tạo Master Read FSM
    axi_master_read #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH)
    ) u_master_read (
        .clk(clk), .resetn(resetn),
        .start_read(start_read),
        .target_addr(user_addr), .burst_len(user_len), .burst_size(user_size), .burst_type(user_burst),
        .read_data_out(user_rdata), .read_data_valid(user_rdata_valid),
        .read_done(read_done), .read_resp(read_resp),
        .araddr(araddr), .arlen(arlen), .arsize(arsize), .arburst(arburst), .arvalid(arvalid), .arready(arready),
        .rdata(rdata), .rresp(rresp), .rlast(rlast), .rvalid(rvalid), .rready(rready)
    );

endmodule
