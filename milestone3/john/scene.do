# scene.do - ModelSim: in the Transcript, cd to the cabin_test folder, then: do scene.do
vlib work
vlog +incdir+. tile_rom_sim.v tile_palette.v floor_color.v target_rom_sim.v target_palette.v sprite_rom_sim.v sprite_palette.v fireball_palette.v sprite_painter.v target_painter.v bullet_painter.v scene_draw.v tb_scene.v
vsim work.tb_scene
add wave -radix unsigned /tb_scene/sd/state /tb_scene/sd/step /tb_scene/sd/math_sel
add wave /tb_scene/sp_start /tb_scene/sp_done /tb_scene/tp_start /tb_scene/tp_done /tb_scene/bp_start /tb_scene/bp_done
add wave -radix unsigned /tb_scene/vx /tb_scene/vy
add wave -radix binary /tb_scene/vcol
add wave /tb_scene/vwrite
run -all
