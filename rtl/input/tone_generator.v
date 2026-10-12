
`timescale 1ns / 1ps

module tone_generator (
    input  wire               clk,
    input  wire               rst,          // Active-high synchronous reset
    input  wire               sample_tick,  // Request one sample
    input  wire [5:0]         tone_bin,     // FFT bin: 0..63

    output reg  signed [15:0] sample_out,   // Q1.15 sine sample
    output reg                sample_valid
);

    reg [5:0] phase;

    // 64-point sine LUT, scaled to signed Q1.15.
    // LUT index p represents sin(2*pi*p/64).
    function signed [15:0] sine_lut;
        input [5:0] index;
        begin
            case (index)
                 0: sine_lut =      0;
                 1: sine_lut =   3212;
                 2: sine_lut =   6393;
                 3: sine_lut =   9512;
                 4: sine_lut =  12539;
                 5: sine_lut =  15446;
                 6: sine_lut =  18204;
                 7: sine_lut =  20787;
                 8: sine_lut =  23170;
                 9: sine_lut =  25329;
                10: sine_lut =  27245;
                11: sine_lut =  28898;
                12: sine_lut =  30274;
                13: sine_lut =  31356;
                14: sine_lut =  32138;
                15: sine_lut =  32610;
                16: sine_lut =  32767;
                17: sine_lut =  32610;
                18: sine_lut =  32138;
                19: sine_lut =  31356;
                20: sine_lut =  30274;
                21: sine_lut =  28898;
                22: sine_lut =  27245;
                23: sine_lut =  25329;
                24: sine_lut =  23170;
                25: sine_lut =  20787;
                26: sine_lut =  18204;
                27: sine_lut =  15446;
                28: sine_lut =  12539;
                29: sine_lut =   9512;
                30: sine_lut =   6393;
                31: sine_lut =   3212;
                32: sine_lut =      0;
                33: sine_lut =  -3212;
                34: sine_lut =  -6393;
                35: sine_lut =  -9512;
                36: sine_lut = -12539;
                37: sine_lut = -15446;
                38: sine_lut = -18204;
                39: sine_lut = -20787;
                40: sine_lut = -23170;
                41: sine_lut = -25329;
                42: sine_lut = -27245;
                43: sine_lut = -28898;
                44: sine_lut = -30274;
                45: sine_lut = -31356;
                46: sine_lut = -32138;
                47: sine_lut = -32610;
                48: sine_lut = -32768;
                49: sine_lut = -32610;
                50: sine_lut = -32138;
                51: sine_lut = -31356;
                52: sine_lut = -30274;
                53: sine_lut = -28898;
                54: sine_lut = -27245;
                55: sine_lut = -25329;
                56: sine_lut = -23170;
                57: sine_lut = -20787;
                58: sine_lut = -18204;
                59: sine_lut = -15446;
                60: sine_lut = -12539;
                61: sine_lut =  -9512;
                62: sine_lut =  -6393;
                63: sine_lut =  -3212;
                default: sine_lut = 0;
            endcase
        end
    endfunction

    always @(posedge clk) begin
        if (rst) begin
            phase        <= 6'd0;
            sample_out   <= 16'sd0;
            sample_valid <= 1'b0;
        end else begin
            // Default: valid is a one-clock pulse.
            sample_valid <= 1'b0;

            if (sample_tick) begin
                sample_out   <= sine_lut(phase);
                sample_valid <= 1'b1;

                // Modulo-64 phase progression.
                phase <= phase + tone_bin;
            end
        end
    end

endmodule
