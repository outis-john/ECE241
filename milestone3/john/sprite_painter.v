`include "params.vh"

module sprite_painter (clk, resetn, start, tx, ty, mode, player, facing,
                       x_out, y_out, color_out, write_out, busy, done);
    input        clk, resetn, start;
    input  [4:0] tx;           // tile column 0..19
    input  [3:0] ty;           // tile row    0..14
    input        mode;         // 0 = erase (path colour), 1 = sprite
    input        player;       // 0 = P1 wizard, 1 = P2 old man
    input  [1:0] facing;       // 0 up, 1 left, 2 down, 3 right
    output reg [8:0] x_out;    // to VGA adapter x
    output reg [7:0] y_out;    // to VGA adapter y
    output     [8:0] color_out;
    output reg       write_out;
    output           busy;
    output reg       done;

    localparam IDLE = 2'd0, DRAW = 2'd1, FIN = 2'd2;
    reg [1:0] state;

    reg [4:0] tx_r;            // saved request
    reg [3:0] ty_r;
    reg       mode_r, player_r;
    reg [1:0] facing_r;
    reg [3:0] px, py;          // pixel inside the tile, 0..15

   
    wire [3:0] code;
    sprite_rom rom (
        .address({1'b0, player_r, facing_r, py, px}),   // top bit 0 = player half of the ROM
        .clock(clk),
        .q(code)
    );

    wire [8:0] sprite_color;
    sprite_palette pal (.code(code), .player(player_r), .color(sprite_color));

    // cabin floor_c under this pixel: used to erase, and around the character
    wire [8:0] floor_c;
    floor_color fl (.fx(x_out[3:0]), .fy(y_out[3:0]), .color(floor_c));

    assign color_out = (mode_r && code != 4'd0) ? sprite_color : floor_c;
    assign busy      = (state != IDLE) || write_out;

    always @(posedge clk) begin
        if (!resetn) begin
            state     <= IDLE;
            done      <= 1'b0;
            write_out <= 1'b0;
            x_out     <= 9'd0;
            y_out     <= 8'd0;
            tx_r <= 5'd0;  ty_r <= 4'd0;
            mode_r <= 1'b0;  player_r <= 1'b0;  facing_r <= 2'd0;
            px <= 4'd0;  py <= 4'd0;
        end
        else begin
            done <= 1'b0;
            // delayed by 1 clock so they line up with the ROM data
            write_out <= (state == DRAW);
            x_out     <= {tx_r, px};       // tx*16 + px
            y_out     <= {ty_r, py};       // ty*16 + py
            case (state)
                IDLE: if (start) begin
                          tx_r     <= tx;
                          ty_r     <= ty;
                          mode_r   <= mode;
                          player_r <= player;
                          facing_r <= facing;
                          px <= 4'd0;
                          py <= 4'd0;
                          state <= DRAW;
                      end
                DRAW: begin
                          if (px == 4'd15) begin
                              px <= 4'd0;
                              if (py == 4'd15)
                                  state <= FIN;      // last pixel address sent
                              else
                                  py <= py + 1'b1;
                          end
                          else
                              px <= px + 1'b1;
                      end
                FIN:  begin                          // last pixel is written now
                          done  <= 1'b1;
                          state <= IDLE;
                      end
                default: state <= IDLE;
            endcase
        end
    end
endmodule
