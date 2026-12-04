// Single-clock-domain timing enable generator (100 MHz -> 1 Hz, 1 kHz, 100 Hz)
// Generates single-cycle (10 ns) enable pulses to avoid clock-tree routing skew
module clk_divider (
    input  wire clk,
    input  wire rst,
    output reg  en_1hz,
    output reg  en_1khz,
    output reg  en_100hz
);

    localparam integer MAX_1HZ   = 100_000_000 - 1; // 1.0 s period (27-bit counter)
    localparam integer MAX_1KHZ  = 100_000 - 1;     // 1.0 ms period (17-bit counter)
    localparam integer MAX_100HZ = 1_000_000 - 1;   // 10.0 ms period (20-bit counter)

    reg [26:0] cnt_1hz;
    reg [16:0] cnt_1khz;
    reg [19:0] cnt_100hz;

    // 1 Hz single-cycle enable pulse (for 1-second counter increment)
    always @(posedge clk) begin
        if (rst) begin
            cnt_1hz <= 27'd0;
            en_1hz  <= 1'b0;
        end else if (cnt_1hz == MAX_1HZ) begin
            cnt_1hz <= 27'd0;
            en_1hz  <= 1'b1;
        end else begin
            cnt_1hz <= cnt_1hz + 27'd1;
            en_1hz  <= 1'b0;
        end
    end

    // 1 kHz single-cycle enable pulse (for 250 Hz 4-digit display multiplexing)
    always @(posedge clk) begin
        if (rst) begin
            cnt_1khz <= 17'd0;
            en_1khz  <= 1'b0;
        end else if (cnt_1khz == MAX_1KHZ) begin
            cnt_1khz <= 17'd0;
            en_1khz  <= 1'b1;
        end else begin
            cnt_1khz <= cnt_1khz + 17'd1;
            en_1khz  <= 1'b0;
        end
    end

    // 100 Hz single-cycle enable pulse (for 10 ms pushbutton debounce sampling)
    always @(posedge clk) begin
        if (rst) begin
            cnt_100hz <= 20'd0;
            en_100hz  <= 1'b0;
        end else if (cnt_100hz == MAX_100HZ) begin
            cnt_100hz <= 20'd0;
            en_100hz  <= 1'b1;
        end else begin
            cnt_100hz <= cnt_100hz + 20'd1;
            en_100hz  <= 1'b0;
        end
    end

endmodule