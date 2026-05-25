# wave.do – ModelSim / QuestaSim Waveform Configuration
# This script adds signals to the wave window during ModelSim/QuestaSim simulation.

# ---- Clock & Reset ----
add wave -divider "Clock & Reset"
add wave -color cyan  tb_system_top/clk
add wave -color red   tb_system_top/rst_n

# ---- User Control ----
add wave -divider "User Control"
add wave tb_system_top/start
add wave tb_system_top/op_write
add wave -hex tb_system_top/addr
add wave -hex tb_system_top/burst_len
add wave     tb_system_top/burst_size
add wave     tb_system_top/burst_type
add wave -hex tb_system_top/wdata
add wave -hex tb_system_top/wstrb
add wave tb_system_top/done
add wave -hex tb_system_top/rdata
add wave     tb_system_top/resp

# ---- AW Channel ----
add wave -divider "AW Channel"
add wave -hex tb_system_top/dut/m_awaddr
add wave -hex tb_system_top/dut/m_awlen
add wave     tb_system_top/dut/m_awsize
add wave     tb_system_top/dut/m_awburst
add wave     tb_system_top/dut/m_awvalid
add wave     tb_system_top/dut/m_awready

# ---- W Channel ----
add wave -divider "W Channel"
add wave -hex tb_system_top/dut/m_wdata
add wave -hex tb_system_top/dut/m_wstrb
add wave     tb_system_top/dut/m_wlast
add wave     tb_system_top/dut/m_wvalid
add wave     tb_system_top/dut/m_wready

# ---- B Channel ----
add wave -divider "B Channel"
add wave     tb_system_top/dut/m_bresp
add wave     tb_system_top/dut/m_bvalid
add wave     tb_system_top/dut/m_bready

# ---- AR Channel ----
add wave -divider "AR Channel"
add wave -hex tb_system_top/dut/m_araddr
add wave -hex tb_system_top/dut/m_arlen
add wave     tb_system_top/dut/m_arsize
add wave     tb_system_top/dut/m_arburst
add wave     tb_system_top/dut/m_arvalid
add wave     tb_system_top/dut/m_arready

# ---- R Channel ----
add wave -divider "R Channel"
add wave -hex tb_system_top/dut/m_rdata
add wave     tb_system_top/dut/m_rresp
add wave     tb_system_top/dut/m_rlast
add wave     tb_system_top/dut/m_rvalid
add wave     tb_system_top/dut/m_rready
