//============================================================================
// File       : tb_system_top.v
// Description: System-level testbench for AXI4-Full design.
//              Instantiates axi_system_top and runs self-checking tests
//              via the user-side command interface.
//============================================================================

`timescale 1ns / 1ps
`include "axi4_defines.vh"

module tb_system_top;

    // ---- Clock & Reset ----
    reg         ACLK;
    reg         ARESETn;

    // ---- Write Command Interface ----
    reg         wr_cmd_valid;
    wire        wr_cmd_ready;
    reg  [31:0] wr_cmd_addr;
    reg  [7:0]  wr_cmd_len;
    reg  [2:0]  wr_cmd_size;
    reg  [1:0]  wr_cmd_burst;

    // ---- Write Data Interface ----
    reg         wr_wdata_valid;
    wire        wr_wdata_ready;
    reg  [31:0] wr_wdata;
    reg  [3:0]  wr_wstrb;

    // ---- Write Status ----
    wire        wr_cmd_done;
    wire [1:0]  wr_cmd_bresp;

    // ---- Read Command Interface ----
    reg         rd_cmd_valid;
    wire        rd_cmd_ready;
    reg  [31:0] rd_cmd_addr;
    reg  [7:0]  rd_cmd_len;
    reg  [2:0]  rd_cmd_size;
    reg  [1:0]  rd_cmd_burst;

    // ---- Read Data Interface ----
    wire        rd_rdata_valid;
    wire [31:0] rd_rdata;
    wire [1:0]  rd_rdata_resp;
    wire        rd_rdata_last;
    wire        rd_cmd_done;

    // ---- Test Counters ----
    integer pass_count;
    integer fail_count;

    // ---- Captured read data (for burst reads) ----
    reg [31:0] captured_data [0:255];
    integer    capture_idx;

    // ================================================================
    // DUT Instantiation
    // ================================================================
    axi_system_top dut (
        .ACLK           (ACLK),
        .ARESETn        (ARESETn),
        .wr_cmd_valid   (wr_cmd_valid),
        .wr_cmd_ready   (wr_cmd_ready),
        .wr_cmd_addr    (wr_cmd_addr),
        .wr_cmd_len     (wr_cmd_len),
        .wr_cmd_size    (wr_cmd_size),
        .wr_cmd_burst   (wr_cmd_burst),
        .wr_wdata_valid (wr_wdata_valid),
        .wr_wdata_ready (wr_wdata_ready),
        .wr_wdata       (wr_wdata),
        .wr_wstrb       (wr_wstrb),
        .wr_cmd_done    (wr_cmd_done),
        .wr_cmd_bresp   (wr_cmd_bresp),
        .rd_cmd_valid   (rd_cmd_valid),
        .rd_cmd_ready   (rd_cmd_ready),
        .rd_cmd_addr    (rd_cmd_addr),
        .rd_cmd_len     (rd_cmd_len),
        .rd_cmd_size    (rd_cmd_size),
        .rd_cmd_burst   (rd_cmd_burst),
        .rd_rdata_valid (rd_rdata_valid),
        .rd_rdata       (rd_rdata),
        .rd_rdata_resp  (rd_rdata_resp),
        .rd_rdata_last  (rd_rdata_last),
        .rd_cmd_done    (rd_cmd_done)
    );

    // ================================================================
    // Clock Generation: 100 MHz (10ns period)
    // ================================================================
    initial ACLK = 0;
    always #5 ACLK = ~ACLK;

    // ================================================================
    // Capture read data beats in background
    // ================================================================
    always @(posedge ACLK) begin
        if (rd_rdata_valid) begin
            captured_data[capture_idx] = rd_rdata;
            capture_idx = capture_idx + 1;
        end
    end

    // ================================================================
    // TASK: Reset sequence
    // ================================================================
    task do_reset;
    begin
        ARESETn = 0;
        wr_cmd_valid  = 0;
        wr_wdata_valid = 0;
        rd_cmd_valid  = 0;
        wr_cmd_addr = 0; wr_cmd_len = 0; wr_cmd_size = 0; wr_cmd_burst = 0;
        wr_wdata = 0; wr_wstrb = 0;
        rd_cmd_addr = 0; rd_cmd_len = 0; rd_cmd_size = 0; rd_cmd_burst = 0;
        repeat (4) @(posedge ACLK);
        ARESETn = 1;
        repeat (2) @(posedge ACLK);
    end
    endtask

    // ================================================================
    // TASK: Single-beat write (INCR, 4-byte)
    // ================================================================
    task write_single;
        input [31:0] addr;
        input [31:0] data;
    begin
        // Issue command
        @(posedge ACLK); #1;
        wr_cmd_valid = 1;
        wr_cmd_addr  = addr;
        wr_cmd_len   = 8'd0;       // 1 beat
        wr_cmd_size  = 3'b010;     // 4 bytes
        wr_cmd_burst = `AXI_BURST_INCR;
        @(posedge ACLK); #1;
        wr_cmd_valid = 0;

        // Provide write data
        wait (wr_wdata_ready);
        @(posedge ACLK); #1;
        wr_wdata_valid = 1;
        wr_wdata = data;
        wr_wstrb = 4'hF;
        @(posedge ACLK); #1;
        wr_wdata_valid = 0;

        // Wait for completion
        wait (wr_cmd_done);
        @(posedge ACLK); #1;
    end
    endtask

    // ================================================================
    // TASK: Burst write (INCR, 4-byte)
    // ================================================================
    task write_burst;
        input [31:0] addr;
        input [7:0]  len;          // AWLEN encoding (beats = len+1)
        input [31:0] start_data;   // First beat data, increments each beat
        integer i;
    begin
        // Issue command
        @(posedge ACLK); #1;
        wr_cmd_valid = 1;
        wr_cmd_addr  = addr;
        wr_cmd_len   = len;
        wr_cmd_size  = 3'b010;
        wr_cmd_burst = `AXI_BURST_INCR;
        @(posedge ACLK); #1;
        wr_cmd_valid = 0;

        // Stream data beats
        for (i = 0; i <= len; i = i + 1) begin
            wait (wr_wdata_ready);
            @(posedge ACLK); #1;
            wr_wdata_valid = 1;
            wr_wdata = start_data + i;
            wr_wstrb = 4'hF;
            @(posedge ACLK); #1;
            wr_wdata_valid = 0;
        end

        // Wait for completion
        wait (wr_cmd_done);
        @(posedge ACLK); #1;
    end
    endtask

    // ================================================================
    // TASK: Single-beat read (INCR, 4-byte) — returns data via captured_data[0]
    // ================================================================
    task read_single;
        input [31:0] addr;
    begin
        capture_idx = 0;
        @(posedge ACLK); #1;
        rd_cmd_valid = 1;
        rd_cmd_addr  = addr;
        rd_cmd_len   = 8'd0;
        rd_cmd_size  = 3'b010;
        rd_cmd_burst = `AXI_BURST_INCR;
        @(posedge ACLK); #1;
        rd_cmd_valid = 0;

        wait (rd_cmd_done);
        @(posedge ACLK); #1;
    end
    endtask

    // ================================================================
    // TASK: Burst read (INCR, 4-byte)
    // ================================================================
    task read_burst;
        input [31:0] addr;
        input [7:0]  len;
    begin
        capture_idx = 0;
        @(posedge ACLK); #1;
        rd_cmd_valid = 1;
        rd_cmd_addr  = addr;
        rd_cmd_len   = len;
        rd_cmd_size  = 3'b010;
        rd_cmd_burst = `AXI_BURST_INCR;
        @(posedge ACLK); #1;
        rd_cmd_valid = 0;

        wait (rd_cmd_done);
        @(posedge ACLK); #1;
    end
    endtask

    // ================================================================
    // TASK: Check helper
    // ================================================================
    task check;
        input [31:0] actual;
        input [31:0] expected;
        input [255:0] msg;
    begin
        if (actual === expected) begin
            $display("[PASS] %0s : got 0x%08h", msg, actual);
            pass_count = pass_count + 1;
        end else begin
            $display("[FAIL] %0s : expected 0x%08h, got 0x%08h", msg, expected, actual);
            fail_count = fail_count + 1;
        end
    end
    endtask

    // ================================================================
    // Main Test Sequence
    // ================================================================
    integer k;
    initial begin
        $dumpfile("build/tb_system_top.vcd");
        $dumpvars(0, tb_system_top);

        pass_count = 0;
        fail_count = 0;
        capture_idx = 0;

        $display("========================================");
        $display("  AXI4 System Top Testbench");
        $display("========================================");

        do_reset();

        // ------------------------------------------
        // TEST 1: Single write + read back
        // ------------------------------------------
        $display("\n--- Test 1: Single Write & Read ---");
        write_single(32'h0000_0000, 32'hDEAD_BEEF);
        read_single(32'h0000_0000);
        check(captured_data[0], 32'hDEAD_BEEF, "Addr 0x00 single W/R");

        write_single(32'h0000_0004, 32'hCAFE_BABE);
        read_single(32'h0000_0004);
        check(captured_data[0], 32'hCAFE_BABE, "Addr 0x04 single W/R");

        write_single(32'h0000_0008, 32'h1234_5678);
        read_single(32'h0000_0008);
        check(captured_data[0], 32'h1234_5678, "Addr 0x08 single W/R");

        // ------------------------------------------
        // TEST 2: 4-beat INCR burst write + read
        // ------------------------------------------
        $display("\n--- Test 2: 4-Beat Burst Write & Read ---");
        write_burst(32'h0000_0100, 8'd3, 32'hA000_0000);  // 4 beats starting at 0x100
        read_burst(32'h0000_0100, 8'd3);

        for (k = 0; k < 4; k = k + 1) begin
            check(captured_data[k], 32'hA000_0000 + k, "Burst[k] 4-beat INCR");
        end

        // ------------------------------------------
        // TEST 3: 8-beat INCR burst
        // ------------------------------------------
        $display("\n--- Test 3: 8-Beat Burst Write & Read ---");
        write_burst(32'h0000_0200, 8'd7, 32'hB000_0000);  // 8 beats
        read_burst(32'h0000_0200, 8'd7);

        for (k = 0; k < 8; k = k + 1) begin
            check(captured_data[k], 32'hB000_0000 + k, "Burst[k] 8-beat INCR");
        end

        // ------------------------------------------
        // TEST 4: Write multiple singles, read all back
        // ------------------------------------------
        $display("\n--- Test 4: Sequential Singles ---");
        for (k = 0; k < 8; k = k + 1) begin
            write_single(32'h0000_0300 + (k * 4), 32'hFF00_0000 + k);
        end
        for (k = 0; k < 8; k = k + 1) begin
            read_single(32'h0000_0300 + (k * 4));
            check(captured_data[0], 32'hFF00_0000 + k, "Sequential single W/R");
        end

        // ------------------------------------------
        // TEST 5: Overwrite and verify
        // ------------------------------------------
        $display("\n--- Test 5: Overwrite ---");
        write_single(32'h0000_0000, 32'h1111_1111);
        read_single(32'h0000_0000);
        check(captured_data[0], 32'h1111_1111, "Overwrite addr 0x00");

        // ------------------------------------------
        // Report
        // ------------------------------------------
        $display("\n========================================");
        $display("  RESULTS: %0d PASSED, %0d FAILED", pass_count, fail_count);
        $display("========================================");

        if (fail_count == 0)
            $display("  >>> ALL TESTS PASSED <<<");
        else
            $display("  >>> SOME TESTS FAILED <<<");

        $display("");
        #100;
        $finish;
    end

    // ---- Timeout watchdog ----
    initial begin
        #100000;
        $display("[TIMEOUT] Simulation exceeded 100us — aborting.");
        $finish;
    end

endmodule