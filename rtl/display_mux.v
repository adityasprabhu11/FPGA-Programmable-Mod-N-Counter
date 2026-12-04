// 4-digit time-multiplexed 7-segment display driver (250 Hz refresh, active-low)
// Display format: D3D2 = Modulus N (or '--' on fault), D1D0 = Live BCD count, DP2 = Separator
module display_mux (
    input  wire       clk,
    input  wire       rst,
    input  wire       en_1khz,
    input  wire [7:0] sw,
    input  wire [3:0] cnt_tens,
    input  wire [3:0] cnt_units,
    input  wire       invalid_n,
    output reg  [3:0] d0_an,
    output wire [7:0] d0_seg
);

    reg [1:0] digit_sel;
    reg [4:0] char_code;
    reg       dp_on;
    reg [6:0] seg_n;

    // 1 kHz digit scan counter (4 ms full frame = 250 Hz per-digit refresh)
    always @(posedge clk) begin
        if (rst)
            digit_sel <= 2'd0;
        else if (en_1khz)
            digit_sel <= digit_sel + 2'd1;
    end

    // Active-low anode selection and digit data routing
    always @(*) begin
        dp_on = 1'b0;
        case (digit_sel)
            2'd0: begin
                d0_an     = 4'b1110; // D0: Count units
                char_code = {1'b0, cnt_units};
            end
            2'd1: begin
                d0_an     = 4'b1101; // D1: Count tens
                char_code = {1'b0, cnt_tens};
            end
            2'd2: begin
                d0_an     = 4'b1011; // D2: Modulus N units + separator decimal point
                char_code = invalid_n ? 5'd16 : {1'b0, sw[3:0]};
                dp_on     = 1'b1;
            end
            2'd3: begin
                d0_an     = 4'b0111; // D3: Modulus N tens
                char_code = invalid_n ? 5'd16 : {1'b0, sw[7:4]};
            end
            default: begin
                d0_an     = 4'b1111;
                char_code = 5'd16;
            end
        endcase
    end

    // Active-low 7-segment cathode lookup table {g, f, e, d, c, b, a}
    always @(*) begin
        case (char_code)
            5'd0:    seg_n = 7'b100_0000; // 0
            5'd1:    seg_n = 7'b111_1001; // 1
            5'd2:    seg_n = 7'b010_0100; // 2
            5'd3:    seg_n = 7'b011_0000; // 3
            5'd4:    seg_n = 7'b001_1001; // 4
            5'd5:    seg_n = 7'b001_0010; // 5
            5'd6:    seg_n = 7'b000_0010; // 6
            5'd7:    seg_n = 7'b111_1000; // 7
            5'd8:    seg_n = 7'b000_0000; // 8
            5'd9:    seg_n = 7'b001_0000; // 9
            5'd16:   seg_n = 7'b011_1111; // '-' (dash)
            default: seg_n = 7'b111_1111; // blank
        endcase
    end

    assign d0_seg = {~dp_on, seg_n};

endmodule