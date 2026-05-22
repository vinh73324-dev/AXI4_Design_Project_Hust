`timescale 1ns/1ps
`include "axi_defs.vh"
`include "axi_memory_map.vh"


// Module: axi_slave_controller

// - Top-level AXI4 slave rút gọn.
// - Gồm write FSM + read FSM + RAM model.

module axi_slave_controller #(
    parameter ADDR_WIDTH  = `ADDR_WIDTH,
    parameter DATA_WIDTH  = 32,
    parameter STRB_WIDTH  = DATA_WIDTH / 8,
    parameter LEN_WIDTH   = 8,
    parameter SIZE_WIDTH  = 3,
    parameter BURST_WIDTH = 2,
    parameter RESP_WIDTH  = 2
)(
    input  wire                   ACLK,
    input  wire                   ARESETn,

    // Write Address Channel
    input  wire [ADDR_WIDTH-1:0]  AWADDR,
    input  wire [LEN_WIDTH-1:0]   AWLEN,
    input  wire [SIZE_WIDTH-1:0]  AWSIZE,
    input  wire [BURST_WIDTH-1:0] AWBURST,
    input  wire                   AWVALID,
    output wire                   AWREADY,

    // Write Data Channel
    input  wire [DATA_WIDTH-1:0]  WDATA,
    input  wire [STRB_WIDTH-1:0]  WSTRB,
    input  wire                   WLAST,
    input  wire                   WVALID,
    output wire                   WREADY,

    // Write Response Channel
    output wire [RESP_WIDTH-1:0]  BRESP,
    output wire                   BVALID,
    input  wire                   BREADY,

    // Read Address Channel
    input  wire [ADDR_WIDTH-1:0]  ARADDR,
    input  wire [LEN_WIDTH-1:0]   ARLEN,
    input  wire [SIZE_WIDTH-1:0]  ARSIZE,
    input  wire [BURST_WIDTH-1:0] ARBURST,
    input  wire                   ARVALID,
    output wire                   ARREADY,

    // Read Data Channel
    output wire [DATA_WIDTH-1:0]  RDATA,
    output wire [RESP_WIDTH-1:0]  RRESP,
    output wire                   RLAST,
    output wire                   RVALID,
    input  wire                   RREADY
);

    wire                  mem_write_en;
    wire [ADDR_WIDTH-1:0] mem_write_addr;
    wire [DATA_WIDTH-1:0] mem_write_data;
    wire [STRB_WIDTH-1:0] mem_write_strb;

    wire [ADDR_WIDTH-1:0] mem_read_addr;
    wire [DATA_WIDTH-1:0] mem_read_data;

    axi_slave_write_fsm #(
        .ADDR_WIDTH  (ADDR_WIDTH),
        .DATA_WIDTH  (DATA_WIDTH),
        .STRB_WIDTH  (STRB_WIDTH),
        .LEN_WIDTH   (LEN_WIDTH),
        .SIZE_WIDTH  (SIZE_WIDTH),
        .BURST_WIDTH (BURST_WIDTH),
        .RESP_WIDTH  (RESP_WIDTH)
    ) u_write_fsm (
        .clk            (ACLK),
        .rst_n          (ARESETn),

        .awaddr         (AWADDR),
        .awlen          (AWLEN),
        .awsize         (AWSIZE),
        .awburst        (AWBURST),
        .awvalid        (AWVALID),
        .awready        (AWREADY),

        .wdata          (WDATA),
        .wstrb          (WSTRB),
        .wlast          (WLAST),
        .wvalid         (WVALID),
        .wready         (WREADY),

        .bresp          (BRESP),
        .bvalid         (BVALID),
        .bready         (BREADY),

        .mem_write_en   (mem_write_en),
        .mem_write_addr (mem_write_addr),
        .mem_write_data (mem_write_data),
        .mem_write_strb (mem_write_strb)
    );

    axi_slave_read_fsm #(
        .ADDR_WIDTH  (ADDR_WIDTH),
        .DATA_WIDTH  (DATA_WIDTH),
        .LEN_WIDTH   (LEN_WIDTH),
        .SIZE_WIDTH  (SIZE_WIDTH),
        .BURST_WIDTH (BURST_WIDTH),
        .RESP_WIDTH  (RESP_WIDTH)
    ) u_read_fsm (
        .clk           (ACLK),
        .rst_n         (ARESETn),

        .araddr        (ARADDR),
        .arlen         (ARLEN),
        .arsize        (ARSIZE),
        .arburst       (ARBURST),
        .arvalid       (ARVALID),
        .arready       (ARREADY),

        .rdata         (RDATA),
        .rresp         (RRESP),
        .rlast         (RLAST),
        .rvalid        (RVALID),
        .rready        (RREADY),

        .mem_read_addr (mem_read_addr),
        .mem_read_data (mem_read_data)
    );

    memory_model #(
        .DATA_WIDTH (DATA_WIDTH),
        .ADDR_WIDTH (ADDR_WIDTH),
        .STRB_WIDTH (STRB_WIDTH),
        .BASE_ADDR  (`RAM_BASE_ADDR),
        .HIGH_ADDR  (`RAM_HIGH_ADDR)
    ) u_memory (
        .clk         (ACLK),
        .rst_n       (ARESETn),

        .write_en    (mem_write_en),
        .write_addr  (mem_write_addr),
        .write_data  (mem_write_data),
        .write_strb  (mem_write_strb),

        .read_addr   (mem_read_addr),
        .read_data   (mem_read_data)
    );

endmodule
