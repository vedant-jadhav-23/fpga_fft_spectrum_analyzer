`timescale 1ns/1ps
module tb_fft64_core;
reg clk = 0;
    reg rst = 1;
    reg signed [15:0] din_r = 0;
    reg signed [15:0] din_i = 0;
    reg din_valid = 0;
wire signed [15:0] dout_r;
    wire signed [15:0] dout_i;
    wire dout_valid;
integer i;
    integer output_count = 0;
    always #5 clk = ~clk;
fft64_core dut (
        .clk(clk),
        .rst(rst),
        .din_r(din_r),
        .din_i(din_i),
        .din_valid(din_valid),
        .dout_r(dout_r),
        .dout_i(dout_i),
        .dout_valid(dout_valid)
    );
always @(posedge clk) begin
        if (!rst && dout_valid) begin
            $display("FFT OUT[%0d]: real=%0d imag=%0d",
                     output_count,
                     $signed(dout_r),
                     $signed(dout_i));
output_count = output_count + 1;
        end
    end
initial begin
        $dumpfile("build/tb_fft64_core.vcd");
        $dumpvars(0, tb_fft64_core);
repeat (4) @(negedge clk);
        rst = 0;
// Feed one 64-sample frame:
        // x[0] = 16384, all other samples = 0.
        for (i = 0; i<64; i = i + 1) begin
            @(negedge clk);
            din_valid = 1;
if (i == 0)
                din_r = 16'sd16384;
            else
                din_r = 0;
din_i = 0;
        end
// Feed zeros as the next frame so the pipeline continues.
        for (i = 0; i<64; i = i + 1) begin
            @(negedge clk);
            din_valid = 1;
            din_r = 0;
            din_i = 0;
        end
@(negedge clk);
        din_valid = 0;
        din_r = 0;
        din_i = 0;
        repeat (10) @(negedge clk);
        if (output_count <64) begin
            $display("FAIL: expected at least 64 valid outputs; got %0d",
                     output_count);
        end else begin
            $display("PASS: core produced at least 64 valid outputs");
        end
$finish;
    end
endmodule