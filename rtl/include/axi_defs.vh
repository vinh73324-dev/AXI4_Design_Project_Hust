`ifndef AXI_DEFS_VH
`define AXI_DEFS_VH

//================================
// Định nghĩa các giá trị mặc định
//================================

// Loại Burst (AxBURST)
`define AXI_BURST_FIXED 2'b00   // Địa chỉ không đổi
`define AXI_BURST_INCR  2'b01   // Địa chỉ tăng dần
`define AXI_BURST_WRAP  2'b10   // Địa chỉ quay vòng
`define AXI_BURST_RSVD  2'b11    // Reserved

// Loại Response (xRESP)
`define AXI_RESP_OKAY   2'b00 // Normal access success
`define AXI_RESP_EXOKAY 2'b01 // Exclusive access success
`define AXI_RESP_SLVERR 2'b10 // Slave error
`define AXI_RESP_DECERR 2'b11 // Decode error

// Transfer Size (AxSIZE) - Số byte trong một beat = 2^AxSIZE
`define AXI_SIZE_1_BYTE     3'b000
`define AXI_SIZE_2_BYTES    3'b001
`define AXI_SIZE_4_BYTES    3'b010
`define AXI_SIZE_8_BYTES    3'b011
`define AXI_SIZE_16_BYTES   3'b100
`define AXI_SIZE_32_BYTES   3'b101
`define AXI_SIZE_64_BYTES   3'b110
`define AXI_SIZE_128_BYTES  3'b111

`endif // AXI_DEFS_VH