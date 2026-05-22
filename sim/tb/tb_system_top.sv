`timescale 1ns/1ps

module tb_system_top;

    //----------------------------------------------------------
    // Parameters
    //----------------------------------------------------------
    parameter ADDR_WIDTH = 32;
    parameter DATA_WIDTH = 32;
    parameter ID_WIDTH   = 4;
    parameter LEN_WIDTH  = 8;

    //----------------------------------------------------------
    // DUT signals
    //----------------------------------------------------------
    logic                    clk;
    logic                    rst_n;
    logic                    start;
    logic                    op_write;
    logic [ADDR_WIDTH-1:0]   addr;
    logic [LEN_WIDTH-1:0]    burst_len;
    logic [2:0]              burst_size;
    logic [1:0]              burst_type;
    logic [DATA_WIDTH-1:0]   wdata;
    logic [DATA_WIDTH/8-1:0] wstrb;
    logic                    done;
    logic [DATA_WIDTH-1:0]   rdata;
    logic [1:0]              resp;

    //----------------------------------------------------------
    // DUT instantiation
    //----------------------------------------------------------
    axi_system_top #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH),
        .ID_WIDTH(ID_WIDTH),
        .LEN_WIDTH(LEN_WIDTH),
        .MEM_DEPTH(1024),
        .FIFO_DEPTH(16)
    ) dut (
        .clk(clk), .rst_n(rst_n),
        .start(start), .op_write(op_write),
        .addr(addr), .burst_len(burst_len),
        .burst_size(burst_size), .burst_type(burst_type),
        .wdata(wdata), .wstrb(wstrb),
        .done(done), .rdata(rdata), .resp(resp)
    );

    //----------------------------------------------------------
    // Clock generation: 10 ns period (100 MHz)
    //----------------------------------------------------------
    initial clk = 1'b0;
    always #5 clk = ~clk;

    //----------------------------------------------------------
    // FIX 1: Captured outputs — latch rdata/resp inside tasks
    //         so main block always reads stable values
    //----------------------------------------------------------
    logic [DATA_WIDTH-1:0] captured_rdata;
    logic [1:0]            captured_resp;

    //----------------------------------------------------------
    // Task: do_write
    // FIX 2: Use blocking assignments (=) not non-blocking (<=)
    //         so the DUT sees inputs at the very next clock edge.
    // FIX 1: Capture resp before it may de-assert after done drops.
    // FIX 5: Assert start for exactly 1 cycle then de-assert,
    //         and add a 2-cycle idle gap after done so DUT FSM
    //         returns to IDLE before next operation.
    //----------------------------------------------------------
    task do_write(
        input [ADDR_WIDTH-1:0]   a,
        input [DATA_WIDTH-1:0]   d,
        input [DATA_WIDTH/8-1:0] s,
        input [LEN_WIDTH-1:0]    len,
        input [2:0]              sz,
        input [1:0]              bt
    );
        // Drive inputs AFTER posedge with a small #1 skew
        // so signals are stable well before the next rising edge.
        @(posedge clk); #1;
        op_write   = 1'b1;      // FIX 2: blocking =
        addr       = a;
        wdata      = d;
        wstrb      = s;
        burst_len  = len;
        burst_size = sz;
        burst_type = bt;
        start      = 1'b1;

        @(posedge clk); #1;
        start = 1'b0;           // de-assert after 1 cycle

        wait(done);             // wait for DUT to finish
        @(posedge clk); #1;
        captured_resp = resp;   // FIX 1: latch before done de-asserts

        $display("[WRITE] addr=0x%08h data=0x%08h strb=%04b resp=%02b",
                  a, d, s, captured_resp);

        // FIX 5: idle gap — give FSM time to return to IDLE
        repeat(2) @(posedge clk);
    endtask

    //----------------------------------------------------------
    // Task: do_read
    // Same fixes as do_write plus captures rdata stably.
    //----------------------------------------------------------
    task do_read(
        input [ADDR_WIDTH-1:0] a,
        input [LEN_WIDTH-1:0]  len,
        input [2:0]            sz,
        input [1:0]            bt
    );
        @(posedge clk); #1;
        op_write   = 1'b0;      // FIX 2: blocking =
        addr       = a;
        burst_len  = len;
        burst_size = sz;
        burst_type = bt;
        start      = 1'b1;

        @(posedge clk); #1;
        start = 1'b0;

        wait(done);
        @(posedge clk); #1;
        captured_rdata = rdata;  // FIX 1: latch rdata here
        captured_resp  = resp;   // FIX 1: latch resp here

        $display("[READ ] addr=0x%08h data=0x%08h resp=%02b",
                  a, captured_rdata, captured_resp);

        // FIX 5: idle gap
        repeat(2) @(posedge clk);
    endtask

    //----------------------------------------------------------
    // FIX 3: Burst write task — drives wdata once per beat
    //         so multi-beat bursts get correct data each cycle.
    //----------------------------------------------------------
    task do_burst_write(
        input [ADDR_WIDTH-1:0]   a,
        input [DATA_WIDTH-1:0]   base_data,  // first beat value
        input [DATA_WIDTH/8-1:0] s,
        input [LEN_WIDTH-1:0]    len,        // AXI AWLEN: beats-1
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
        wdata      = base_data;
        start      = 1'b1;

        @(posedge clk); #1;
        start = 1'b0;

        // Drive a unique wdata value for each remaining beat.
        // Assumes DUT samples wdata on each clock while doing the burst.
        // Adjust handshake (e.g. WVALID/WREADY) if your DUT uses full AXI.
        for (beat = 1; beat <= len; beat = beat + 1) begin
            @(posedge clk); #1;
            wdata = base_data + beat;   // e.g. 0xAAAA_0001, 0xAAAA_0002 ...
        end

        wait(done);
        @(posedge clk); #1;
        captured_resp = resp;

        $display("[BURST WRITE] addr=0x%08h base_data=0x%08h len=%0d resp=%02b",
                  a, base_data, len+1, captured_resp);

        repeat(2) @(posedge clk);
    endtask

    //----------------------------------------------------------
    // Main test sequence
    //----------------------------------------------------------
    integer errors;

    initial begin
        $dumpfile("AXI4_Design_Project_Hust/build/tb_system_top.vcd");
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
        burst_size = 3'b010;   // 4 bytes
        burst_type = 2'b01;    // INCR
        wdata      = 32'h0;
        wstrb      = 4'hF;
        repeat(5) @(posedge clk);
        rst_n = 1'b1;
        repeat(2) @(posedge clk);

        //------------------------------------------------------
        // Test 1: Write then Read verify (single beat)
        //------------------------------------------------------
        $display("\n=== Test 1: Write/Read Verify ===");
        do_write(32'h0000_0000, 32'hDEAD_BEEF, 4'hF, 8'h0, 3'b010, 2'b01);
        do_read (32'h0000_0000,                 8'h0, 3'b010, 2'b01);

        // FIX 1: use captured_rdata (latched inside task) not raw rdata
        if (captured_rdata !== 32'hDEAD_BEEF) begin
            $display("FAIL: expected 0xDEAD_BEEF got 0x%08h", captured_rdata);
            errors = errors + 1;
        end else $display("PASS");

        //------------------------------------------------------
        // Test 2: INCR Burst Write (4 beats) then Read back
        // FIX 3: use do_burst_write so each beat gets unique data
        //------------------------------------------------------
        $display("\n=== Test 2: INCR Burst (4 beats) ===");
        do_burst_write(32'h0000_0010, 32'hAAAA_0001, 4'hF, 8'h3, 3'b010, 2'b01);

        // Read and verify each beat address
        do_read(32'h0000_0010, 8'h0, 3'b010, 2'b01);
        $display("INCR beat0 = 0x%08h (expect 0xAAAA_0001)", captured_rdata);
        if (captured_rdata !== 32'hAAAA_0001) begin
            $display("FAIL: beat0 mismatch"); errors = errors + 1;
        end else $display("PASS");

        do_read(32'h0000_0014, 8'h0, 3'b010, 2'b01);
        $display("INCR beat1 = 0x%08h (expect 0xAAAA_0002)", captured_rdata);
        if (captured_rdata !== 32'hAAAA_0002) begin
            $display("FAIL: beat1 mismatch"); errors = errors + 1;
        end else $display("PASS");

        do_read(32'h0000_0018, 8'h0, 3'b010, 2'b01);
        $display("INCR beat2 = 0x%08h (expect 0xAAAA_0003)", captured_rdata);
        if (captured_rdata !== 32'hAAAA_0003) begin
            $display("FAIL: beat2 mismatch"); errors = errors + 1;
        end else $display("PASS");

        do_read(32'h0000_001C, 8'h0, 3'b010, 2'b01);
        $display("INCR beat3 = 0x%08h (expect 0xAAAA_0004)", captured_rdata);
        if (captured_rdata !== 32'hAAAA_0004) begin
            $display("FAIL: beat3 mismatch"); errors = errors + 1;
        end else $display("PASS");

        //------------------------------------------------------
        // Test 3: WRAP Burst (4 beats, wrap within 16-byte region)
        //------------------------------------------------------
        $display("\n=== Test 3: WRAP Burst (4 beats) ===");
        do_burst_write(32'h0000_0020, 32'hBEEF_0001, 4'hF, 8'h3, 3'b010, 2'b10);
        do_read (32'h0000_0020, 8'h3, 3'b010, 2'b10);
        $display("WRAP read back = 0x%08h", captured_rdata);

        //------------------------------------------------------
        // Test 4: FIXED Burst to FIFO peripheral
        //------------------------------------------------------
        $display("\n=== Test 4: FIXED Burst to FIFO ===");
        do_burst_write(32'h4000_0000, 32'hCAFE_0001, 4'hF, 8'h3, 3'b010, 2'b00);
        $display("FIFO write resp=%02b", captured_resp);
        do_read (32'h4000_0000, 8'h3, 3'b010, 2'b00);
        $display("FIFO read  data=0x%08h resp=%02b", captured_rdata, captured_resp);

        //------------------------------------------------------
        // Test 5: Partial write with WSTRB (write high byte only)
        //------------------------------------------------------
        $display("\n=== Test 5: WSTRB Partial Write ===");
        do_write(32'h0000_0100, 32'h1234_5678, 4'hF, 8'h0, 3'b010, 2'b01);
        do_write(32'h0000_0100, 32'hFF00_0000, 4'h8, 8'h0, 3'b010, 2'b01);
        do_read (32'h0000_0100, 8'h0, 3'b010, 2'b01);

        // FIX 1: use captured_rdata
        if (captured_rdata !== 32'hFF34_5678) begin
            $display("FAIL: expected 0xFF34_5678 got 0x%08h", captured_rdata);
            errors = errors + 1;
        end else $display("PASS: WSTRB partial 0x%08h", captured_rdata);

        //------------------------------------------------------
        // Test 6: Invalid address (expect DECERR)
        //------------------------------------------------------
        $display("\n=== Test 6: Invalid Address ===");
        do_write(32'hDEAD_0000, 32'h1234_5678, 4'hF, 8'h0, 3'b010, 2'b01);

        // FIX 1: use captured_resp (latched inside task, stable after done)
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