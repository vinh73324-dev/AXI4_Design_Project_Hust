`timescale 1ns/1ps
`include "axi_defs.vh"
`include "axi_memory_map.vh"

// Module: axi_address_generator

// - Sinh địa chỉ byte cho từng beat của burst.
// - Hỗ trợ FIXED, INCR, WRAP.

module axi_address_generator #(
    parameter ADDR_WIDTH  = `ADDR_WIDTH,
    parameter LEN_WIDTH   = 8,
    parameter SIZE_WIDTH  = 3,
    parameter BURST_WIDTH = 2
)(
    input  wire [ADDR_WIDTH-1:0]  start_addr,
    input  wire [LEN_WIDTH-1:0]   axlen,
    input  wire [SIZE_WIDTH-1:0]  axsize,
    input  wire [BURST_WIDTH-1:0] axburst,
    input  wire [LEN_WIDTH-1:0]   beat_index,

    output reg  [ADDR_WIDTH-1:0]  current_addr,
    output wire [ADDR_WIDTH-1:0]  lower_boundary,
    output wire [ADDR_WIDTH-1:0]  upper_boundary
);

    wire [ADDR_WIDTH-1:0] bytes_per_beat;
    wire [ADDR_WIDTH-1:0] incr_addr;
    wire [ADDR_WIDTH-1:0] wrap_size_bytes;
    wire [ADDR_WIDTH-1:0] wrap_offset;

    assign bytes_per_beat = {{(ADDR_WIDTH-1){1'b0}}, 1'b1} << axsize;
    assign incr_addr      = start_addr + (beat_index * bytes_per_beat);

    axi_wrap_boundary #(
        .ADDR_WIDTH (ADDR_WIDTH),
        .LEN_WIDTH  (LEN_WIDTH),
        .SIZE_WIDTH (SIZE_WIDTH)
    ) u_wrap_boundary (
        .start_addr      (start_addr),
        .axlen           (axlen),
        .axsize          (axsize),
        .lower_boundary  (lower_boundary),
        .upper_boundary  (upper_boundary),
        .wrap_size_bytes (wrap_size_bytes)
    );

    assign wrap_offset = (incr_addr - lower_boundary) % wrap_size_bytes;

    always @(*) begin
        case (axburst)
            `AXI_BURST_FIXED: current_addr = start_addr;
            `AXI_BURST_INCR : current_addr = incr_addr;
            `AXI_BURST_WRAP : current_addr = lower_boundary + wrap_offset;
            default         : current_addr = incr_addr;
        endcase
    end

endmodule
