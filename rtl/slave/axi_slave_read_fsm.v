`timescale 1ns/1ps
`include "axi_defs.vh"

// Simplified AXI4 read slave FSM: AR -> R beats.
// Version fixed for old ModelSim/demo: data is presented one cycle after AR latch,
// so mem_read_addr is stable before RDATA is sampled.
module axi_slave_read_fsm #(
    parameter ID_WIDTH   = `AXI_ID_WIDTH,
    parameter ADDR_WIDTH = `AXI_ADDR_WIDTH,
    parameter DATA_WIDTH = `AXI_DATA_WIDTH
)(
    input  wire                  clk,
    input  wire                  rst_n,

    input  wire [ID_WIDTH-1:0]   arid,
    input  wire [ADDR_WIDTH-1:0] araddr,
    input  wire [7:0]            arlen,
    input  wire [2:0]            arsize,
    input  wire [1:0]            arburst,
    input  wire                  arvalid,
    output reg                   arready,

    output reg  [ID_WIDTH-1:0]   rid,
    output reg  [DATA_WIDTH-1:0] rdata,
    output reg  [1:0]            rresp,
    output reg                   rlast,
    output reg                   rvalid,
    input  wire                  rready,

    output wire [ADDR_WIDTH-1:0] mem_read_addr,
    input  wire [DATA_WIDTH-1:0] mem_read_data
);
    localparam S_IDLE = 2'd0;
    localparam S_PREP = 2'd1;
    localparam S_SEND = 2'd2;

    reg [1:0] state;

    reg [ID_WIDTH-1:0]   arid_reg;
    reg [ADDR_WIDTH-1:0] araddr_reg;
    reg [7:0]            arlen_reg;
    reg [2:0]            arsize_reg;
    reg [1:0]            arburst_reg;
    reg [1:0]            arresp_reg;
    reg [7:0]            beat_index;

    wire [ADDR_WIDTH-1:0] lower_boundary_unused;
    wire [ADDR_WIDTH-1:0] upper_boundary_unused;

    axi_address_generator #(.ADDR_WIDTH(ADDR_WIDTH)) u_read_addr_gen (
        .start_addr(araddr_reg),
        .axlen(arlen_reg),
        .axsize(arsize_reg),
        .axburst(arburst_reg),
        .beat_index(beat_index),
        .current_addr(mem_read_addr),
        .lower_boundary(lower_boundary_unused),
        .upper_boundary(upper_boundary_unused)
    );

    wire [1:0] resp_calc;
    wire addr_is_ram;
    wire addr_is_fifo;

    axi_response_logic #(.ADDR_WIDTH(ADDR_WIDTH)) u_resp_logic (
        .addr(araddr),
        .axburst(arburst),
        .axlen(arlen),
        .resp(resp_calc),
        .addr_is_ram(addr_is_ram),
        .addr_is_fifo(addr_is_fifo)
    );

    always @(*) begin
        arready = (state == S_IDLE);
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state       <= S_IDLE;
            arid_reg    <= {ID_WIDTH{1'b0}};
            araddr_reg  <= {ADDR_WIDTH{1'b0}};
            arlen_reg   <= 8'd0;
            arsize_reg  <= 3'd0;
            arburst_reg <= 2'd0;
            arresp_reg  <= `AXI_RESP_OKAY;
            beat_index  <= 8'd0;
            rid         <= {ID_WIDTH{1'b0}};
            rdata       <= {DATA_WIDTH{1'b0}};
            rresp       <= `AXI_RESP_OKAY;
            rlast       <= 1'b0;
            rvalid      <= 1'b0;
        end else begin
            case (state)
                S_IDLE: begin
                    rvalid <= 1'b0;
                    rlast  <= 1'b0;
                    beat_index <= 8'd0;
                    if (arvalid && arready) begin
                        arid_reg    <= arid;
                        araddr_reg  <= araddr;
                        arlen_reg   <= arlen;
                        arsize_reg  <= arsize;
                        arburst_reg <= arburst;
                        arresp_reg  <= resp_calc;
                        state       <= S_PREP;
                    end
                end

                // Let mem_read_addr settle from araddr_reg + beat_index,
                // then capture mem_read_data and present RVALID.
                S_PREP: begin
                    rid    <= arid_reg;
                    rdata  <= mem_read_data;
                    rresp  <= arresp_reg;
                    rlast  <= (beat_index == arlen_reg);
                    rvalid <= 1'b1;
                    state  <= S_SEND;
                end

                S_SEND: begin
                    if (rvalid && rready) begin
                        if (beat_index == arlen_reg) begin
                            rvalid <= 1'b0;
                            rlast  <= 1'b0;
                            state  <= S_IDLE;
                        end else begin
                            beat_index <= beat_index + 8'd1;
                            rvalid     <= 1'b0;
                            rlast      <= 1'b0;
                            state      <= S_PREP;
                        end
                    end
                end

                default: state <= S_IDLE;
            endcase
        end
    end
endmodule
