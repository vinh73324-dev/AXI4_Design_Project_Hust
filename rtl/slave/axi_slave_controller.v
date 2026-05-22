`timescale 1ns/1ps
`include "axi_defs.vh"
`include "axi_memory_map.vh"

// Top-level simplified AXI4 slave: write FSM + read FSM + RAM model.
module axi_slave_controller #(
    parameter ID_WIDTH   = `AXI_ID_WIDTH,
    parameter ADDR_WIDTH = `AXI_ADDR_WIDTH,
    parameter DATA_WIDTH = `AXI_DATA_WIDTH,
    parameter STRB_WIDTH = DATA_WIDTH/8
)(
    input  wire                  ACLK,
    input  wire                  ARESETn,

    // Write address channel
    input  wire [ID_WIDTH-1:0]   AWID,
    input  wire [ADDR_WIDTH-1:0] AWADDR,
    input  wire [7:0]            AWLEN,
    input  wire [2:0]            AWSIZE,
    input  wire [1:0]            AWBURST,
    input  wire                  AWVALID,
    output wire                  AWREADY,

    // Write data channel
    input  wire [DATA_WIDTH-1:0] WDATA,
    input  wire [STRB_WIDTH-1:0] WSTRB,
    input  wire                  WLAST,
    input  wire                  WVALID,
    output wire                  WREADY,

    // Write response channel
    output wire [ID_WIDTH-1:0]   BID,
    output wire [1:0]            BRESP,
    output wire                  BVALID,
    input  wire                  BREADY,

    // Read address channel
    input  wire [ID_WIDTH-1:0]   ARID,
    input  wire [ADDR_WIDTH-1:0] ARADDR,
    input  wire [7:0]            ARLEN,
    input  wire [2:0]            ARSIZE,
    input  wire [1:0]            ARBURST,
    input  wire                  ARVALID,
    output wire                  ARREADY,

    // Read data channel
    output wire [ID_WIDTH-1:0]   RID,
    output wire [DATA_WIDTH-1:0] RDATA,
    output wire [1:0]            RRESP,
    output wire                  RLAST,
    output wire                  RVALID,
    input  wire                  RREADY
);
    wire                  mem_write_en;
    wire [ADDR_WIDTH-1:0] mem_write_addr;
    wire [DATA_WIDTH-1:0] mem_write_data;
    wire [STRB_WIDTH-1:0] mem_write_strb;

    wire [ADDR_WIDTH-1:0] mem_read_addr;
    wire [DATA_WIDTH-1:0] mem_read_data;

    axi_slave_write_fsm #(
        .ID_WIDTH(ID_WIDTH), .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH), .STRB_WIDTH(STRB_WIDTH)
    ) u_write_fsm (
        .clk(ACLK), .rst_n(ARESETn),
        .awid(AWID), .awaddr(AWADDR), .awlen(AWLEN), .awsize(AWSIZE), .awburst(AWBURST),
        .awvalid(AWVALID), .awready(AWREADY),
        .wdata(WDATA), .wstrb(WSTRB), .wlast(WLAST), .wvalid(WVALID), .wready(WREADY),
        .bid(BID), .bresp(BRESP), .bvalid(BVALID), .bready(BREADY),
        .mem_write_en(mem_write_en), .mem_write_addr(mem_write_addr),
        .mem_write_data(mem_write_data), .mem_write_strb(mem_write_strb)
    );

    axi_slave_read_fsm #(
        .ID_WIDTH(ID_WIDTH), .ADDR_WIDTH(ADDR_WIDTH), .DATA_WIDTH(DATA_WIDTH)
    ) u_read_fsm (
        .clk(ACLK), .rst_n(ARESETn),
        .arid(ARID), .araddr(ARADDR), .arlen(ARLEN), .arsize(ARSIZE), .arburst(ARBURST),
        .arvalid(ARVALID), .arready(ARREADY),
        .rid(RID), .rdata(RDATA), .rresp(RRESP), .rlast(RLAST), .rvalid(RVALID), .rready(RREADY),
        .mem_read_addr(mem_read_addr), .mem_read_data(mem_read_data)
    );

    memory_model #(
        .DATA_WIDTH(DATA_WIDTH), .ADDR_WIDTH(ADDR_WIDTH), .STRB_WIDTH(STRB_WIDTH),
        .MEM_BYTES(`RAM_SIZE_BYTES), .BASE_ADDR(`RAM_BASE)
    ) u_memory (
        .clk(ACLK), .rst_n(ARESETn),
        .write_en(mem_write_en), .write_addr(mem_write_addr),
        .write_data(mem_write_data), .write_strb(mem_write_strb),
        .read_addr(mem_read_addr), .read_data(mem_read_data)
    );
endmodule
