module gameLogic(
	// inputs
	CLOCK_50,
	KEY,
	// bidirectional;
	PS2_CLK,
	PS2_DAT,
	// outputs
	game_tick, // changed, used to be tick
	LEDR,
	p1_x, 
	p1_y,
	p2_x,
	p2_y,
	p1_facing,
	p2_facing,
	b1_x, b2_x,	
	b1_y, b2_y,
	b1_active, b2_active,
	b1_dir, b2_dir,   
	p1_t_alive, p2_t_alive,
	HEX1, HEX0, // changed
	HEX5, HEX4, // changed
	HEX3, HEX2, // new
	game_state, winner, // new
	p1_tX, p1_tY, p2_tX, p2_tY // new
);

// inputs, outputs, wires, regs

// general
	input CLOCK_50;
	input [3:0] KEY;
	inout PS2_CLK;
	inout PS2_DAT;
	
	output reg [9:0] LEDR;
	output [6:0] HEX5, HEX4, HEX3, HEX2, HEX1, HEX0;
	wire reset = ~KEY[0];
	
	
// Player states
	// playerMove FSM outputs
	output [8:0] p1_x, p2_x;
	output [7:0] p1_y, p2_y; 
	output [1:0] p1_facing, p2_facing; 
	wire [8:0] pnext_x;
	wire [7:0] pnext_y;
	wire done; // high when player FSM done running
	
	//player score
	wire [6:0] p1_score;
	wire [6:0] p2_score;
	
	//player_health
	wire [1:0] p1_health;
	wire [1:0] p2_health;

	
// Bullet states
	// bulletMove FSM outputs
	output [8:0] b1_x, b2_x;	
	output [7:0] b1_y, b2_y;
	output [1:0] b1_dir, b2_dir;
	wire [8:0] bnext_x;
	wire [7:0] bnext_y;
	output b1_active, b2_active;
	wire busy; // high when bullet FSM is running
		
	// bullet hit states
	wire b1_hit_T, b2_hit_T; // bullet hits target
	wire b1_hit_P, b2_hit_P; // bullet hits player
	wire b1_hit = b1_hit_T | b1_hit_P;
	wire b2_hit = b2_hit_T | b2_hit_P;
	

// Target states
	// initial positions
	wire [8:0] initial_p1_t1_x = 9'd96;
	wire [7:0] initial_p1_t1_y = 8'd112;
	wire [8:0] initial_p1_t2_x = 9'd256;
	wire [7:0] initial_p1_t2_y = 8'd64;
	wire [8:0] initial_p2_t1_x = 9'd208;
	wire [7:0] initial_p2_t1_y = 8'd112;
	wire [8:0] initial_p2_t2_x = 9'd48;
	wire [7:0] initial_p2_t2_y = 8'd160;
	
	// target positions
	wire [8:0] p1_t1_x, p1_t2_x, p2_t1_x, p2_t2_x;
	wire [7:0] p1_t1_y, p1_t2_y, p2_t1_y, p2_t2_y;
	
	// concatenated target positions
	output [17:0] p1_tX, p2_tX;
	output [15:0] p1_tY, p2_tY; 
	assign p1_tX = {p1_t2_x, p1_t1_x};
	assign p1_tY = {p1_t2_y, p1_t1_y};
	assign p2_tX = {p2_t2_x, p2_t1_x};
	assign p2_tY = {p2_t2_y, p2_t1_y};
	
	// target alive flag
	output [1:0] p1_t_alive;
	output [1:0] p2_t_alive;
	
	// target respawn flag
	wire [1:0] p1_t_respawn;
	wire [1:0] p2_t_respawn;
	
	
// gameState wires and outputs
	output [1:0] game_state;
	output [1:0] winner;
	wire game_active;
	wire game_reset;

	
// Module Instantiation
	
	
// Game tick (8hz)
	wire tick; // 8 Hz tick
	output game_tick;
	assign game_tick = tick & game_active;
	gameTick tick0 (
		.clear (game_reset), 
		.CLOCK_50 (CLOCK_50), 
		.T (tick)
	);
	
	
