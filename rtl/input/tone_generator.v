
`timescale 1ns / 1ps

module tone_generator (
    input  wire               clk,
    input  wire               rst,
    input  wire               sample_tick,
    input  wire [5:0]         tone_bin,

    output reg  signed [15:0] sample_out,
    output reg                sample_valid
);

    reg [5:0] phase;

    // Explicit distributed ROM implementation.
    (* rom_style = "distributed" *)
    reg signed [15:0] sine_rom [0:63];

    // Initialize all 64 Q1.15 sine coefficients.
    initial begin
        sine_rom[ 0] =      0;
        sine_rom[ 1] =   3212;
        sine_rom[ 2] =   6393;
        sine_rom[ 3] =   9512;
        sine_rom[ 4] =  12539;
        sine_rom[ 5] =  15446;
        sine_rom[ 6] =  18204;
        sine_rom[ 7] =  20787;
        sine_rom[ 8] =  23170;
        sine_rom[ 9] =  25329;
        sine_rom[10] =  27245;
        sine_rom[11] =  28898;
        sine_rom[12] =  30274;
        sine_rom[13] =  31356;
        sine_rom[14] =  32138;
        sine_rom[15] =  32610;
        sine_rom[16] =  32767;
        sine_rom[17] =  32610;
        sine_rom[18] =  32138;
        sine_rom[19] =  31356;
        sine_rom[20] =  30274;
        sine_rom[21] =  28898;
        sine_rom[22] =  27245;
        sine_rom[23] =  25329;
        sine_rom[24] =  23170;
        sine_rom[25] =  20787;
        sine_rom[26] =  18204;
        sine_rom[27] =  15446;
        sine_rom[28] =  12539;
        sine_rom[29] =   9512;
        sine_rom[30] =   6393;
        sine_rom[31] =   3212;
        sine_rom[32] =      0;
        sine_rom[33] =  -3212;
        sine_rom[34] =  -6393;
        sine_rom[35] =  -9512;
        sine_rom[36] = -12539;
        sine_rom[37] = -15446;
        sine_rom[38] = -18204;
        sine_rom[39] = -20787;
        sine_rom[40] = -23170;
        sine_rom[41] = -25329;
        sine_rom[42] = -27245;
        sine_rom[43] = -28898;
        sine_rom[44] = -30274;
        sine_rom[45] = -31356;
        sine_rom[46] = -32138;
        sine_rom[47] = -32610;
        sine_rom[48] = -32768;
        sine_rom[49] = -32610;
        sine_rom[50] = -32138;
        sine_rom[51] = -31356;
        sine_rom[52] = -30274;
        sine_rom[53] = -28898;
        sine_rom[54] = -27245;
        sine_rom[55] = -25329;
        sine_rom[56] = -23170;
        sine_rom[57] = -20787;
        sine_rom[58] = -18204;
        sine_rom[59] = -15446;
        sine_rom[60] = -12539;
        sine_rom[61] =  -9512;
        sine_rom[62] =  -6393;
        sine_rom[63] =  -3212;
    end

    // Synchronous sample generation.
    always @(posedge clk) begin
        if (rst) begin
            phase        <= 6'd0;
            sample_out   <= 16'sd0;
            sample_valid <= 1'b0;
        end
        else begin
            sample_valid <= 1'b0;

            if (sample_tick) begin
                sample_out   <= sine_rom[phase];
                sample_valid <= 1'b1;

                // Modulo-64 phase progression.
                phase <= phase + tone_bin;
            end
        end
    end

endmodule
