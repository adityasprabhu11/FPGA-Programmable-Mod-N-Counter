`timescale 1ns / 1ps

module tb_mod_n_top;

    reg        clk = 0;
    reg  [7:0] SW  = 8'h04;
    reg  [1:0] BTN = 2'b00;
    wire [3:0] D0_AN;
    wire [7:0] D0_SEG;
    wire       LED0;
    wire       LED15;

    mod_n_top dut (
        .clk    (clk),
        .SW     (SW),
        .BTN    (BTN),
        .D0_AN  (D0_AN),
        .D0_SEG (D0_SEG),
        .LED0   (LED0),
        .LED15  (LED15)
    );

    always #5 clk = ~clk;

    // Speed up 1 Hz, 100 Hz, and 0.5 s timers for simulation
    always @(negedge clk) begin
        if (dut.u_clk_div.cnt_1hz == 27'd3) begin
            force dut.u_clk_div.cnt_1hz = 27'd99_999_999;
            @(negedge clk);
            release dut.u_clk_div.cnt_1hz;
        end
        if (dut.u_clk_div.cnt_100hz == 20'd1) begin
            force dut.u_clk_div.cnt_100hz = 20'd999_999;
            @(negedge clk);
            release dut.u_clk_div.cnt_100hz;
        end
        if (dut.u_core.wrap_timer == 26'd50_000_000) begin
            force dut.u_core.wrap_timer = 26'd4;
            @(negedge clk);
            release dut.u_core.wrap_timer;
        end
    end

    initial begin
        // 1. Wait for Power-On Reset
        #40;

        // 2. Test invalid input (N = 00 -> LED15 turns ON)
        SW = 8'h00;
        #40;

        // 3. Set valid Mod-04 and press Start (BTN[0])
        SW = 8'h04;
        #20;
        BTN[0] = 1'b1; #100; BTN[0] = 1'b0;

        // 4. Let counter count 00 -> 01 -> 02 -> 03 -> 00 (LED0 flashes)
        #250;

        // 5. Press Reset (BTN[1]) and Pause (BTN[0])
        BTN[1] = 1'b1; #100; BTN[1] = 1'b0;
        BTN[0] = 1'b1; #100; BTN[0] = 1'b0;

        #100;
        $finish;
    end

endmodule
