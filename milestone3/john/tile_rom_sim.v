// tile_rom_sim.v - SIMULATION-ONLY copy of tile_rom (do NOT add to Quartus).
// Same ports and timing as the Quartus ROM: data comes out one clock after the address.
module tile_rom (address, clock, q);
    input  [9:0] address;
    input        clock;
    output reg [3:0] q;
    reg [3:0] mem [0:1023];
    initial $readmemb("tile_rom.txt", mem);
    always @(posedge clock)
        q <= mem[address];
endmodule
