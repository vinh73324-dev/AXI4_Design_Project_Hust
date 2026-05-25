//==============================
// Chọn dữ liệu đọc trả về RDATA
//==============================
`timescale 1ns/1ps

module read_data_mux #(
    parameter DATA_WIDTH = 32
) (
    input wire sel_ram, 
    input wire sel_fifo,

    // Tín hiệu từ RAM
    input  wire [DATA_WIDTH-1:0] ram_rdata,
    input  wire [1:0]            ram_rresp,
    input  wire                  ram_rlast,
    input  wire                  ram_valid,
    output wire                  ram_rready,

    // Tín hiệu từ FIFO
    input  wire [DATA_WIDTH-1:0] fifo_rdata,
    input  wire [1:0]            fifo_rresp,
    input  wire                  fifo_rlast,
    input  wire                  fifo_valid,
    output wire                  fifo_rready,

    // Tín hiệu trả về Master
    output reg  [DATA_WIDTH-1:0] master_rdata,
    output reg  [1:0]            master_rresp,
    output reg                   master_rlast,
    output reg                   master_rvalid,
    input  wire                  master_rready

);

    // Quyết định Master nhận tín hiệu từ slave nào
    always @(*) begin
        if (sel_fifo) begin
            master_rdata  = fifo_rdata;
            master_rresp  = fifo_rresp;
            master_rlast  = fifo_rlast;
            master_rvalid = fifo_valid;
        end else if (sel_ram) begin
            master_rdata  = ram_rdata;
            master_rresp  = ram_rresp;
            master_rlast  = ram_rlast;
            master_rvalid = ram_valid;
        end else begin
            // Địa chỉ đọc không hợp lệ -> Phản hồi DECERR (3)
            master_rdata  = {DATA_WIDTH{1'b0}};
            master_rresp  = 2'b11; // DECERR
            master_rlast  = 1'b1;  // Hoàn thành ngay lập tức trong 1 beat
            master_rvalid = 1'b1;  // Báo dữ liệu hợp lệ (phản hồi lỗi)
        end
    end

    // Gửi tín hiệu READY tới Slave tương ứng
    assign ram_rready = sel_ram ? master_rready : 1'b0;
    assign fifo_rready = sel_fifo ? master_rready: 1'b0;
endmodule