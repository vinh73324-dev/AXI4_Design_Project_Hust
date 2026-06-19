`timescale 1ns / 1ps

`include "../include/axi_defs.vh"

module axi_master_read #(
    parameter ADDR_WIDTH = 32,
    parameter DATA_WIDTH = 32
) (
    input  wire                   clk,
    input  wire                   resetn,
    
    //-----------------------------------------
    // Giao diện người dùng / Logic điều khiển
    //-----------------------------------------
    input  wire                   start_read,
    input  wire [ADDR_WIDTH-1:0]  target_addr,
    input  wire [7:0]             burst_len,
    input  wire [2:0]             burst_size,
    input  wire [1:0]             burst_type,
    
    // Giao tiếp dữ liệu nội bộ
    output reg  [DATA_WIDTH-1:0]  read_data_out,
    output reg                    read_data_valid, // Có dữ liệu đọc mới hợp lệ
    
    output reg                    read_done,
    output reg  [1:0]             read_resp,
    
    //-----------------------------------------
    // Kênh AR (Địa chỉ đọc)
    //-----------------------------------------
    output reg  [ADDR_WIDTH-1:0]  araddr,
    output reg  [7:0]             arlen,
    output reg  [2:0]             arsize,
    output reg  [1:0]             arburst,
    output reg                    arvalid,
    input  wire                   arready,
    
    //-----------------------------------------
    // Kênh R (Dữ liệu đọc)
    //-----------------------------------------
    input  wire [DATA_WIDTH-1:0]  rdata,
    input  wire [1:0]             rresp,
    input  wire                   rlast,
    input  wire                   rvalid,
    output reg                    rready
);

    localparam IDLE       = 2'd0;
    localparam SEND_ADDR  = 2'd1;
    localparam WAIT_DATA  = 2'd2;

    reg [1:0] state, next_state;

    // Thanh ghi trạng thái FSM
    always @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            state <= IDLE;
        end else begin
            state <= next_state;
        end
    end

    // Logic chuyển trạng thái FSM và ngõ ra
    always @(*) begin
        next_state = state;
        
        arvalid = 1'b0;
        araddr  = target_addr;
        arlen   = burst_len;
        arsize  = burst_size;
        arburst = burst_type;
        
        rready  = 1'b0;
        
        read_done       = 1'b0;
        read_resp       = `AXI_RESP_OKAY;
        read_data_out   = rdata;
        read_data_valid = 1'b0;
        
        case (state)
            IDLE: begin
                if (start_read) begin
                    next_state = SEND_ADDR;
                end
            end
            
            SEND_ADDR: begin
                arvalid = 1'b1;
                if (arvalid && arready) begin
                    next_state = WAIT_DATA;
                end
            end
            
            WAIT_DATA: begin
                rready = 1'b1; // Master luôn sẵn sàng nhận dữ liệu trong mô hình đơn giản này
                
                if (rvalid && rready) begin
                    read_data_valid = 1'b1;
                    read_resp       = rresp;
                    
                    if (rlast) begin
                        read_done = 1'b1;
                        next_state = IDLE;
                    end
                end
            end
            
            default: next_state = IDLE;
        endcase
    end

endmodule
