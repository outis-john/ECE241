// tb_screen_display.v - checks screen_display.
// A fake 320x240 screen records every pixel written. The test steps through:
//   start screen -> fire frame 1 -> fire frame 0 -> playing -> wizard wins ->
//   playing -> old man wins -> playing -> draw -> start again
// and compares the WHOLE screen with screens.txt / fire.txt each time.
// FIRE_TIME is shortened to 100,000 clocks here (12,500,000 = 0.25 s on the board).
`timescale 1ns/1ps
module tb_screen_display;
    reg clk = 0, resetn = 0;
    always #5 clk = ~clk;
    reg [1:0] game_state = 2'd0, winner = 2'd0;

    wire [8:0] x, color;  wire [7:0] y;  wire write, busy;
    screen_display DUT (.clk(clk), .resetn(resetn), .game_state(game_state), .winner(winner),
                        .x_out(x), .y_out(y), .color_out(color), .write_out(write), .busy(busy));
    defparam DUT.FIRE_TIME = 24'd100000;

    reg [8:0] fb [0:76799];
    integer offscreen = 0;
    always @(posedge clk)
        if (write) begin
            if (x >= 320 || y >= 240) offscreen = offscreen + 1;
            else fb[y*320 + x] <= color;
        end

    // expected picture
    reg [4:0] smem [0:307199];
    reg [4:0] fmem [0:2047];
    initial begin $readmemb("screens.txt", smem); $readmemb("fire.txt", fmem); end
    reg  [4:0] ecode;  wire [8:0] ecolor;
    screen_palette exp_pal (.code(ecode), .color(ecolor));

    integer px, py, bad, errors = 0, checks = 0;
    // screen s, with fire frame f in the fire area (f = -1: leave the screen as it is)
    task check(input integer s, input integer f, input [8*20:1] name);
        begin
            bad = 0;
            for (py = 0; py < 240; py = py + 1)
                for (px = 0; px < 320; px = px + 1) begin
                    if (f >= 0 && px >= 144 && px < 176 && py >= 192 && py < 224)
                        ecode = fmem[f*1024 + (py-192)*32 + (px-144)];
                    else
                        ecode = smem[s*76800 + py*320 + px];
                    #0.001;
                    if (fb[py*320+px] !== ecolor) begin
                        if (bad < 5) $display("  wrong pixel (%0d,%0d): got %b want %b", px, py, fb[py*320+px], ecolor);
                        bad = bad + 1;
                    end
                end
            checks = checks + 1;
            if (bad) begin errors = errors + 1; $display("FAIL %0s: %0d wrong pixels", name, bad); end
            else $display("ok   %0s", name);
        end
    endtask

    initial begin
        repeat (3) @(posedge clk);  resetn = 1;
        repeat (78000) @(posedge clk);   check(0, 0, "start screen");
        repeat (100000) @(posedge clk);  check(0, 1, "fire frame 1");     // first swap 100,000 clocks after the screen is drawn
        repeat (102000) @(posedge clk);  check(0, 0, "fire frame 0");     // second swap
        game_state = 2'd1;  repeat (100) @(posedge clk);
        game_state = 2'd2;  winner = 2'd1;  repeat (78000) @(posedge clk);  check(1, -1, "wizard wins");
        game_state = 2'd1;  repeat (100) @(posedge clk);
        game_state = 2'd2;  winner = 2'd2;  repeat (78000) @(posedge clk);  check(2, -1, "old man wins");
        game_state = 2'd1;  repeat (100) @(posedge clk);
        game_state = 2'd2;  winner = 2'd3;  repeat (78000) @(posedge clk);  check(3, -1, "draw");
        game_state = 2'd0;  winner = 2'd0;  repeat (78000) @(posedge clk);  check(0, 0, "back to start");
        if (offscreen) begin errors = errors + 1; $display("FAIL: %0d writes off screen", offscreen); end
        if (errors == 0) $display("SCREEN_TEST PASS: %0d screens correct", checks);
        else             $display("SCREEN_TEST FAIL: %0d problems", errors);
        $stop;
    end
endmodule
