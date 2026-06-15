# wave.tcl – Vivado xsim Waveform Configuration (replaces wave.do for ModelSim)
#
# This script is sourced by run.tcl during xsim simulation.
# It adds key signals to the xsim waveform viewer (and to VCD logging).
#
# Usage:
#   Automatically sourced by run.tcl, or manually in xsim GUI:
#     source sim/scripts/wave.tcl
# =====================================================================

# Helper: add_wave wrapper that catches errors for missing signals
proc safe_add_wave {signal_path} {
    if {[catch {add_wave $signal_path} err]} {
        puts "WARNING: Could not add wave for $signal_path: $err"
    }
}

# ---- Clock & Reset ----
puts "INFO: Adding Clock & Reset signals..."
add_wave /tb_system_top/clk
add_wave /tb_system_top/rst_n

# ---- User Control ----
puts "INFO: Adding User Control signals..."
add_wave /tb_system_top/start
add_wave /tb_system_top/op_write
add_wave /tb_system_top/addr
add_wave /tb_system_top/burst_len
add_wave /tb_system_top/burst_size
add_wave /tb_system_top/burst_type
add_wave /tb_system_top/wdata
add_wave /tb_system_top/wstrb
add_wave /tb_system_top/done
add_wave /tb_system_top/rdata
add_wave /tb_system_top/resp

# ---- Handshake outputs ----
puts "INFO: Adding Handshake signals..."
safe_add_wave /tb_system_top/wdata_next
safe_add_wave /tb_system_top/rdata_valid

# ---- AW Channel (Write Address) ----
puts "INFO: Adding AW Channel signals..."
safe_add_wave /tb_system_top/dut/m_awaddr
safe_add_wave /tb_system_top/dut/m_awlen
safe_add_wave /tb_system_top/dut/m_awsize
safe_add_wave /tb_system_top/dut/m_awburst
safe_add_wave /tb_system_top/dut/m_awvalid
safe_add_wave /tb_system_top/dut/m_awready

# ---- W Channel (Write Data) ----
puts "INFO: Adding W Channel signals..."
safe_add_wave /tb_system_top/dut/m_wdata
safe_add_wave /tb_system_top/dut/m_wstrb
safe_add_wave /tb_system_top/dut/m_wlast
safe_add_wave /tb_system_top/dut/m_wvalid
safe_add_wave /tb_system_top/dut/m_wready

# ---- B Channel (Write Response) ----
puts "INFO: Adding B Channel signals..."
safe_add_wave /tb_system_top/dut/m_bresp
safe_add_wave /tb_system_top/dut/m_bvalid
safe_add_wave /tb_system_top/dut/m_bready

# ---- AR Channel (Read Address) ----
puts "INFO: Adding AR Channel signals..."
safe_add_wave /tb_system_top/dut/m_araddr
safe_add_wave /tb_system_top/dut/m_arlen
safe_add_wave /tb_system_top/dut/m_arsize
safe_add_wave /tb_system_top/dut/m_arburst
safe_add_wave /tb_system_top/dut/m_arvalid
safe_add_wave /tb_system_top/dut/m_arready

# ---- R Channel (Read Data) ----
puts "INFO: Adding R Channel signals..."
safe_add_wave /tb_system_top/dut/m_rdata
safe_add_wave /tb_system_top/dut/m_rresp
safe_add_wave /tb_system_top/dut/m_rlast
safe_add_wave /tb_system_top/dut/m_rvalid
safe_add_wave /tb_system_top/dut/m_rready

puts "INFO: Waveform configuration loaded successfully."
