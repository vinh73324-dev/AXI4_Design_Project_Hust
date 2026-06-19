# wave.tcl – Cấu hình giản đồ sóng Vivado xsim (thay thế wave.do của ModelSim)
#
# Kịch bản này được gọi (source) bởi run.tcl trong quá trình mô phỏng bằng xsim.
# Nó thêm các tín hiệu chính vào trình xem giản đồ sóng xsim (và ghi log VCD).
#
# Cách dùng:
#   Tự động được gọi bởi run.tcl, hoặc chạy thủ công trong giao diện đồ họa xsim GUI:
#     source sim/scripts/wave.tcl
# =====================================================================

# Hàm bổ trợ: bao bọc add_wave để bắt lỗi nếu thiếu tín hiệu
proc safe_add_wave {signal_path} {
    if {[catch {add_wave $signal_path} err]} {
        puts "WARNING: Could not add wave for $signal_path: $err"
    }
}

# ---- Đồng hồ & Reset ----
puts "INFO: Adding Clock & Reset signals..."
add_wave /tb_system_top/clk
add_wave /tb_system_top/rst_n

# ---- Tín hiệu điều khiển của người dùng ----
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

# ---- Các đầu ra bắt tay (handshake) ----
puts "INFO: Adding Handshake signals..."
safe_add_wave /tb_system_top/wdata_next
safe_add_wave /tb_system_top/rdata_valid

# ---- Kênh AW (Địa chỉ ghi) ----
puts "INFO: Adding AW Channel signals..."
safe_add_wave /tb_system_top/dut/m_awaddr
safe_add_wave /tb_system_top/dut/m_awlen
safe_add_wave /tb_system_top/dut/m_awsize
safe_add_wave /tb_system_top/dut/m_awburst
safe_add_wave /tb_system_top/dut/m_awvalid
safe_add_wave /tb_system_top/dut/m_awready

# ---- Kênh W (Dữ liệu ghi) ----
puts "INFO: Adding W Channel signals..."
safe_add_wave /tb_system_top/dut/m_wdata
safe_add_wave /tb_system_top/dut/m_wstrb
safe_add_wave /tb_system_top/dut/m_wlast
safe_add_wave /tb_system_top/dut/m_wvalid
safe_add_wave /tb_system_top/dut/m_wready

# ---- Kênh B (Phản hồi ghi) ----
puts "INFO: Adding B Channel signals..."
safe_add_wave /tb_system_top/dut/m_bresp
safe_add_wave /tb_system_top/dut/m_bvalid
safe_add_wave /tb_system_top/dut/m_bready

# ---- Kênh AR (Địa chỉ đọc) ----
puts "INFO: Adding AR Channel signals..."
safe_add_wave /tb_system_top/dut/m_araddr
safe_add_wave /tb_system_top/dut/m_arlen
safe_add_wave /tb_system_top/dut/m_arsize
safe_add_wave /tb_system_top/dut/m_arburst
safe_add_wave /tb_system_top/dut/m_arvalid
safe_add_wave /tb_system_top/dut/m_arready

# ---- Kênh R (Dữ liệu đọc) ----
puts "INFO: Adding R Channel signals..."
safe_add_wave /tb_system_top/dut/m_rdata
safe_add_wave /tb_system_top/dut/m_rresp
safe_add_wave /tb_system_top/dut/m_rlast
safe_add_wave /tb_system_top/dut/m_rvalid
safe_add_wave /tb_system_top/dut/m_rready

puts "INFO: Waveform configuration loaded successfully."
