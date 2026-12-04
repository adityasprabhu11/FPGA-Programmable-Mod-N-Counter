// Top-level module for Programmable 2-Digit BCD Mod-N Up-Counter
// Target Hardware: Real Digital Boolean Board (AMD Spartan-7 XC7S50CSGA324-1)
module mod_n_top (
    input  wire       clk,       // 100 MHz system clock
    input  wire [7:0] SW,        // SW[7:4] = N tens (BCD), SW[3:0] = N units (BCD)
    input  wire [1:0] BTN,       // BTN[0] = Run/Pause toggle, BTN[1] = Synchronous reset
    output wire [3:0] D0_AN,     // Active-low 7-segment digit anodes (D3..D0)
    output wire [7:0] D0_SEG,    // Active-low 7-segment cathodes {dp, g..a}
    output wire       LED0,      // Rollover indicator (0.5 s pulse on wrap to 00)
    output wire       LED15      // Fault indicator (N = 00 or non-BCD digit > 9)
);

    // 4-cycle (40 ns) shift-register Power-On Reset (POR)
    reg [3:0] por_shift_reg = 4'b1111;
    always @(posedge clk) begin
        por_shift_reg <= {por_shift_reg[2:0], 1'b0};
    end
    wire rst = por_shift_reg[3];

    // Internal timing, debounced button, and counter interconnect wires
    wire       en_1hz;
    wire       en_1khz;
    wire       en_100hz;
    wire       btn0_pulse;
    wire       btn1_pulse;
    wire [3:0] cnt_tens;
    wire [3:0] cnt_units;
    wire       invalid_n;

    // Single-clock-domain timing enable generator
    clk_divider u_clk_div (
        .clk      (clk),
        .rst      (rst),
        .en_1hz   (en_1hz),
        .en_1khz  (en_1khz),
        .en_100hz (en_100hz)
    );

    // Pushbutton synchronizers and 20 ms debouncers
    debouncer u_db_btn0 (
        .clk         (clk),
        .rst         (rst),
        .en_100hz    (en_100hz),
        .btn_in      (BTN[0]),
        .press_pulse (btn0_pulse)
    );

    debouncer u_db_btn1 (
        .clk         (clk),
        .rst         (rst),
        .en_100hz    (en_100hz),
        .btn_in      (BTN[1]),
        .press_pulse (btn1_pulse)
    );

    // Core BCD Mod-N up-counter and control FSM
    mod_n_core u_core (
        .clk        (clk),
        .rst        (rst),
        .en_1hz     (en_1hz),
        .btn0_pulse (btn0_pulse),
        .btn1_pulse (btn1_pulse),
        .sw         (SW),
        .cnt_tens   (cnt_tens),
        .cnt_units  (cnt_units),
        .invalid_n  (invalid_n),
        .led0       (LED0),
        .led15      (LED15)
    );

    // 250 Hz time-multiplexed 7-segment display driver
    display_mux u_disp_mux (
        .clk       (clk),
        .rst       (rst),
        .en_1khz   (en_1khz),
        .sw        (SW),
        .cnt_tens  (cnt_tens),
        .cnt_units (cnt_units),
        .invalid_n (invalid_n),
        .d0_an     (D0_AN),
        .d0_seg    (D0_SEG)
    );

endmodule