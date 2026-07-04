`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Generic 16x2 LCD controller for the ML501 board.
// It initializes the display and continuously rewrites the two provided lines.
//////////////////////////////////////////////////////////////////////////////////
module lcd_controller(
	input clk,
	input reset_n,
	input [127:0] line1,
	input [127:0] line2,
	output reg rs,
	output reg rw,
	output reg e,
	output reg [3:0] lcd_d
);

	localparam [5:0]
		ST_POWERUP        = 6'd0,
		ST_INIT1_PREP     = 6'd1,
		ST_INIT1_GAP      = 6'd2,
		ST_INIT2_PREP     = 6'd3,
		ST_INIT2_GAP      = 6'd4,
		ST_INIT3_PREP     = 6'd5,
		ST_INIT3_GAP      = 6'd6,
		ST_INIT4_PREP     = 6'd7,
		ST_FUNC_PREP      = 6'd8,
		ST_DISP_PREP      = 6'd9,
		ST_CLEAR_PREP     = 6'd10,
		ST_CLEAR_GAP      = 6'd11,
		ST_ENTRY_PREP     = 6'd12,
		ST_LINE1_ADDR     = 6'd13,
		ST_LINE1_CHAR     = 6'd14,
		ST_LINE2_ADDR     = 6'd15,
		ST_LINE2_CHAR     = 6'd16,
		ST_REFRESH_WAIT   = 6'd17,
		ST_SEND_NIBBLE    = 6'd18,
		ST_E_HIGH         = 6'd19,
		ST_E_LOW          = 6'd20;

	localparam [7:0]
		CMD_FUNCTION_SET = 8'h28,
		CMD_DISPLAY_ON   = 8'h0C,
		CMD_CLEAR        = 8'h01,
		CMD_ENTRY_MODE   = 8'h06,
		CMD_LINE1_ADDR   = 8'h80,
		CMD_LINE2_ADDR   = 8'hC0,
		INIT_WAKEUP      = 8'h03,
		INIT_4BIT        = 8'h02;

	localparam [24:0]
		DELAY_15MS    = 25'd1_500_000,
		DELAY_4_1MS   = 25'd410_000,
		DELAY_100US   = 25'd10_000,
		DELAY_1_64MS   = 25'd164_000,
		DELAY_41US    = 25'd4_100,
		DELAY_E       = 25'd100,
		DELAY_REFRESH = 25'd5_000_000;

	reg [5:0] state;
	reg [5:0] next_state;
	reg [24:0] delay_counter;
	reg [7:0] byte_reg;
	reg send_low_nibble;
	reg [3:0] char_index;
	reg [127:0] line1_shift;
	reg [127:0] line2_shift;

	always @(posedge clk or negedge reset_n) begin
		if (!reset_n) begin
			state <= ST_POWERUP;
			next_state <= ST_POWERUP;
			delay_counter <= DELAY_15MS;
			byte_reg <= 8'h00;
			send_low_nibble <= 1'b0;
			char_index <= 4'd0;
			line1_shift <= {16{8'h20}};
			line2_shift <= {16{8'h20}};
			rs <= 1'b0;
			rw <= 1'b0;
			e <= 1'b0;
			lcd_d <= 4'h0;
		end else begin
			rw <= 1'b0;

			if (delay_counter != 0) begin
				delay_counter <= delay_counter - 1'b1;
			end else begin
				case (state)
					ST_POWERUP: begin
						byte_reg <= INIT_WAKEUP;
						rs <= 1'b0;
						send_low_nibble <= 1'b0;
						next_state <= ST_INIT1_GAP;
						state <= ST_SEND_NIBBLE;
					end

					ST_INIT1_GAP: begin
						delay_counter <= DELAY_4_1MS;
						state <= ST_INIT2_PREP;
					end

					ST_INIT2_PREP: begin
						byte_reg <= INIT_WAKEUP;
						rs <= 1'b0;
						send_low_nibble <= 1'b0;
						next_state <= ST_INIT2_GAP;
						state <= ST_SEND_NIBBLE;
					end

					ST_INIT2_GAP: begin
						delay_counter <= DELAY_100US;
						state <= ST_INIT3_PREP;
					end

					ST_INIT3_PREP: begin
						byte_reg <= INIT_WAKEUP;
						rs <= 1'b0;
						send_low_nibble <= 1'b0;
						next_state <= ST_INIT3_GAP;
						state <= ST_SEND_NIBBLE;
					end

					ST_INIT3_GAP: begin
						delay_counter <= DELAY_100US;
						state <= ST_INIT4_PREP;
					end

					ST_INIT4_PREP: begin
						byte_reg <= INIT_4BIT;
						rs <= 1'b0;
						send_low_nibble <= 1'b0;
						next_state <= ST_FUNC_PREP;
						state <= ST_SEND_NIBBLE;
					end

					ST_FUNC_PREP: begin
						byte_reg <= CMD_FUNCTION_SET;
						rs <= 1'b0;
						send_low_nibble <= 1'b0;
						next_state <= ST_DISP_PREP;
						state <= ST_SEND_NIBBLE;
					end

					ST_DISP_PREP: begin
						byte_reg <= CMD_DISPLAY_ON;
						rs <= 1'b0;
						send_low_nibble <= 1'b0;
						next_state <= ST_CLEAR_PREP;
						state <= ST_SEND_NIBBLE;
					end

					ST_CLEAR_PREP: begin
						byte_reg <= CMD_CLEAR;
						rs <= 1'b0;
						send_low_nibble <= 1'b0;
						next_state <= ST_CLEAR_GAP;
						state <= ST_SEND_NIBBLE;
					end

					ST_CLEAR_GAP: begin
						delay_counter <= DELAY_1_64MS;
						state <= ST_ENTRY_PREP;
					end

					ST_ENTRY_PREP: begin
						byte_reg <= CMD_ENTRY_MODE;
						rs <= 1'b0;
						send_low_nibble <= 1'b0;
						line1_shift <= line1;
						line2_shift <= line2;
						char_index <= 4'd0;
						next_state <= ST_LINE1_ADDR;
						state <= ST_SEND_NIBBLE;
					end

					ST_LINE1_ADDR: begin
						byte_reg <= CMD_LINE1_ADDR;
						rs <= 1'b0;
						send_low_nibble <= 1'b0;
						line1_shift <= line1;
						line2_shift <= line2;
						char_index <= 4'd0;
						next_state <= ST_LINE1_CHAR;
						state <= ST_SEND_NIBBLE;
					end

					ST_LINE1_CHAR: begin
						byte_reg <= line1_shift[127:120];
						rs <= 1'b1;
						send_low_nibble <= 1'b0;
						line1_shift <= {line1_shift[119:0], 8'h20};
						if (char_index == 4'd15) begin
							char_index <= 4'd0;
							next_state <= ST_LINE2_ADDR;
						end else begin
							char_index <= char_index + 1'b1;
							next_state <= ST_LINE1_CHAR;
						end
						state <= ST_SEND_NIBBLE;
					end

					ST_LINE2_ADDR: begin
						byte_reg <= CMD_LINE2_ADDR;
						rs <= 1'b0;
						send_low_nibble <= 1'b0;
						next_state <= ST_LINE2_CHAR;
						state <= ST_SEND_NIBBLE;
					end

					ST_LINE2_CHAR: begin
						byte_reg <= line2_shift[127:120];
						rs <= 1'b1;
						send_low_nibble <= 1'b0;
						line2_shift <= {line2_shift[119:0], 8'h20};
						if (char_index == 4'd15) begin
							char_index <= 4'd0;
							next_state <= ST_REFRESH_WAIT;
							delay_counter <= DELAY_REFRESH;
						end else begin
							char_index <= char_index + 1'b1;
							next_state <= ST_LINE2_CHAR;
						end
						state <= ST_SEND_NIBBLE;
					end

					ST_REFRESH_WAIT: begin
						line1_shift <= line1;
						line2_shift <= line2;
						char_index <= 4'd0;
						next_state <= ST_LINE1_ADDR;
						state <= ST_LINE1_ADDR;
					end

					ST_SEND_NIBBLE: begin
						lcd_d <= send_low_nibble ? byte_reg[3:0] : byte_reg[7:4];
						e <= 1'b1;
						delay_counter <= DELAY_E;
						state <= ST_E_HIGH;
					end

					ST_E_HIGH: begin
						e <= 1'b0;
						delay_counter <= DELAY_E;
						state <= ST_E_LOW;
					end

					ST_E_LOW: begin
						if (!send_low_nibble) begin
							send_low_nibble <= 1'b1;
							state <= ST_SEND_NIBBLE;
						end else begin
							send_low_nibble <= 1'b0;
							delay_counter <= (next_state == ST_REFRESH_WAIT) ? DELAY_REFRESH : DELAY_41US;
							state <= next_state;
						end
					end

					default: begin
						state <= ST_POWERUP;
						delay_counter <= DELAY_15MS;
					end
				endcase
			end
		end
	end

endmodule
