`timescale 1ns / 1ps

// Self-checking behavioral testbench for Programmable Mod-N BCD Up-Counter
module tb_mod_n_top;

    reg        clk = 1'b0;
    reg  [7:0] SW  = 8'h04; // Default Mod-04
    reg  [1:0] BTN = 2'b00;
    wire [3:0] D0_AN;
    wire [7:0] D0_SEG;
    wire       LED0;
    wire       LED15;

    integer errors = 0;

    // Instantiate Device Under Test (DUT)
    mod_n_top dut (
        .clk    (clk),
        .SW     (SW),
        .BTN    (BTN),
        .D0_AN  (D0_AN),
        .D0_SEG (D0_SEG),
        .LED0   (LED0),
        .LED15  (LED15)
    );

    // 100 MHz master clock generation (10 ns period)
    always #5 clk = ~clk;

    // Fast simulation accelerators (keeps RTL localparams untouched)
    always @(negedge clk) begin
        if (dut.u_clk_div.cnt_1hz == 27'd48) begin
            force dut.u_clk_div.cnt_1hz = 27'd99_999_999; // 1 Hz tick every 500 ns
            @(negedge clk);
            release dut.u_clk_div.cnt_1hz;
        end
    end

    always @(negedge clk) begin
        if (dut.u_clk_div.cnt_1khz == 17'd3) begin
            force dut.u_clk_div.cnt_1khz = 17'd99_999; // 1 kHz scan every 50 ns
            @(negedge clk);
            release dut.u_clk_div.cnt_1khz;
        end
    end

    always @(negedge clk) begin
        if (dut.u_clk_div.cnt_100hz == 20'd8) begin
            force dut.u_clk_div.cnt_100hz = 20'd999_999; // 100 Hz sample every 100 ns
            @(negedge clk);
            release dut.u_clk_div.cnt_100hz;
        end
    end

    always @(negedge clk) begin
        if (dut.u_core.wrap_timer == 26'd50_000_000) begin
            force dut.u_core.wrap_timer = 26'd80; // 800 ns rollover LED0 flash
            @(negedge clk);
            release dut.u_core.wrap_timer;
        end
    end

    // Task 1: Exact debounced button press (holds across 4 en_100hz ticks)
    task press_btn(input integer idx);
        begin
            @(negedge clk);
            BTN[idx] = 1'b1;
            repeat (4) @(posedge dut.en_100hz);
            @(negedge clk);
            BTN[idx] = 1'b0;
            repeat (4) @(posedge dut.en_100hz);
        end
    endtask

    // Task 2: Wait for N exact 1 Hz enable ticks
    task wait_1hz(input integer ticks);
        begin
            repeat (ticks) @(posedge dut.en_1hz);
            #1; // Allow non-blocking register assignments to settle
        end
    endtask

    // Task 3: Self-checking assertion helper
    task check(input [7:0] exp_bcd, input exp_led0, input exp_led15, input [255:0] name);
        reg [7:0] got_bcd;
        begin
            got_bcd = {dut.cnt_tens, dut.cnt_units};
            if (got_bcd !== exp_bcd || LED0 !== exp_led0 || LED15 !== exp_led15) begin
                $display("[FAIL] %0s | Got: %02h, LED0=%b, LED15=%b | Exp: %02h, LED0=%b, LED15=%b",
                         name, got_bcd, LED0, LED15, exp_bcd, exp_led0, exp_led15);
                errors = errors + 1;
            end else begin
                $display("[PASS] %0s | Count=%02h, LED0=%b, LED15=%b",
                         name, got_bcd, LED0, LED15);
            end
        end
    endtask

    initial begin
        // 1. Power-On Reset check (starts paused at 00)
        #100;
        check(8'h00, 1'b0, 1'b0, "1. POR Paused State");

        // 2. Invalid BCD input checks (N = 00 and hex A > 9)
        SW = 8'h00; #20;
        check(8'h00, 1'b0, 1'b1, "2a. Invalid N = 00");

        SW = 8'hA3; #20;
        check(8'h00, 1'b0, 1'b1, "2b. Invalid N = A3");

        // 3. Mod-04 Up-Counting (00 -> 01 -> 02 -> 03 -> 00 + LED0 flash)
        SW = 8'h04; #20;
        press_btn(0);      // Start counter (RUNNING)
        wait_1hz(3);       // Advance 3 seconds: 00 -> 01 -> 02 -> 03
        check(8'h03, 1'b0, 1'b0, "3a. Count Reached N-1 (03)");

        wait_1hz(1);       // 4th tick wraps 03 -> 00 and triggers LED0
        check(8'h00, 1'b1, 1'b0, "3b. Rollover & LED0 Flash");

        // 4. Lowering N below active count mid-run (count reaches 02, lower N to 01)
        wait_1hz(2);       // Count = 02
        SW = 8'h01;        // Lower limit N to 01
        wait_1hz(1);       // Next tick wraps immediately to 00
        check(8'h00, 1'b1, 1'b0, "4. Dynamic Lower N Wrap");

        // 5. Synchronous Reset (BTN[1]) & Pause (BTN[0])
        SW = 8'h09;
        wait_1hz(2);       // Count = 02
        press_btn(1);      // Synchronous reset to 00
        check(8'h00, 1'b0, 1'b0, "5a. Sync Reset (BTN[1])");

        press_btn(0);      // Toggle Pause (PAUSED)
        wait_1hz(2);       // Should hold at 00
        check(8'h00, 1'b0, 1'b0, "5b. Paused Hold (BTN[0])");

        if (errors == 0)
            $display("\n=== ALL 8 TESTS PASSED ===");
        else
            $display("\n=== FAILED WITH %0d ERROR(S) ===", errors);

        $finish;
    end

endmodule