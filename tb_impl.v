`timescale 1ns / 1ps

module tb_impl;

    reg clk;
    reg reset_n;
    reg [7:0] dip_switch;
    reg btn;
    wire rs;
    wire rw;
    wire e;
    wire [3:0] lcd_d;

    impl dut (
        .clk(clk),
        .reset_n(reset_n),
        .dip_switch(dip_switch),
        .btn(btn),
        .rs(rs),
        .rw(rw),
        .e(e),
        .lcd_d(lcd_d)
    );

    localparam [127:0] EXPECT_WAIT_A_LINE1 = {8'h53, 8'h65, 8'h74, 8'h20, 8'h41, 8'h20, 8'h6F, 8'h6E,
                                              8'h20, 8'h73, 8'h77, 8'h20, 8'h20, 8'h20, 8'h20, 8'h20};
    localparam [127:0] EXPECT_WAIT_A_LINE2 = {8'h50, 8'h72, 8'h65, 8'h73, 8'h73, 8'h20, 8'h62, 8'h75,
                                              8'h74, 8'h74, 8'h6F, 8'h6E, 8'h20, 8'h20, 8'h20, 8'h20};

    reg [127:0] expected_line1;
    reg [127:0] expected_line2;
    integer errors;

    always #5 clk = ~clk;

    task check_display;
        input [127:0] exp_line1;
        input [127:0] exp_line2;
        begin
            #1;
            if (dut.line1_text !== exp_line1) begin
                $display("ERROR: line1 mismatch at time %0t", $time);
                $display("  expected: %s", exp_line1);
                $display("  actual  : %s", dut.line1_text);
                errors = errors + 1;
            end
            if (dut.line2_text !== exp_line2) begin
                $display("ERROR: line2 mismatch at time %0t", $time);
                $display("  expected: %s", exp_line2);
                $display("  actual  : %s", dut.line2_text);
                errors = errors + 1;
            end
        end
    endtask

    task pulse_button;
        begin
            force dut.button_pressed = 1'b1;
            @(posedge clk);
            #1;
            release dut.button_pressed;
            @(posedge clk);
            #1;
        end
    endtask

    task set_inputs;
        input [7:0] value;
        begin
            dip_switch = value;
            #1;
        end
    endtask

    initial begin
        clk = 1'b0;
        reset_n = 1'b0;
        dip_switch = 8'h00;
        btn = 1'b0;
        errors = 0;

        $dumpfile("tb_impl.vcd");
        $dumpvars(0, tb_impl);

        repeat (2) @(posedge clk);
        reset_n = 1'b1;
        #1;

        check_display(EXPECT_WAIT_A_LINE1, EXPECT_WAIT_A_LINE2);

        set_inputs(8'h0A);
        pulse_button();

        expected_line1 = {8'h41, 8'h3D, 8'h30, 8'h78, 8'h30, 8'h41,
                          8'h20, 8'h73, 8'h65, 8'h74, 8'h20, 8'h42, 8'h20, 8'h20, 8'h20, 8'h20};
        expected_line2 = EXPECT_WAIT_A_LINE2;
        check_display(expected_line1, expected_line2);

        set_inputs(8'h03);
        pulse_button();

        expected_line1 = {8'h41, 8'h3D, 8'h30, 8'h78, 8'h30, 8'h41,
                  8'h20, 8'h42, 8'h3D, 8'h30, 8'h78, 8'h30, 8'h33, 8'h20, 8'h20, 8'h20};
        expected_line2 = {8'h50, 8'h3D, 8'h30, 8'h78, 8'h30, 8'h31, 8'h45, 8'h20,
                          8'h20, 8'h20, 8'h20, 8'h20, 8'h20, 8'h20, 8'h20, 8'h20};
        check_display(expected_line1, expected_line2);

        set_inputs(8'h04);
        pulse_button();

        expected_line1 = {8'h41, 8'h3D, 8'h30, 8'h78, 8'h30, 8'h34,
                          8'h20, 8'h73, 8'h65, 8'h74, 8'h20, 8'h42, 8'h20, 8'h20, 8'h20, 8'h20};
        expected_line2 = EXPECT_WAIT_A_LINE2;
        check_display(expected_line1, expected_line2);

        if (errors == 0) begin
            $display("TB PASS");
        end else begin
            $display("TB FAIL: %0d error(s)", errors);
        end

        $finish;
    end

endmodule
