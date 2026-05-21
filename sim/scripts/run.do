# run.do – Run simulation with Icarus Verilog (vvp)
# Usage (from project root):
#   vvp build/sim.vvp
#
# Or with plusargs for specific test:
#   vvp build/sim.vvp +test=write_read_verify

# Typical invocation:
#   vvp build/sim.vvp 2>&1 | tee build/sim.log

vvp build/sim.vvp