// game timer (60 seconds)
	wire timer_done;
	wire [5:0] timer;
	gameClock clock0 (
		.clear (game_reset), 
		.enable (game_active), 
		.CLOCK_50 (CLOCK_50), 
		.timer (timer), 
		.timer_done (timer_done)
	);

	
// PS2 Key decoder
	wire w_held, a_held, s_held, d_held;
	wire up_held, left_held, down_held, right_held;
	wire lshift_held, rshift_held;
	wire space_held, enter_held;
	 
	PS2_output keyHeldValues (
		.CLOCK_50 (CLOCK_50),
		.KEY (KEY),
		.PS2_CLK (PS2_CLK),
		.PS2_DAT (PS2_DAT),
		.w_held (w_held), 
		.a_held (a_held), 
		.s_held (s_held), 
		.d_held (d_held),
		.up_held (up_held), 
		.left_held (left_held), 
		.down_held (down_held), 
		.right_held (right_held),
		.lshift_held (lshift_held), 
		.rshift_held (rshift_held),
		.space_held (space_held), 
		.enter_held (enter_held)
 	);
	
	
// ROM
	wire [1:0] rom_isWall;
	reg [8:0] pixel_adr;
	always @ (*) begin
		if (busy) pixel_adr = {bnext_y[7:4], bnext_x[8:4]};
		else      pixel_adr = {pnext_y[7:4], pnext_x[8:4]};
	end
	maze_rom rom0 (.address(pixel_adr), .clock (CLOCK_50), .q (rom_isWall));
	
	
// playerMove FSM	
	playerMove M0 (
	.CLOCK_50 (CLOCK_50),
	.tick (game_tick),
	.reset (game_reset),
	.rom_isWall (rom_isWall),
   .w_held (w_held), 
	.a_held (a_held), 
	.s_held (s_held), 
	.d_held (d_held),
	.up_held (up_held), 
	.left_held (left_held), 
	.down_held (down_held), 
	.right_held (right_held),
	.p1_x (p1_x), 
	.p1_y (p1_y), 
	.p1_facing (p1_facing),
	.p2_x (p2_x), 
	.p2_y (p2_y), 
	.p2_facing (p2_facing),
	.next_x (pnext_x), 
	.next_y (pnext_y),
	.done (done)
);


// bulletMove FSM
	bulletMove M1 (
		.CLOCK_50 (CLOCK_50),
		.reset (game_reset),
		.start (done),
		.lshift_held (lshift_held), 
		.rshift_held (rshift_held),
		.p1_x (p1_x), 
		.p1_y (p1_y), 
		.p1_facing (p1_facing),
		.p2_x (p2_x), 
		.p2_y (p2_y), 
		.p2_facing (p2_facing),
		.rom_isWall (rom_isWall),
		.b1_hit (b1_hit),
		.b2_hit (b2_hit),
		.next_x (bnext_x), 
		.next_y (bnext_y),
		.b1_x (b1_x), 
		.b1_y (b1_y), 
		.b1_active (b1_active),
		.b2_x (b2_x), 
		.b2_y (b2_y), 
		.b2_active (b2_active),
		.busy (busy),
		.b1_dir (b1_dir), 
		.b2_dir (b2_dir)
	);
	
	
// LFSR
	reg [15:0] LFSR = 16'hE241; // seed
	always @ (posedge CLOCK_50) begin
		LFSR <= {LFSR[14:0], LFSR[15] ^ LFSR[13] ^ LFSR[12] ^ LFSR[10]};
	end
	
	
