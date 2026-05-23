`timescale 1ns/1ps
`include "axi_defs.vh"
`include "axi_memory_map.vh"


// Module: axi_slave_write_fsm
// - Flow: AW handshake -> W beats -> B response.

module axi_slave_write_fsm #(
    parameter ADDR_WIDTH  = `ADDR_WIDTH,
    parameter DATA_WIDTH  = 32,
    parameter STRB_WIDTH  = DATA_WIDTH / 8,
    parameter LEN_WIDTH   = 8,
    parameter SIZE_WIDTH  = 3,
    parameter BURST_WIDTH = 2,
    parameter RESP_WIDTH  = 2
)(
    input  wire                   clk,
    input  wire                   rst_n,

    // Write Address Channel
    input  wire [ADDR_WIDTH-1:0]  awaddr,
    input  wire [LEN_WIDTH-1:0]   awlen,
    input  wire [SIZE_WIDTH-1:0]  awsize,
    input  wire [BURST_WIDTH-1:0] awburst,
    input  wire                   awvalid,
    output reg                    awready,

    // Write Data Channel
    input  wire [DATA_WIDTH-1:0]  wdata,
    input  wire [STRB_WIDTH-1:0]  wstrb,
    input  wire                   wlast,
    input  wire                   wvalid,
    output reg                    wready,

    // Write Response Channel
    output reg  [RESP_WIDTH-1:0]  bresp,
    output reg                    bvalid,
    input  wire                   bready,

    // Memory Interface
    output reg                    mem_write_en,
    output wire [ADDR_WIDTH-1:0]  mem_write_addr,
    output reg  [DATA_WIDTH-1:0]  mem_write_data,
    output reg  [STRB_WIDTH-1:0]  mem_write_strb
);

    localparam S_IDLE  = 2'd0;
    localparam S_WRITE = 2'd1;
    localparam S_RESP  = 2'd2;

    reg [1:0] state;

    reg [ADDR_WIDTH-1:0]  awaddr_reg;
    reg [LEN_WIDTH-1:0]   awlen_reg;
    reg [SIZE_WIDTH-1:0]  awsize_reg;
    reg [BURST_WIDTH-1:0] awburst_reg;
    reg [RESP_WIDTH-1:0]  awresp_reg;
    reg                   addr_is_ram_reg;

    wire [LEN_WIDTH-1:0]  beat_index;
    wire                  last_beat;
    wire                  start_counter;
    wire                  advance_counter;

    wire [ADDR_WIDTH-1:0] lower_boundary_unused;
    wire [ADDR_WIDTH-1:0] upper_boundary_unused;

    wire [RESP_WIDTH-1:0] resp_calc;
    wire                  addr_is_ram;
    wire                  addr_is_fifo;

    assign start_counter   = awvalid && awready;
    assign advance_counter = wvalid && wready;

    axi_beat_counter #(
        .LEN_WIDTH (LEN_WIDTH)
    ) u_write_counter (
        .clk        (clk),
        .rst_n      (rst_n),
        .start      (start_counter),
        .advance    (advance_counter),
        .axlen      (awlen_reg),
        .beat_index (beat_index),
        .first_beat (),
        .last_beat  (last_beat),
        .active     (),
        .done_pulse ()
    );

    axi_address_generator #(
        .ADDR_WIDTH  (ADDR_WIDTH),
        .LEN_WIDTH   (LEN_WIDTH),
        .SIZE_WIDTH  (SIZE_WIDTH),
        .BURST_WIDTH (BURST_WIDTH)
    ) u_write_addr_gen (
        .start_addr     (awaddr_reg),
        .axlen          (awlen_reg),
        .axsize         (awsize_reg),
        .axburst        (awburst_reg),
        .beat_index     (beat_index),
        .current_addr   (mem_write_addr),
        .lower_boundary (lower_boundary_unused),
        .upper_boundary (upper_boundary_unused)
    );

    axi_response_logic #(
        .ADDR_WIDTH  (ADDR_WIDTH),
        .BURST_WIDTH (BURST_WIDTH),
        .LEN_WIDTH   (LEN_WIDTH),
        .RESP_WIDTH  (RESP_WIDTH)
    ) u_resp_logic (
        .addr         (awaddr),
        .axburst      (awburst),
        .axlen        (awlen),
        .resp         (resp_calc),
        .addr_is_ram  (addr_is_ram),
        .addr_is_fifo (addr_is_fifo)
    );

    always @(*) begin
        awready        = (state == S_IDLE);
        wready         = (state == S_WRITE);

        mem_write_en   = (state == S_WRITE) &&
                         wvalid &&
                         wready &&
                         (awresp_reg == `AXI_RESP_OKAY) &&
                         addr_is_ram_reg;

        mem_write_data = wdata;
        mem_write_strb = wstrb;
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state           <= S_IDLE;
            awaddr_reg      <= {ADDR_WIDTH{1'b0}};
            awlen_reg       <= {LEN_WIDTH{1'b0}};
            awsize_reg      <= {SIZE_WIDTH{1'b0}};
            awburst_reg     <= {BURST_WIDTH{1'b0}};
            awresp_reg      <= `AXI_RESP_OKAY;
            addr_is_ram_reg <= 1'b0;
            bresp           <= `AXI_RESP_OKAY;
            bvalid          <= 1'b0;
        end else begin
            case (state)

                S_IDLE: begin
                    bvalid <= 1'b0;

                    if (awvalid && awready) begin
                        awaddr_reg      <= awaddr;
                        awlen_reg       <= awlen;
                        awsize_reg      <= awsize;
                        awburst_reg     <= awburst;
                        awresp_reg      <= resp_calc;
                        addr_is_ram_reg <= addr_is_ram;
                        state           <= S_WRITE;
                    end
                end

                S_WRITE: begin
                    if (wvalid && wready) begin
                        if (last_beat) begin
                            if (wlast) begin
                                bresp <= awresp_reg;
                            end else begin
                                bresp <= `AXI_RESP_SLVERR;
                            end

                            bvalid <= 1'b1;
                            state  <= S_RESP;
                        end
                    end
                end

                S_RESP: begin
                    if (bvalid && bready) begin
                        bvalid <= 1'b0;
                        state  <= S_IDLE;
                    end
                end

                default: begin
                    state <= S_IDLE;
                end

            endcase
        end
    end

endmodule
