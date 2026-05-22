`timescale 1ns/1ps

// Calculate AXI WRAP burst lower and upper boundaries.
module axi_wrap_boundary #(
    parameter ADDR_WIDTH = 32
)(
    input  wire [ADDR_WIDTH-1:0] start_addr,
    input  wire [7:0]            axlen,     // beats - 1
    input  wire [2:0]            axsize,    // bytes per beat = 2^axsize
    output wire [ADDR_WIDTH-1:0] lower_boundary,
    output wire [ADDR_WIDTH-1:0] upper_boundary,
    output wire [ADDR_WIDTH-1:0] wrap_size_bytes
);
    wire [8:0] beats;
    assign beats = {1'b0, axlen} + 9'd1;

    // Valid AXI wrap bursts normally use 2, 4, 8, or 16 beats.
    // For this educational model, we calculate generally.
    assign wrap_size_bytes = beats << axsize;

    // Because valid WRAP sizes are powers of two, this masks lower bits.
    assign lower_boundary  = start_addr & ~(wrap_size_bytes - {{(ADDR_WIDTH-1){1'b0}}, 1'b1});
    assign upper_boundary  = lower_boundary + wrap_size_bytes;
endmodule
