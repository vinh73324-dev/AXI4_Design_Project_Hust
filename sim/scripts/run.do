# run.do – ModelSim / QuestaSim simulation script
# Usage:
#   Open ModelSim/QuestaSim, change directory (cd) to the project root:
#     cd {C:/Users/acer/OneDrive/Documents/9.KTMT/AXI4_Design_Project_Hust}
#   Execute the script:
#     do sim/scripts/run.do

# 1. Close any active simulation
quit -sim

# 2. Create and map the work library safely inside the build directory
# If it already exists, we compile into it directly to avoid locked directory errors
if {![file exists build/work]} {
    file mkdir build
    vlib build/work
    vmap work build/work
}

# 3. Compile include files and all RTL source files from compile.do list
echo "INFO: Compiling RTL source files..."
vlog -sv -work work +incdir+rtl/include -f sim/scripts/compile.do

# 4. Compile the top-level testbench
echo "INFO: Compiling top-level testbench..."
vlog -sv -work work +incdir+rtl/include sim/tb/tb_system_top.v

# 5. Start simulation with optimization arguments and direct WLF to build directory
echo "INFO: Starting simulation..."
vsim -voptargs="+acc" -wlf build/vsim.wlf work.tb_system_top

# 6. Load wave configurations
if [file exists sim/scripts/wave.do] {
    echo "INFO: Loading wave configurations from wave.do..."
    do sim/scripts/wave.do
} else {
    echo "WARNING: wave.do not found. No waves loaded."
}

# 7. Run the simulation to the end
echo "INFO: Running simulation..."
run -all

