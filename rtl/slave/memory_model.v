`timescale 1ns/1ps
`include "axi_memory_map.vh"


// Module: memory_model

// - Mô hình hành vi bộ nhớ RAM.
// - Hỗ trợ ghi một phần dùng WSTRB.


module memory_model #(
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = `ADDR_WIDTH,
    parameter STRB_WIDTH = DATA_WIDTH / 8,
    parameter BASE_ADDR  = `RAM_BASE_ADDR,
    parameter HIGH_ADDR  = `RAM_HIGH_ADDR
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

    function integer clog2;
        input integer value;
        integer tmp;
        begin
            tmp = value - 1;
            clog2 = 0;
            while (tmp > 0) begin
                tmp = tmp >> 1;
                clog2 = clog2 + 1;
            end
        end
    endfunction

    localparam WORD_BYTES  = DATA_WIDTH / 8;
    localparam MEM_BYTES   = HIGH_ADDR - BASE_ADDR + 1;
    localparam DEPTH       = MEM_BYTES / WORD_BYTES;
    localparam BYTE_SHIFT  = (WORD_BYTES <= 1) ? 0 : clog2(WORD_BYTES);
    localparam INDEX_WIDTH = (DEPTH <= 1) ? 1 : clog2(DEPTH);

    reg [DATA_WIDTH-1:0] mem [0:DEPTH-1];

    wire write_in_range;
    wire read_in_range;

    wire [ADDR_WIDTH-1:0] write_offset;
    wire [ADDR_WIDTH-1:0] read_offset;

    wire [ADDR_WIDTH-1:0] write_index_full;
    wire [ADDR_WIDTH-1:0] read_index_full;

    wire [INDEX_WIDTH-1:0] write_index;
    wire [INDEX_WIDTH-1:0] read_index;

    wire [DATA_WIDTH-1:0] merged_data;

    assign write_in_range = (write_addr >= BASE_ADDR) && (write_addr <= HIGH_ADDR);
    assign read_in_range  = (read_addr  >= BASE_ADDR) && (read_addr  <= HIGH_ADDR);

    assign write_offset = write_addr - BASE_ADDR;
    assign read_offset  = read_addr  - BASE_ADDR;

    assign write_index_full = write_offset >> BYTE_SHIFT;
    assign read_index_full  = read_offset  >> BYTE_SHIFT;

    assign write_index = write_index_full[INDEX_WIDTH-1:0];
    assign read_index  = read_index_full[INDEX_WIDTH-1:0];

    axi_wstrb_apply #(
        .DATA_WIDTH (DATA_WIDTH),
        .STRB_WIDTH (STRB_WIDTH)
    ) u_wstrb_apply (
        .old_data    (mem[write_index]),
        .new_data    (write_data),
        .wstrb       (write_strb),
        .merged_data (merged_data)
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
