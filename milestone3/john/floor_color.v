
module floor_color (fx, fy, color);
    input  [3:0] fx;            // x mod 16
    input  [3:0] fy;            // y mod 16
    output reg [8:0] color;

    localparam PLANK_A = 9'b110_101_011;   // light plank
    localparam PLANK_B = 9'b101_100_011;   // darker plank
    localparam SEAM    = 9'b100_011_010;   // line between planks

    reg joint;                  // is this pixel a joint between two boards?
    always @(*) begin
        case (fy[3:2])          // which plank (0..3)
            2'd0:    joint = 1'b0;
            2'd1:    joint = (fx == 4'd5);
            2'd2:    joint = (fx == 4'd13);
            default: joint = (fx == 4'd3);
        endcase
        if (fy[1:0] == 2'd3 || joint)
            color = SEAM;
        else if (fy[2] == 1'b0)
            color = PLANK_A;    // planks 0 and 2
        else
            color = PLANK_B;    // planks 1 and 3
    end
endmodule
