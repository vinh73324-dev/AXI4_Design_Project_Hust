# compile.tcl – Vivado xvlog/xelab compile script
# Replaces compile.do (Icarus/ModelSim)
#
# Usage (from project root):
#   vivado -mode batch -source sim/scripts/compile.tcl -log build/vivado.log -journal build/vivado.jou
#   — or call from run.tcl which invokes this automatically.
#
# This script compiles all RTL source files and the testbench using
# Vivado's xvlog (Verilog compiler) and xelab (elaborator).
# =====================================================================

# ---- Configuration ----
set script_path [file normalize [info script]]
set proj_root   [file dirname [file dirname [file dirname $script_path]]]
set inc_dir     "$proj_root/rtl/include"
set build_dir   "$proj_root/build"

# Create build directory if it does not exist
file mkdir $build_dir

# Change working directory to build_dir to keep root clean of temp/log files
cd $build_dir

# ---- Source file list (mirrors compile.do) ----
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

# ---- Testbench ----
set tb_file "sim/tb/tb_system_top.v"

# ---- Step 1: Compile all Verilog sources with xvlog ----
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

# Compile RTL sources (Verilog-2001 mode; use -sv for SystemVerilog)
exec xvlog -i $inc_dir \
    --work work \
    --log $build_dir/xvlog_rtl.log \
    {*}[lmap f $src_files {set _ "$proj_root/$f"}]

puts "INFO: RTL compilation complete."

# ---- Step 2: Compile testbench ----
puts "INFO: ============================================"
puts "INFO: Compiling testbench with xvlog..."
puts "INFO: ============================================"

exec xvlog -i $inc_dir \
    --work work \
    --log $build_dir/xvlog_tb.log \
    "$proj_root/$tb_file"

puts "INFO: Testbench compilation complete."

# ---- Step 3: Elaborate design with xelab ----
puts "INFO: ============================================"
puts "INFO: Elaborating design with xelab..."
puts "INFO: ============================================"

exec xelab work.tb_system_top \
    -debug typical \
    -s tb_system_top_sim \
    --log $build_dir/xelab.log

puts "INFO: Elaboration complete. Snapshot: tb_system_top_sim"

# Change working directory back to project root
cd $proj_root
