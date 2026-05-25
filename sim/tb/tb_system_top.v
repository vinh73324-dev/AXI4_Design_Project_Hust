`timescale 1ns/1ps

module tb_system_top;

    //----------------------------------------------------------
    // Parameters
    //----------------------------------------------------------
    parameter ADDR_WIDTH = 32;
    parameter DATA_WIDTH = 32;

    //----------------------------------------------------------
    // AXI burst type constants (self-documenting)
    //----------------------------------------------------------
    localparam [2:0] SIZE_4B    = 3'b010;   // 4 bytes per beat
    localparam [1:0] BURST_FIXED = 2'b00;
    localparam [1:0] BURST_INCR  = 2'b01;
    localparam [1:0] BURST_WRAP  = 2'b10;

    //----------------------------------------------------------
    // DUT signals  (C4 fix: reg/wire instead of logic)
    //----------------------------------------------------------
    reg                      clk;
    reg                      rst_n;
    reg                      start;
    reg                      op_write;
    reg  [ADDR_WIDTH-1:0]    addr;
    reg  [7:0]               burst_len;
    reg  [2:0]               burst_size;
    reg  [1:0]               burst_type;
    reg  [DATA_WIDTH-1:0]    wdata;
    reg  [DATA_WIDTH/8-1:0]  wstrb;
    wire                     done;
    wire [DATA_WIDTH-1:0]    rdata;
    wire [1:0]               resp;

    // C2 fix: connect the two outputs the old TB was missing
    wire                     wdata_next;     // master asks for next beat data
    wire                     rdata_valid;    // master indicates valid read data

    //----------------------------------------------------------
    // DUT instantiation
    //   C1 fix: use actual port names from axi_system_top
    //   C3 fix: only override ADDR_WIDTH and DATA_WIDTH
    //----------------------------------------------------------
    axi_system_top #(
        .ADDR_WIDTH (ADDR_WIDTH),
        .DATA_WIDTH (DATA_WIDTH)
    ) dut (
        .clk              (clk),
        .resetn           (rst_n),           // C1: was .rst_n
        .user_start       (start),           // C1: was .start
        .user_is_write    (op_write),        // C1: was .op_write
        .user_addr        (addr),            // C1: was .addr
        .user_len         (burst_len),       // C1: was .burst_len
        .user_size        (burst_size),      // C1: was .burst_size
        .user_burst       (burst_type),      // C1: was .burst_type
        .user_wdata       (wdata),           // C1: was .wdata
        .user_wstrb       (wstrb),           // C1: was .wstrb
        .user_wdata_next  (wdata_next),      // C2: was missing
        .user_rdata       (rdata),           // C1: was .rdata
        .user_rdata_valid (rdata_valid),     // C2: was missing
        .user_done        (done),            // C1: was .done
        .user_resp        (resp)             // C1: was .resp
    );

    //----------------------------------------------------------
    // Clock generation: 10 ns period (100 MHz)
    //----------------------------------------------------------
    initial clk = 1'b0;
    always #5 clk = ~clk;

    //----------------------------------------------------------
    // Captured outputs — latch rdata/resp inside tasks
    // so main block always reads stable values
    //----------------------------------------------------------
    reg [DATA_WIDTH-1:0] captured_rdata;
    reg [1:0]            captured_resp;

    //----------------------------------------------------------
    // Burst read storage — up to 256 beats per AXI spec
    //----------------------------------------------------------
    reg [DATA_WIDTH-1:0] rd_beat_data [0:255];
    integer              rd_beat_count;

    //----------------------------------------------------------
    // Task: do_write  (single-beat write)
    //
    //   Uses blocking assignments so DUT sees values at next
    //   clock edge.  Asserts start for exactly 1 cycle.
    //   M3 fix: edge-sensitive wait for done instead of
    //           level-sensitive wait(done).
    //----------------------------------------------------------
    task do_write(
        input [ADDR_WIDTH-1:0]   a,
        input [DATA_WIDTH-1:0]   d,
        input [DATA_WIDTH/8-1:0] s,
        input [7:0]              len,
        input [2:0]              sz,
        input [1:0]              bt
    );
        @(posedge clk); #1;
        op_write   = 1'b1;
        addr       = a;
        wdata      = d;
        wstrb      = s;
        burst_len  = len;
        burst_size = sz;
        burst_type = bt;
        start      = 1'b1;

        @(posedge clk); #1;
        start = 1'b0;

        // M3 fix: edge-sensitive wait
        @(posedge clk);
        while (!done) @(posedge clk);
        #1;
        captured_resp = resp;

        $display("[WRITE] addr=0x%08h data=0x%08h strb=%04b resp=%02b",
                  a, d, s, captured_resp);

        // Idle gap — give FSM time to return to IDLE
        repeat(2) @(posedge clk);
    endtask

    //----------------------------------------------------------
    // Task: do_read  (single-beat read)
    //
    //   Same fixes as do_write.  Captures rdata when
    //   rdata_valid pulses (M2 partial fix for single beat).
    //----------------------------------------------------------
    task do_read(
        input [ADDR_WIDTH-1:0] a,
        input [7:0]            len,
        input [2:0]            sz,
        input [1:0]            bt
    );
        @(posedge clk); #1;
        op_write   = 1'b0;
        addr       = a;
        burst_len  = len;
        burst_size = sz;
        burst_type = bt;
        start      = 1'b1;

        @(posedge clk); #1;
        start = 1'b0;

        // Wait for rdata_valid to capture the single beat
        @(posedge clk);
        while (!rdata_valid) @(posedge clk);
        captured_rdata = rdata;
        captured_resp  = resp;

        // For single-beat, done fires on the same cycle as rdata_valid
        // (rlast is asserted on the only beat).  Wait if not yet seen.
        if (!done) begin
            @(posedge clk);
            while (!done) @(posedge clk);
        end

        $display("[READ ] addr=0x%08h data=0x%08h resp=%02b",
                  a, captured_rdata, captured_resp);

        repeat(2) @(posedge clk);
    endtask

    //----------------------------------------------------------
    // Task: do_burst_write
    //
    //   M1 fix: use wdata_next handshake from the master to
    //   know when to advance wdata, instead of blindly
    //   advancing every clock cycle.
    //----------------------------------------------------------
    task do_burst_write(
        input [ADDR_WIDTH-1:0]   a,
        input [DATA_WIDTH-1:0]   base_data,
        input [DATA_WIDTH/8-1:0] s,
        input [7:0]              len,         // AXI AWLEN: beats-1
        input [2:0]              sz,
        input [1:0]              bt
    );
        integer beat;

        @(posedge clk); #1;
        op_write   = 1'b1;
        addr       = a;
        wstrb      = s;
        burst_len  = len;
        burst_size = sz;
        burst_type = bt;
        wdata      = base_data;              // first beat value
        start      = 1'b1;

        @(posedge clk); #1;
        start = 1'b0;

        // M1 fix: advance data only when master consumed the current beat
        for (beat = 1; beat <= len; beat = beat + 1) begin
            @(posedge clk);
            while (!wdata_next) @(posedge clk);
            #1;
            wdata = base_data + beat;
        end

        // M3 fix: edge-sensitive wait for done
        @(posedge clk);
        while (!done) @(posedge clk);
        #1;
        captured_resp = resp;

        $display("[BURST WRITE] addr=0x%08h base_data=0x%08h beats=%0d resp=%02b",
                  a, base_data, len+1, captured_resp);

        repeat(2) @(posedge clk);
    endtask

    //----------------------------------------------------------
    // Task: do_burst_read  (M2 fix)
    //
    //   Captures each beat's data as user_rdata_valid pulses.
    //   Results stored in rd_beat_data[] array.
    //----------------------------------------------------------
    task do_burst_read(
        input [ADDR_WIDTH-1:0] a,
        input [7:0]            len,
        input [2:0]            sz,
        input [1:0]            bt
    );
        integer beat;

        @(posedge clk); #1;
        op_write   = 1'b0;
        addr       = a;
        burst_len  = len;
        burst_size = sz;
        burst_type = bt;
        start      = 1'b1;

        @(posedge clk); #1;
        start = 1'b0;

        // Capture each beat as rdata_valid fires
        rd_beat_count = 0;
        for (beat = 0; beat <= len; beat = beat + 1) begin
            @(posedge clk);
            while (!rdata_valid) @(posedge clk);
            rd_beat_data[beat] = rdata;
            rd_beat_count = rd_beat_count + 1;
        end

        // done fires on the last beat (same cycle as rlast)
        captured_rdata = rd_beat_data[len];
        captured_resp  = resp;

        $display("[BURST READ ] addr=0x%08h beats=%0d resp=%02b",
                  a, rd_beat_count, captured_resp);

        repeat(2) @(posedge clk);
    endtask

    //----------------------------------------------------------
    // Main test sequence
    //----------------------------------------------------------
    integer errors;

    initial begin
        $dumpfile("build/tb_system_top.vcd");
        $dumpvars(0, tb_system_top);

        errors = 0;

        //------------------------------------------------------
        // Reset sequence
        //------------------------------------------------------
        rst_n      = 1'b0;
        start      = 1'b0;
        op_write   = 1'b0;
        addr       = 32'h0;
        burst_len  = 8'h0;
        burst_size = SIZE_4B;
        burst_type = BURST_INCR;
        wdata      = 32'h0;
        wstrb      = 4'hF;
        repeat(5) @(posedge clk);
        rst_n = 1'b1;
        repeat(2) @(posedge clk);

        //------------------------------------------------------
        // Test 1: Write then Read verify (single beat)
        //------------------------------------------------------
        $display("\n=== Test 1: Write/Read Verify ===");
        do_write(32'h0000_0000, 32'hDEAD_BEEF, 4'hF, 8'h0, SIZE_4B, BURST_INCR);
        do_read (32'h0000_0000,                      8'h0, SIZE_4B, BURST_INCR);

        if (captured_rdata !== 32'hDEAD_BEEF) begin
            $display("FAIL: expected 0xDEAD_BEEF got 0x%08h", captured_rdata);
            errors = errors + 1;
        end else $display("PASS");

        //------------------------------------------------------
        // Test 2: INCR Burst Write (4 beats) then Read back
        //------------------------------------------------------
        $display("\n=== Test 2: INCR Burst (4 beats) ===");
        do_burst_write(32'h0000_0010, 32'hAAAA_0001, 4'hF, 8'h3, SIZE_4B, BURST_INCR);

        // Read and verify each beat address individually
        do_read(32'h0000_0010, 8'h0, SIZE_4B, BURST_INCR);
        $display("  INCR beat0 = 0x%08h (expect 0xAAAA_0001)", captured_rdata);
        if (captured_rdata !== 32'hAAAA_0001) begin
            $display("  FAIL: beat0 mismatch"); errors = errors + 1;
        end else $display("  PASS");

        do_read(32'h0000_0014, 8'h0, SIZE_4B, BURST_INCR);
        $display("  INCR beat1 = 0x%08h (expect 0xAAAA_0002)", captured_rdata);
        if (captured_rdata !== 32'hAAAA_0002) begin
            $display("  FAIL: beat1 mismatch"); errors = errors + 1;
        end else $display("  PASS");

        do_read(32'h0000_0018, 8'h0, SIZE_4B, BURST_INCR);
        $display("  INCR beat2 = 0x%08h (expect 0xAAAA_0003)", captured_rdata);
        if (captured_rdata !== 32'hAAAA_0003) begin
            $display("  FAIL: beat2 mismatch"); errors = errors + 1;
        end else $display("  PASS");

        do_read(32'h0000_001C, 8'h0, SIZE_4B, BURST_INCR);
        $display("  INCR beat3 = 0x%08h (expect 0xAAAA_0004)", captured_rdata);
        if (captured_rdata !== 32'hAAAA_0004) begin
            $display("  FAIL: beat3 mismatch"); errors = errors + 1;
        end else $display("  PASS");

        //------------------------------------------------------
        // Test 3: WRAP Burst (4 beats, wrap within 16-byte region)
        //   Uses do_burst_write / do_burst_read to verify all beats
        //------------------------------------------------------
        $display("\n=== Test 3: WRAP Burst (4 beats) ===");
        do_burst_write(32'h0000_0020, 32'hBEEF_0001, 4'hF, 8'h3, SIZE_4B, BURST_WRAP);
        do_burst_read (32'h0000_0020,                      8'h3, SIZE_4B, BURST_WRAP);

        // Check beat 0
        $display("  WRAP beat0 = 0x%08h (expect 0xBEEF_0001)", rd_beat_data[0]);
        if (rd_beat_data[0] !== 32'hBEEF_0001) begin
            $display("  FAIL: WRAP beat0 mismatch"); errors = errors + 1;
        end else $display("  PASS");

        // Check beat 1
        $display("  WRAP beat1 = 0x%08h (expect 0xBEEF_0002)", rd_beat_data[1]);
        if (rd_beat_data[1] !== 32'hBEEF_0002) begin
            $display("  FAIL: WRAP beat1 mismatch"); errors = errors + 1;
        end else $display("  PASS");

        // Check beat 2
        $display("  WRAP beat2 = 0x%08h (expect 0xBEEF_0003)", rd_beat_data[2]);
        if (rd_beat_data[2] !== 32'hBEEF_0003) begin
            $display("  FAIL: WRAP beat2 mismatch"); errors = errors + 1;
        end else $display("  PASS");

        // Check beat 3
        $display("  WRAP beat3 = 0x%08h (expect 0xBEEF_0004)", rd_beat_data[3]);
        if (rd_beat_data[3] !== 32'hBEEF_0004) begin
            $display("  FAIL: WRAP beat3 mismatch"); errors = errors + 1;
        end else $display("  PASS");

        //------------------------------------------------------
        // Test 4: FIXED Burst to FIFO peripheral
        //   Write 4 words into FIFO, read 4 words back (FIFO order)
        //------------------------------------------------------
        $display("\n=== Test 4: FIXED Burst to FIFO ===");
        do_burst_write(32'h4000_0000, 32'hCAFE_0001, 4'hF, 8'h3, SIZE_4B, BURST_FIXED);
        $display("  FIFO write resp=%02b", captured_resp);

        do_burst_read (32'h4000_0000, 8'h3, SIZE_4B, BURST_FIXED);
        $display("  FIFO read  beat0=0x%08h (expect 0xCAFE_0001)", rd_beat_data[0]);
        if (rd_beat_data[0] !== 32'hCAFE_0001) begin
            $display("  FAIL: FIFO beat0 mismatch"); errors = errors + 1;
        end else $display("  PASS");

        $display("  FIFO read  beat1=0x%08h (expect 0xCAFE_0002)", rd_beat_data[1]);
        if (rd_beat_data[1] !== 32'hCAFE_0002) begin
            $display("  FAIL: FIFO beat1 mismatch"); errors = errors + 1;
        end else $display("  PASS");

        $display("  FIFO read  beat2=0x%08h (expect 0xCAFE_0003)", rd_beat_data[2]);
        if (rd_beat_data[2] !== 32'hCAFE_0003) begin
            $display("  FAIL: FIFO beat2 mismatch"); errors = errors + 1;
        end else $display("  PASS");

        $display("  FIFO read  beat3=0x%08h (expect 0xCAFE_0004)", rd_beat_data[3]);
        if (rd_beat_data[3] !== 32'hCAFE_0004) begin
            $display("  FAIL: FIFO beat3 mismatch"); errors = errors + 1;
        end else $display("  PASS");

        //------------------------------------------------------
        // Test 5: Partial write with WSTRB (write high byte only)
        //------------------------------------------------------
        $display("\n=== Test 5: WSTRB Partial Write ===");
        do_write(32'h0000_0100, 32'h1234_5678, 4'hF, 8'h0, SIZE_4B, BURST_INCR);
        do_write(32'h0000_0100, 32'hFF00_0000, 4'h8, 8'h0, SIZE_4B, BURST_INCR);
        do_read (32'h0000_0100,                      8'h0, SIZE_4B, BURST_INCR);

        if (captured_rdata !== 32'hFF34_5678) begin
            $display("FAIL: expected 0xFF34_5678 got 0x%08h", captured_rdata);
            errors = errors + 1;
        end else $display("PASS: WSTRB partial 0x%08h", captured_rdata);

        //------------------------------------------------------
        // Test 6: Invalid address (expect DECERR)
        //------------------------------------------------------
        $display("\n=== Test 6: Invalid Address ===");
        do_write(32'hDEAD_0000, 32'h1234_5678, 4'hF, 8'h0, SIZE_4B, BURST_INCR);

        if (captured_resp !== 2'b11) begin
            $display("FAIL: expected DECERR(11) got %02b", captured_resp);
            errors = errors + 1;
        end else $display("PASS: DECERR received");

        //------------------------------------------------------
        // Summary
        //------------------------------------------------------
        $display("\n==========================================");
        if (errors == 0)
            $display("ALL TESTS PASSED");
        else
            $display("%0d TEST(S) FAILED", errors);
        $display("==========================================\n");

        $finish;
    end

    //----------------------------------------------------------
    // Timeout watchdog (500 us)
    //----------------------------------------------------------
    initial begin
        #500000;
        $display("TIMEOUT: simulation exceeded 500 us");
        $finish;
    end

endmodule
