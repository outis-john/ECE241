
`include "params.vh"

module bullet_painter (clk, resetn, start, x0, y0, mode, owner, sel,
                       x_out, y_out, color_out, write_out, busy, done);
    input        clk, resetn, start;
    input  [8:0] x0;           // top-left corner, 0..319
    input  [7:0] y0;           //                  0..239
    input        mode;         // 0 = erase, 1 = draw
    input        owner;        // 0 = wizard (fireball), 1 = old man (math)
    input  [1:0] sel;          // fireball direction / which formula
    output reg [8:0] x_out;    // to VGA adapter
    output reg [7:0] y_out;
    output     [8:0] color_out;
    output           write_out;
    output           busy;
    output reg       done;

    localparam IDLE = 2'd0, DRAW = 2'd1, FIN = 2'd2;
    reg [1:0] state;

    reg [8:0] x_r;             // saved request
    reg [7:0] y_r;
    reg       mode_r, owner_r;
    reg [1:0] sel_r;
    reg [2:0] px, py;          // pixel inside the bullet, 0..7
    reg       draw_d;          // 'this pixel is being sent', delayed 1 clock

    // ---- sprite ROM: address this clock, colour code next clock ----
    wire [3:0] code;
    sprite_rom rom (
        .address({3'b100, owner_r, sel_r, py, px}),
        .clock(clk),
        .q(code)
    );

    wire [8:0] bullet_color;
    fireball_palette pal (.code(code), .color(bullet_color));

    // cabin floor_c under this pixel: used to erase a bullet
    wire [8:0] floor_c;
    floor_color fl (.fx(x_out[3:0]), .fy(y_out[3:0]), .color(floor_c));

    assign color_out = mode_r ? bullet_color : floor_c;

    // write when: pixel valid, on screen, and (erasing, or not a background pixel)
    wire on_screen = (x_out < 9'd320) && (y_out < 8'd240);
    assign write_out = draw_d && on_screen && (!mode_r || code != 4'd0);
    assign busy      = (state != IDLE) || draw_d;

    always @(posedge clk) begin
        if (!resetn) begin
            state  <= IDLE;
            done   <= 1'b0;
            draw_d <= 1'b0;
            x_out  <= 9'd0;
            y_out  <= 8'd0;
            x_r <= 9'd0;  y_r <= 8'd0;
            mode_r <= 1'b0;  owner_r <= 1'b0;  sel_r <= 2'd0;
            px <= 3'd0;  py <= 3'd0;
        end
        else begin
            done <= 1'b0;
            // delayed by 1 clock so they line up with the ROM data
            draw_d <= (state == DRAW);
            x_out  <= x_r + px;
            y_out  <= y_r + py;
            case (state)
                IDLE: if (start) begin
                          x_r     <= x0;
                          y_r     <= y0;
                          mode_r  <= mode;
                          owner_r <= owner;
                          sel_r   <= sel;
                          px <= 3'd0;
                          py <= 3'd0;
                          state <= DRAW;
                      end
                DRAW: begin
                          if (px == 3'd7) begin
                              px <= 3'd0;
                              if (py == 3'd7)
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
