
`timescale 1ns/1ps

module magnitude (
    input  wire signed [15:0] fft_real,
    input  wire signed [15:0] fft_imag,
    output wire [15:0] magnitude_out
);

    wire [15:0] abs_real;
    wire [15:0] abs_imag;

    assign abs_real = fft_real[15]
                    ? (~fft_real + 16'd1)
                    : fft_real;

    assign abs_imag = fft_imag[15]
                    ? (~fft_imag + 16'd1)
                    : fft_imag;

    wire [15:0] larger;
    wire [15:0] smaller;

    assign larger  = (abs_real >= abs_imag) ? abs_real : abs_imag;
    assign smaller = (abs_real >= abs_imag) ? abs_imag : abs_real;

    // Approximate magnitude:
    // max(|real|, |imag|) + 3/8 * min(|real|, |imag|)
    wire [17:0] approximation;

    assign approximation =
        {2'b00, larger}
        + ({2'b00, smaller} >> 2)
        + ({2'b00, smaller} >> 3);

    // Saturate instead of wrapping if the result exceeds 16 bits.
    assign magnitude_out =
        (|approximation[17:16])
        ? 16'hFFFF
        : approximation[15:0];

endmodule
