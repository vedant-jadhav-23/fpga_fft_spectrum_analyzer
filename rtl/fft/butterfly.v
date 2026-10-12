module butterfly (
    input  wire signed [15:0] a_real,
    input  wire signed [15:0] a_imag,
    input  wire signed [15:0] b_real,
    input  wire signed [15:0] b_imag,

    output wire signed [16:0] sum_real,
    output wire signed [16:0] sum_imag,
    output wire signed [16:0] diff_real,
    output wire signed [16:0] diff_imag
);

    // Explicitly sign-extend each 16-bit input to 17 bits.
    // This prevents overflow when calculating the sum or difference.

    assign sum_real =
        {a_real[15], a_real} + {b_real[15], b_real};

    assign sum_imag =
        {a_imag[15], a_imag} + {b_imag[15], b_imag};

    assign diff_real =
        {a_real[15], a_real} - {b_real[15], b_real};

    assign diff_imag =
        {a_imag[15], a_imag} - {b_imag[15], b_imag};

endmodule