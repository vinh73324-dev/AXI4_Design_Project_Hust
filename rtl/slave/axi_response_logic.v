`timescale 1ns/1ps
`include "axi_defs.vh"
`include "axi_memory_map.vh"

// Response logic cho AXI slave rút gọn.
// Nhiệm vụ:
// - Kiểm tra địa chỉ thuộc RAM hay FIFO
// - Nếu địa chỉ hợp lệ và burst hợp lệ -> OKAY
// - Nếu burst reserved -> SLVERR
// - Nếu địa chỉ không map tới RAM/FIFO -> DECERR
module axi_response_logic #(
    parameter ADDR_WIDTH  = `ADDR_WIDTH,
    parameter BURST_WIDTH = 2,
    parameter RESP_WIDTH  = 2
)(
    input  wire [ADDR_WIDTH-1:0]  addr,
    input  wire [BURST_WIDTH-1:0] axburst,

    output reg  [RESP_WIDTH-1:0]  resp,
    output reg                    addr_is_ram,
    output reg                    addr_is_fifo
);

    always @(*) begin
        addr_is_ram  = (addr >= `RAM_BASE_ADDR)  && (addr <= `RAM_HIGH_ADDR);
        addr_is_fifo = (addr >= `FIFO_BASE_ADDR) && (addr <= `FIFO_HIGH_ADDR);

        if (addr_is_ram || addr_is_fifo) begin
            if (axburst == `AXI_BURST_RSVD) begin
                resp = `AXI_RESP_SLVERR;
            end else begin
                resp = `AXI_RESP_OKAY;
            end
        end else begin
            resp = `AXI_RESP_DECERR;
        end
    end

endmodule
