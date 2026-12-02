
module scene_draw (clk, resetn, maze_done,
                   p1_x, p1_y, p1_facing, p2_x, p2_y, p2_facing,
                   b1_active, b1_x, b1_y, b1_dir,
                   b2_active, b2_x, b2_y,
                   p1_t_alive, p2_t_alive, p1_tX, p1_tY, p2_tX, p2_tY,
                   sp_done, sp_start, sp_tx, sp_ty, sp_mode, sp_player, sp_facing,
                   tp_done, tp_start, tp_tx, tp_ty, tp_mode, tp_sel,
                   bp_done, bp_start, bp_x, bp_y, bp_mode, bp_owner, bp_sel);

    input        clk, resetn;
    input        maze_done;                 // from screenscanner
    //game logic
    input  [8:0] p1_x, p2_x;
    input  [7:0] p1_y, p2_y;
    input  [1:0] p1_facing, p2_facing;
    input        b1_active, b2_active;
    input  [8:0] b1_x, b2_x;
    input  [7:0] b1_y, b2_y;
    input  [1:0] b1_dir;
    input  [1:0] p1_t_alive, p2_t_alive;    // bit 0 = target 1, bit 1 = target 2
    input [17:0] p1_tX, p2_tX;              // target positions in pixels: {target 2, target 1}
    input [15:0] p1_tY, p2_tY;              // (they move when a target respawns)
    //to / from sprite_painter
    input        sp_done;
    output       sp_start;
    output [4:0] sp_tx;
    output [3:0] sp_ty;
    output       sp_mode;                   // 0 = erase, 1 = sprite
    output       sp_player;                 // 0 = wizard, 1 = old man
    output [1:0] sp_facing;
    //to / from target_painter
    input        tp_done;
    output       tp_start;
    output reg [4:0] tp_tx;
    output reg [3:0] tp_ty;
    output       tp_mode;                   // 0 = erase, 1 = draw
    output [1:0] tp_sel;                    // which target picture: 0..3
    //to / from bullet_painter
    input        bp_done;
    output       bp_start;
    output [8:0] bp_x;
    output [7:0] bp_y;
    output       bp_mode;                   // 0 = erase, 1 = draw
    output       bp_owner;                  // 0 = fireball, 1 = math
    output [1:0] bp_sel;

    
    reg [1:0] math_sel;
    reg       b2_was_active;
    always @(posedge clk) begin
        if (!resetn) begin
            math_sel      <= 2'd0;
            b2_was_active <= 1'b0;
        end
        else begin
            b2_was_active <= b2_active;
            if (b2_was_active && !b2_active)      // bullet just disappeared
                math_sel <= math_sel + 1'b1;      // next shot shows the next formula
        end
    end

    // player: {facing, ty, tx} = 11 bits
    wire [10:0] curP1 = {p1_facing, p1_y[7:4], p1_x[8:4]};
    wire [10:0] curP2 = {p2_facing, p2_y[7:4], p2_x[8:4]};
    // bullet: {active, sel, y, x} = 20 bits; all zero when not active, so an
    // inactive bullet never causes a redraw
    wire [19:0] curB1 = b1_active ? {1'b1, b1_dir,   b1_y, b1_x} : 20'd0;
    wire [19:0] curB2 = b2_active ? {1'b1, math_sel, b2_y, b2_x} : 20'd0;
    // targets: one alive bit each {P2T2, P2T1, P1T2, P1T1}
  
  
    // each target: {alive, ty, tx} = 10 bits, all zero when not alive;
    // packed as {P2T2, P2T1, P1T2, P1T1} = 40 bits
    wire  [9:0] curT0 = p1_t_alive[0] ? {1'b1, p1_tY[7:4],   p1_tX[8:4]}   : 10'd0;
    wire  [9:0] curT1 = p1_t_alive[1] ? {1'b1, p1_tY[15:12], p1_tX[17:13]} : 10'd0;
    wire  [9:0] curT2 = p2_t_alive[0] ? {1'b1, p2_tY[7:4],   p2_tX[8:4]}   : 10'd0;
    wire  [9:0] curT3 = p2_t_alive[1] ? {1'b1, p2_tY[15:12], p2_tX[17:13]} : 10'd0;
    wire [39:0] curT  = {curT3, curT2, curT1, curT0};

    reg  [10:0] drawnP1, drawnP2, newP1, newP2;   // on screen now / being drawn
    reg  [19:0] drawnB1, drawnB2, newB1, newB2;
    reg  [39:0] drawnT,  newT;
    reg         first;                            // first draw: nothing old to erase
    reg   [3:0] step;                             // 0..11, see table above

    localparam WAIT_MAZE = 2'd0, IDLE = 2'd1, STEP = 2'd2, WAIT = 2'd3;
    localparam LAST_STEP = 4'd11;
    reg [1:0] state;

   
    reg  [1:0] painter;         // 0 = sprite, 1 = target, 2 = bullet
    reg        needed;
    reg        mode;            // 0 = erase, 1 = draw
    reg        who;             // 0 = wizard side, 1 = old man side
    reg [10:0] pval;            // player info for this step
    reg [19:0] bval;            // bullet info for this step
    reg  [1:0] tnum;            // which target: 0 P1T1, 1 P1T2, 2 P2T1, 3 P2T2
    reg  [9:0] tnew, tdrawn;    // that target now / where it was drawn: {alive, ty, tx}
    always @(*) begin
        painter = 2'd0;  mode = 1'b0;  who = 1'b0;  needed = 1'b0;
        pval = newP1;  bval = newB1;  tnum = 2'd0;
        tnew = newT[9:0];  tdrawn = drawnT[9:0];
        case (step)
            4'd0:  begin painter = 2'd2; who = 1'b0; bval = drawnB1;
                         needed = drawnB1[19] && (drawnB1 != newB1); end
            4'd1:  begin painter = 2'd2; who = 1'b1; bval = drawnB2;
                         needed = drawnB2[19] && (drawnB2 != newB2); end
            4'd2:  begin who = 1'b0; pval = drawnP1;
                         needed = !first && (drawnP1[8:0] != newP1[8:0]); end   // moved?
            4'd3:  begin who = 1'b1; pval = drawnP2;
                         needed = !first && (drawnP2[8:0] != newP2[8:0]); end
            4'd4, 4'd5, 4'd6, 4'd7: begin
                         painter = 2'd1;
                         tnum = step[1:0];               // steps 4..7 -> targets 0..3
                         who  = step[1];                 // targets 2,3 belong to the old man
                         tnew   = newT[10*tnum +: 10];
                         tdrawn = drawnT[10*tnum +: 10];
                         mode   = tnew[9];               // alive: draw it at its spot
                         needed = tnew[9] || (tdrawn[9] && !first);   // hit: erase where it was, once
                   end
            4'd8:  begin mode = 1'b1; who = 1'b0; pval = newP1; needed = 1'b1; end
            4'd9:  begin mode = 1'b1; who = 1'b1; pval = newP2; needed = 1'b1; end
            4'd10: begin painter = 2'd2; mode = 1'b1; who = 1'b0; bval = newB1;
                         needed = newB1[19]; end
            4'd11: begin painter = 2'd2; mode = 1'b1; who = 1'b1; bval = newB2;
                         needed = newB2[19]; end
            default: ;
        endcase
    end

    wire go = (state == STEP) && needed;

    // to sprite_painter
    assign sp_start  = go && (painter == 2'd0);
    assign sp_tx     = pval[4:0];
    assign sp_ty     = pval[8:5];
    assign sp_facing = pval[10:9];
    assign sp_mode   = mode;
    assign sp_player = who;

    // to target_painter
    assign tp_start  = go && (painter == 2'd1);
    assign tp_mode   = mode;
    assign tp_sel    = tnum;
    // draw at its current spot, erase at the spot where it was drawn
    always @(*) begin
        if (mode) begin tp_tx = tnew[4:0];   tp_ty = tnew[8:5];   end
        else      begin tp_tx = tdrawn[4:0]; tp_ty = tdrawn[8:5]; end
    end

    // to bullet_painter: middle of the tile
    assign bp_start  = go && (painter == 2'd2);
    assign bp_x      = bval[8:0]  + 9'd4;
    assign bp_y      = bval[16:9] + 8'd4;
    assign bp_sel    = bval[18:17];
    assign bp_mode   = mode;
    assign bp_owner  = who;

    wire paint_done = (painter == 2'd2) ? bp_done :
                      (painter == 2'd1) ? tp_done : sp_done;

	// control 
    always @(posedge clk) begin
        if (!resetn) begin
            state   <= WAIT_MAZE;
            step    <= 4'd0;
            first   <= 1'b1;
            drawnP1 <= 11'd0;  drawnP2 <= 11'd0;  newP1 <= 11'd0;  newP2 <= 11'd0;
            drawnB1 <= 20'd0;  drawnB2 <= 20'd0;  newB1 <= 20'd0;  newB2 <= 20'd0;
            drawnT  <= 40'd0;  newT    <= 40'd0;
        end
        else begin
            case (state)
                WAIT_MAZE: if (maze_done) begin       // maze finished: first full draw
                               newP1 <= curP1;  newP2 <= curP2;
                               newB1 <= curB1;  newB2 <= curB2;
                               newT  <= curT;
                               first <= 1'b1;
                               step  <= 4'd0;
                               state <= STEP;
                           end
                IDLE:      if (curP1 != drawnP1 || curP2 != drawnP2 ||
                               curB1 != drawnB1 || curB2 != drawnB2 ||
                               curT  != drawnT) begin
                               newP1 <= curP1;  newP2 <= curP2;   // snapshot
                               newB1 <= curB1;  newB2 <= curB2;
                               newT  <= curT;
                               first <= 1'b0;
                               step  <= 4'd0;
                               state <= STEP;
                           end
                STEP:      if (needed)
                               state <= WAIT;            // a start pulse is high this clock
                           else if (step == LAST_STEP) begin
                               drawnP1 <= newP1;  drawnP2 <= newP2;
                               drawnB1 <= newB1;  drawnB2 <= newB2;
                               drawnT  <= newT;
                               state   <= IDLE;
                           end
                           else
                               step <= step + 1'b1;      // skip this step
                WAIT:      if (paint_done) begin
                               if (step == LAST_STEP) begin
                                   drawnP1 <= newP1;  drawnP2 <= newP2;
                                   drawnB1 <= newB1;  drawnB2 <= newB2;
                                   drawnT  <= newT;
                                   state   <= IDLE;
                               end
                               else begin
                                   step  <= step + 1'b1;
                                   state <= STEP;
                               end
                           end
            endcase
        end
    end
endmodule
