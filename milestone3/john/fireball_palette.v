
`include "params.vh"

module fireball_palette (code, color);
    input      [3:0] code;
    output reg [8:0] color;
    always @(*) begin
        case (code)
            4'd1: color = 9'b101_010_001;   // fireball red
            4'd2: color = 9'b110_011_001;   // fireball orange
            4'd3: color = 9'b110_111_010;   // fireball yellow
            4'd4: color = 9'b111_111_101;   // fireball white-hot core
            4'd5: color = 9'b000_010_110;   // math bullet blue glow
            4'd6: color = 9'b111_111_111;   // math bullet white chalk
            default: color = `COLOR_PATH;   // 0 = background
        endcase
    end
endmodule
