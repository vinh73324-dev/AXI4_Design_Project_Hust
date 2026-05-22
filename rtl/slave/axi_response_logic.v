`timescale 1ns/1ps
`include "axi_defs.vh"
`include "axi_memory_map.vh"

// Top-level simplified AXI4 slave without transaction ID.
// Contains write FSM + read FSM + RAM model.
module axi_slave_controller #(
    parameter ADDR_WIDTH  = `AXI_ADDR_WIDTH,
    parameter DATA_WIDTH  = `AXI_DATA_WIDTH,
    parameter STRB_WIDTH  = `AXI_STRB_WIDTH,
    parameter LEN_WIDTH   = `AXI_LEN_WIDTH,
    parameter SIZE_WIDTH  = `AXI_SIZE_WIDTH,
    parameter BURST_WIDTH = `AXI_BURST_WIDTH,
    parameter RESP_WIDTH  = `AXI_RESP_WIDTH
)(
    input  wire                   ACLK,
    input  wire                   ARESETn,

    // Write address channel
    input  wire [ADDR_WIDTH-1:0]  AWADDR,
    input  wire [LEN_WIDTH-1:0]   AWLEN,
    input  wire [SIZE_WIDTH-1:0]  AWSIZE,
    input  wire [BURST_WIDTH-1:0] AWBURST,
    input  wire                   AWVALID,
    output wire                   AWREADY,

    // Write data channel
    input  wire [DATA_WIDTH-1:0]  WDATA,
    input  wire [STRB_WIDTH-1:0]  WSTRB,
    input  wire                   WLAST,
    input  wire                   WVALID,
    output wire                   WREADY,

    // Write response channel
    output wire [RESP_WIDTH-1:0]  BRESP,
    output wire                   BVALID,
    input  wire                   BREADY,

    // Read address channel
    input  wire [ADDR_WIDTH-1:0]  ARADDR,
    input  wire [LEN_WIDTH-1:0]   ARLEN,
    input  wire [SIZE_WIDTH-1:0]  ARSIZE,
    input  wire [BURST_WIDTH-1:0] ARBURST,
    input  wire                   ARVALID,
    output wire                   ARREADY,

    // Read data channel
    output wire [DATA_WIDTH-1:0]  RDATA,
    output wire [RESP_WIDTH-1:0]  RRESP,
    output wire                   RLAST,
    output wire                   RVALID,
    input  wire                   RREADY
);
    wire                   mem_write_en;
    wire [ADDR_WIDTH-1:0]  mem_write_addr;
    wire [DATA_WIDTH-1:0]  mem_write_data;
    wire [STRB_WIDTH-1:0]  mem_write_strb;

    wire [ADDR_WIDTH-1:0]  mem_read_addr;
    wire [DATA_WIDTH-1:0]  mem_read_data;

    axi_slave_write_fsm #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH),
        .STRB_WIDTH(STRB_WIDTH),
        .LEN_WIDTH(LEN_WIDTH),
        .SIZE_WIDTH(SIZE_WIDTH),
        .BURST_WIDTH(BURST_WIDTH),
        .RESP_WIDTH(RESP_WIDTH)
    ) u_write_fsm (
        .clk(ACLK),
        .rst_n(ARESETn),

        .awaddr(AWADDR),
        .awlen(AWLEN),
        .awsize(AWSIZE),
        .awburst(AWBURST),
        .awvalid(AWVALID),
        .awready(AWREADY),

        .wdata(WDATA),
        .wstrb(WSTRB),
        .wlast(WLAST),
        .wvalid(WVALID),
        .wready(WREADY),

        .bresp(BRESP),
        .bvalid(BVALID),
        .bready(BREADY),

        .mem_write_en(mem_write_en),
        .mem_write_addr(mem_write_addr),
        .mem_write_data(mem_write_data),
        .mem_write_strb(mem_write_strb)
    );

    axi_slave_read_fsm #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH),
        .LEN_WIDTH(LEN_WIDTH),
        .SIZE_WIDTH(SIZE_WIDTH),
        .BURST_WIDTH(BURST_WIDTH),
        .RESP_WIDTH(RESP_WIDTH)
    ) u_read_fsm (
        .clk(ACLK),
        .rst_n(ARESETn),

        .araddr(ARADDR),
        .arlen(ARLEN),
        .arsize(ARSIZE),
        .arburst(ARBURST),
        .arvalid(ARVALID),
        .arready(ARREADY),

        .rdata(RDATA),
        .rresp(RRESP),
        .rlast(RLAST),
        .rvalid(RVALID),
        .rready(RREADY),

        .mem_read_addr(mem_read_addr),
        .mem_read_data(mem_read_data)
    );

    memory_model #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH),
        .STRB_WIDTH(STRB_WIDTH),
        .MEM_BYTES(`RAM_SIZE_BYTES),
        .BASE_ADDR(`RAM_BASE)
    ) u_memory (
        .clk(ACLK),
        .rst_n(ARESETn),

        .write_en(mem_write_en),
        .write_addr(mem_write_addr),
        .write_data(mem_write_data),
        .write_strb(mem_write_strb),

        .read_addr(mem_read_addr),
        .read_data(mem_read_data)
    );
endmodule
