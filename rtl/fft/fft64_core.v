`timescale 1ns/1ps
module fft64_core (
    input  wire clk,
    input  wire rst,
    input  wire signed [15:0] din_r,
    input  wire signed [15:0] din_i,
    input  wire din_valid,
output wire signed [15:0] dout_r,
    output wire signed [15:0] dout_i,
    output wire dout_valid
);
wire signed [15:0] s1r, s1i;
    wire signed [15:0] s2r, s2i;
    wire signed [15:0] s3r, s3i;
    wire signed [15:0] s4r, s4i;
    wire signed [15:0] s5r, s5i;
    wire v1, v2, v3, v4, v5;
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
        .dout_r(dout_r), .dout_i(dout_i),
        .dout_valid(dout_valid)
    );
endmodule