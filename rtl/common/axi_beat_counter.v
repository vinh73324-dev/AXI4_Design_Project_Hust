`timescale 1ns/1ps


// Module: axi_beat_counter

// - Đếm beat hiện tại trong một burst.
// - AxLEN = số beat - 1.
// - last_beat = 1 khi beat_index == AxLEN.

module axi_beat_counter #(
    parameter LEN_WIDTH = 8
)(
    input  wire                 clk,
    input  wire                 rst_n,

    input  wire                 start,
    input  wire                 advance,
    input  wire [LEN_WIDTH-1:0] axlen,

    output reg  [LEN_WIDTH-1:0] beat_index,
    output wire                 first_beat,
    output wire                 last_beat,
    output reg                  active,
    output wire                 done_pulse
);

    assign first_beat = (beat_index == {LEN_WIDTH{1'b0}});
    assign last_beat  = active && (beat_index == axlen);
    assign done_pulse = advance && last_beat;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            beat_index <= {LEN_WIDTH{1'b0}};
            active     <= 1'b0;
        end else begin
            if (start) begin
                beat_index <= {LEN_WIDTH{1'b0}};
                active     <= 1'b1;
            end else if (advance && active) begin
                if (last_beat) begin
                    beat_index <= {LEN_WIDTH{1'b0}};
                    active     <= 1'b0;
                end else begin
                    beat_index <= beat_index + {{(LEN_WIDTH-1){1'b0}}, 1'b1};
                end
            end
        end
    end

endmodule
