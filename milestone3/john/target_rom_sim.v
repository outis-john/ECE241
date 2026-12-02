// target_rom_sim.v - SIMULATION-ONLY copy of target_rom (do NOT add to Quartus).
// Same ports and timing as the Quartus ROM: data comes out one clock after the address.
module target_rom (address, clock, q);
    input  [10:0] address;
    input         clock;
    output reg [3:0] q;
    reg [3:0] mem [0:2047];
    initial $readmemb("target_faces.txt", mem);
    always @(posedge clock)
        q <= mem[address];
endmodule
