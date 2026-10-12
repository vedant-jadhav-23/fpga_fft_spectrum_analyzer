`timescale 1ns / 1ps

module tb_complex_mult;

    reg signed [15:0] a_real;
    reg signed [15:0] a_imag;
    reg signed [15:0] b_real;
    reg signed [15:0] b_imag;

    wire signed [15:0] product_real;
    wire signed [15:0] product_imag;

    integer errors;

    complex_mult dut (
        .a_real(a_real),
        .a_imag(a_imag),
        .b_real(b_real),
        .b_imag(b_imag),
        .product_real(product_real),
        .product_imag(product_imag)
    );

    task check_result;
        input signed [15:0] expected_real;
        input signed [15:0] expected_imag;

        begin
            #1;

            if (product_real !== expected_real ||
                product_imag !== expected_imag) begin

                $display("FAIL");
                $display("A = (%0d, %0d)", a_real, a_imag);
                $display("B = (%0d, %0d)", b_real, b_imag);

                $display("Expected = (%0d, %0d)",
                         expected_real, expected_imag);

                $display("Actual   = (%0d, %0d)",
                         product_real, product_imag);

                errors = errors + 1;
            end
            else begin
                $display(
                    "PASS: A=(%0d,%0d), B=(%0d,%0d), P=(%0d,%0d)",
                    a_real, a_imag,
                    b_real, b_imag,
                    product_real, product_imag
                );
            end
        end
    endtask

    initial begin
        errors = 0;

        // Test 1: Zero multiplied by zero
        a_real = 0; a_imag = 0;
        b_real = 0; b_imag = 0;
        check_result(0, 0);

        // Test 2: 0.5 * 0.5 = 0.25
        a_real = 16384; a_imag = 0;
        b_real = 16384; b_imag = 0;
        check_result(8192, 0);

        // Test 3: Pure imaginary multiplication
        // (j*0.5) * (j*0.5) = -0.25
        a_real = 0; a_imag = 16384;
        b_real = 0; b_imag = 16384;
        check_result(-8192, 0);

        // Test 4: (0.5 + j*0.25) * (0.5 - j*0.25)
        // Real = 0.25 + 0.0625 = 0.3125
        // Imaginary = 0
        a_real = 16384; a_imag = 8192;
        b_real = 16384; b_imag = -8192;
        check_result(10240, 0);

        // Test 5: Negative real multiplication
        // (-0.5) * 0.5 = -0.25
        a_real = -16384; a_imag = 0;
        b_real = 16384;  b_imag = 0;
        check_result(-8192, 0);

        // Test 6: Mixed real and imaginary components
        // (0.5 + j*0.5) * (0.5 + j*0.5) = j*0.5
        a_real = 16384; a_imag = 16384;
        b_real = 16384; b_imag = 16384;
        check_result(0, 16384);

        // Test 7: Positive exact halfway rounding
        // Raw product = 1 * 16384 = 16384.
        // 16384 / 32768 = +0.5 output LSB -> rounds to +1.
        a_real = 1; a_imag = 0;
        b_real = 16384; b_imag = 0;
        check_result(1, 0);

        // Test 8: Negative exact halfway rounding
        // -16384 / 32768 = -0.5 output LSB -> rounds to -1.
        a_real = -1; a_imag = 0;
        b_real = 16384; b_imag = 0;
        check_result(-1, 0);

        // Test 9: Positive real saturation
        a_real = 32767; a_imag = 32767;
        b_real = 32767; b_imag = -32768;
        check_result(32767, -1);

        // Test 10: Negative real saturation
        a_real = 32767; a_imag = 32767;
        b_real = -32768; b_imag = 32767;
        check_result(-32768, -1);

        // Test 11: Positive imaginary saturation
        a_real = 32767; a_imag = 32767;
        b_real = 32767; b_imag = 32767;
        check_result(0, 32767);
        
        // Test 12: Negative imaginary saturation
        a_real = 32767; a_imag = 32767;
        b_real = -32768; b_imag = -32768;
        check_result(0, -32768);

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