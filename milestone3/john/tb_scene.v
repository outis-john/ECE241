// tb_scene.v - tests scene_draw + sprite_painter + target_painter + bullet_painter together.
// A fake 320x240 screen (fb) records every pixel written. After each change
// the whole screen is compared with what it should be:
//   path colour everywhere, the targets that are alive, P1's sprite, P2's sprite on top,
//   then the active bullets (middle of their tile, no background) on top.
// Uses sprite_rom_sim.v (reads player_sprites.txt), so no Altera library needed.
// Targets are the four faces from target_faces.txt; a target that is hit disappears.
// Cabin version: the background is the wooden floor (tile 0 of tile_rom.txt),
// looked up from the tile data here, not from floor_color.v, so it is an independent check.
`timescale 1ns/1ns
`include "params.vh"

module tb_scene;
    reg clk = 0, resetn = 0, maze_done = 0;
    always #5 clk = ~clk;

    // ---- what the game logic would output ----
    reg [8:0] p1x, p2x;  reg [7:0] p1y, p2y;  reg [1:0] p1f, p2f;
    reg       b1a, b2a;  reg [8:0] b1x, b2x;  reg [7:0] b1y, b2y;  reg [1:0] b1d;
    reg [1:0] t1a, t2a;      // p1_t_alive, p2_t_alive

    wire       sp_start, sp_done, sp_busy, sp_mode, sp_player;
    wire [4:0] sp_tx;  wire [3:0] sp_ty;  wire [1:0] sp_facing;
    wire       tp_start, tp_done, tp_busy, tp_mode;
    wire [1:0] tp_sel;
    wire [4:0] tp_tx;  wire [3:0] tp_ty;
    wire       bp_start, bp_done, bp_busy, bp_mode, bp_owner;
    wire [8:0] bp_x;   wire [7:0] bp_y;   wire [1:0] bp_sel;

    scene_draw sd (.clk(clk), .resetn(resetn), .maze_done(maze_done),
        .p1_x(p1x), .p1_y(p1y), .p1_facing(p1f), .p2_x(p2x), .p2_y(p2y), .p2_facing(p2f),
        .b1_active(b1a), .b1_x(b1x), .b1_y(b1y), .b1_dir(b1d),
        .b2_active(b2a), .b2_x(b2x), .b2_y(b2y),
        .p1_t_alive(t1a), .p2_t_alive(t2a),
        // targets at their starting spots: (96,112) (256,64) (208,112) (48,160)
        .p1_tX({9'd256, 9'd96}), .p1_tY({8'd64, 8'd112}),
        .p2_tX({9'd48, 9'd208}), .p2_tY({8'd160, 8'd112}),
        .sp_done(sp_done), .sp_start(sp_start), .sp_tx(sp_tx), .sp_ty(sp_ty),
        .sp_mode(sp_mode), .sp_player(sp_player), .sp_facing(sp_facing),
        .tp_done(tp_done), .tp_start(tp_start), .tp_tx(tp_tx), .tp_ty(tp_ty),
        .tp_mode(tp_mode), .tp_sel(tp_sel),
        .bp_done(bp_done), .bp_start(bp_start), .bp_x(bp_x), .bp_y(bp_y),
        .bp_mode(bp_mode), .bp_owner(bp_owner), .bp_sel(bp_sel));

    wire [8:0] sx, scol;  wire [7:0] sy;  wire swr;
    sprite_painter sp (.clk(clk), .resetn(resetn), .start(sp_start),
        .tx(sp_tx), .ty(sp_ty), .mode(sp_mode), .player(sp_player), .facing(sp_facing),
        .x_out(sx), .y_out(sy), .color_out(scol), .write_out(swr),
        .busy(sp_busy), .done(sp_done));

    wire [8:0] tx, tcol;  wire [7:0] ty;  wire twr;
    target_painter tp (.clk(clk), .resetn(resetn), .start(tp_start),
        .tx(tp_tx), .ty(tp_ty), .mode(tp_mode), .sel(tp_sel),
        .x_out(tx), .y_out(ty), .color_out(tcol), .write_out(twr),
        .busy(tp_busy), .done(tp_done));

    wire [8:0] bx, bcol;  wire [7:0] by;  wire bwr;
    bullet_painter bp (.clk(clk), .resetn(resetn), .start(bp_start),
        .x0(bp_x), .y0(bp_y), .mode(bp_mode), .owner(bp_owner), .sel(bp_sel),
        .x_out(bx), .y_out(by), .color_out(bcol), .write_out(bwr),
        .busy(bp_busy), .done(bp_done));

    // same mux as game_top: only one painter writes at a time
    wire       vwrite = swr | twr | bwr;
    wire [8:0] vx     = bwr ? bx   : twr ? tx   : sx;
    wire [7:0] vy     = bwr ? by   : twr ? ty   : sy;
    wire [8:0] vcol   = bwr ? bcol : twr ? tcol : scol;

    // ---- fake screen ----
    reg [8:0] fb [0:76799];
    integer i, offscreen = 0, both = 0;
    always @(posedge clk) begin
        if (swr + twr + bwr > 1) both = both + 1; // must never happen
        if (vwrite) begin
            if (vx >= 320 || vy >= 240) offscreen = offscreen + 1;
            else fb[vy*320 + vx] <= vcol;
        end
    end

    // ---- expected picture ----
    reg [3:0] mem [0:2559];
    initial $readmemb("player_sprites.txt", mem);
    reg  [3:0] pc;  reg pw;  wire [8:0] pcol;
    sprite_palette   exp_sp (.code(pc), .player(pw), .color(pcol));
    reg  [3:0] fc;  wire [8:0] fcol;
    fireball_palette exp_fp (.code(fc), .color(fcol));

    // target pictures: target_faces.txt through target_palette
    reg  [3:0] tmem [0:2047];
    initial $readmemb("target_faces.txt", tmem);
    reg  [3:0] tgcode;  wire [8:0] tgcolor;
    target_palette exp_tgp (.code(tgcode), .color(tgcolor));
    reg tg_alive;

    // target tiles {tx, ty}: wizard's (6,7) (16,4), old man's (13,7) (3,10)
    function is_target(input [4:0] qx, input [3:0] qy, input [1:0] n);
        case (n)
            2'd0: is_target = (qx == 6)  && (qy == 7);
            2'd1: is_target = (qx == 16) && (qy == 4);
            2'd2: is_target = (qx == 13) && (qy == 7);
            default: is_target = (qx == 3) && (qy == 10);
        endcase
    endfunction
    integer n;

    // expected floor: tile 0 of tile_rom.txt through tile_palette
    reg  [3:0] tiles [0:1023];
    reg  [8:0] floor_tab [0:255];
    reg  [3:0] tcode;  wire [8:0] tcolor;  reg [8:0] tc;
    tile_palette exp_tp (.code(tcode), .color(tcolor));
    integer k;
    initial begin
        $readmemb("tile_rom.txt", tiles);
        for (k = 0; k < 256; k = k + 1) begin tcode = tiles[k]; #1 floor_tab[k] = tcolor; end
    end

    reg [1:0] msel = 0;                       // the formula the old man should show
    reg [8:0] cx, cy, want;  reg [3:0] c;
    integer errors = 0, checks = 0, bad;
    task check_screen;
        begin
            bad = 0;
            for (cy = 0; cy < 240; cy = cy + 1)
                for (cx = 0; cx < 320; cx = cx + 1) begin
                    want = floor_tab[{cy[3:0], cx[3:0]}];          // cabin floor
                    for (n = 0; n < 4; n = n + 1)
                        if (is_target(cx[8:4], cy[7:4], n)) begin
                            tg_alive   = ({t2a, t1a} >> n) & 1'b1;
                            if (tg_alive) begin
                                tgcode = tmem[{1'b0, n[1:0], cy[3:0], cx[3:0]}];
                                #1 if (tgcode != 0) want = tgcolor;    // code 0 stays floor
                            end
                        end
                    if (cx[8:4] == p1x[8:4] && cy[7:4] == p1y[7:4]) begin
                        pw = 0; pc = mem[{1'b0, p1f, cy[3:0], cx[3:0]}]; #1 want = (pc != 0) ? pcol : floor_tab[{cy[3:0], cx[3:0]}]; end
                    if (cx[8:4] == p2x[8:4] && cy[7:4] == p2y[7:4]) begin
                        pw = 1; pc = mem[{1'b1, p2f, cy[3:0], cx[3:0]}]; #1 want = (pc != 0) ? pcol : floor_tab[{cy[3:0], cx[3:0]}]; end
                    if (b1a && cx >= b1x+4 && cx < b1x+12 && cy >= b1y+4 && cy < b1y+12) begin
                        c = mem[2048 + b1d*64 + (cy-b1y-4)*8 + (cx-b1x-4)];
                        if (c != 0) begin fc = c; #1 want = fcol; end end
                    if (b2a && cx >= b2x+4 && cx < b2x+12 && cy >= b2y+4 && cy < b2y+12) begin
                        c = mem[2304 + msel*64 + (cy-b2y-4)*8 + (cx-b2x-4)];
                        if (c != 0) begin fc = c; #1 want = fcol; end end
                    if (fb[cy*320+cx] !== want) begin
                        if (bad < 5) $display("  wrong pixel (%0d,%0d): got %b want %b", cx, cy, fb[cy*320+cx], want);
                        bad = bad + 1;
                    end
                end
            checks = checks + 1;
            if (bad) begin errors = errors + 1;
                $display("     targets alive: wizard %b  old man %b", t1a, t2a);
                $display("FAIL check %2d: P1(%0d,%0d)f%0d P2(%0d,%0d)f%0d  B1 %0d(%0d,%0d)d%0d  B2 %0d(%0d,%0d)#%0d -> %0d wrong",
                         checks, p1x,p1y,p1f, p2x,p2y,p2f, b1a,b1x,b1y,b1d, b2a,b2x,b2y,msel, bad); end
            else $display("ok   check %2d: P1(%0d,%0d)f%0d P2(%0d,%0d)f%0d  B1 %0d(%0d,%0d)d%0d  B2 %0d(%0d,%0d)#%0d",
                         checks, p1x,p1y,p1f, p2x,p2y,p2f, b1a,b1x,b1y,b1d, b2a,b2x,b2y,msel);
        end
    endtask

    // set players + bullets, wait for the repaint (12 paints at most), check
    task S(input [8:0] ax, input [7:0] ay, input [1:0] af,
           input [8:0] bx_, input [7:0] by_, input [1:0] bf,
           input a1, input [8:0] x1, input [7:0] y1, input [1:0] d1,
           input a2, input [8:0] x2, input [7:0] y2);
        begin
            @(negedge clk);
            if (b2a && !a2) msel = msel + 1;    // old man's bullet disappeared
            p1x = ax; p1y = ay; p1f = af;  p2x = bx_; p2y = by_; p2f = bf;
            b1a = a1; b1x = x1; b1y = y1; b1d = d1;
            b2a = a2; b2x = x2; b2y = y2;
            repeat (4000) @(posedge clk);
            check_screen;
        end
    endtask

    initial begin
        #300;                                                    // let floor_tab fill
        for (i = 0; i < 76800; i = i + 1) fb[i] = floor_tab[((i / 320) % 16) * 16 + (i % 320) % 16];   // pretend the whole screen is floor
        p1x = 16; p1y = 16; p1f = 3;  p2x = 288; p2y = 208; p2f = 1;
        b1a = 0; b1x = 0; b1y = 0; b1d = 0;  b2a = 0; b2x = 0; b2y = 0;
        t1a = 2'b11; t2a = 2'b11;
        repeat (3) @(posedge clk);  resetn = 1;
        repeat (20) @(posedge clk); maze_done = 1;
        repeat (4000) @(posedge clk);
        check_screen;                                                      //  1 spawn
        //   P1            P2             bullet 1 (fireball)   bullet 2 (math)
        S(16,16,3,  80,16,1,     1, 32,16,3,   0, 0,0);                    //  2 wizard shoots right
        S(16,16,3,  80,16,1,     1, 48,16,3,   0, 0,0);                    //  3 flies
        S(16,16,3,  80,16,1,     1, 64,16,3,   0, 0,0);                    //  4
        S(16,16,3,  80,16,1,     1, 80,16,3,   0, 0,0);                    //  5 over the old man
        S(16,16,3,  80,16,1,     1, 96,16,3,   0, 0,0);                    //  6 left him: he must be whole
        S(16,16,3,  80,16,1,     0, 96,16,3,   0, 0,0);                    //  7 fireball hits a wall
        S(16,16,3,  80,16,1,     0, 0,0,0,     1, 64,16);                  //  8 old man shoots (pi)
        S(16,16,3,  80,16,1,     0, 0,0,0,     1, 48,16);                  //  9 flies
        S(16,16,3,  80,16,1,     0, 0,0,0,     1, 32,16);                  // 10
        S(16,16,3,  80,16,1,     0, 0,0,0,     1, 16,16);                  // 11 over the wizard
        S(16,16,3,  80,16,1,     0, 0,0,0,     0, 16,16);                  // 12 gone: wizard must be whole
        S(16,16,3,  80,16,1,     0, 0,0,0,     1, 64,16);                  // 13 next shot: sigma
        S(16,32,2,  80,16,1,     1, 16,48,2,   1, 64,16);                  // 14 wizard moves + shoots down
        S(16,48,2,  80,16,1,     1, 16,48,2,   1, 48,16);                  // 15 wizard walks onto his bullet
        S(16,48,1,  80,16,0,     1, 16,64,2,   1, 48,16);                  // 16 both turn, bullet moves on
        S(16,48,1,  80,16,0,     1, 48,16,3,   1, 48,16);                  // 17 both bullets on one tile
        S(16,48,1,  80,16,0,     0, 48,16,3,   0, 48,16);                  // 18 both gone (next formula: sqrt)
        S(16,48,1,  80,16,0,     1, 16,32,0,   1, 64,16);                  // 19 shoot again
        S(16,48,1,  80,16,0,     1, 16,32,1,   1, 64,16);                  // 20 fireball changes direction only
        // ---- targets: wizard's at (96,112) (256,64), old man's at (208,112) (48,160) ----
        S(96,112,3, 80,16,0,     0, 0,0,0,     0, 0,0);                    // 21 wizard stands on his target
        S(80,112,1, 80,16,0,     0, 0,0,0,     0, 0,0);                    // 22 walks off: target back
        S(80,112,3, 80,16,0,     1, 96,112,3,  0, 0,0);                    // 23 fireball on the target
        @(negedge clk); t1a = 2'b10;                                       // 24 hit: target 1 + bullet gone
        S(80,112,3, 80,16,0,     0, 96,112,3,  0, 0,0);
        S(96,112,3, 80,16,0,     0, 0,0,0,     0, 0,0);                    // 25 walk over where it was
        S(112,112,3,80,16,0,     0, 0,0,0,     0, 0,0);                    // 26 nothing left behind
        @(negedge clk); t2a = 2'b01;                                       // 27 old man hits his target 2
        S(112,112,3,192,112,3,   0, 0,0,0,     1, 208,112);                //    (math bullet on target 1)
        S(112,112,3,192,112,3,   0, 0,0,0,     0, 208,112);                // 28 bullet gone, target 2 stays
        if (offscreen) begin errors = errors + 1; $display("FAIL: %0d writes off screen", offscreen); end
        if (both)      begin errors = errors + 1; $display("FAIL: both painters wrote at once %0d times", both); end
        if (errors == 0) $display("SCENE_TEST PASS: %0d screens correct", checks);
        else             $display("SCENE_TEST FAIL: %0d problems", errors);
        $stop;
    end
endmodule
