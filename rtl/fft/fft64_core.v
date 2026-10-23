`timescale 1ns/1ps

// 64-point radix-2 DIF FFT using six R2SDF stages.
// Input samples are accepted on rising edges where din_valid is high.
// The core supports bubbles: stages advance only on accepted/valid samples.
//
// Output stream order is DIF bit-reversed order. output_bin identifies the
// natural-frequency bin represented by each output. One output register is
// used at the core boundary so data, valid, and bin are aligned.
module fft64_core (
    input  wire clk,
    input  wire rst,
    input  wire signed [15:0] din_r,
    input  wire signed [15:0] din_i,
    input  wire din_valid,
    output reg  signed [15:0] dout_r,
    output reg  signed [15:0] dout_i,
    output reg  dout_valid,
    output reg  [5:0] output_bin
);

    wire signed [15:0] s1r, s1i, s2r, s2i, s3r, s3i;
    wire signed [15:0] s4r, s4i, s5r, s5i, s6r, s6i;
    wire v1, v2, v3, v4, v5, v6;

    sdf_stage #(.N_STAGE(32), .TW_STEP(1)) stage1 (
        .clk(clk), .rst(rst),
        .din_r(din_r), .din_i(din_i), .din_valid(din_valid),
        .dout_r(s1r), .dout_i(s1i), .dout_valid(v1)
    );

    sdf_stage #(.N_STAGE(16), .TW_STEP(2)) stage2 (
        .clk(clk), .rst(rst),
        .din_r(s1r), .din_i(s1i), .din_valid(v1),
        .dout_r(s2r), .dout_i(s2i), .dout_valid(v2)
    );

    sdf_stage #(.N_STAGE(8), .TW_STEP(4)) stage3 (
        .clk(clk), .rst(rst),
        .din_r(s2r), .din_i(s2i), .din_valid(v2),
        .dout_r(s3r), .dout_i(s3i), .dout_valid(v3)
    );

    sdf_stage #(.N_STAGE(4), .TW_STEP(8)) stage4 (
        .clk(clk), .rst(rst),
        .din_r(s3r), .din_i(s3i), .din_valid(v3),
        .dout_r(s4r), .dout_i(s4i), .dout_valid(v4)
    );

    sdf_stage #(.N_STAGE(2), .TW_STEP(16)) stage5 (
        .clk(clk), .rst(rst),
        .din_r(s4r), .din_i(s4i), .din_valid(v4),
        .dout_r(s5r), .dout_i(s5i), .dout_valid(v5)
    );

    sdf_stage #(.N_STAGE(1), .TW_STEP(0)) stage6 (
        .clk(clk), .rst(rst),
        .din_r(s5r), .din_i(s5i), .din_valid(v5),
        .dout_r(s6r), .dout_i(s6i), .dout_valid(v6)
    );

    reg [5:0] output_index;

    function automatic [5:0] bit_reverse6;
        input [5:0] value;
        integer j;
        begin
            for (j = 0; j < 6; j = j + 1)
                bit_reverse6[j] = value[5-j];
        end
    endfunction

    always @(posedge clk) begin
        if (rst) begin
            dout_r <= 16'sd0;
            dout_i <= 16'sd0;
            dout_valid <= 1'b0;
            output_bin <= 6'd0;
            output_index <= 6'd0;
        end else begin
            dout_valid <= v6;
            if (v6) begin
                dout_r <= s6r;
                dout_i <= s6i;
                output_bin <= bit_reverse6(output_index);
                output_index <= output_index + 1'b1;
            end
        end
    end

endmodule
