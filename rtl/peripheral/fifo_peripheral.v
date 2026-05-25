`timescale 1ns / 1ps

`include "../include/axi_defs.vh"

//===============================================
// FIFO peripheral đơn giản (mô phỏng WRAP burst)
//===============================================

module fifo_peripheral #(
    parameter ADDR_WIDTH = 32,
    parameter DATA_WIDTH = 32,
    parameter FIFO_DEPTH = 16
) (
    input  wire                   clk,
    input  wire                   resetn,
    
    // Kênh AW
    input  wire [ADDR_WIDTH-1:0]  awaddr,
    input  wire [7:0]             awlen,
    input  wire [2:0]             awsize,
    input  wire [1:0]             awburst,
    input  wire                   awvalid,
    output reg                    awready,

    // Kênh W
    input  wire [DATA_WIDTH-1:0]  wdata,
    input  wire [(DATA_WIDTH/8)-1:0] wstrb,
    input  wire                   wlast,
    input  wire                   wvalid,
    output reg                    wready,
    
    //-----------------------------------------
    // Kênh B
    //-----------------------------------------
    output reg  [1:0]             bresp,
    output reg                    bvalid,
    input  wire                   bready,

    // Kênh AR
    input  wire [ADDR_WIDTH-1:0]  araddr,
    input  wire [7:0]             arlen,
    input  wire [2:0]             arsize,
    input  wire [1:0]             arburst,
    input  wire                   arvalid,
    output reg                    arready,
    
    // Kênh R
    output wire [DATA_WIDTH-1:0]  rdata,
    output reg  [1:0]             rresp,
    output reg                    rlast,
    output reg                    rvalid,
    input  wire                   rready
);

    // Mảng FIFO đơn giản
    reg [DATA_WIDTH-1:0] fifo_mem [0:FIFO_DEPTH-1];
    reg [4:0] wr_ptr;
    reg [4:0] rd_ptr;
    reg [5:0] count;
    
    wire full  = (count == FIFO_DEPTH);
    wire empty = (count == 0);

    // Trạng thái cho Ghi
    reg [1:0] w_state;
    localparam W_IDLE = 2'd0;
    localparam W_DATA = 2'd1;
    localparam W_RESP = 2'd2;
    
    // Trạng thái cho Đọc
    reg [1:0] r_state;
    localparam R_IDLE = 2'd0;
    localparam R_DATA = 2'd1;
    
    reg [7:0] r_beat_cnt;
    reg [7:0] r_len_reg;

    // FSM Ghi và điều khiển FIFO
    always @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            wr_ptr <= 0;
            w_state <= W_IDLE;
            awready <= 1'b0;
            wready <= 1'b0;
            bvalid <= 1'b0;
            bresp <= `AXI_RESP_OKAY;
        end else begin
            case (w_state)
                W_IDLE: begin
                    awready <= 1'b1;
                    if (awvalid && awready) begin
                        awready <= 1'b0;
                        w_state <= W_DATA;
                    end
                end
                
                W_DATA: begin
                    wready <= !full; // Nếu đầy thì không nhận
                    if (wvalid && wready) begin
                        fifo_mem[wr_ptr] <= wdata;
                        wr_ptr <= wr_ptr + 1;
                        if (wlast) begin
                            wready <= 1'b0;
                            w_state <= W_RESP;
                        end
                    end
                end
                
                W_RESP: begin
                    bvalid <= 1'b1;
                    if (bvalid && bready) begin
                        bvalid <= 1'b0;
                        w_state <= W_IDLE;
                    end
                end
            endcase
        end
    end

    // FSM Đọc và điều khiển FIFO
    always @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            rd_ptr <= 0;
            r_state <= R_IDLE;
            arready <= 1'b0;
            rvalid <= 1'b0;
            rlast <= 1'b0;
            rresp <= `AXI_RESP_OKAY;
            r_beat_cnt <= 0;
        end else begin
            case (r_state)
                R_IDLE: begin
                    arready <= 1'b1;
                    if (arvalid && arready) begin
                        arready <= 1'b0;
                        r_len_reg <= arlen;
                        r_beat_cnt <= 0;
                        r_state <= R_DATA;
                    end
                end
                
                R_DATA: begin
                    if (!empty) begin
                        rvalid <= 1'b1;
                        rlast  <= (r_beat_cnt == r_len_reg);
                        
                        if (rvalid && rready) begin
                            rd_ptr <= rd_ptr + 1;
                            r_beat_cnt <= r_beat_cnt + 1;
                            if (rlast) begin
                                rvalid <= 1'b0;
                                rlast <= 1'b0;
                                r_state <= R_IDLE;
                            end
                        end
                    end else begin
                        rvalid <= 1'b0; // Chờ có dữ liệu trong FIFO
                    end
                end
            endcase
        end
    end

    // Quản lý biến đếm count của FIFO
    always @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            count <= 0;
        end else begin
            if ( (w_state == W_DATA && wvalid && wready) && !(r_state == R_DATA && rvalid && rready) ) begin
                count <= count + 1;
            end else if ( !(w_state == W_DATA && wvalid && wready) && (r_state == R_DATA && rvalid && rready) ) begin
                count <= count - 1;
            end
        end
    end

    // Gán dữ liệu đọc combinational để tránh trễ 1 chu kỳ clock
    assign rdata = fifo_mem[rd_ptr];

endmodule
