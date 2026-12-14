
# PicoRV32 standalone ASIC timing constraints
# Experimental synchronous interface timing model
# Technology: SKY130A

# Clock definition
set clk_period 40.0

create_clock -name clk -period $clk_period [get_ports clk]

set_clock_transition 0.15 [get_clocks clk]
set_clock_uncertainty 0.25 [get_clocks clk]

# Input ports excluding the primary clock
set data_inputs [all_inputs -no_clocks]

# External input timing
set_input_delay -clock [get_clocks clk] -max 8.0 $data_inputs
set_input_delay -clock [get_clocks clk] -min 0.5 $data_inputs

# External output timing
set_output_delay -clock [get_clocks clk] -max 8.0 [all_outputs]
set_output_delay -clock [get_clocks clk] -min -0.5 [all_outputs]

# External driving cell
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -pin Y [all_inputs]

# Output load in pF
set_load 0.0334 [all_outputs]

# Electrical design constraints
set_max_transition 0.75 [current_design]
set_max_capacitance 0.2 [current_design]
set_max_fanout 10 [current_design]
