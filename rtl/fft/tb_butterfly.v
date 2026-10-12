`timescale 1ns / 1ps

module tb_butterfly;

    reg signed [15:0] a_real;
    reg signed [15:0] a_imag;
    reg signed [15:0] b_real;
    reg signed [15:0] b_imag;

    wire signed [16:0] sum_real;
    wire signed [16:0] sum_imag;
    wire signed [16:0] diff_real;
    wire signed [16:0] diff_imag;

    integer errors;

    // Instantiate the DUT (Device Under Test)
    butterfly dut (
        .a_real(a_real),
        .a_imag(a_imag),
        .b_real(b_real),
        .b_imag(b_imag),

        .sum_real(sum_real),
        .sum_imag(sum_imag),
        .diff_real(diff_real),
        .diff_imag(diff_imag)
    );

    // Task to check expected results
    task check_result;
        input signed [16:0] exp_sum_real;
        input signed [16:0] exp_sum_imag;
        input signed [16:0] exp_diff_real;
        input signed [16:0] exp_diff_imag;

        begin
            #1;

            if (sum_real !== exp_sum_real ||
                sum_imag !== exp_sum_imag ||
                diff_real !== exp_diff_real ||
                diff_imag !== exp_diff_imag) begin

                $display("FAIL");
                $display("A = (%0d, %0d)", a_real, a_imag);
                $display("B = (%0d, %0d)", b_real, b_imag);

                $display("Expected sum  = (%0d, %0d)",
                         exp_sum_real, exp_sum_imag);
                $display("Actual sum    = (%0d, %0d)",
                         sum_real, sum_imag);

                $display("Expected diff = (%0d, %0d)",
                         exp_diff_real, exp_diff_imag);
                $display("Actual diff   = (%0d, %0d)",
                         diff_real, diff_imag);

                errors = errors + 1;
            end
            else begin
                $display("PASS: A=(%0d,%0d), B=(%0d,%0d)",
                         a_real, a_imag, b_real, b_imag);
            end
        end
    endtask

    initial begin
        errors = 0;

        // Test 1: Both inputs are zero
        a_real = 0;  a_imag = 0;
        b_real = 0;  b_imag = 0;
        check_result(0, 0, 0, 0);

        // Test 2: Positive values
        a_real = 100; a_imag = 200;
        b_real = 50;  b_imag = 75;
        check_result(150, 275, 50, 125);

        // Test 3: Negative values
        a_real = -100; a_imag = -200;
        b_real = -50;  b_imag = -75;
        check_result(-150, -275, -50, -125);

        // Test 4: Mixed positive and negative values
        a_real = 100;  a_imag = -200;
        b_real = -50;  b_imag = 75;
        check_result(50, -125, 150, -275);

        // Test 5: Maximum positive values
        a_real = 32767; a_imag = 32767;
        b_real = 32767; b_imag = 32767;
        check_result(65534, 65534, 0, 0);

        // Test 6: Minimum negative values
        a_real = -32768; a_imag = -32768;
        b_real = -32768; b_imag = -32768;
        check_result(-65536, -65536, 0, 0);

        // Test 7: Large positive sum
        a_real = 20000; a_imag = 15000;
        b_real = 20000; b_imag = 10000;
        check_result(40000, 25000, 0, 5000);

        // Test 8: Large negative difference
        a_real = -30000; a_imag = -25000;
        b_real = 30000;  b_imag = 25000;
        check_result(0, 0, -60000, -50000);;

        // Final report
        $display("--------------------------------");
        if (errors == 0)
            $display("ALL TESTS PASSED");
        else
            $display("TESTS FAILED: %0d error(s)", errors);
        $display("--------------------------------");

        $finish;
    end

endmodule