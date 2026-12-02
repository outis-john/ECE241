
module target_palette (code, color);
    input      [3:0] code;
    output reg [8:0] color;
    always @(*) begin
        case (code)
            4'd1 : color = 9'b000_000_000;   // outline / glasses frame
            4'd2 : color = 9'b010_010_010;   // hair / zipper
            4'd3 : color = 9'b110_101_100;   // skin
            4'd4 : color = 9'b101_100_011;   // skin shadow
            4'd5 : color = 9'b001_001_001;   // eyes / black hair
            4'd6 : color = 9'b101_011_011;   // mouth
            4'd7 : color = 9'b010_001_001;   // mole
            4'd8 : color = 9'b010_001_000;   // brown hair
            4'd9 : color = 9'b101_001_001;   // red shirt
            4'd10: color = 9'b010_011_110;   // blue shirt
            4'd11: color = 9'b001_010_101;   // blue shirt shadow
            default: color = 9'b000_000_000;
        endcase
    end
endmodule
