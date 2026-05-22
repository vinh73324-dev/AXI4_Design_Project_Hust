`timescale 1ns/1ps
`include "axi_defs.vh"
`include "axi_memory_map.vh"

// Simple word-addressed RAM with byte-enable WSTRB support.
module memory_model #(
    parameter DATA_WIDTH = `AXI_DATA_WIDTH,
    parameter ADDR_WIDTH = `AXI_ADDR_WIDTH,
    parameter STRB_WIDTH = DATA_WIDTH/8,
    parameter MEM_BYTES  = `RAM_SIZE_BYTES,
    parameter BASE_ADDR  = `RAM_BASE
)(
    input  wire                  clk,
    input  wire                  rst_n,

    input  wire                  write_en,
    input  wire [ADDR_WIDTH-1:0] write_addr,
    input  wire [DATA_WIDTH-1:0] write_data,
    input  wire [STRB_WIDTH-1:0] write_strb,

    input  wire [ADDR_WIDTH-1:0] read_addr,
    output reg  [DATA_WIDTH-1:0] read_data
);
    localparam WORD_BYTES = DATA_WIDTH/8;
    localparam DEPTH      = MEM_BYTES / WORD_BYTES;

    reg [DATA_WIDTH-1:0] mem [0:DEPTH-1];

    wire [ADDR_WIDTH-1:0] write_offset = write_addr - BASE_ADDR;
    wire [ADDR_WIDTH-1:0] read_offset  = read_addr  - BASE_ADDR;
    wire [$clog2(DEPTH)-1:0] write_index = write_offset[ADDR_WIDTH-1:$clog2(WORD_BYTES)];
    wire [$clog2(DEPTH)-1:0] read_index  = read_offset [ADDR_WIDTH-1:$clog2(WORD_BYTES)];

    wire write_in_range = (write_addr >= BASE_ADDR) && (write_addr < BASE_ADDR + MEM_BYTES);
    wire read_in_range  = (read_addr  >= BASE_ADDR) && (read_addr  < BASE_ADDR + MEM_BYTES);

    wire [DATA_WIDTH-1:0] merged_data;

    axi_wstrb_apply #(
        .DATA_WIDTH(DATA_WIDTH),
        .STRB_WIDTH(STRB_WIDTH)
    ) u_wstrb_apply (
        .old_data(mem[write_index]),
        .new_data(write_data),
        .wstrb(write_strb),
        .merged_data(merged_data)
    );

    integer i;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (i = 0; i < DEPTH; i = i + 1) begin
                mem[i] <= {DATA_WIDTH{1'b0}};
            end
        end else begin
            if (write_en && write_in_range) begin
                mem[write_index] <= merged_data;
            end
        end
    end

    always @(*) begin
        if (read_in_range) begin
            read_data = mem[read_index];
        end else begin
            read_data = {DATA_WIDTH{1'b0}};
        end
    end
endmodule
