
# PicoRV32 - hypothetical synchronous integration
# Target frequency: 60 MHz
# External timing assumptions are not measured specifications.

set clk_period 16.666666667

create_clock -name clk -period $clk_period [get_ports clk]

set_clock_transition 0.15 [get_clocks clk]
set_clock_uncertainty 0.25 [get_clocks clk]

# Native memory interface inputs
set memory_inputs [get_ports {mem_ready mem_rdata[*]}]

set_input_delay -clock clk -max 4.0 $memory_inputs
set_input_delay -clock clk -min 1.0 $memory_inputs

# Synchronous reset
# Reset remains explicitly timed.
set_input_delay -clock clk -max 4.0 [get_ports resetn]
set_input_delay -clock clk -min 1.0 [get_ports resetn]

# Optional interface inputs
# Retain timing constraints conservatively.
set optional_inputs [get_ports {
    pcpi_wr pcpi_rd[*] pcpi_wait pcpi_ready irq[*]
}]

set_input_delay -clock clk -max 4.0 $optional_inputs
set_input_delay -clock clk -min 1.0 $optional_inputs

# All output interfaces remain timed.
set_output_delay -clock clk -max 2.0 [all_outputs]
set_output_delay -clock clk -min -0.3 [all_outputs]

# External electrical environment
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -pin Y [all_inputs]

set_load 0.0334 [all_outputs]

# Preserve electrical constraints
set_max_transition 0.75 [current_design]
set_max_capacitance 0.2 [current_design]
set_max_fanout 10 [current_design]
