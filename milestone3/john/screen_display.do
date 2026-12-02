# screen_display.do - ModelSim: cd to the milestone3 folder, then: do screen_display.do
vlib work
vlog +incdir+. screen_rom_sim.v fire_rom_sim.v screen_palette.v screen_display.v tb_screen_display.v
vsim work.tb_screen_display
add wave -radix unsigned /tb_screen_display/game_state /tb_screen_display/winner
add wave -radix unsigned /tb_screen_display/DUT/state /tb_screen_display/DUT/shown /tb_screen_display/DUT/frame
add wave -radix unsigned /tb_screen_display/x /tb_screen_display/y
add wave -radix octal /tb_screen_display/color
add wave /tb_screen_display/write
run -all
