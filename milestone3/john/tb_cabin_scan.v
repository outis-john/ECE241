// tb_cabin_scan.v - checks the cabin screenscanner.
// Runs the scanner once into a fake 320x240 screen, then compares every pixel
// with what it should be: maze_tiles.txt says which tile, tile_rom.txt gives the
// pixel's colour code, tile_palette gives the colour.
// Uses maze_rom_sim.v and tile_rom_sim.v, so no Altera library is needed.
`timescale 1ns/1ns
module tb_cabin_scan;
    reg clk = 0, resetn = 0;
    always #5 clk = ~clk;

    wire [8:0] x, color;  wire [7:0] y;  wire write, done;
    screenscanner DUT (.clk(clk), .resetn(resetn), .x_out(x), .y_out(y),
                       .color_out(color), .write_out(write), .done(done));

    reg [8:0] fb [0:76799];
    integer writes = 0, i;
    always @(posedge clk)
        if (write) begin
            fb[y*320 + x] <= color;
            writes = writes + 1;
        end

    // expected picture
    reg [1:0] maze  [0:511];
    reg [3:0] tiles [0:1023];
    reg [3:0] ecode;  wire [8:0] ecolor;
    tile_palette exp_pal (.code(ecode), .color(ecolor));

    integer px, py, bad = 0;
    initial begin
        $readmemb("maze_tiles.txt", maze);
        $readmemb("tile_rom.txt", tiles);
        for (i = 0; i < 76800; i = i + 1) fb[i] = 9'bx;
        repeat (3) @(posedge clk);  resetn = 1;
        wait (done);
        repeat (5) @(posedge clk);                    // last pixels come 2 clocks after done
        for (py = 0; py < 240; py = py + 1)
            for (px = 0; px < 320; px = px + 1) begin
                ecode = tiles[maze[(py/16)*32 + px/16]*256 + (py%16)*16 + px%16];
                #1;
                if (fb[py*320+px] !== ecolor) begin
                    if (bad < 5) $display("  wrong pixel (%0d,%0d): got %b want %b", px, py, fb[py*320+px], ecolor);
                    bad = bad + 1;
                end
            end
        if (writes != 76800) $display("FAIL: %0d pixels written, expected 76800", writes);
        if (bad == 0 && writes == 76800) $display("CABIN_SCAN PASS: all 76800 pixels correct");
        else                             $display("CABIN_SCAN FAIL: %0d wrong pixels", bad);
        $stop;
    end
endmodule
