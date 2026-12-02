module targetSpawner (
	// inputs
	CLOCK_50,
	reset,
	tick,
	target_alive,
	spawn_index,
	initial_x,
	initial_y,
	
	// outputs
	target_x,
	target_y,
	target_respawned
);

	input CLOCK_50, reset;
	input tick;
	input target_alive;
	input [3:0] spawn_index;
	input [8:0] initial_x;
	input [7:0] initial_y;
	
	output reg [8:0] target_x;
	output reg [7:0] target_y;
	output target_respawned;
	
	reg [4:0] count;
	reg [8:0] new_x;
	reg [7:0] new_y;
	
	always @ (*) begin
		case (spawn_index)
			4'd0:  begin new_x = 9'd96;  new_y = 8'd112; end
			4'd1:  begin new_x = 9'd256; new_y = 8'd64;  end
			4'd2:  begin new_x = 9'd208; new_y = 8'd112; end
			4'd3:  begin new_x = 9'd48;  new_y = 8'd160; end
			4'd4:  begin new_x = 9'd80;  new_y = 8'd16;  end
			4'd5:  begin new_x = 9'd224; new_y = 8'd16;  end
			4'd6:  begin new_x = 9'd128; new_y = 8'd48;  end
			4'd7:  begin new_x = 9'd48;  new_y = 8'd80;  end
			4'd8:  begin new_x = 9'd144; new_y = 8'd80;  end
			4'd9:  begin new_x = 9'd272; new_y = 8'd112; end
			4'd10: begin new_x = 9'd32;  new_y = 8'd112; end
			4'd11: begin new_x = 9'd64;  new_y = 8'd144; end
			4'd12: begin new_x = 9'd160; new_y = 8'd144; end
			4'd13: begin new_x = 9'd192; new_y = 8'd176; end
			4'd14: begin new_x = 9'd96;  new_y = 8'd208; end
			default: begin new_x = 9'd240; new_y = 8'd208; end
		endcase
	end
	
	reg [1:0] y_Q, Y_D;
	parameter ALIVE = 2'd0, WAIT = 2'd1, SPAWN = 2'd2;
	
	// FSM
	
	// next states
	always @ (*) begin
		Y_D = y_Q;
		case (y_Q) 
			ALIVE:
				if (!target_alive) 
					Y_D = WAIT;
			WAIT:
				if (tick && count == 5'd0) 
					Y_D = SPAWN;
			SPAWN:
				Y_D = ALIVE;
			default: Y_D = ALIVE;
		endcase
	end
	
	
	// flip flops 
	always @ (posedge CLOCK_50) begin
		if (reset) begin
			y_Q <= ALIVE;
			count <= 5'd15;
			target_x <= initial_x;
			target_y <= initial_y;
		end
		else begin
			y_Q <= Y_D;
			
	   // outputs
			case (y_Q)
				ALIVE: count <= 5'd15;
				WAIT: 
				if (tick) begin
					if (count == 5'd0) begin
						target_x <= new_x;
						target_y <= new_y;
					end 
					else 
						count <= count - 1;
				end
				default: ;
			endcase
		end
	end

	assign target_respawned = (y_Q == SPAWN);
endmodule
