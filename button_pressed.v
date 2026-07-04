module button_press(
    input  wire clk,          // FPGA clock (e.g., 100 MHz)
    input  wire btn,          // Raw pushbutton input
    output wire button_pressed
);

    //=========================================================
    // 1. Synchronize button to clock domain
    //=========================================================
    reg btn_sync0 = 0;
    reg btn_sync1 = 0;

    always @(posedge clk) begin
        btn_sync0 <= btn;
        btn_sync1 <= btn_sync0;
    end

    //=========================================================
    // 2. Debounce
    //=========================================================
    reg [19:0] counter = 0;
    reg btn_state = 0;

    always @(posedge clk) begin
        if (btn_sync1 == btn_state) begin
            counter <= 0;
        end
        else begin
            counter <= counter + 1;

            if (counter == 20'd999999) begin   // ~10 ms @100 MHz
                btn_state <= btn_sync1;
                counter <= 0;
            end
        end
    end

    //=========================================================
    // 3. Rising edge detector
    //=========================================================
    reg btn_state_d = 0;

    always @(posedge clk)
        btn_state_d <= btn_state;

    assign button_pressed = btn_state & ~btn_state_d;

endmodule