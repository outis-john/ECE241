// screen_display.v - draws the start and end screens (not used while playing).
//   game_state 0 (start)     : full screen 0, then the campfire flickers
//   game_state 2 (game over) : full screen 'winner' (1 wizard, 2 old man, 3 draw)
//   game_state 1 (playing)   : does nothing (the maze and scene_draw own the screen)
// Each time the state changes to start or game over, the whole 320x240 screen is
// copied from screen_rom, one pixel per clock (76,800 clocks, about 1.5 ms).
// On the start screen, every FIRE_TIME clocks the fire frame changes and only
// the 32x32 fire area (x 144..175, y 192..223) is copied from fire_rom.
// Both ROMs give their data 1 clock after the address, so x, y and write are
// delayed by 1 clock (same idea as screenscanner and the painters).
module screen_display (clk, resetn, game_state, winner,
                       x_out, y_out, color_out, write_out, busy);
    parameter [23:0] FIRE_TIME = 24'd12_500_000;      // 0.25 s at 50 MHz

    input        clk, resetn;
    input  [1:0] game_state;      // 0 start, 1 playing, 2 game over
    input  [1:0] winner;          // 1 wizard, 2 old man, 3 draw
    output reg [8:0] x_out;       // to VGA adapter
    output reg [7:0] y_out;
    output     [8:0] color_out;
    output reg       write_out;
    output           busy;

    localparam IDLE = 2'd0, FULL = 2'd1, FIRE = 2'd2;
    reg  [1:0] state;
    reg  [1:0] shown;             // which game_state is on the screen; 3 = nothing yet
    reg  [8:0] x;                 // pixel being read
    reg  [7:0] y;
    reg [18:0] addr;              // screen_rom address: screen*76800 + y*320 + x
    reg        frame;             // fire frame 0 / 1
    reg [23:0] fire_cnt;
    reg        use_fire_d;        // the pixel being written came from fire_rom

    // ---- ROMs ----
    wire [4:0] scode, fcode;
    screen_rom srom (.address(addr), .clock(clk), .q(scode));
    fire_rom   from (.address({frame, y[4:0], x[4:0]}), .clock(clk), .q(fcode));
    screen_palette pal (.code(use_fire_d ? fcode : scode), .color(color_out));

    // first ROM address of each screen
    wire [1:0]  sel  = (game_state == 2'd0) ? 2'd0 : winner;
    wire [18:0] base = sel * 19'd76800;

    assign busy = (state != IDLE) || write_out;

    always @(posedge clk) begin
        if (!resetn) begin
            state <= IDLE;  shown <= 2'd3;
            x <= 9'd0;  y <= 8'd0;  addr <= 19'd0;
            frame <= 1'b0;  fire_cnt <= 24'd0;
            x_out <= 9'd0;  y_out <= 8'd0;  write_out <= 1'b0;  use_fire_d <= 1'b0;
        end
        else begin
            // delayed by 1 clock so they line up with the ROM data
            write_out  <= (state != IDLE);
            use_fire_d <= (state == FIRE);
            x_out      <= (state == FIRE) ? 9'd144 + x : x;
            y_out      <= (state == FIRE) ? 8'd192 + y : y;

            case (state)
                IDLE: begin
                    if (game_state == 2'd1)
                        shown <= 2'd3;                       // playing: redraw when it ends
                    else if (game_state != shown) begin      // start or game over: new screen
                        shown <= game_state;
                        x <= 9'd0;  y <= 8'd0;  addr <= base;
                        frame <= 1'b0;  fire_cnt <= 24'd0;
                        state <= FULL;
                    end
                    else if (game_state == 2'd0) begin       // start screen: animate the fire
                        if (fire_cnt == FIRE_TIME - 1) begin
                            fire_cnt <= 24'd0;
                            frame <= ~frame;
                            x <= 9'd0;  y <= 8'd0;
                            state <= FIRE;
                        end
                        else
                            fire_cnt <= fire_cnt + 1'b1;
                    end
                end
                FULL: begin                                  // whole screen, one pixel per clock
                    addr <= addr + 1'b1;
                    if (x == 9'd319) begin
                        x <= 9'd0;
                        if (y == 8'd239) state <= IDLE;      // last pixel read
                        else             y <= y + 1'b1;
                    end
                    else
                        x <= x + 1'b1;
                end
                FIRE: begin                                  // 32x32 fire area
                    if (x == 9'd31) begin
                        x <= 9'd0;
                        if (y == 8'd31) state <= IDLE;
                        else            y <= y + 1'b1;
                    end
                    else
                        x <= x + 1'b1;
                end
                default: state <= IDLE;
            endcase
        end
    end
endmodule
