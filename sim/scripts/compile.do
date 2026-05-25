# compile.do – Source file list for Icarus Verilog -f flag
# Usage (from project root):
#   iverilog -g2012 -I rtl/include -o build/sim.vvp -f sim/scripts/compile.do sim/tb/tb_system_top.v

# ---- Common ----
rtl/common/axi_beat_counter.v
rtl/common/axi_address_generator.v
rtl/common/axi_wrap_boundary.v
rtl/common/axi_wstrb_apply.v

# ---- Master ----
rtl/master/axi_master_write.v
rtl/master/axi_master_read.v
rtl/master/axi_master_ctrl.v

# ---- Slave ----
rtl/slave/memory_model.v
rtl/slave/axi_response_logic.v
rtl/slave/axi_slave_write_fsm.v
rtl/slave/axi_slave_read_fsm.v
rtl/slave/axi_slave_controller.v

# ---- Interconnect ----
rtl/interconnect/address_decoder.v
rtl/interconnect/read_data_mux.v
rtl/interconnect/write_router.v

# ---- Peripheral ----
rtl/peripheral/fifo_peripheral.v

# ---- Top ----
rtl/top/axi_system_top.v
