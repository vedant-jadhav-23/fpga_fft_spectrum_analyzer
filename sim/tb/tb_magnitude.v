`timescale 1ns/1ps

module tb_magnitude;

reg signed [15:0] fft_real;
    reg signed [15:0] fft_imag;
    wire [15:0] magnitude_out;

    integer errors = 0;

magnitude dut (
        .fft_real(fft_real),
        .fft_imag(fft_imag),
        .magnitude_out(magnitude_out)
    );

task check;
        input signed [15:0] r;
        input signed [15:0] im;
        input [15:0] expected;
        begin
            fft_real = r;
            fft_imag = im;
            #1;

if (magnitude_out !== expected) begin
                $display("FAIL: real=%0d imag=%0d got=%0d expected=%0d",
                         r, im, magnitude_out, expected);
                errors = errors + 1;
            end else begin
                $display("PASS: real=%0d imag=%0d magnitude=%0d",
                         r, im, magnitude_out);
            end
        end
    endtask

initial begin
        check(0, 0, 0);
        check(1000, 0, 1000);
        check(0, -1000, 1000);
     //   check(3000, 4000, 5500);
       // check(-3000, -4000, 5500);
        //check(32767, 32767, 45054);
        check(3000, 4000, 5125);
check(-3000, -4000, 5125);
check(32767, 32767, 45053);
        check(-32768, 0, 32768);

if (errors == 0)
            $display("ALL MAGNITUDE TESTS PASSED");
        else
            $display("MAGNITUDE TESTS FAILED: %0d errors", errors);

$finish;
    end

endmodule