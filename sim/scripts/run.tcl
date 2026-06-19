# run.tcl – Kịch bản mô phỏng Vivado xsim (thay thế run.do của ModelSim)
#
# Cách dùng (từ thư mục gốc AXI4_Design_Project_Hust/):
#   vivado -mode batch -source sim/scripts/run.tcl -log build/vivado.log -journal build/vivado.jou
#
# Kịch bản này thực hiện toàn bộ luồng mô phỏng:
#   1. Biên dịch tất cả RTL + testbench (xvlog)
#   2. Liên kết và tối ưu thiết kế     (xelab)
#   3. Chạy mô phỏng                   (xsim)
# =====================================================================

# ---- Cấu hình đường dẫn ----
set script_path [file normalize [info script]]
set proj_root   [file dirname [file dirname [file dirname $script_path]]]
set inc_dir     "$proj_root/rtl/include"
set build_dir   "$proj_root/build"
set wave_tcl    "$proj_root/sim/scripts/wave.tcl"

# Tạo thư mục build nếu chưa tồn tại
file mkdir $build_dir

# Chuyển thư mục làm việc sang build_dir để các tệp tạm của Vivado
# (như xsim.dir, logs, journals, playback, v.v.) được tạo ra bên trong thư mục build.
cd $build_dir

# ---- Danh sách tệp nguồn RTL ----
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
set tb_file "sim/tb/tb_system_top.v"

# =====================================================================
# Bước 1: Biên dịch các tệp nguồn RTL
# =====================================================================
puts "================================================================"
puts " Step 1/4: Compiling RTL source files (xvlog)..."
puts "================================================================"

foreach f $src_files {
    set full_path "$proj_root/$f"
    if {![file exists $full_path]} {
        puts "ERROR: Source file not found: $full_path"
        exit 1
    }
}

exec xvlog -i $inc_dir \
    --work work \
    --log $build_dir/xvlog_rtl.log \
    --nolog \
    {*}[lmap f $src_files {set _ "$proj_root/$f"}]

puts "  -> RTL compilation OK"

# =====================================================================
# Bước 2: Biên dịch testbench
# =====================================================================
puts "================================================================"
puts " Step 2/4: Compiling testbench (xvlog)..."
puts "================================================================"

exec xvlog -i $inc_dir \
    --work work \
    --log $build_dir/xvlog_tb.log \
    --nolog \
    "$proj_root/$tb_file"

puts "  -> Testbench compilation OK"

# =====================================================================
# Bước 3: Liên kết và tối ưu thiết kế (Elaborate)
# =====================================================================
puts "================================================================"
puts " Step 3/4: Elaborating design (xelab)..."
puts "================================================================"

exec xelab work.tb_system_top \
    -debug typical \
    -s tb_system_top_sim \
    --log $build_dir/xelab.log \
    --nolog

puts "  -> Elaboration OK (snapshot: tb_system_top_sim)"

# =====================================================================
# Bước 4: Chạy mô phỏng
# =====================================================================
puts "================================================================"
puts " Step 4/4: Running simulation (xsim)..."
puts "================================================================"

# Tạo tệp lệnh TCL cho xsim khi đang chạy
set xsim_cmd_file "$build_dir/xsim_run.tcl"
set fh [open $xsim_cmd_file w]

# Nạp cấu hình giản đồ sóng nếu wave.tcl tồn tại
if {[file exists $wave_tcl]} {
    puts $fh "# Load waveform configuration"
    puts $fh "source $wave_tcl"
}

# Xuất tất cả tín hiệu ra tệp VCD để xem bằng công cụ ngoài (tùy chọn)
puts $fh "open_vcd $build_dir/tb_system_top.vcd"
puts $fh "log_vcd \[get_objects -r /tb_system_top/*\]"

# Chạy mô phỏng đến khi hoàn thành
puts $fh "run all"

# Đóng tệp VCD và thoát
puts $fh "close_vcd"
puts $fh "quit"

close $fh

# Thực thi xsim với kịch bản lệnh đã tạo
exec xsim tb_system_top_sim \
    -tclbatch $xsim_cmd_file \
    --log $build_dir/xsim.log \
    --wdb $build_dir/tb_system_top.wdb

puts ""
puts "================================================================"
puts " Simulation complete!"
puts " Logs:      $build_dir/xvlog_rtl.log"
puts "            $build_dir/xvlog_tb.log"
puts "            $build_dir/xelab.log"
puts "            $build_dir/xsim.log"
puts " VCD file:  $build_dir/tb_system_top.vcd"
puts " WDB file:  $build_dir/tb_system_top.wdb"
puts "================================================================"

# Chuyển thư mục làm việc quay lại thư mục gốc dự án
cd $proj_root
