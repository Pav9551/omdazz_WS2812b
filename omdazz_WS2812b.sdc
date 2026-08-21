create_clock -period 20 -name CLOCK_50 [get_ports CLOCK_50]
set_input_delay  -clock CLOCK_50 7.0 [all_inputs] -add_delay 
set_output_delay -clock CLOCK_50 7.0 [all_outputs] -add_delay 

derive_clock_uncertainty
