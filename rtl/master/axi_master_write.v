`timescale 1ns / 1ps

`include "../include/axi_defs.vh"

module axi_master_write #(
    parameter ADDR_WIDTH = 32,
    parameter DATA_WIDTH = 32
) (
    input  wire                   clk,
    input  wire                   resetn,
    
    //-----------------------------------------
    // Giao diện người dùng / Logic điều khiển
    //-----------------------------------------
    input  wire                   start_write,
    input  wire [ADDR_WIDTH-1:0]  target_addr,
    input  wire [7:0]             burst_len,
    input  wire [2:0]             burst_size,
    input  wire [1:0]             burst_type,
    
    // Giao tiếp dữ liệu nội bộ (đơn giản hoá: giả sử dữ liệu được đẩy sẵn vào)
    input  wire [DATA_WIDTH-1:0]  write_data_in,
    input  wire [(DATA_WIDTH/8)-1:0] write_strb_in,
    output wire                   write_data_next, // Yêu cầu từ tiếp theo
    
    output reg                    write_done,
    output reg  [1:0]             write_resp,
    
    //-----------------------------------------
    // Kênh AW (Địa chỉ ghi)
    //-----------------------------------------
    output reg  [ADDR_WIDTH-1:0]  awaddr,
    output reg  [7:0]             awlen,
    output reg  [2:0]             awsize,
    output reg  [1:0]             awburst,
    output reg                    awvalid,
    input  wire                   awready,
    
    //-----------------------------------------
    // Kênh W (Dữ liệu ghi)
    //-----------------------------------------
    output reg  [DATA_WIDTH-1:0]  wdata,
    output reg  [(DATA_WIDTH/8)-1:0] wstrb,
    output reg                    wlast,
    output reg                    wvalid,
    input  wire                   wready,
    
    //-----------------------------------------
    // Kênh B (Phản hồi ghi)
    //-----------------------------------------
    input  wire [1:0]             bresp,
    input  wire                   bvalid,
    output reg                    bready
);

    localparam IDLE       = 3'd0;
    localparam SEND_ADDR  = 3'd1;
    localparam SEND_DATA  = 3'd2;
    localparam WAIT_RESP  = 3'd3;

    reg [2:0] state, next_state;
    reg [7:0] beat_cnt;

    assign write_data_next = (state == SEND_DATA) && wvalid && wready;

    // Thanh ghi trạng thái FSM
    always @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            state <= IDLE;
            beat_cnt <= 8'd0;
            write_resp <= `AXI_RESP_OKAY;
        end else begin
            state <= next_state;
            
            if (state == SEND_ADDR && awvalid && awready) begin
                beat_cnt <= 8'd0;
            end else if (state == SEND_DATA && wvalid && wready) begin
                if (beat_cnt < burst_len) begin
                    beat_cnt <= beat_cnt + 1'b1;
                end
            end
            
            if (state == WAIT_RESP && bvalid && bready) begin
                write_resp <= bresp;
            end
        end
    end

    // Logic chuyển trạng thái FSM và ngõ ra
    always @(*) begin
        next_state = state;
        
        awvalid = 1'b0;
        awaddr  = target_addr;
        awlen   = burst_len;
        awsize  = burst_size;
        awburst = burst_type;
        
        wvalid  = 1'b0;
        wdata   = write_data_in;
        wstrb   = write_strb_in; // Lấy từ giao diện người dùng
        wlast   = 1'b0;
        
        bready  = 1'b0;
        write_done = 1'b0;
        
        case (state)
            IDLE: begin
                if (start_write) begin
                    next_state = SEND_ADDR;
                end
            end
            
            SEND_ADDR: begin
                awvalid = 1'b1;
                if (awvalid && awready) begin
                    next_state = SEND_DATA;
                end
            end
            
            SEND_DATA: begin
                wvalid = 1'b1;
                if (beat_cnt == burst_len) begin
                    wlast = 1'b1;
                end
                
                if (wvalid && wready && wlast) begin
                    next_state = WAIT_RESP;
                end
            end
            
            WAIT_RESP: begin
                bready = 1'b1;
                if (bvalid && bready) begin
                    write_done = 1'b1;
                    next_state = IDLE;
                end
            end
            
            default: next_state = IDLE;
        endcase
    end

endmodule
