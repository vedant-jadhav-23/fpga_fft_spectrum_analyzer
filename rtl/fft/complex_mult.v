
`timescale 1ns/1ps

module complex_mult (
    input  wire signed [15:0] a_real,
    input  wire signed [15:0] a_imag,
    input  wire signed [15:0] b_real,
    input  wire signed [15:0] b_imag,

    output wire signed [15:0] product_real,
    output wire signed [15:0] product_imag
);

    // Four full-width signed Q1.15 products.
    wire signed [31:0] ac;
    wire signed [31:0] bd;
    wire signed [31:0] ad;
    wire signed [31:0] bc;

    assign ac = a_real * b_real;
    assign bd = a_imag * b_imag;
    assign ad = a_real * b_imag;
    assign bc = a_imag * b_real;

    // 33-bit signed complex product intermediates.
    wire signed [32:0] real_wide;
    wire signed [32:0] imag_wide;

    assign real_wide = {ac[31], ac} - {bd[31], bd};
    assign imag_wide = {ad[31], ad} + {bc[31], bc};

    // Q1.15 rounding and saturation.
    //
    // Positive values: bias 16384.
    // Negative values: bias 16383.
    // Arithmetic shift implements floor division.
    // The result is rounded to nearest, ties away from zero.

    function signed [15:0] round_sat_q15;
        input signed [32:0] value;

        reg signed [33:0] extended_value;
        reg signed [33:0] rounded_input;
        reg signed [18:0] rounded_value;

        begin
            extended_value = {value[32], value};

            if (value[32])
                rounded_input =
                    extended_value + 34'sd16383;
            else
                rounded_input =
                    extended_value + 34'sd16384;

            rounded_value = rounded_input >>> 15;

            // Check whether the result fits in signed 16-bit range.
            if ((rounded_value[18:16] == 3'b000) &&
                (rounded_value[15] == 1'b0))
                round_sat_q15 = rounded_value[15:0];

            else if ((rounded_value[18:16] == 3'b111) &&
                     (rounded_value[15] == 1'b1))
                round_sat_q15 = rounded_value[15:0];

            else if (rounded_value[18] == 1'b0)
                round_sat_q15 = 16'sh7fff;

            else
                round_sat_q15 = 16'sh8000;
        end
    endfunction

    assign product_real = round_sat_q15(real_wide);
    assign product_imag = round_sat_q15(imag_wide);

endmodule
