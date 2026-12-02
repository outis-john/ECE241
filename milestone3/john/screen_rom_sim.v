// screen_rom_sim.v - SIMULATION-ONLY copy of screen_rom (do NOT add to Quartus).
module screen_rom (address, clock, q);
    input  [18:0] address;
    input         clock;
    output reg [4:0] q;
    reg [4:0] mem [0:307199];
    initial $readmemb("screens.txt", mem);
    always @(posedge clock)
        q <= mem[address];
endmodule
