`timescale 1ns/1ps

// Apply WSTRB byte-enable: each WSTRB bit selects one byte from new_data.
module axi_wstrb_apply #(
    parameter DATA_WIDTH = 32,
    parameter STRB_WIDTH = DATA_WIDTH/8
)(
    input  wire [DATA_WIDTH-1:0] old_data,
    input  wire [DATA_WIDTH-1:0] new_data,
    input  wire [STRB_WIDTH-1:0] wstrb,
    output reg  [DATA_WIDTH-1:0] merged_data
);
    integer i;

    always @(*) begin
        merged_data = old_data;
        for (i = 0; i < STRB_WIDTH; i = i + 1) begin
            if (wstrb[i]) begin
                merged_data[i*8 +: 8] = new_data[i*8 +: 8];
            end
        end
    end
endmodule
