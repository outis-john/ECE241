// screen_palette.v - turns a 5-bit colour code from screens.mif / fire.mif
// into a 9-bit {RRR,GGG,BBB} colour (32 colours, most-used first).
module screen_palette (code, color);
    input      [4:0] code;
    output reg [8:0] color;
    always @(*) begin
        case (code)
            5'd0 : color = 9'b011_010_001;
            5'd1 : color = 9'b001_010_001;
            5'd2 : color = 9'b010_011_010;
            5'd3 : color = 9'b001_010_010;
            5'd4 : color = 9'b010_011_011;
            5'd5 : color = 9'b011_100_100;
            5'd6 : color = 9'b101_011_010;
            5'd7 : color = 9'b101_110_101;
            5'd8 : color = 9'b110_110_110;
            5'd9 : color = 9'b100_010_001;
            5'd10: color = 9'b101_101_101;
            5'd11: color = 9'b001_001_001;
            5'd12: color = 9'b010_001_001;
            5'd13: color = 9'b111_111_101;
            5'd14: color = 9'b111_111_111;
            5'd15: color = 9'b111_110_010;
            5'd16: color = 9'b000_000_000;
            5'd17: color = 9'b110_101_100;
            5'd18: color = 9'b011_011_011;
            5'd19: color = 9'b010_010_010;
            5'd20: color = 9'b101_001_001;
            5'd21: color = 9'b100_100_100;
            5'd22: color = 9'b100_001_001;
            5'd23: color = 9'b111_100_001;
            5'd24: color = 9'b010_011_101;
            5'd25: color = 9'b010_010_001;
            5'd26: color = 9'b110_010_010;
            5'd27: color = 9'b010_010_100;
            5'd28: color = 9'b110_001_001;
            5'd29: color = 9'b011_011_010;
            5'd30: color = 9'b111_110_101;
            5'd31: color = 9'b101_100_100;
            default: color = 9'b000_000_000;
        endcase
    end
endmodule
