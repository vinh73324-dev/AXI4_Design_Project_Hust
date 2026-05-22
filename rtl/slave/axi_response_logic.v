`timescale 1ns/1ps
`include "axi_defs.vh"
`include "axi_memory_map.vh"

// Generate a simple response based on address range and burst type.
module axi_response_logic #(
    parameter ADDR_WIDTH = 32
)(
    input  wire [ADDR_WIDTH-1:0] addr,
    input  wire [1:0]            axburst,
    input  wire [7:0]            axlen,
    output reg  [1:0]            resp,
    output reg                   addr_is_ram,
    output reg                   addr_is_fifo
);
    always @(*) begin
        addr_is_ram  = (addr >= `RAM_BASE) && (addr <= `RAM_END);
        addr_is_fifo = (addr == `FIFO_DATA_ADDR);

        if (addr_is_ram || addr_is_fifo) begin
            if (axburst == 2'b11) begin
                resp = `AXI_RESP_SLVERR; // reserved burst type
            end else begin
                resp = `AXI_RESP_OKAY;
            end
        end else begin
            resp = `AXI_RESP_DECERR;
        end
    end
endmodule
