//==================================
// Giải mã địa chỉ: RAM/FIFO/invalid
//==================================
`timescale 1ns/1ps
`include "../include/axi_memory_map.vh"

module address_decoder #(
    parameter ADDR_WIDTH = 32
) (
    input  wire [ADDR_WIDTH-1:0] addr_in,

    output reg                  sel_ram,
    output reg                  sel_fifo,
    output reg                  sel_error,
);

    always @(*) begin
        sel_ram     = 1'b0;
        sel_fifo    = 1'b0;
        sel_error   = 1'b0;
        if (addr_in >= `RAM_BASE_ADDR && addr_in <= `RAM_HIGH_ADDR) begin
            sel_ram = 1'b1;
        end else if (addr_in >= `FIFO_BASE_ADDR && addr_in <= `FIFO_HIGH_ADDR) begin
            sel_fifo = 1'b1;
        end else begin
            sel_error = 1'b1;
        end
    end
    
endmodule