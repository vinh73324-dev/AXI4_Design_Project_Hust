# run.tcl – Vivado xsim simulation script (replaces run.do for ModelSim)
#
# Usage (from project root AXI4_Design_Project_Hust/):
#   vivado -mode batch -source sim/scripts/run.tcl -log build/vivado.log -journal build/vivado.jou
#
# This script performs the full simulation flow:
#   1. Compile all RTL + testbench  (xvlog)
#   2. Elaborate the design         (xelab)
#   3. Run simulation               (xsim)
# =====================================================================

# ---- Configuration ----
set script_path [file normalize [info script]]
set proj_root   [file dirname [file dirname [file dirname $script_path]]]
set inc_dir     "$proj_root/rtl/include"
set build_dir   "$proj_root/build"
set wave_tcl    "$proj_root/sim/scripts/wave.tcl"

# Create build directory if it does not exist
file mkdir $build_dir

# Change working directory to build_dir so that Vivado simulation temp/junk files
# (like xsim.dir, logs, journals, playback, etc.) are generated inside the build folder.
cd $build_dir

# ---- Source file list ----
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
# Step 1: Compile RTL sources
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
# Step 2: Compile testbench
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
# Step 3: Elaborate design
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
# Step 4: Run simulation
# =====================================================================
puts "================================================================"
puts " Step 4/4: Running simulation (xsim)..."
puts "================================================================"

# Build the xsim TCL command file on the fly
set xsim_cmd_file "$build_dir/xsim_run.tcl"
set fh [open $xsim_cmd_file w]

# Load waveform configuration if wave.tcl exists
if {[file exists $wave_tcl]} {
    puts $fh "# Load waveform configuration"
    puts $fh "source $wave_tcl"
}

# Dump all signals to VCD for external viewers (optional)
puts $fh "open_vcd $build_dir/tb_system_top.vcd"
puts $fh "log_vcd \[get_objects -r /tb_system_top/*\]"

# Run to completion
puts $fh "run all"

# Close VCD and quit
puts $fh "close_vcd"
puts $fh "quit"

close $fh

# Execute xsim with the generated command file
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

# Change working directory back to project root
cd $proj_root
