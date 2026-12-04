// 3-stage pushbutton conditioner:
// Stage 1: 2-FF synchronizer (metastability protection)
// Stage 2: 20 ms shift-register filter sampled at 100 Hz (contact bounce rejection)
// Stage 3: Rising-edge detector (single 10 ns pulse per press)
module debouncer (
    input  wire clk,
    input  wire rst,
    input  wire en_100hz,
    input  wire btn_in,
    output reg  press_pulse
);

    reg [1:0] sync_ff;
    reg [1:0] db_shift;
    reg       db_state;
    reg       db_prev;

    // Stage 1: Synchronize asynchronous mechanical input to 100 MHz clock domain
    always @(posedge clk) begin
        if (rst)
            sync_ff <= 2'b00;
        else
            sync_ff <= {sync_ff[0], btn_in};
    end

    // Stage 2: Require two consecutive '1' samples (20 ms steady) before asserting state
    always @(posedge clk) begin
        if (rst) begin
            db_shift <= 2'b00;
            db_state <= 1'b0;
        end else if (en_100hz) begin
            db_shift <= {db_shift[0], sync_ff[1]};
            if (db_shift == 2'b11)
                db_state <= 1'b1;
            else if (db_shift == 2'b00)
                db_state <= 1'b0;
        end
    end

    // Stage 3: Emit a single-cycle pulse on the 0 -> 1 transition
    always @(posedge clk) begin
        if (rst) begin
            db_prev     <= 1'b0;
            press_pulse <= 1'b0;
        end else begin
            db_prev     <= db_state;
            press_pulse <= db_state & ~db_prev;
        end
    end

endmodule