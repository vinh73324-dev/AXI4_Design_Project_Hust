# wave.do – GTKWave signal group definitions
# Open with: gtkwave build/tb_system_top.vcd sim/scripts/wave.do
#
# Usage: gtkwave build/tb_system_top.vcd -S sim/scripts/wave.do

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
add wave -hex tb_system_top/dut/AWID
add wave -hex tb_system_top/dut/AWADDR
add wave -hex tb_system_top/dut/AWLEN
add wave     tb_system_top/dut/AWSIZE
add wave     tb_system_top/dut/AWBURST
add wave     tb_system_top/dut/AWVALID
add wave     tb_system_top/dut/AWREADY

# ---- W Channel ----
add wave -divider "W Channel"
add wave -hex tb_system_top/dut/WDATA
add wave -hex tb_system_top/dut/WSTRB
add wave     tb_system_top/dut/WLAST
add wave     tb_system_top/dut/WVALID
add wave     tb_system_top/dut/WREADY

# ---- B Channel ----
add wave -divider "B Channel"
add wave -hex tb_system_top/dut/BID
add wave     tb_system_top/dut/BRESP
add wave     tb_system_top/dut/BVALID
add wave     tb_system_top/dut/BREADY

# ---- AR Channel ----
add wave -divider "AR Channel"
add wave -hex tb_system_top/dut/ARID
add wave -hex tb_system_top/dut/ARADDR
add wave -hex tb_system_top/dut/ARLEN
add wave     tb_system_top/dut/ARSIZE
add wave     tb_system_top/dut/ARBURST
add wave     tb_system_top/dut/ARVALID
add wave     tb_system_top/dut/ARREADY

# ---- R Channel ----
add wave -divider "R Channel"
add wave -hex tb_system_top/dut/RID
add wave -hex tb_system_top/dut/RDATA
add wave     tb_system_top/dut/RRESP
add wave     tb_system_top/dut/RLAST
add wave     tb_system_top/dut/RVALID
add wave     tb_system_top/dut/RREADY

run -all
