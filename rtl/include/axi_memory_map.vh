`ifndef AXI_MEMORY_MAP_VH
`define AXI_MEMORY_MAP_VH

//=======================================
// Thiết lập vùng địa chỉ cho RAM và FIFO 
//=======================================

// Hệ thống 32-bit Address
`define ADDR_WIDTH 32

//-----------------------------------------------------------------------------
// Vùng nhớ RAM (Memory Slave) - Giả sử 4KB RAM (từ 0x0000_0000 đến 0x0000_0FFF)
//-----------------------------------------------------------------------------
`define RAM_BASE_ADDR   32'h0000_0000
`define RAM_HIGH_ADDR   32'h0000_0FFF

//-----------------------------------------------------------------------------
// Vùng nhớ Peripheral FIFO (từ 0x4000_0000 đến 0x4000_000F)
//-----------------------------------------------------------------------------
`define FIFO_BASE_ADDR  32'h4000_0000
`define FIFO_HIGH_ADDR  32'h4000_000F

`endif