`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date:    03:53:32 07/02/2026 
// Design Name: 
// Module Name:    led 
// Project Name: 
// Target Devices: 
// Tool versions: 
// Description: 
//
// Dependencies: 
//
// Revision: 
// Revision 0.01 - File Created
// Additional Comments: 
//
//////////////////////////////////////////////////////////////////////////////////
module lcd(
    input clk,             // 100MHz clock input from ML501
    input reset_n,         // Active low reset
    output reg rs,         // Register Select (0 = Cmd, 1 = Data)
    output reg rw,         // Read/Write (always 0 for Write)
    output reg e,          // Enable strobe
    output reg [3:0] lcd_d // 4-bit data bus to LCD pins (DB4 to DB7)
);

    // State machine encodings
    localparam INIT_POWERUP   = 4'd0,
               INIT_WAKEUP1   = 4'd1,
               INIT_WAKEUP2   = 4'd2,
               INIT_WAKEUP3   = 4'd3,
               INIT_MODE_4BIT = 4'd4,
               SEND_CMD       = 4'd5,
               SEND_DATA      = 4'd6,
               HOLD_E_HIGH    = 4'd7,
               HOLD_E_LOW     = 4'd8,
               NEXT_NIBBLE    = 4'd9,
               IDLE           = 4'd10;

    reg [3:0] state;
    reg [24:0] delay_counter;
    reg [7:0] cmd_data_reg;
    reg [3:0] seq_step;
    reg nibble_sel; // 0 = High nibble, 1 = Low nibble

    // Timing parameters for 100MHz clock (10ns period)
    localparam DELAY_15MS = 25'd1_500_000,
               DELAY_4_1MS= 25'd410_000,
               DELAY_100US= 25'd10_000,
               DELAY_1_64MS=25'd164_000,
               DELAY_41US = 25'd4_100,
               DELAY_E_HIGH=25'd100,     // 1 microsecond E pulse
               DELAY_E_LOW =25'd100;     // 1 microsecond wait between operations

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            state <= INIT_POWERUP;
            delay_counter <= DELAY_15MS;
            seq_step <= 0;
            nibble_sel <= 0;
            e <= 0;
            rs <= 0;
            rw <= 0;
            lcd_d <= 4'h0;
        end else begin
            if (delay_counter > 0) begin
                delay_counter <= delay_counter - 1;
            end else begin
                rw <= 0; // Maintain write mode permanently

                case (state)
                    // Initialization sequence step-by-step
                    INIT_POWERUP: begin
                        rs <= 0;
                        lcd_d <= 4'h3; // Special 8-bit wake override command
                        e <= 1;
                        delay_counter <= DELAY_E_HIGH;
                        state <= HOLD_E_HIGH;
                    end
                    
                    INIT_WAKEUP1: begin
                        delay_counter <= DELAY_4_1MS;
                        state <= INIT_WAKEUP2;
                    end
                    
                    INIT_WAKEUP2: begin
                        rs <= 0;
                        lcd_d <= 4'h3;
                        e <= 1;
                        delay_counter <= DELAY_E_HIGH;
                        state <= HOLD_E_HIGH;
                    end
                    
                    INIT_WAKEUP3: begin
                        delay_counter <= DELAY_100US;
                        state <= INIT_MODE_4BIT;
                    end
                    
                    INIT_MODE_4BIT: begin
                        rs <= 0;
                        lcd_d <= 4'h2; // Switch character LCD hardware link to 4-Bit Mode
                        e <= 1;
                        delay_counter <= DELAY_E_HIGH;
                        state <= HOLD_E_HIGH;
                    end

                    // Command sequences loop through here
                    SEND_CMD: begin
                        rs <= 0;
                        case (seq_step)
                            0: cmd_data_reg <= 8'h28; // Function set: 4-bit mode, 2-line display, 5x8 font
                            1: cmd_data_reg <= 8'h0C; // Display status: Display on, cursor off
                            2: cmd_data_reg <= 8'h01; // Clear screen
                            3: cmd_data_reg <= 8'h06; // Entry mode: Increment cursor entry address
                            4: cmd_data_reg <= 8'h80; // DDRAM address: Start cursor position at character 1, line 1
                            default: cmd_data_reg <= 8'h00;
                        endcase
                        nibble_sel <= 0; 
                        state <= NEXT_NIBBLE;
                    end

                    // Printing characters loop through here
                    SEND_DATA: begin
                        rs <= 1;
                        case (seq_step)
                            0: cmd_data_reg <= 8'h46; // 'F'
                            1: cmd_data_reg <= 8'h50; // 'P'
                            2: cmd_data_reg <= 8'h47; // 'G'
                            3: cmd_data_reg <= 8'h41; // 'A'
                            default: cmd_data_reg <= 8'h20; // Default fill rest of screen with Space
                        endcase
                        nibble_sel <= 0;
                        state <= NEXT_NIBBLE;
                    end

                    // Execution logic: process the current nibble packet
                    NEXT_NIBBLE: begin
                        lcd_d <= (nibble_sel == 0) ? cmd_data_reg[7:4] : cmd_data_reg[3:0];
                        e <= 1;
                        delay_counter <= DELAY_E_HIGH;
                        state <= HOLD_E_HIGH;
                    end

                    HOLD_E_HIGH: begin
                        e <= 0;
                        delay_counter <= DELAY_E_LOW;
                        state <= HOLD_E_LOW;
                    end

                    HOLD_E_LOW: begin
                        if (nibble_sel == 0) begin
                            nibble_sel <= 1;
                            state <= NEXT_NIBBLE; // Instantly push out the lower 4 bits
                        end else begin
                            // Execution delay configuration based on standard instructions
                            delay_counter <= (rs == 0 && cmd_data_reg == 8'h01) ? DELAY_1_64MS : DELAY_41US;
                            seq_step <= seq_step + 1;
                            
                            // Sequential execution tracking
                            if (state == HOLD_E_LOW) begin
                                if (seq_step < 4 && rs == 0) state <= SEND_CMD;
                                else if (seq_step == 4 && rs == 0) begin
                                    seq_step <= 0;
                                    state <= SEND_DATA;
                                end else if (seq_step < 3 && rs == 1) state <= SEND_DATA;
                                else state <= IDLE;
                            end
                        end
                    end

                    IDLE: begin
                        e <= 0;
                        lcd_d <= 4'h0;
                    end
                endcase
            end
        end
    end
endmodule

