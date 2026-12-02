// sprite_rom_sim.v - SIMULATION-ONLY copy of sprite_rom (do NOT add to Quartus).
// Use it in ModelSim instead of sprite_rom.v if the altera_mf library is missing.
// 2560 words: players 0..2047, fireball 2048..2303, math bullets 2304..2559.
module sprite_rom (address, clock, q);
    input  [11:0] address;
    input         clock;
    output reg [3:0] q;
    reg [3:0] mem [0:2559];
    initial $readmemb("player_sprites.txt", mem);
    always @(posedge clock)
        q <= mem[address];
endmodule
