`timescale 1ns/1ps

// Two-stage registered version of magnitude.v (bit-exact arithmetic):
//   max(|re|,|im|) + 1/4*min + 1/8*min, saturated to 16 bits.
//   Stage 1: abs + compare/select  -> larger, smaller
//   Stage 2: 3-operand add + saturate
// valid/bin travel with the data. Latency: 2 clocks.
module magnitude_pipe (
    input  wire               clk,
    input  wire               rst,
    input  wire signed [15:0] fft_real,
    input  wire signed [15:0] fft_imag,
    input  wire               in_valid,
    input  wire [5:0]         in_bin,
    output reg  [15:0]        magnitude_out,
    output reg                out_valid,
    output reg  [5:0]         out_bin
);

    wire [15:0] abs_real = fft_real[15] ? (~fft_real + 16'd1) : fft_real;
    wire [15:0] abs_imag = fft_imag[15] ? (~fft_imag + 16'd1) : fft_imag;

    reg [15:0] larger_q, smaller_q;
    reg        v1;
    reg [5:0]  bin1;

    wire [17:0] approximation =
          {2'b00, larger_q}
        + ({2'b00, smaller_q} >> 2)
        + ({2'b00, smaller_q} >> 3);

    always @(posedge clk) begin
        // data path: no reset needed (qualified by valid)
        larger_q  <= (abs_real >= abs_imag) ? abs_real : abs_imag;
        smaller_q <= (abs_real >= abs_imag) ? abs_imag : abs_real;
        bin1      <= in_bin;
        magnitude_out <= (|approximation[17:16]) ? 16'hFFFF : approximation[15:0];
        out_bin       <= bin1;

        if (rst) begin
            v1        <= 1'b0;
            out_valid <= 1'b0;
        end else begin
            v1        <= in_valid;
            out_valid <= v1;
        end
    end

endmodule