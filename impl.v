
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
module impl(
    input clk,
    input reset_n,
    input [7:0] dip_switch,
    input btn,
    output rs,
    output rw,
    output e,
    output [3:0] lcd_d
    );

    localparam WAIT_FOR_A = 2'd0,
               WAIT_FOR_B = 2'd1,
               SHOW_RESULT = 2'd2;

    reg [1:0] state;
    reg [7:0] a_reg;
    reg [7:0] b_reg;
    reg [15:0] product_reg;

    wire button_pressed;
    wire [15:0] multiplier_result;

    reg [127:0] line1_text;
    reg [127:0] line2_text;

    function [7:0] hex_ascii;
        input [3:0] nibble;
        begin
            case (nibble)
                4'h0: hex_ascii = 8'h30;
                4'h1: hex_ascii = 8'h31;
                4'h2: hex_ascii = 8'h32;
                4'h3: hex_ascii = 8'h33;
                4'h4: hex_ascii = 8'h34;
                4'h5: hex_ascii = 8'h35;
                4'h6: hex_ascii = 8'h36;
                4'h7: hex_ascii = 8'h37;
                4'h8: hex_ascii = 8'h38;
                4'h9: hex_ascii = 8'h39;
                4'hA: hex_ascii = 8'h41;
                4'hB: hex_ascii = 8'h42;
                4'hC: hex_ascii = 8'h43;
                4'hD: hex_ascii = 8'h44;
                4'hE: hex_ascii = 8'h45;
                4'hF: hex_ascii = 8'h46;
                default: hex_ascii = 8'h3F;
            endcase
        end
    endfunction

    main multiplier(
        .A(a_reg),
        .B(b_reg),
        .P(multiplier_result)
    );

    button_press button_filter(
        .clk(clk),
        .btn(btn),
        .button_pressed(button_pressed)
    );

    lcd_controller display_driver(
        .clk(clk),
        .reset_n(reset_n),
        .line1(line1_text),
        .line2(line2_text),
        .rs(rs),
        .rw(rw),
        .e(e),
        .lcd_d(lcd_d)
    );

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            state <= WAIT_FOR_A;
            a_reg <= 8'h00;
            b_reg <= 8'h00;
            product_reg <= 16'h0000;
        end else if (button_pressed) begin
            case (state)
                WAIT_FOR_A: begin
                    a_reg <= dip_switch;
                    state <= WAIT_FOR_B;
                end

                WAIT_FOR_B: begin
                    b_reg <= dip_switch;
                    product_reg <= a_reg * dip_switch;
                    state <= SHOW_RESULT;
                end

                SHOW_RESULT: begin
                    a_reg <= dip_switch;
                    state <= WAIT_FOR_B;
                end

                default: begin
                    state <= WAIT_FOR_A;
                end
            endcase
        end
    end

    always @(*) begin
        case (state)
            WAIT_FOR_A: begin
                line1_text = {8'h53, 8'h65, 8'h74, 8'h20, 8'h41, 8'h20, 8'h6F, 8'h6E,
                              8'h20, 8'h73, 8'h77, 8'h20, 8'h20, 8'h20, 8'h20, 8'h20};
                line2_text = {8'h50, 8'h72, 8'h65, 8'h73, 8'h73, 8'h20, 8'h62, 8'h75,
                              8'h74, 8'h74, 8'h6F, 8'h6E, 8'h20, 8'h20, 8'h20, 8'h20};
            end

            WAIT_FOR_B: begin
                line1_text = {8'h41, 8'h3D, 8'h30, 8'h78, hex_ascii(a_reg[7:4]), hex_ascii(a_reg[3:0]),
                              8'h20, 8'h73, 8'h65, 8'h74, 8'h20, 8'h42, 8'h20, 8'h20, 8'h20, 8'h20};
                line2_text = {8'h50, 8'h72, 8'h65, 8'h73, 8'h73, 8'h20, 8'h62, 8'h75,
                              8'h74, 8'h74, 8'h6F, 8'h6E, 8'h20, 8'h20, 8'h20, 8'h20};
            end

            SHOW_RESULT: begin
                line1_text = {8'h41, 8'h3D, 8'h30, 8'h78, hex_ascii(a_reg[7:4]), hex_ascii(a_reg[3:0]),
                              8'h20, 8'h42, 8'h3D, 8'h30, 8'h78, hex_ascii(b_reg[7:4]),
                              hex_ascii(b_reg[3:0]), 8'h20, 8'h20, 8'h20};
                line2_text = {8'h50, 8'h3D, 8'h30, 8'h78,
                              hex_ascii(product_reg[15:12]), hex_ascii(product_reg[11:8]),
                              hex_ascii(product_reg[7:4]), hex_ascii(product_reg[3:0]),
                              8'h20, 8'h20, 8'h20, 8'h20, 8'h20, 8'h20, 8'h20, 8'h20};
            end

            default: begin
                line1_text = {16{8'h20}};
                line2_text = {16{8'h20}};
            end
        endcase
    end

endmodule
