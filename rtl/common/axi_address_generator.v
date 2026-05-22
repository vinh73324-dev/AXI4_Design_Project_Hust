`timescale 1ns/1ps
`include "axi_defs.vh"

// Generate the byte address for each beat of FIXED/INCR/WRAP bursts.
module axi_address_generator #(
    parameter ADDR_WIDTH = `ADDR_WIDTH,
    parameter LEN_WIDTH = 8,
    parameter SIZE_WIDTH = 3,
)(
    input  wire [ADDR_WIDTH-1:0] start_addr,
    input  wire [7:0]            axlen,
    input  wire [2:0]            axsize,
    input  wire [1:0]            axburst,
    input  wire [7:0]            beat_index,
    output reg  [ADDR_WIDTH-1:0] current_addr,
    output wire [ADDR_WIDTH-1:0] lower_boundary,
    output wire [ADDR_WIDTH-1:0] upper_boundary
);
    wire [ADDR_WIDTH-1:0] bytes_per_beat;
    wire [ADDR_WIDTH-1:0] incr_addr;
    wire [ADDR_WIDTH-1:0] wrap_size_bytes;
    wire [ADDR_WIDTH-1:0] wrap_offset;

    assign bytes_per_beat = {{(ADDR_WIDTH-1){1'b0}}, 1'b1} << axsize;
    assign incr_addr      = start_addr + (beat_index * bytes_per_beat);

    axi_wrap_boundary #(.ADDR_WIDTH(ADDR_WIDTH)) u_wrap_boundary (
        .start_addr(start_addr),
        .axlen(axlen),
        .axsize(axsize),
        .lower_boundary(lower_boundary),
        .upper_boundary(upper_boundary),
        .wrap_size_bytes(wrap_size_bytes)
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
