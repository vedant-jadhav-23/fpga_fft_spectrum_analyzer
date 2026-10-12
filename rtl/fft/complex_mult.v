module complex_mult (
    input  wire signed [15:0] a_real,
    input  wire signed [15:0] a_imag,
    input  wire signed [15:0] b_real,
    input  wire signed [15:0] b_imag,

    output wire signed [15:0] product_real,
    output wire signed [15:0] product_imag
);

    // Four full-width signed products.
    // Q1.15 x Q1.15 produces 30 fractional bits.
    wire signed [31:0] ac;
    wire signed [31:0] bd;
    wire signed [31:0] ad;
    wire signed [31:0] bc;

    assign ac = a_real * b_real;
    assign bd = a_imag * b_imag;
    assign ad = a_real * b_imag;
    assign bc = a_imag * b_real;

    // 33-bit signed intermediates preserve the
    // sum or difference of two 32-bit products.
    wire signed [32:0] real_wide;
    wire signed [32:0] imag_wide;

    assign real_wide =
        {ac[31], ac} - {bd[31], bd};

    assign imag_wide =
        {ad[31], ad} + {bc[31], bc};


    // Convert from 30 fractional bits to 15 fractional bits.
    // Round to nearest, with ties away from zero.
    // Saturate to the signed 16-bit range.

    function signed [15:0] round_sat_q15;
        input signed [32:0] value;

        reg signed [33:0] extended_value;
        reg        [33:0] magnitude;
        reg        [33:0] rounded_magnitude;
        reg signed [33:0] rounded_value;

        begin
            // Extend before taking the absolute value.
            extended_value = {value[32], value};

            if (extended_value < 0)
                magnitude = -extended_value;
            else
                magnitude = extended_value;

            // Add half an output LSB before shifting.
            // This implements ties away from zero
            // when the sign is restored below.
            rounded_magnitude =
                (magnitude + 34'd16384) >> 15;

            if (extended_value < 0)
                rounded_value = -$signed(rounded_magnitude);
            else
                rounded_value = $signed(rounded_magnitude);

            // Saturate instead of allowing wraparound.
            if (rounded_value > 34'sd32767)
                round_sat_q15 = 16'sd32767;
            else if (rounded_value < -34'sd32768)
                round_sat_q15 = -16'sd32768;
            else
                round_sat_q15 = rounded_value[15:0];
        end
    endfunction

    assign product_real = round_sat_q15(real_wide);
    assign product_imag = round_sat_q15(imag_wide);

endmodule