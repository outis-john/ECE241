# cabin_scan.do - ModelSim: in the Transcript, cd to the cabin_test folder, then: do cabin_scan.do
vlib work
vlog +incdir+. maze_rom_sim.v tile_rom_sim.v tile_palette.v screenscanner.v tb_cabin_scan.v
vsim work.tb_cabin_scan
add wave -radix unsigned /tb_cabin_scan/DUT/x /tb_cabin_scan/DUT/y /tb_cabin_scan/DUT/tile /tb_cabin_scan/DUT/code
add wave -radix unsigned /tb_cabin_scan/x /tb_cabin_scan/y
add wave -radix octal /tb_cabin_scan/color
add wave /tb_cabin_scan/write /tb_cabin_scan/done
run -all
