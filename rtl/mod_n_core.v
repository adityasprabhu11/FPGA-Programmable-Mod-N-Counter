// Core 2-digit BCD programmable Mod-N up-counter FSM and rollover timer
module mod_n_core (
    input  wire       clk,
    input  wire       rst,
    input  wire       en_1hz,
    input  wire       btn0_pulse,
    input  wire       btn1_pulse,
    input  wire [7:0] sw,
    output reg  [3:0] cnt_tens,
    output reg  [3:0] cnt_units,
    output wire       invalid_n,
    output wire       led0,
    output wire       led15
);

    localparam integer WRAP_FLASH_CYCLES = 50_000_000; // 0.5 s flash at 100 MHz

    wire [3:0] sw_tens  = sw[7:4];
    wire [3:0] sw_units = sw[3:0];

    // Invalid BCD check: N == 00 or either nibble exceeds 9 (0xA..0xF)
    wire is_invalid = (sw_tens > 4'd9) || (sw_units > 4'd9) ||
                      ((sw_tens == 4'd0) && (sw_units == 4'd0));

    wire [7:0] mod_val  = (sw_tens * 8'd10) + {4'd0, sw_units};
    wire [7:0] curr_val = (cnt_tens * 8'd10) + {4'd0, cnt_units};

    reg        running;
    reg [25:0] wrap_timer;

    assign invalid_n = is_invalid;
    assign led15     = is_invalid;
    assign led0      = (wrap_timer > 26'd0);

    // Run/Pause control FSM (boots into PAUSED state)
    always @(posedge clk) begin
        if (rst || is_invalid) begin
            running <= 1'b0;
        end else if (btn0_pulse) begin
            running <= ~running;
        end
    end

    // BCD up-counter with dynamic limit rollover and 0.5 s LED0 flash timer
    always @(posedge clk) begin
        if (rst || is_invalid) begin
            cnt_tens   <= 4'd0;
            cnt_units  <= 4'd0;
            wrap_timer <= 26'd0;
        end else begin
            // Decrement rollover flash timer every 100 MHz clock cycle
            if (wrap_timer > 26'd0)
                wrap_timer <= wrap_timer - 26'd1;

            if (btn1_pulse) begin
                // Synchronous reset to 00
                cnt_tens   <= 4'd0;
                cnt_units  <= 4'd0;
                wrap_timer <= 26'd0;
            end else if (running && en_1hz) begin
                // Use '>=' so lowering N mid-count wraps cleanly on the next 1 Hz tick
                if ((curr_val + 8'd1) >= mod_val) begin
                    cnt_tens   <= 4'd0;
                    cnt_units  <= 4'd0;
                    wrap_timer <= WRAP_FLASH_CYCLES[25:0];
                end else if (cnt_units == 4'd9) begin
                    cnt_units <= 4'd0;
                    cnt_tens  <= cnt_tens + 4'd1;
                end else begin
                    cnt_units <= cnt_units + 4'd1;
                end
            end
        end
    end

endmodule