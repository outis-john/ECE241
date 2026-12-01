module playerHit (
	CLOCK_50, 
	reset,
	enable,
	p1_x, p1_y, 
	p2_x, p2_y,
	b1_x, b1_y, b1_active,
	b2_x, b2_y, b2_active,
	p1_health, p2_health,
	b1_hit, b2_hit
);

	input CLOCK_50, reset, enable;
	input [8:0] p1_x, p2_x, b1_x, b2_x;
	input [7:0] p1_y, p2_y, b1_y, b2_y;
	input b1_active, b2_active;
	output reg [1:0] p1_health, p2_health;
	output b1_hit, b2_hit;
	
	// bullet 1 hits player 2
	wire b1_on_p2 = b1_active && (b1_x[8:4] == p2_x[8:4]) && (b1_y[7:4] == p2_y[7:4]);
	
	// bullet 2 hits player 1
	wire b2_on_p1 = b2_active && (b2_x[8:4] == p1_x[8:4]) && (b2_y[7:4] == p1_y[7:4]);
	
	reg b1_hit_already, b2_hit_already;
	wire b1_hit_detected = b1_on_p2 && ~b1_hit_already;
	wire b2_hit_detected = b2_on_p1 && ~b2_hit_already;
	
	always @ (posedge CLOCK_50) begin
		b1_hit_already <= b1_on_p2;
		b2_hit_already <= b2_on_p1;
		if (reset) begin
			p1_health <= 2'd3;
			p2_health <= 2'd3;
		end
		else if (enable) begin
			if (b1_hit_detected && p2_health != 2'd0)
				p2_health <= p2_health - 1;
			if (b2_hit_detected && p1_health != 2'd0)
				p1_health <= p1_health - 1;
		end
	end
	
	assign b1_hit = b1_on_p2;
	assign b2_hit = b2_on_p1;
	
endmodule