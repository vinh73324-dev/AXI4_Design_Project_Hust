# compile.do – Source file list for Icarus Verilog -f flag
# Usage (from project root AXI4_Design_Project_Hust/):
#   iverilog -g2012 -I rtl/include -o build/sim.vvp -f sim/scripts/compile.do sim/tb/tb_system_top.sv
#
# OR from parent directory New_AXI4_Pj/:
#   iverilog -g2012 -I AXI4_Design_Project_Hust/rtl/include -o AXI4_Design_Project_Hust/build/sim.vvp -f AXI4_Design_Project_Hust/sim/scripts/compile.do AXI4_Design_Project_Hust/sim/tb/tb_system_top.sv

# ---- Common ----
AXI4_Design_Project_Hust/rtl/common/axi_beat_counter.v
AXI4_Design_Project_Hust/rtl/common/axi_address_generator.v
AXI4_Design_Project_Hust/rtl/common/axi_wrap_boundary.v
AXI4_Design_Project_Hust/rtl/common/axi_wstrb_apply.v

# ---- Master ----
AXI4_Design_Project_Hust/rtl/master/axi_master_write.v
AXI4_Design_Project_Hust/rtl/master/axi_master_read.v
AXI4_Design_Project_Hust/rtl/master/axi_master_ctrl.v

# ---- Slave ----
AXI4_Design_Project_Hust/rtl/slave/memory_model.v
AXI4_Design_Project_Hust/rtl/slave/axi_response_logic.v
AXI4_Design_Project_Hust/rtl/slave/axi_slave_write_fsm.v
AXI4_Design_Project_Hust/rtl/slave/axi_slave_read_fsm.v
AXI4_Design_Project_Hust/rtl/slave/axi_slave_controller.v

# ---- Interconnect ----
AXI4_Design_Project_Hust/rtl/interconnect/address_decoder.v
AXI4_Design_Project_Hust/rtl/interconnect/read_data_mux.v
AXI4_Design_Project_Hust/rtl/interconnect/write_router.v

# ---- Peripheral ----
AXI4_Design_Project_Hust/rtl/peripheral/fifo_peripheral.v

# ---- Top ----
AXI4_Design_Project_Hust/rtl/top/axi_system_top.v
