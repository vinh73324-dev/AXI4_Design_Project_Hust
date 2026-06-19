`timescale 1ns/1ps

module tb_system_top;

    //----------------------------------------------------------
    // Tham số cấu hình
    //----------------------------------------------------------
    parameter ADDR_WIDTH = 32;
    parameter DATA_WIDTH = 32;

    //----------------------------------------------------------
    // Hằng số loại burst AXI (tự giải thích)
    //----------------------------------------------------------
    localparam [2:0] SIZE_4B    = 3'b010;   // 4 byte cho mỗi beat
    localparam [1:0] BURST_FIXED = 2'b00;
    localparam [1:0] BURST_INCR  = 2'b01;
    localparam [1:0] BURST_WRAP  = 2'b10;

    //----------------------------------------------------------
    // Tín hiệu DUT (Sửa lỗi C4: dùng reg/wire thay vì logic)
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

    // Sửa lỗi C2: kết nối hai đầu ra mà TB cũ bị thiếu
    wire                     wdata_next;     // master yêu cầu dữ liệu cho beat tiếp theo
    wire                     rdata_valid;    // master chỉ báo dữ liệu đọc hợp lệ

    //----------------------------------------------------------
    // Khởi tạo DUT
    //   Sửa lỗi C1: sử dụng tên cổng thực tế từ axi_system_top
    //   Sửa lỗi C3: chỉ ghi đè ADDR_WIDTH và DATA_WIDTH
    //----------------------------------------------------------
    axi_system_top #(
        .ADDR_WIDTH (ADDR_WIDTH),
        .DATA_WIDTH (DATA_WIDTH)
    ) dut (
        .clk              (clk),
        .resetn           (rst_n),           // Sửa lỗi C1: trước đó là .rst_n
        .user_start       (start),           // Sửa lỗi C1: trước đó là .start
        .user_is_write    (op_write),        // Sửa lỗi C1: trước đó là .op_write
        .user_addr        (addr),            // Sửa lỗi C1: trước đó là .addr
        .user_len         (burst_len),       // Sửa lỗi C1: trước đó là .burst_len
        .user_size        (burst_size),      // Sửa lỗi C1: trước đó là .burst_size
        .user_burst       (burst_type),      // Sửa lỗi C1: trước đó là .burst_type
        .user_wdata       (wdata),           // Sửa lỗi C1: trước đó là .wdata
        .user_wstrb       (wstrb),           // Sửa lỗi C1: trước đó là .wstrb
        .user_wdata_next  (wdata_next),      // Sửa lỗi C2: trước đó bị thiếu
        .user_rdata       (rdata),           // Sửa lỗi C1: trước đó là .rdata
        .user_rdata_valid (rdata_valid),     // Sửa lỗi C2: trước đó bị thiếu
        .user_done        (done),            // Sửa lỗi C1: trước đó là .done
        .user_resp        (resp)             // Sửa lỗi C1: trước đó là .resp
    );

    //----------------------------------------------------------
    // Bộ tạo xung nhịp: chu kỳ 10 ns (100 MHz)
    //----------------------------------------------------------
    initial clk = 1'b0;
    always #5 clk = ~clk;

    //----------------------------------------------------------
    // Các đầu ra chốt — chốt rdata/resp bên trong các tác vụ (task)
    // để khối chính luôn đọc được các giá trị ổn định
    //----------------------------------------------------------
    reg [DATA_WIDTH-1:0] captured_rdata;
    reg [1:0]            captured_resp;

    //----------------------------------------------------------
    // Bộ nhớ lưu trữ burst read — tối đa 256 beat theo đặc tả AXI
    //----------------------------------------------------------
    reg [DATA_WIDTH-1:0] rd_beat_data [0:255];
    integer              rd_beat_count;

    //----------------------------------------------------------
    // Tác vụ (Task): do_write (ghi đơn beat)
    //
    //   Sử dụng phép gán chặn (blocking assignment) để DUT thấy các giá trị
    //   tại sườn xung nhịp tiếp theo. Kích hoạt start trong đúng 1 chu kỳ.
    //   Sửa lỗi M3: chờ nhạy sườn cho done thay vì
    //               chờ nhạy mức wait(done).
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

        // Sửa lỗi M3: chờ nhạy sườn
        @(posedge clk);
        while (!done) @(posedge clk);
        #1;
        captured_resp = resp;

        $display("[WRITE] addr=0x%08h data=0x%08h strb=%04b resp=%02b",
                  a, d, s, captured_resp);

        // Khoảng nghỉ trống — cho FSM thời gian quay lại trạng thái IDLE
        repeat(2) @(posedge clk);
    endtask

    //----------------------------------------------------------
    // Tác vụ (Task): do_read (đọc đơn beat)
    //
    //   Các sửa đổi tương tự do_write. Chốt rdata khi xung
    //   rdata_valid nhấp nháy (sửa lỗi một phần M2 cho đơn beat).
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

        // Chờ rdata_valid để bắt lấy beat đơn này
        @(posedge clk);
        while (!rdata_valid) @(posedge clk);
        captured_rdata = rdata;
        captured_resp  = resp;

        // Đối với đơn beat, done kích hoạt cùng chu kỳ với rdata_valid
        // (rlast được khẳng định trên beat duy nhất). Chờ nếu chưa thấy.
        if (!done) begin
            @(posedge clk);
            while (!done) @(posedge clk);
        end

        $display("[READ ] addr=0x%08h data=0x%08h resp=%02b",
                  a, captured_rdata, captured_resp);

        repeat(2) @(posedge clk);
    endtask

    //----------------------------------------------------------
    // Tác vụ (Task): do_burst_write
    //
    //   Sửa lỗi M1: sử dụng tín hiệu bắt tay wdata_next từ master để
    //   biết khi nào cần chuyển sang wdata tiếp theo, thay vì tăng
    //   một cách mù quáng ở mỗi chu kỳ xung nhịp.
    //----------------------------------------------------------
    task do_burst_write(
        input [ADDR_WIDTH-1:0]   a,
        input [DATA_WIDTH-1:0]   base_data,
        input [DATA_WIDTH/8-1:0] s,
        input [7:0]              len,         // AXI AWLEN: số beat - 1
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
        wdata      = base_data;              // Giá trị beat đầu tiên
        start      = 1'b1;

        @(posedge clk); #1;
        start = 1'b0;

        // Sửa lỗi M1: chỉ chuyển dữ liệu khi master đã tiêu thụ beat hiện tại
        for (beat = 1; beat <= len; beat = beat + 1) begin
            @(posedge clk);
            while (!wdata_next) @(posedge clk);
            #1;
            wdata = base_data + beat;
        end

        // Sửa lỗi M3: chờ nhạy sườn cho done
        @(posedge clk);
        while (!done) @(posedge clk);
        #1;
        captured_resp = resp;

        $display("[BURST WRITE] addr=0x%08h base_data=0x%08h beats=%0d resp=%02b",
                  a, base_data, len+1, captured_resp);

        repeat(2) @(posedge clk);
    endtask

    //----------------------------------------------------------
    // Tác vụ (Task): do_burst_read (Sửa lỗi M2)
    //
    //   Bắt dữ liệu của từng beat khi xung user_rdata_valid nhấp nháy.
    //   Kết quả được lưu trong mảng rd_beat_data[].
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

        // Bắt từng beat khi rdata_valid kích hoạt
        rd_beat_count = 0;
        for (beat = 0; beat <= len; beat = beat + 1) begin
            @(posedge clk);
            while (!rdata_valid) @(posedge clk);
            rd_beat_data[beat] = rdata;
            rd_beat_count = rd_beat_count + 1;
        end

        // done kích hoạt ở beat cuối cùng (cùng chu kỳ với rlast)
        captured_rdata = rd_beat_data[len];
        captured_resp  = resp;

        $display("[BURST READ ] addr=0x%08h beats=%0d resp=%02b",
                  a, rd_beat_count, captured_resp);

        repeat(2) @(posedge clk);
    endtask

    //----------------------------------------------------------
    // Chuỗi kiểm thử chính (Main test sequence)
    //----------------------------------------------------------
    integer errors;

    initial begin
        $dumpfile("build/tb_system_top.vcd");
        $dumpvars(0, tb_system_top);

        errors = 0;

        //------------------------------------------------------
        // Chuỗi khởi tạo Reset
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
        // Kiểm thử 1: Ghi và đọc để kiểm tra (đơn beat)
        //------------------------------------------------------
        $display("\n=== Test 1: Write/Read Verify ===");
        do_write(32'h0000_0000, 32'hDEAD_BEEF, 4'hF, 8'h0, SIZE_4B, BURST_INCR);
        do_read (32'h0000_0000,                      8'h0, SIZE_4B, BURST_INCR);

        if (captured_rdata !== 32'hDEAD_BEEF) begin
            $display("FAIL: expected 0xDEAD_BEEF got 0x%08h", captured_rdata);
            errors = errors + 1;
        end else $display("PASS");

        //------------------------------------------------------
        // Kiểm thử 2: Ghi Burst INCR (4 beat) sau đó đọc lại
        //------------------------------------------------------
        $display("\n=== Test 2: INCR Burst (4 beats) ===");
        do_burst_write(32'h0000_0010, 32'hAAAA_0001, 4'hF, 8'h3, SIZE_4B, BURST_INCR);

        // Đọc và xác minh từng địa chỉ beat riêng lẻ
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
        // Kiểm thử 3: Burst WRAP (4 beat, wrap trong vùng 16-byte)
        //   Sử dụng do_burst_write / do_burst_read để xác minh tất cả các beat
        //------------------------------------------------------
        $display("\n=== Test 3: WRAP Burst (4 beats) ===");
        do_burst_write(32'h0000_0020, 32'hBEEF_0001, 4'hF, 8'h3, SIZE_4B, BURST_WRAP);
        do_burst_read (32'h0000_0020,                      8'h3, SIZE_4B, BURST_WRAP);

        // Kiểm tra beat 0
        $display("  WRAP beat0 = 0x%08h (expect 0xBEEF_0001)", rd_beat_data[0]);
        if (rd_beat_data[0] !== 32'hBEEF_0001) begin
            $display("  FAIL: WRAP beat0 mismatch"); errors = errors + 1;
        end else $display("  PASS");

        // Kiểm tra beat 1
        $display("  WRAP beat1 = 0x%08h (expect 0xBEEF_0002)", rd_beat_data[1]);
        if (rd_beat_data[1] !== 32'hBEEF_0002) begin
            $display("  FAIL: WRAP beat1 mismatch"); errors = errors + 1;
        end else $display("  PASS");

        // Kiểm tra beat 2
        $display("  WRAP beat2 = 0x%08h (expect 0xBEEF_0003)", rd_beat_data[2]);
        if (rd_beat_data[2] !== 32'hBEEF_0003) begin
            $display("  FAIL: WRAP beat2 mismatch"); errors = errors + 1;
        end else $display("  PASS");

        // Kiểm tra beat 3
        $display("  WRAP beat3 = 0x%08h (expect 0xBEEF_0004)", rd_beat_data[3]);
        if (rd_beat_data[3] !== 32'hBEEF_0004) begin
            $display("  FAIL: WRAP beat3 mismatch"); errors = errors + 1;
        end else $display("  PASS");

        //------------------------------------------------------
        // Kiểm thử 4: Burst FIXED tới thiết bị ngoại vi FIFO
        //   Ghi 4 từ vào FIFO, đọc lại 4 từ (theo thứ tự FIFO)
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
        // Kiểm thử 5: Ghi một phần với WSTRB (chỉ ghi byte cao nhất)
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
        // Kiểm thử 6: Địa chỉ không hợp lệ (kỳ vọng trả về DECERR)
        //------------------------------------------------------
        $display("\n=== Test 6: Invalid Address ===");
        do_write(32'hDEAD_0000, 32'h1234_5678, 4'hF, 8'h0, SIZE_4B, BURST_INCR);

        if (captured_resp !== 2'b11) begin
            $display("FAIL: expected DECERR(11) got %02b", captured_resp);
            errors = errors + 1;
        end else $display("PASS: DECERR received");

        //------------------------------------------------------
        // Tóm tắt kết quả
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
    // Bộ giám sát thời gian chờ - Timeout watchdog (500 us)
    //----------------------------------------------------------
    initial begin
        #500000;
        $display("TIMEOUT: simulation exceeded 500 us");
        $finish;
    end

endmodule
