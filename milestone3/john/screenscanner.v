
module screenscanner (clk, resetn, x_out, y_out, color_out, write_out, done);
    input clk;
    input resetn;
    output reg [8:0] x_out;      // to VGA adapter x
    output reg [7:0] y_out;      // to VGA adapter y
    output     [8:0] color_out;  // to VGA adapter color
    output reg       write_out;  // to VGA adapter write
    output reg       done;       // 1 once the whole map is drawn

    reg  [8:0] x;                // pixel counters
    reg  [7:0] y;
    wire       scanning = ~done;

    // counters: x 0..319 along a row, then the next row; stop after (319, 239)
    always @(posedge clk) begin
        if (!resetn) begin
            x    <= 9'd0;
            y    <= 8'd0;
            done <= 1'b0;
        end
        else if (!done) begin
            if (x == 9'd319) begin
                x <= 9'd0;
                if (y == 8'd239)
                    done <= 1'b1;
                else
                    y <= y + 1'b1;
            end
            else
                x <= x + 1'b1;
        end
    end

    // ---- stage 1: which tile? ----
    wire [1:0] tile;
    maze_rom mrom (
        .address({y[7:4], x[8:4]}),          // {ty, tx}
        .clock(clk),
        .q(tile)                             // one clock later
    );

    reg [8:0] x1;                            // x, y, write one clock late (match 'tile')
    reg [7:0] y1;
    reg       w1;

    // ---- stage 2: which colour inside that tile? ----
    wire [3:0] code;
    tile_rom trom (
        .address({tile, y1[3:0], x1[3:0]}),  // {tile, py, px}
        .clock(clk),
        .q(code)                             // one more clock later
    );

    tile_palette pal (.code(code), .color(color_out));

    // delay x, y, write: two clocks in total
    always @(posedge clk) begin
        if (!resetn) begin
            x1 <= 9'd0;  y1 <= 8'd0;  w1 <= 1'b0;
            x_out <= 9'd0;  y_out <= 8'd0;  write_out <= 1'b0;
        end
        else begin
            x1 <= x;      y1 <= y;      w1 <= scanning;    // matches 'tile'
            x_out <= x1;  y_out <= y1;  write_out <= w1;   // matches 'code'
        end
    end
endmodule