// targetSpawner FSMs
	targetSpawner p1_t1 (
		.CLOCK_50 (CLOCK_50),
		.reset (game_reset),
		.tick (game_tick),
		.target_alive (p1_t_alive[0]),
		.spawn_index ({LFSR[3:2], 2'd0}), //
		.initial_x (initial_p1_t1_x), //
		.initial_y (initial_p1_t1_y), //
		.target_x (p1_t1_x), //
		.target_y (p1_t1_y), //
		.target_respawned (p1_t_respawn[0])
	);
	
	targetSpawner p1_t2 (
		.CLOCK_50 (CLOCK_50),
		.reset (game_reset),
		.tick (game_tick),
		.target_alive (p1_t_alive[1]),
		.spawn_index ({LFSR[7:6], 2'd1}), //
		.initial_x (initial_p1_t2_x), //
		.initial_y (initial_p1_t2_y), //
		.target_x (p1_t2_x), //
		.target_y (p1_t2_y), //
		.target_respawned (p1_t_respawn[1])
	);
	
	targetSpawner p2_t1 (
		.CLOCK_50 (CLOCK_50),
		.reset (game_reset),
		.tick (game_tick),
		.target_alive (p2_t_alive[0]),
		.spawn_index ({LFSR[11:10], 2'd2}), //
		.initial_x (initial_p2_t1_x), //
		.initial_y (initial_p2_t1_y), //
		.target_x (p2_t1_x), //
		.target_y (p2_t1_y), //
		.target_respawned (p2_t_respawn[0])
	);
	
	targetSpawner p2_t2 (
		.CLOCK_50 (CLOCK_50),
		.reset (game_reset),
		.tick (game_tick),
		.target_alive (p2_t_alive[1]),
		.spawn_index ({LFSR[15:14], 2'd3}), //
		.initial_x (initial_p2_t2_x), //
		.initial_y (initial_p2_t2_y), //
		.target_x (p2_t2_x), //
		.target_y (p2_t2_y), //
		.target_respawned (p2_t_respawn[1])
	);


// collision and scoring for bullets and targets
	hitDetect H0 (
		.CLOCK_50 (CLOCK_50),
		.reset (game_reset),
		.p1_tX (p1_tX), 
		.p1_tY (p1_tY),
		.p2_tX (p2_tX), 
		.p2_tY (p2_tY),
		.b1_x (b1_x), 
		.b1_y (b1_y), 
		.b1_active (b1_active),
		.b2_x (b2_x), 
		.b2_y (b2_y), 
		.b2_active (b2_active),
		.p1_t_alive (p1_t_alive), 
		.p2_t_alive (p2_t_alive),
		.p1_score (p1_score), 
		.p2_score (p2_score),
		.b1_hit (b1_hit_T), 
		.b2_hit (b2_hit_T),
		.p1_t_respawn (p1_t_respawn),
		.p2_t_respawn (p2_t_respawn)
	);
	
// playerHit FSM
	playerHit M2 (
		.CLOCK_50 (CLOCK_50),
		.reset (game_reset),
		.enable (game_active),
		.p1_x (p1_x), 
		.p1_y (p1_y), 
		.p2_x (p2_x), 
		.p2_y (p2_y), 
		.b1_x (b1_x), 
		.b1_y (b1_y), 
		.b1_active (b1_active),
		.b2_x (b2_x), 
		.b2_y (b2_y), 
		.b2_active (b2_active),
		.p1_health (p1_health),     
		.p2_health (p2_health),
		.b1_hit (b1_hit_P), 
		.b2_hit (b2_hit_P)
	);
	
	
// gameState FSM
   gameState M3 (
		.CLOCK_50 (CLOCK_50),
		.reset (reset),
		.space_held (space_held),
		.enter_held (enter_held),
		.timer_done (timer_done), 
		.p1_health (p1_health),     
		.p2_health (p2_health),       
		.p1_score (p1_score), 
		.p2_score (p2_score),
		.game_state (game_state),
		.winner (winner),
		.game_active (game_active),
		.game_reset (game_reset)
	);
	
// Display

	
// health on LEDR[9-7] and [2-0]
	always @ (*) begin
	   LEDR = 10'd0;
		if (game_state != 2'b00) begin
			case (p1_health)
				2'd3: LEDR[9:7] = 3'b111;
				2'd2: LEDR[9:7] = 3'b110;
				2'd1: LEDR[9:7] = 3'b100;
				default: ;
			endcase
			case (p2_health)
				2'd3: LEDR[2:0] = 3'b111;
				2'd2: LEDR[2:0] = 3'b011;
				2'd1: LEDR[2:0] = 3'b001;
				default: ;
			endcase
		end
	end


// scoring on HEX5, HEX4, HEX1, HEX0
	wire [3:0] p1_score_tens = p1_score / 10;
	wire [3:0] p1_score_ones = p1_score % 10;
	
	wire [3:0] p2_score_tens = p2_score / 10;
	wire [3:0] p2_score_ones = p2_score % 10;
	
	wire [6:0] seg5, seg4, seg1, seg0;
	char_7seg_BCD D5 (p1_score_tens, seg5);
	char_7seg_BCD D4 (p1_score_ones, seg4);
	char_7seg_BCD D1 (p2_score_tens, seg1);
	char_7seg_BCD D0 (p2_score_ones, seg0);
	
	assign HEX5 = (game_state != 2'b00) ? seg5:7'h7f;
	assign HEX4 = (game_state != 2'b00) ? seg4:7'h7f;
	assign HEX1 = (game_state != 2'b00) ? seg1:7'h7f;
	assign HEX0 = (game_state != 2'b00) ? seg0:7'h7f;
	
// game timer on HEX3, HEX2
	wire [6:0] seg3, seg2;
	wire [3:0] tens = timer / 10;
	wire [3:0] ones = timer % 10;
	char_7seg_BCD D3 (tens, seg3);
	char_7seg_BCD D2 (ones, seg2);
	assign HEX3 = (game_state != 2'b00) ? seg3:7'h7f;
	assign HEX2 = (game_state != 2'b00) ? seg2:7'h7f;
	
endmodule


// EXTRA MODULES

module gameClock (clear, enable, CLOCK_50, timer, timer_done);
	input clear, enable, CLOCK_50;
	output reg [5:0] timer;
	output timer_done;
	reg [25:0] Q;
	
	always @ (posedge CLOCK_50) begin
		if (clear) begin
		   Q <= 26'b0;
			timer <= 6'd60;
		end
		else if (enable && timer != 6'd0) begin
			if (Q == 26'd49999999) begin
				timer <= timer - 1;
				Q <= 26'b0;
			end
			else 
				Q <= Q + 1;
		end
	end
	assign timer_done = (timer == 6'd0);
endmodule




module gameTick (clear, CLOCK_50, T);
	input clear;
	input CLOCK_50;
	output T;	
	reg [23:0] Q = 24'b0;
	parameter fastClock = 24'd6250000;
	
	always @ (posedge CLOCK_50)
	begin
			if (clear || T)
				Q <= 24'b0;
			else 
				Q <= Q + 1;
	end
   assign T = (Q == fastClock-1)?1'b1:1'b0;		
	//assign T = (Q == 2)?1'b1:1'b0;		
endmodule


// Displays 4 bit binary as decimal
module char_7seg_BCD (C, Display);
	input [3:0] C;
	output [6:0] Display;
	wire [6:0] h;
	
	assign h[6] = C[3] | (C[1] & ~C[2]) | (C[2] & (~C[1]|~C[0]));
	assign h[5] = C[3] | (~C[1] & ~C[0]) | (C[2] & (~C[1]|~C[0]));
	assign h[4] = ~C[0] & (C[1] | ~C[2]);
	assign h[3] = C[3] | (C[1] & (~C[0] | ~C[2])) | (~C[1] & ((C[0] & C[2]) | (~C[0] & ~C[2])));
	assign h[2] = C[3] | C[2] | ~C[1] | C[0];
	assign h[1] = C[3] | ~C[2] | (~C[1] & ~C[0]) | (C[1] & C[0]);
	assign h[0] = C[3] | C[1] | (C[0] & C[2]) | (~C[2] & ~C[1] & ~C[0]); 
	assign Display = ~h;
endmodule


