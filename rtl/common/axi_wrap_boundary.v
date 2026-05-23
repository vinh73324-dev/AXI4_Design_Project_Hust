`timescale 1ns/1ps
`include "axi_memory_map.vh"


// Module: axi_wrap_boundary

// - Tính lower_boundary và upper_boundary cho WRAP burst.
// - wrap_size_bytes = (AxLEN + 1) * (2 ^ AxSIZE).

module axi_wrap_boundary #(
    parameter ADDR_WIDTH = `ADDR_WIDTH,
    parameter LEN_WIDTH  = 8,
    parameter SIZE_WIDTH = 3
)(
    input  wire [ADDR_WIDTH-1:0] start_addr,
    input  wire [LEN_WIDTH-1:0]  axlen,
    input  wire [SIZE_WIDTH-1:0] axsize,

    output wire [ADDR_WIDTH-1:0] lower_boundary,
    output wire [ADDR_WIDTH-1:0] upper_boundary,
    output wire [ADDR_WIDTH-1:0] wrap_size_bytes
);

    wire [LEN_WIDTH:0] beats;

    assign beats = {1'b0, axlen} + {{LEN_WIDTH{1'b0}}, 1'b1};

    // Số byte trong vùng wrap.
    assign wrap_size_bytes = beats << axsize;

    // Với WRAP hợp lệ, wrap_size_bytes là lũy thừa của 2.
    // Mask này tương đương floor(start_addr / wrap_size) * wrap_size.
    assign lower_boundary = start_addr & ~(wrap_size_bytes - {{(ADDR_WIDTH-1){1'b0}}, 1'b1});
    assign upper_boundary = lower_boundary + wrap_size_bytes;

endmodule
