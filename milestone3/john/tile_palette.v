
module tile_palette (code, color);
    input      [3:0] code;
    output reg [8:0] color;
    always @(*) begin
        case (code)
            4'd0 : color = 9'b110_101_011;   // floor plank, light
            4'd1 : color = 9'b101_100_011;   // floor plank
            4'd2 : color = 9'b100_011_010;   // floor seam
            4'd3 : color = 9'b011_010_001;   // log top
            4'd4 : color = 9'b010_001_001;   // log
            4'd5 : color = 9'b001_000_000;   // gap between logs / shadow between books
            4'd6 : color = 9'b100_010_001;   // log end / crate board
            4'd7 : color = 9'b011_001_000;   // bookshelf frame
            4'd8 : color = 9'b110_001_001;   // red book
            4'd9 : color = 9'b010_010_110;   // blue book
            4'd10: color = 9'b010_101_010;   // green book
            4'd11: color = 9'b110_110_010;   // yellow book
            4'd12: color = 9'b011_001_001;   // crate board, dark
            4'd13: color = 9'b010_000_000;   // crate frame
            default: color = 9'b000_000_000;
        endcase
    end
endmodule
