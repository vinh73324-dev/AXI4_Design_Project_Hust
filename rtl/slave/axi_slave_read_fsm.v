`timescale 1ns/1ps
`include "axi_defs.vh"
`include "axi_memory_map.vh"


// Module: axi_slave_read_fsm
// - Flow: AR handshake -> chuẩn bị địa chỉ -> R beats.

module axi_slave_read_fsm #(
    parameter ADDR_WIDTH  = `ADDR_WIDTH,
    parameter DATA_WIDTH  = 32,
    parameter LEN_WIDTH   = 8,
    parameter SIZE_WIDTH  = 3,
    parameter BURST_WIDTH = 2,
    parameter RESP_WIDTH  = 2
)(
    input  wire                   clk,
    input  wire                   rst_n,

    // Read Address Channel
    input  wire [ADDR_WIDTH-1:0]  araddr,
    input  wire [LEN_WIDTH-1:0]   arlen,
    input  wire [SIZE_WIDTH-1:0]  arsize,
    input  wire [BURST_WIDTH-1:0] arburst,
    input  wire                   arvalid,
    output reg                    arready,

    // Read Data Channel
    output reg  [DATA_WIDTH-1:0]  rdata,
    output reg  [RESP_WIDTH-1:0]  rresp,
    output reg                    rlast,
    output reg                    rvalid,
    input  wire                   rready,

    // Memory Interface
    output wire [ADDR_WIDTH-1:0]  mem_read_addr,
    input  wire [DATA_WIDTH-1:0]  mem_read_data
);

    localparam S_IDLE = 2'd0;
    localparam S_PREP = 2'd1;
    localparam S_SEND = 2'd2;

    reg [1:0] state;

    reg [ADDR_WIDTH-1:0]  araddr_reg;
    reg [LEN_WIDTH-1:0]   arlen_reg;
    reg [SIZE_WIDTH-1:0]  arsize_reg;
    reg [BURST_WIDTH-1:0] arburst_reg;
    reg [RESP_WIDTH-1:0]  arresp_reg;
    reg [LEN_WIDTH-1:0]   beat_index;

    wire [ADDR_WIDTH-1:0] lower_boundary_unused;
    wire [ADDR_WIDTH-1:0] upper_boundary_unused;

    wire [RESP_WIDTH-1:0] resp_calc;
    wire                  addr_is_ram;
    wire                  addr_is_fifo;

    axi_address_generator #(
        .ADDR_WIDTH  (ADDR_WIDTH),
        .LEN_WIDTH   (LEN_WIDTH),
        .SIZE_WIDTH  (SIZE_WIDTH),
        .BURST_WIDTH (BURST_WIDTH)
    ) u_read_addr_gen (
        .start_addr     (araddr_reg),
        .axlen          (arlen_reg),
        .axsize         (arsize_reg),
        .axburst        (arburst_reg),
        .beat_index     (beat_index),
        .current_addr   (mem_read_addr),
        .lower_boundary (lower_boundary_unused),
        .upper_boundary (upper_boundary_unused)
    );

    axi_response_logic #(
        .ADDR_WIDTH  (ADDR_WIDTH),
        .BURST_WIDTH (BURST_WIDTH),
        .LEN_WIDTH   (LEN_WIDTH),
        .RESP_WIDTH  (RESP_WIDTH)
    ) u_resp_logic (
        .addr         (araddr),
        .axburst      (arburst),
        .axlen        (arlen),
        .resp         (resp_calc),
        .addr_is_ram  (addr_is_ram),
        .addr_is_fifo (addr_is_fifo)
    );

    always @(*) begin
        arready = (state == S_IDLE);
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state       <= S_IDLE;
            araddr_reg  <= {ADDR_WIDTH{1'b0}};
            arlen_reg   <= {LEN_WIDTH{1'b0}};
            arsize_reg  <= {SIZE_WIDTH{1'b0}};
            arburst_reg <= {BURST_WIDTH{1'b0}};
            arresp_reg  <= `AXI_RESP_OKAY;
            beat_index  <= {LEN_WIDTH{1'b0}};
            rdata       <= {DATA_WIDTH{1'b0}};
            rresp       <= `AXI_RESP_OKAY;
            rlast       <= 1'b0;
            rvalid      <= 1'b0;
        end else begin
            case (state)

                S_IDLE: begin
                    rvalid     <= 1'b0;
                    rlast      <= 1'b0;
                    beat_index <= {LEN_WIDTH{1'b0}};

                    if (arvalid && arready) begin
                        araddr_reg  <= araddr;
                        arlen_reg   <= arlen;
                        arsize_reg  <= arsize;
                        arburst_reg <= arburst;
                        arresp_reg  <= resp_calc;
                        state       <= S_PREP;
                    end
                end

                S_PREP: begin
                    if (arresp_reg == `AXI_RESP_OKAY) begin
                        rdata <= mem_read_data;
                    end else begin
                        rdata <= {DATA_WIDTH{1'b0}};
                    end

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
                            beat_index <= beat_index + {{(LEN_WIDTH-1){1'b0}}, 1'b1};
                            rvalid     <= 1'b0;
                            rlast      <= 1'b0;
                            state      <= S_PREP;
                        end
                    end
                end

                default: begin
                    state <= S_IDLE;
                end

            endcase
        end
    end

endmodule
