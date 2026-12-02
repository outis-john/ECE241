
module game_top (
    input        CLOCK_50,
    input  [3:0] KEY,
    inout        PS2_CLK,
    inout        PS2_DAT,
    output [9:0] LEDR,
    output [6:0] HEX5, HEX4, HEX3, HEX2, HEX1, HEX0,
    output [7:0] VGA_R,
    output [7:0] VGA_G,
    output [7:0] VGA_B,
    output       VGA_HS,
    output       VGA_VS,
    output       VGA_BLANK_N,
    output       VGA_SYNC_N,
    output       VGA_CLK
);
    wire resetn = KEY[0];

   
    wire [8:0] p1_x, p2_x;          // player positions in pixels (multiples of 16)
    wire [7:0] p1_y, p2_y;
    wire [1:0] p1_facing, p2_facing;
    wire [8:0] b1_x, b2_x;          // bullet tiles in pixels (multiples of 16)
    wire [7:0] b1_y, b2_y;
    wire       b1_active, b2_active;
    wire [1:0] b1_dir;              // fireball direction
    wire [1:0] p1_t_alive, p2_t_alive;  // which targets are still there
    wire [17:0] p1_tX, p2_tX;           // target positions from Sam's targetSpawner
    wire [15:0] p1_tY, p2_tY;           // {target 2, target 1}, pixels
    wire       tick;
    wire [1:0] game_state;          // 0 start, 1 playing, 2 game over
    wire [1:0] winner;              // 0 none, 1 wizard, 2 old man, 3 draw

    // While playing, the maze scanner, scene_draw and the painters own the screen.
    // On the start / game-over screens they are held in reset, so every new game
    // starts by drawing the maze again from scratch.
    wire play        = (game_state == 2'd1);
    wire game_resetn = resetn & play;

    gameLogic GL0 (
        .CLOCK_50(CLOCK_50),
        .KEY(KEY),
        .PS2_CLK(PS2_CLK),
        .PS2_DAT(PS2_DAT),
        .game_tick(tick),
        .LEDR(LEDR),
        .p1_x(p1_x), .p1_y(p1_y),
        .p2_x(p2_x), .p2_y(p2_y),
        .p1_facing(p1_facing), .p2_facing(p2_facing),
        .b1_x(b1_x), .b2_x(b2_x),
        .b1_y(b1_y), .b2_y(b2_y),
        .b1_active(b1_active), .b2_active(b2_active),
        .b1_dir(b1_dir), .b2_dir(),
        .p1_t_alive(p1_t_alive), .p2_t_alive(p2_t_alive),
        .HEX0(HEX0), .HEX4(HEX4),
		  .HEX1(HEX1), .HEX5(HEX5),
        .HEX2(HEX2), 
        .HEX3(HEX3), 
        .game_state(game_state), .winner(winner),    // used by screen_display
		  .p1_tX (p1_tX), 
		  .p1_tY (p1_tY),
		  .p2_tX (p2_tX), 
		  .p2_tY (p2_tY)
    );

    // ---------------- screen scanner (John): draws the maze once ----------------
    wire [8:0] sx;
    wire [7:0] sy;
    wire [8:0] scolor;
    wire       swrite;
    wire       maze_done;

    screenscanner scan (
        .clk(CLOCK_50),
        .resetn(game_resetn),
        .x_out(sx), .y_out(sy),
        .color_out(scolor),
        .write_out(swrite),
        .done(maze_done)
    );

    // ---------------- scene draw (John): keeps players, targets and bullets on screen ----------------
    wire       sp_start, sp_done, sp_busy, sp_mode, sp_player;
    wire [4:0] sp_tx;
    wire [3:0] sp_ty;
    wire [1:0] sp_facing;
    wire       tp_start, tp_done, tp_busy, tp_mode;
    wire [1:0] tp_sel;
    wire [4:0] tp_tx;
    wire [3:0] tp_ty;
    wire       bp_start, bp_done, bp_busy, bp_mode, bp_owner;
    wire [8:0] bp_x;
    wire [7:0] bp_y;
    wire [1:0] bp_sel;

    scene_draw sdraw (
        .clk(CLOCK_50),
        .resetn(game_resetn),
        .maze_done(maze_done),
        .p1_x(p1_x), .p1_y(p1_y), .p1_facing(p1_facing),
        .p2_x(p2_x), .p2_y(p2_y), .p2_facing(p2_facing),
        .b1_active(b1_active), .b1_x(b1_x), .b1_y(b1_y), .b1_dir(b1_dir),
        .b2_active(b2_active), .b2_x(b2_x), .b2_y(b2_y),
        .p1_t_alive(p1_t_alive), .p2_t_alive(p2_t_alive),
        .sp_done(sp_done), .sp_start(sp_start),
        .sp_tx(sp_tx), .sp_ty(sp_ty),
        .sp_mode(sp_mode), .sp_player(sp_player), .sp_facing(sp_facing),
        .tp_done(tp_done), .tp_start(tp_start),
        .tp_tx(tp_tx), .tp_ty(tp_ty),
        .tp_mode(tp_mode), .tp_sel(tp_sel),
        .bp_done(bp_done), .bp_start(bp_start),
        .bp_x(bp_x), .bp_y(bp_y),
        .bp_mode(bp_mode), .bp_owner(bp_owner), .bp_sel(bp_sel),
        .p1_tX(p1_tX), .p1_tY(p1_tY), .p2_tX(p2_tX), .p2_tY(p2_tY)
    );

    // ---------------- sprite painter (John): one 16x16 player tile ----------------
    wire [8:0] spx, spcolor;
    wire [7:0] spy;
    wire       spwrite;

    sprite_painter spaint (
        .clk(CLOCK_50),
        .resetn(game_resetn),
        .start(sp_start),
        .tx(sp_tx), .ty(sp_ty),
        .mode(sp_mode), .player(sp_player), .facing(sp_facing),
        .x_out(spx), .y_out(spy),
        .color_out(spcolor),
        .write_out(spwrite),
        .busy(sp_busy),
        .done(sp_done)
    );

    // ---------------- target painter (John): one 16x16 target ----------------
    wire [8:0] tpx, tpcolor;
    wire [7:0] tpy;
    wire       tpwrite;

    target_painter tpaint (
        .clk(CLOCK_50),
        .resetn(game_resetn),
        .start(tp_start),
        .tx(tp_tx), .ty(tp_ty),
        .mode(tp_mode), .sel(tp_sel),
        .x_out(tpx), .y_out(tpy),
        .color_out(tpcolor),
        .write_out(tpwrite),
        .busy(tp_busy),
        .done(tp_done)
    );

    // ---------------- bullet painter (John): one 8x8 bullet ----------------
    wire [8:0] bpx, bpcolor;
    wire [7:0] bpy;
    wire       bpwrite;

    bullet_painter bpaint (
        .clk(CLOCK_50),
        .resetn(game_resetn),
        .start(bp_start),
        .x0(bp_x), .y0(bp_y),
        .mode(bp_mode), .owner(bp_owner), .sel(bp_sel),
        .x_out(bpx), .y_out(bpy),
        .color_out(bpcolor),
        .write_out(bpwrite),
        .busy(bp_busy),
        .done(bp_done)
    );

    // ---------------- mux: who drives the VGA adapter ----------------
    // The scanner owns the screen until the maze is done (it keeps control
    // while its last pixel is still being written). After that, scene_draw
    // runs the three painters one at a time, so whichever one is writing wins.
    wire use_scanner = ~maze_done | swrite;
    wire [8:0] px     = bpwrite ? bpx     : tpwrite ? tpx     : spx;
    wire [7:0] py     = bpwrite ? bpy     : tpwrite ? tpy     : spy;
    wire [8:0] pcolor = bpwrite ? bpcolor : tpwrite ? tpcolor : spcolor;
    wire       pwrite = bpwrite | tpwrite | spwrite;

    wire [8:0] gx     = use_scanner ? sx     : px;
    wire [7:0] gy     = use_scanner ? sy     : py;
    wire [8:0] gcolor = use_scanner ? scolor : pcolor;
    wire       gwrite = use_scanner ? swrite : pwrite;

    // ---------------- start / end screens (John) ----------------
    wire [8:0] dx, dcolor;
    wire [7:0] dy;
    wire       dwrite, dbusy;

    screen_display screens (
        .clk(CLOCK_50),
        .resetn(resetn),
        .game_state(game_state), .winner(winner),
        .x_out(dx), .y_out(dy),
        .color_out(dcolor),
        .write_out(dwrite),
        .busy(dbusy)
    );

    // playing: the game drawing; start / game over: the screens
    wire [8:0] vx     = play ? gx     : dx;
    wire [7:0] vy     = play ? gy     : dy;
    wire [8:0] vcolor = play ? gcolor : dcolor;
    wire       vwrite = play ? gwrite : dwrite;

    vga_adapter VGA (
        .resetn(resetn),
        .clock(CLOCK_50),
        .color(vcolor),
        .x(vx), .y(vy),
        .write(vwrite),
        .VGA_R(VGA_R), .VGA_G(VGA_G), .VGA_B(VGA_B),
        .VGA_HS(VGA_HS), .VGA_VS(VGA_VS),
        .VGA_BLANK_N(VGA_BLANK_N), .VGA_SYNC_N(VGA_SYNC_N),
        .VGA_CLK(VGA_CLK)
    );
    defparam VGA.RESOLUTION       = "320x240";
    defparam VGA.COLOR_DEPTH      = 9;
    defparam VGA.BACKGROUND_IMAGE = "black_320_9.mif";
endmodule
