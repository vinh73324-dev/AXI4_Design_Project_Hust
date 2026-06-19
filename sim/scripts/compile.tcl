# compile.tcl – Kịch bản biên dịch Vivado xvlog/xelab
# Thay thế cho compile.do (Icarus/ModelSim)
#
# Cách dùng (từ thư mục gốc của dự án):
#   vivado -mode batch -source sim/scripts/compile.tcl -log build/vivado.log -journal build/vivado.jou
#   — hoặc được gọi từ run.tcl (tự động chạy kịch bản này).
#
# Kịch bản này biên dịch tất cả các tệp nguồn RTL và testbench bằng công cụ
# xvlog (trình biên dịch Verilog) và xelab (trình liên kết/tối ưu hóa thiết kế) của Vivado.
# =====================================================================

# ---- Cấu hình đường dẫn ----
set script_path [file normalize [info script]]
set proj_root   [file dirname [file dirname [file dirname $script_path]]]
set inc_dir     "$proj_root/rtl/include"
set build_dir   "$proj_root/build"

# Tạo thư mục build nếu chưa tồn tại
file mkdir $build_dir

# Chuyển thư mục làm việc sang build_dir để tránh các tệp tạm/log ghi vào thư mục gốc
cd $build_dir

# ---- Danh sách tệp nguồn RTL (tương ứng compile.do) ----
set src_files [list \
    rtl/common/axi_beat_counter.v       \
    rtl/common/axi_address_generator.v  \
    rtl/common/axi_wrap_boundary.v      \
    rtl/common/axi_wstrb_apply.v        \
    rtl/master/axi_master_write.v       \
    rtl/master/axi_master_read.v        \
    rtl/master/axi_master_ctrl.v        \
    rtl/slave/memory_model.v            \
    rtl/slave/axi_response_logic.v      \
    rtl/slave/axi_slave_write_fsm.v     \
    rtl/slave/axi_slave_read_fsm.v      \
    rtl/slave/axi_slave_controller.v    \
    rtl/interconnect/address_decoder.v  \
    rtl/interconnect/read_data_mux.v    \
    rtl/interconnect/write_router.v     \
    rtl/peripheral/fifo_peripheral.v    \
    rtl/top/axi_system_top.v            \
]

# ---- Tệp Testbench ----
set tb_file "sim/tb/tb_system_top.v"

# ---- Bước 1: Biên dịch tất cả mã nguồn Verilog bằng xvlog ----
puts "INFO: ============================================"
puts "INFO: Compiling RTL source files with xvlog..."
puts "INFO: ============================================"

foreach f $src_files {
    set full_path "$proj_root/$f"
    if {![file exists $full_path]} {
        puts "ERROR: Source file not found: $full_path"
        exit 1
    }
}

# Biên dịch nguồn RTL (chế độ Verilog-2001; sử dụng -sv cho SystemVerilog)
exec xvlog -i $inc_dir \
    --work work \
    --log $build_dir/xvlog_rtl.log \
    {*}[lmap f $src_files {set _ "$proj_root/$f"}]

puts "INFO: RTL compilation complete."

# ---- Bước 2: Biên dịch testbench ----
puts "INFO: ============================================"
puts "INFO: Compiling testbench with xvlog..."
puts "INFO: ============================================"

exec xvlog -i $inc_dir \
    --work work \
    --log $build_dir/xvlog_tb.log \
    "$proj_root/$tb_file"

puts "INFO: Testbench compilation complete."

# ---- Bước 3: Liên kết và tối ưu hóa thiết kế bằng xelab ----
puts "INFO: ============================================"
puts "INFO: Elaborating design with xelab..."
puts "INFO: ============================================"

exec xelab work.tb_system_top \
    -debug typical \
    -s tb_system_top_sim \
    --log $build_dir/xelab.log

puts "INFO: Elaboration complete. Snapshot: tb_system_top_sim"

# Chuyển thư mục làm việc quay lại thư mục gốc dự án
cd $proj_root
