//============================================================================
// File       : tb_master_lite.v
// Description: Unit-level testbench — directly instantiates master write,
//              master read, slave controller, and memory model (no system top).
//              Focused tests: basic handshake, byte strobes, back-to-back ops.
//============================================================================

`timescale 1ns / 1ps
`include "axi4_defines.vh"

module tb_master_lite;

    // ---- Clock & Reset ----
    reg ACLK;
    reg ARESETn;

    // ---- Master Write User Interface ----
    reg         mw_cmd_valid;
    wire        mw_cmd_ready;
    reg  [31:0] mw_cmd_addr;
    reg  [7:0]  mw_cmd_len;
    reg  [2:0]  mw_cmd_size;
    reg  [1:0]  mw_cmd_burst;
    reg         mw_wdata_valid;
    wire        mw_wdata_ready;
    reg  [31:0] mw_wdata;
    reg  [3:0]  mw_wstrb;
    wire        mw_cmd_done;
    wire [1:0]  mw_cmd_bresp;

    // ---- Master Read User Interface ----
    reg         mr_cmd_valid;
    wire        mr_cmd_ready;
    reg  [31:0] mr_cmd_addr;
    reg  [7:0]  mr_cmd_len;
    reg  [2:0]  mr_cmd_size;
    reg  [1:0]  mr_cmd_burst;
    wire        mr_rdata_valid;
    wire [31:0] mr_rdata;
    wire [1:0]  mr_rdata_resp;
    wire        mr_rdata_last;
    wire        mr_cmd_done;

    // ---- AXI4 Bus Wires ----
    wire        AWVALID, AWREADY;
    wire [31:0] AWADDR;
    wire [7:0]  AWLEN;
    wire [2:0]  AWSIZE;
    wire [1:0]  AWBURST;
    wire        WVALID, WREADY;
    wire [31:0] WDATA;
    wire [3:0]  WSTRB;
    wire        WLAST;
    wire        BVALID, BREADY;
    wire [1:0]  BRESP;
    wire        ARVALID, ARREADY;
    wire [31:0] ARADDR;
    wire [7:0]  ARLEN;
    wire [2:0]  ARSIZE;
    wire [1:0]  ARBURST;
    wire        RVALID, RREADY;
    wire [31:0] RDATA;
    wire [1:0]  RRESP;
    wire        RLAST;

    // ---- Memory Interface ----
    wire        mem_we;
    wire [9:0]  mem_waddr, mem_raddr;
    wire [31:0] mem_wdata, mem_rdata;
    wire [3:0]  mem_wstrb;

    // ---- Test Counters ----
    integer pass_count, fail_count;

    // ---- Read Capture ----
    reg [31:0] cap_data [0:255];
    integer    cap_idx;

    // ================================================================
    // Module Instantiations (direct wiring, no system top)
    // ================================================================
    axi_master_write u_mw (
        .ACLK(ACLK), .ARESETn(ARESETn),
        .cmd_valid(mw_cmd_valid), .cmd_ready(mw_cmd_ready),
        .cmd_addr(mw_cmd_addr), .cmd_len(mw_cmd_len),
        .cmd_size(mw_cmd_size), .cmd_burst(mw_cmd_burst),
        .wdata_valid(mw_wdata_valid), .wdata_ready(mw_wdata_ready),
        .wdata(mw_wdata), .wstrb(mw_wstrb),
        .cmd_done(mw_cmd_done), .cmd_bresp(mw_cmd_bresp),
        .AWVALID(AWVALID), .AWREADY(AWREADY),
        .AWADDR(AWADDR), .AWLEN(AWLEN), .AWSIZE(AWSIZE), .AWBURST(AWBURST),
        .WVALID(WVALID), .WREADY(WREADY),
        .WDATA(WDATA), .WSTRB(WSTRB), .WLAST(WLAST),
        .BVALID(BVALID), .BREADY(BREADY), .BRESP(BRESP)
    );

    axi_master_read u_mr (
        .ACLK(ACLK), .ARESETn(ARESETn),
        .cmd_valid(mr_cmd_valid), .cmd_ready(mr_cmd_ready),
        .cmd_addr(mr_cmd_addr), .cmd_len(mr_cmd_len),
        .cmd_size(mr_cmd_size), .cmd_burst(mr_cmd_burst),
        .rdata_valid(mr_rdata_valid), .rdata(mr_rdata),
        .rdata_resp(mr_rdata_resp), .rdata_last(mr_rdata_last),
        .cmd_done(mr_cmd_done),
        .ARVALID(ARVALID), .ARREADY(ARREADY),
        .ARADDR(ARADDR), .ARLEN(ARLEN), .ARSIZE(ARSIZE), .ARBURST(ARBURST),
        .RVALID(RVALID), .RREADY(RREADY),
        .RDATA(RDATA), .RRESP(RRESP), .RLAST(RLAST)
    );

    axi_slave_controller u_slv (
        .ACLK(ACLK), .ARESETn(ARESETn),
        .AWVALID(AWVALID), .AWREADY(AWREADY),
        .AWADDR(AWADDR), .AWLEN(AWLEN), .AWSIZE(AWSIZE), .AWBURST(AWBURST),
        .WVALID(WVALID), .WREADY(WREADY),
        .WDATA(WDATA), .WSTRB(WSTRB), .WLAST(WLAST),
        .BVALID(BVALID), .BREADY(BREADY), .BRESP(BRESP),
        .ARVALID(ARVALID), .ARREADY(ARREADY),
        .ARADDR(ARADDR), .ARLEN(ARLEN), .ARSIZE(ARSIZE), .ARBURST(ARBURST),
        .RVALID(RVALID), .RREADY(RREADY),
        .RDATA(RDATA), .RRESP(RRESP), .RLAST(RLAST),
        .mem_we(mem_we), .mem_waddr(mem_waddr),
        .mem_wdata(mem_wdata), .mem_wstrb(mem_wstrb),
        .mem_raddr(mem_raddr), .mem_rdata(mem_rdata)
    );

    memory_model u_mem (
        .clk(ACLK), .rst_n(ARESETn),
        .we(mem_we), .waddr(mem_waddr),
        .wdata(mem_wdata), .wstrb(mem_wstrb),
        .raddr(mem_raddr), .rdata(mem_rdata)
    );

    // ================================================================
    // Clock: 100 MHz
    // ================================================================
    initial ACLK = 0;
    always #5 ACLK = ~ACLK;

    // ---- Capture read data ----
    always @(posedge ACLK) begin
        if (mr_rdata_valid) begin
            cap_data[cap_idx] = mr_rdata;
            cap_idx = cap_idx + 1;
        end
    end

    // ================================================================
    // Reusable Tasks
    // ================================================================
    task do_reset;
    begin
        ARESETn = 0;
        mw_cmd_valid = 0; mw_wdata_valid = 0;
        mr_cmd_valid = 0;
        mw_cmd_addr = 0; mw_cmd_len = 0; mw_cmd_size = 0; mw_cmd_burst = 0;
        mw_wdata = 0; mw_wstrb = 0;
        mr_cmd_addr = 0; mr_cmd_len = 0; mr_cmd_size = 0; mr_cmd_burst = 0;
        repeat (4) @(posedge ACLK);
        ARESETn = 1;
        repeat (2) @(posedge ACLK);
    end
    endtask

    task write_word;
        input [31:0] addr;
        input [31:0] data;
        input [3:0]  strb;
    begin
        @(posedge ACLK); #1;
        mw_cmd_valid = 1;
        mw_cmd_addr  = addr;
        mw_cmd_len   = 8'd0;
        mw_cmd_size  = 3'b010;
        mw_cmd_burst = `AXI_BURST_INCR;
        @(posedge ACLK); #1;
        mw_cmd_valid = 0;
        wait (mw_wdata_ready);
        @(posedge ACLK); #1;
        mw_wdata_valid = 1;
        mw_wdata = data;
        mw_wstrb = strb;
        @(posedge ACLK); #1;
        mw_wdata_valid = 0;
        wait (mw_cmd_done);
        @(posedge ACLK); #1;
    end
    endtask

    task read_word;
        input [31:0] addr;
    begin
        cap_idx = 0;
        @(posedge ACLK); #1;
        mr_cmd_valid = 1;
        mr_cmd_addr  = addr;
        mr_cmd_len   = 8'd0;
        mr_cmd_size  = 3'b010;
        mr_cmd_burst = `AXI_BURST_INCR;
        @(posedge ACLK); #1;
        mr_cmd_valid = 0;
        wait (mr_cmd_done);
        @(posedge ACLK); #1;
    end
    endtask

    task check;
        input [31:0] actual;
        input [31:0] expected;
        input [255:0] msg;
    begin
        if (actual === expected) begin
            $display("  [PASS] %0s : 0x%08h", msg, actual);
            pass_count = pass_count + 1;
        end else begin
            $display("  [FAIL] %0s : exp 0x%08h, got 0x%08h", msg, expected, actual);
            fail_count = fail_count + 1;
        end
    end
    endtask

    // ================================================================
    // Main Test Sequence
    // ================================================================
    initial begin
        $dumpfile("build/tb_master_lite.vcd");
        $dumpvars(0, tb_master_lite);
        pass_count = 0;
        fail_count = 0;
        cap_idx = 0;

        $display("========================================");
        $display("  AXI4 Master Unit Testbench");
        $display("========================================");

        do_reset();

        // ---- Test 1: Basic single write & read ----
        $display("\n[Test 1] Basic single write & read");
        write_word(32'h0000_0000, 32'hAAAA_5555, 4'hF);
        read_word(32'h0000_0000);
        check(cap_data[0], 32'hAAAA_5555, "Basic W/R addr 0x00");

        // ---- Test 2: Multiple addresses ----
        $display("\n[Test 2] Multiple addresses");
        write_word(32'h0000_0004, 32'h1111_2222, 4'hF);
        write_word(32'h0000_0008, 32'h3333_4444, 4'hF);
        write_word(32'h0000_000C, 32'h5555_6666, 4'hF);
        read_word(32'h0000_0004);
        check(cap_data[0], 32'h1111_2222, "Addr 0x04");
        read_word(32'h0000_0008);
        check(cap_data[0], 32'h3333_4444, "Addr 0x08");
        read_word(32'h0000_000C);
        check(cap_data[0], 32'h5555_6666, "Addr 0x0C");

        // ---- Test 3: Byte strobe — write only low 2 bytes ----
        $display("\n[Test 3] Byte strobe (partial write)");
        write_word(32'h0000_0020, 32'hFFFF_FFFF, 4'hF);   // Fill with FF
        write_word(32'h0000_0020, 32'h0000_ABCD, 4'b0011); // Overwrite low 2 bytes only
        read_word(32'h0000_0020);
        check(cap_data[0], 32'hFFFF_ABCD, "WSTRB low 2 bytes");

        // ---- Test 4: Byte strobe — write only high byte ----
        $display("\n[Test 4] Byte strobe (high byte only)");
        write_word(32'h0000_0024, 32'h0000_0000, 4'hF);
        write_word(32'h0000_0024, 32'h42000000, 4'b1000);  // High byte = 0x42
        read_word(32'h0000_0024);
        check(cap_data[0], 32'h4200_0000, "WSTRB high byte");

        // ---- Test 5: Write response check ----
        $display("\n[Test 5] Write response = OKAY");
        write_word(32'h0000_0030, 32'h0000_0001, 4'hF);
        check({30'd0, mw_cmd_bresp}, 32'd0, "BRESP == OKAY");

        // ---- Test 6: Back-to-back writes ----
        $display("\n[Test 6] Back-to-back writes then reads");
        write_word(32'h0000_0040, 32'hBB00_0001, 4'hF);
        write_word(32'h0000_0044, 32'hBB00_0002, 4'hF);
        write_word(32'h0000_0048, 32'hBB00_0003, 4'hF);
        write_word(32'h0000_004C, 32'hBB00_0004, 4'hF);
        read_word(32'h0000_0040); check(cap_data[0], 32'hBB00_0001, "B2B [0]");
        read_word(32'h0000_0044); check(cap_data[0], 32'hBB00_0002, "B2B [1]");
        read_word(32'h0000_0048); check(cap_data[0], 32'hBB00_0003, "B2B [2]");
        read_word(32'h0000_004C); check(cap_data[0], 32'hBB00_0004, "B2B [3]");

        // ---- Report ----
        $display("\n========================================");
        $display("  RESULTS: %0d PASSED, %0d FAILED", pass_count, fail_count);
        $display("========================================");
        if (fail_count == 0) $display("  >>> ALL TESTS PASSED <<<");
        else                 $display("  >>> SOME TESTS FAILED <<<");
        $display("");
        #100;
        $finish;
    end

    initial begin
        #80000;
        $display("[TIMEOUT] Simulation exceeded 80us — aborting.");
        $finish;
    end

endmodule
