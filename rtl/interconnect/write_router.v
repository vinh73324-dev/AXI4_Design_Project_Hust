`timescale 1ns/1ps

//=================================================
// Định tuyến các tín hiệu ghi giữa master và slave
//=================================================

module write_router #(
    parameter ADDR_WIDTH = 32,
    parameter DATA_WIDTH = 32
) (
    input wire sel_ram,
    input wire sel_fifo,

    // Tín hiệu từ Master
    input  wire [ADDR_WIDTH-1:0] master_awaddr,
    input  wire [7:0]            master_awlen,
    input  wire [2:0]            master_awsize,
    input  wire [1:0]            master_awburst,
    input  wire                  master_awvalid,
    output wire                  master_awready,

    input  wire [DATA_WIDTH-1:0] master_wdata,
    input  wire [(DATA_WIDTH/8)-1:0] master_wstrb,
    input  wire                  master_wlast,
    input  wire                  master_wvalid,
    output wire                  master_wready,
    
    output reg  [1:0]            master_bresp,
    output reg                   master_bvalid,
    input  wire                  master_bready,

    // Tín hiệu tới RAM Slave
    output wire [ADDR_WIDTH-1:0]  ram_awaddr,
    output wire [7:0]             ram_awlen,
    output wire [2:0]             ram_awsize,
    output wire [1:0]             ram_awburst,
    output wire                   ram_awvalid,
    input  wire                   ram_awready,
    
    output wire [DATA_WIDTH-1:0]  ram_wdata,
    output wire [(DATA_WIDTH/8)-1:0] ram_wstrb,
    output wire                   ram_wlast,
    output wire                   ram_wvalid,
    input  wire                   ram_wready,
    
    input  wire [1:0]             ram_bresp,
    input  wire                   ram_bvalid,
    output wire                   ram_bready,
    
    // Tín hiệu tới FIFO Peripheral
    output wire [ADDR_WIDTH-1:0]  fifo_awaddr,
    output wire [7:0]             fifo_awlen,
    output wire [2:0]             fifo_awsize,
    output wire [1:0]             fifo_awburst,
    output wire                   fifo_awvalid,
    input  wire                   fifo_awready,
    
    output wire [DATA_WIDTH-1:0]  fifo_wdata,
    output wire [(DATA_WIDTH/8)-1:0] fifo_wstrb,
    output wire                   fifo_wlast,
    output wire                   fifo_wvalid,
    input  wire                   fifo_wready,
    
    input  wire [1:0]             fifo_bresp,
    input  wire                   fifo_bvalid,
    output wire                   fifo_bready
);

    // Phát tín hiệu AW tới Slave tương ứng
    assign ram_awaddr  = master_awaddr;
    assign ram_awlen   = master_awlen;
    assign ram_awsize  = master_awsize;
    assign ram_awburst = master_awburst;
    assign ram_awvalid = sel_ram ? master_awvalid : 1'b0;
    
    assign fifo_awaddr  = master_awaddr;
    assign fifo_awlen   = master_awlen;
    assign fifo_awsize  = master_awsize;
    assign fifo_awburst = master_awburst;
    assign fifo_awvalid = sel_fifo ? master_awvalid : 1'b0;
    
    // Chọn tín hiệu AWREADY trả về Master (tự phản hồi sẵn sàng nếu địa chỉ lỗi)
    assign master_awready = sel_fifo ? fifo_awready : (sel_ram ? ram_awready : master_awvalid);
    
    // Phát tín hiệu W tới Slave tương ứng
    assign ram_wdata  = master_wdata;
    assign ram_wstrb  = master_wstrb;
    assign ram_wlast  = master_wlast;
    assign ram_wvalid = sel_ram ? master_wvalid : 1'b0;
    
    assign fifo_wdata  = master_wdata;
    assign fifo_wstrb  = master_wstrb;
    assign fifo_wlast  = master_wlast;
    assign fifo_wvalid = sel_fifo ? master_wvalid : 1'b0;
    
    // Chọn tín hiệu WREADY trả về Master (tự phản hồi sẵn sàng nếu địa chỉ lỗi)
    assign master_wready = sel_fifo ? fifo_wready : (sel_ram ? ram_wready : master_wvalid);
    
    // Chọn tín hiệu B từ Slave tương ứng
    always @(*) begin
        if (sel_fifo) begin
            master_bresp  = fifo_bresp;
            master_bvalid = fifo_bvalid;
        end else if (sel_ram) begin
            master_bresp  = ram_bresp;
            master_bvalid = ram_bvalid;
        end else begin
            // Địa chỉ không hợp lệ -> Phản hồi DECERR (3)
            master_bresp  = 2'b11; // DECERR
            master_bvalid = master_bready;
        end
    end
    
    // Phát tín hiệu BREADY tới Slave tương ứng
    assign ram_bready  = sel_ram ? master_bready : 1'b0;
    assign fifo_bready = sel_fifo ? master_bready : 1'b0;

endmodule
