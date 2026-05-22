`timescale 1ns/1ps
`include "axi_defs.vh"

// Simplified AXI4 write slave FSM: AW -> W beats -> B response.
module axi_slave_write_fsm #(
    parameter ID_WIDTH   = `AXI_ID_WIDTH,
    parameter ADDR_WIDTH = `AXI_ADDR_WIDTH,
    parameter DATA_WIDTH = `AXI_DATA_WIDTH,
    parameter STRB_WIDTH = DATA_WIDTH/8
)(
    input  wire                  clk,
    input  wire                  rst_n,

    input  wire [ID_WIDTH-1:0]   awid,
    input  wire [ADDR_WIDTH-1:0] awaddr,
    input  wire [7:0]            awlen,
    input  wire [2:0]            awsize,
    input  wire [1:0]            awburst,
    input  wire                  awvalid,
    output reg                   awready,

    input  wire [DATA_WIDTH-1:0] wdata,
    input  wire [STRB_WIDTH-1:0] wstrb,
    input  wire                  wlast,
    input  wire                  wvalid,
    output reg                   wready,

    output reg  [ID_WIDTH-1:0]   bid,
    output reg  [1:0]            bresp,
    output reg                   bvalid,
    input  wire                  bready,

    output reg                   mem_write_en,
    output wire [ADDR_WIDTH-1:0] mem_write_addr,
    output reg  [DATA_WIDTH-1:0] mem_write_data,
    output reg  [STRB_WIDTH-1:0] mem_write_strb
);
    localparam S_IDLE  = 2'd0;
    localparam S_WRITE = 2'd1;
    localparam S_RESP  = 2'd2;

    reg [1:0] state;

    reg [ID_WIDTH-1:0]   awid_reg;
    reg [ADDR_WIDTH-1:0] awaddr_reg;
    reg [7:0]            awlen_reg;
    reg [2:0]            awsize_reg;
    reg [1:0]            awburst_reg;
    reg [1:0]            awresp_reg;

    wire [7:0] beat_index;
    wire       last_beat;
    wire       counter_active;
    wire       start_counter;
    wire       advance_counter;
    wire [ADDR_WIDTH-1:0] lower_boundary_unused;
    wire [ADDR_WIDTH-1:0] upper_boundary_unused;

    assign start_counter   = awvalid && awready;
    assign advance_counter = wvalid && wready;

    axi_beat_counter #(.LEN_WIDTH(8)) u_write_counter (
        .clk(clk),
        .rst_n(rst_n),
        .start(start_counter),
        .advance(advance_counter),
        .axlen(awlen_reg),
        .beat_index(beat_index),
        .first_beat(),
        .last_beat(last_beat),
        .active(counter_active),
        .done_pulse()
    );

    axi_address_generator #(.ADDR_WIDTH(ADDR_WIDTH)) u_write_addr_gen (
        .start_addr(awaddr_reg),
        .axlen(awlen_reg),
        .axsize(awsize_reg),
        .axburst(awburst_reg),
        .beat_index(beat_index),
        .current_addr(mem_write_addr),
        .lower_boundary(lower_boundary_unused),
        .upper_boundary(upper_boundary_unused)
    );

    wire [1:0] resp_calc;
    wire addr_is_ram;
    wire addr_is_fifo;

    axi_response_logic #(.ADDR_WIDTH(ADDR_WIDTH)) u_resp_logic (
        .addr(awaddr),
        .axburst(awburst),
        .axlen(awlen),
        .resp(resp_calc),
        .addr_is_ram(addr_is_ram),
        .addr_is_fifo(addr_is_fifo)
    );

    always @(*) begin
        awready      = (state == S_IDLE);
        wready       = (state == S_WRITE);
        mem_write_en = (state == S_WRITE) && wvalid && wready && (awresp_reg == `AXI_RESP_OKAY);
        mem_write_data = wdata;
        mem_write_strb = wstrb;
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state       <= S_IDLE;
            awid_reg    <= {ID_WIDTH{1'b0}};
            awaddr_reg  <= {ADDR_WIDTH{1'b0}};
            awlen_reg   <= 8'd0;
            awsize_reg  <= 3'd0;
            awburst_reg <= 2'd0;
            awresp_reg  <= `AXI_RESP_OKAY;
            bid         <= {ID_WIDTH{1'b0}};
            bresp       <= `AXI_RESP_OKAY;
            bvalid      <= 1'b0;
        end else begin
            case (state)
                S_IDLE: begin
                    bvalid <= 1'b0;
                    if (awvalid && awready) begin
                        awid_reg    <= awid;
                        awaddr_reg  <= awaddr;
                        awlen_reg   <= awlen;
                        awsize_reg  <= awsize;
                        awburst_reg <= awburst;
                        awresp_reg  <= resp_calc;
                        state       <= S_WRITE;
                    end
                end

                S_WRITE: begin
                    if (wvalid && wready) begin
                        // End on expected last beat. WLAST mismatch becomes SLVERR.
                        if (last_beat) begin
                            bid    <= awid_reg;
                            bresp  <= (wlast) ? awresp_reg : `AXI_RESP_SLVERR;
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

                default: state <= S_IDLE;
            endcase
        end
    end
endmodule
