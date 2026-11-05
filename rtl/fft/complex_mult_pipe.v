`timescale 1ns/1ps

// Registered version of complex_mult: identical arithmetic, three register
// stages (products -> 33-bit combine -> round/saturate).
// Latency: 3 clocks. Free-running; intended for inputs held stable
// for >= 3 clocks (multicycle sdf_stage schedule).
module complex_mult_pipe (
    input  wire clk,
    input  wire signed [15:0] a_real,
    input  wire signed [15:0] a_imag,
    input  wire signed [15:0] b_real,
    input  wire signed [15:0] b_imag,
    output reg  signed [15:0] product_real,
    output reg  signed [15:0] product_imag
);

    reg signed [31:0] ac, bd, ad, bc;
    reg signed [32:0] real_wide, imag_wide;

    // Same rounding/saturation as complex_mult.v (ties away from zero).
    function signed [15:0] round_sat_q15;
        input signed [32:0] value;
        reg signed [33:0] extended_value;
        reg signed [33:0] rounded_input;
        reg signed [18:0] rounded_value;
        begin
            extended_value = {value[32], value};
            if (value[32])
                rounded_input = extended_value + 34'sd16383;
            else
                rounded_input = extended_value + 34'sd16384;
            rounded_value = rounded_input >>> 15;
            if ((rounded_value[18:16] == 3'b000) && (rounded_value[15] == 1'b0))
                round_sat_q15 = rounded_value[15:0];
            else if ((rounded_value[18:16] == 3'b111) && (rounded_value[15] == 1'b1))
                round_sat_q15 = rounded_value[15:0];
            else if (rounded_value[18] == 1'b0)
                round_sat_q15 = 16'sh7fff;
            else
                round_sat_q15 = 16'sh8000;
        end
    endfunction

    always @(posedge clk) begin
        // Stage 1: full-width products
        ac <= a_real * b_real;
        bd <= a_imag * b_imag;
        ad <= a_real * b_imag;
        bc <= a_imag * b_real;
        // Stage 2: 33-bit combine
        real_wide <= {ac[31], ac} - {bd[31], bd};
        imag_wide <= {ad[31], ad} + {bc[31], bc};
        // Stage 3: round + saturate
        product_real <= round_sat_q15(real_wide);
        product_imag <= round_sat_q15(imag_wide);
    end

endmodule