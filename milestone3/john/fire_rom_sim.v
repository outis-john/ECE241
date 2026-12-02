// fire_rom_sim.v - SIMULATION-ONLY copy of fire_rom (do NOT add to Quartus).
module fire_rom (address, clock, q);
    input  [10:0] address;
    input         clock;
    output reg [4:0] q;
    reg [4:0] mem [0:2047];
    initial $readmemb("fire.txt", mem);
    always @(posedge clock)
        q <= mem[address];
endmodule
