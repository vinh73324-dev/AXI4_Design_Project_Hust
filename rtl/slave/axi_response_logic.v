`timescale 1ns/1ps
`include "axi_defs.vh"
`include "axi_memory_map.vh"


// Module: axi_response_logic

// - Địa chỉ thuộc RAM/FIFO và burst hợp lệ -> OKAY.
// - Burst reserved hoặc WRAP length sai -> SLVERR.
// - Địa chỉ không thuộc vùng nào -> DECERR.

module axi_response_logic #(
    parameter ADDR_WIDTH  = `ADDR_WIDTH,
    parameter BURST_WIDTH = 2,
    parameter LEN_WIDTH   = 8,
    parameter RESP_WIDTH  = 2
)(
    input  wire [ADDR_WIDTH-1:0]  addr,
    input  wire [BURST_WIDTH-1:0] axburst,
    input  wire [LEN_WIDTH-1:0]   axlen,

    output reg  [RESP_WIDTH-1:0]  resp,
    output reg                    addr_is_ram,
    output reg                    addr_is_fifo
);

    wire wrap_len_valid;

    // WRAP burst hợp lệ với 2, 4, 8, 16 beats.
    // Vì AxLEN = số beat - 1, các giá trị hợp lệ là 1, 3, 7, 15.
    assign wrap_len_valid =
        (axlen == 8'd1)  ||
        (axlen == 8'd3)  ||
        (axlen == 8'd7)  ||
        (axlen == 8'd15);

    always @(*) begin
        addr_is_ram  = (addr >= `RAM_BASE_ADDR)  && (addr <= `RAM_HIGH_ADDR);
        addr_is_fifo = (addr >= `FIFO_BASE_ADDR) && (addr <= `FIFO_HIGH_ADDR);

        if (!(addr_is_ram || addr_is_fifo)) begin
            resp = `AXI_RESP_DECERR;
        end else if (axburst == `AXI_BURST_RSVD) begin
            resp = `AXI_RESP_SLVERR;
        end else if ((axburst == `AXI_BURST_WRAP) && !wrap_len_valid) begin
            resp = `AXI_RESP_SLVERR;
        end else begin
            resp = `AXI_RESP_OKAY;
        end
    end

endmodule
