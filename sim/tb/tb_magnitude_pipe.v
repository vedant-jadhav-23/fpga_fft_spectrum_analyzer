`timescale 1ns/1ps

// NEW. magnitude_pipe must equal combinational magnitude, with valid/bin
// aligned (latency 2 clocks).
module tb_magnitude_pipe;

    reg clk = 0;
    reg rst = 1;
    reg signed [15:0] fft_real = 0, fft_imag = 0;
    reg in_valid = 0;
    reg [5:0] in_bin = 0;
    wire [15:0] mag_pipe, mag_ref;
    wire out_valid;
    wire [5:0] out_bin;
    integer errors = 0;
    integer n;

    always #5 clk = ~clk;

    magnitude ref_inst (.fft_real(fft_real), .fft_imag(fft_imag), .magnitude_out(mag_ref));

    magnitude_pipe dut (
        .clk(clk), .rst(rst),
        .fft_real(fft_real), .fft_imag(fft_imag),
        .in_valid(in_valid), .in_bin(in_bin),
        .magnitude_out(mag_pipe), .out_valid(out_valid), .out_bin(out_bin));

    task test;
        input signed [15:0] r;
        input signed [15:0] i;
        input [5:0] bin;
        begin
            @(negedge clk);
            fft_real = r; fft_imag = i; in_bin = bin; in_valid = 1'b1;
            @(posedge clk);                 // edge A
            @(negedge clk);
            in_valid = 1'b0;
            @(posedge clk);                 // edge B
            #1;
            if (out_valid !== 1'b1 || out_bin !== bin || mag_pipe !== mag_ref) begin
                $display("FAIL r=%0d i=%0d bin=%0d: valid=%b bin=%0d mag=%0d expected mag=%0d",
                         r, i, bin, out_valid, out_bin, mag_pipe, mag_ref);
                errors = errors + 1;
            end
            @(posedge clk);
            #1;
            if (out_valid !== 1'b0) begin
                $display("FAIL: out_valid is not a one-clock pulse");
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        repeat (3) @(negedge clk);
        rst = 0;

        test(0, 0, 0);
        test(1000, 0, 1);
        test(0, -1000, 2);
        test(3000, 4000, 3);
        test(-3000, -4000, 4);
        test(32767, 32767, 5);
        test(-32768, 0, 6);
        test(-32768, -32768, 7);   // saturates

        for (n = 0; n < 5000; n = n + 1)
            test($random, $random, n[5:0]);

        if (errors == 0) $display("ALL MAGNITUDE_PIPE TESTS PASSED");
        else $display("MAGNITUDE_PIPE TESTS FAILED: %0d errors", errors);
        $finish;
    end
endmodule