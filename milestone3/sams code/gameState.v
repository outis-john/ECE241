module gameState(
	// inputs
	CLOCK_50,
	reset,
	space_held,
	enter_held,
	timer_done,
	p1_health, p2_health,
	p1_score, p2_score,
	
	// outputs
	game_state,
	winner,
	game_active,
	game_reset
);

	input CLOCK_50, reset;
	input space_held, enter_held;
	input timer_done;
	input [6:0] p1_score, p2_score;
	input [1:0] p1_health, p2_health;
	wire p1_dead = (p1_health == 2'b0);
	wire p2_dead = (p2_health == 2'b0);
	
	output game_active;
	output game_reset;
	
	output reg [1:0] winner;
	parameter NO_WINNER = 2'd0, P1_WIN = 2'd1, P2_WIN = 2'd2, DRAW = 2'd3;
	
	output [1:0] game_state;
	parameter START = 2'd0, PLAY = 2'd1, GAMEOVER = 2'd2;
	
	reg [1:0] y_Q, Y_D;
	
	
	// win condition
	reg [1:0] winner_next;
	always @ (*) begin
		if (p1_dead & p2_dead)        winner_next = DRAW;
		else if (p1_dead)             winner_next = P2_WIN;
		else if (p2_dead)             winner_next = P1_WIN;
		else if (p1_score > p2_score) winner_next = P1_WIN;
		else if (p2_score > p1_score) winner_next = P2_WIN;
		else                          winner_next = DRAW; // same score
	end
	
	
	// FSM
	
	// next states
	always @ (*) begin
		Y_D = y_Q;
		case (y_Q)
			START: if (space_held) Y_D = PLAY;
			PLAY: if (p1_dead || p2_dead || timer_done) Y_D = GAMEOVER;
			GAMEOVER: if (enter_held) Y_D = START;
			default: Y_D = START;
		endcase
	end
	
	// flipflops
	always @ (posedge CLOCK_50) begin
		if (reset) begin
			y_Q <= START;
			winner <= NO_WINNER;
		end
		else begin
			y_Q <= Y_D;
			
			
			// output assignments
			case (y_Q)
				START: winner <= NO_WINNER;
				PLAY:
					if (p1_dead || p2_dead || timer_done) winner <= winner_next;
				default: ;
			endcase
		end
	end
	
	assign game_state = y_Q;
	assign game_active = (y_Q == PLAY);
	assign game_reset = reset | (y_Q == START);
endmodule
			
			
			
			
			
			
			
			
			
			
			
	
