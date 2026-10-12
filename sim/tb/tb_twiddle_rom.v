`timescale 1ns / 1ps

module tb_twiddle_rom;

    reg [4:0] k;

    wire signed [15:0] twiddle_real;
    wire signed [15:0] twiddle_imag;

    reg signed [15:0] expected_real [0:31];
    reg signed [15:0] expected_imag [0:31];

    integer i;
    integer errors;

    twiddle_rom dut (
        .k(k),
        .twiddle_real(twiddle_real),
        .twiddle_imag(twiddle_imag)
    );

    initial begin
        errors = 0;
        k = 0;

        expected_real[0]  = 32767;  expected_imag[0]  = 0;
        expected_real[1]  = 32610;  expected_imag[1]  = -3212;
        expected_real[2]  = 32138;  expected_imag[2]  = -6393;
        expected_real[3]  = 31357;  expected_imag[3]  = -9512;
        expected_real[4]  = 30274;  expected_imag[4]  = -12540;
        expected_real[5]  = 28899;  expected_imag[5]  = -15447;
        expected_real[6]  = 27246;  expected_imag[6]  = -18205;
        expected_real[7]  = 25330;  expected_imag[7]  = -20788;
        expected_real[8]  = 23170;  expected_imag[8]  = -23170;
        expected_real[9]  = 20788;  expected_imag[9]  = -25330;
        expected_real[10] = 18205;  expected_imag[10] = -27246;
        expected_real[11] = 15447;  expected_imag[11] = -28899;
        expected_real[12] = 12540;  expected_imag[12] = -30274;
        expected_real[13] = 9512;   expected_imag[13] = -31357;
        expected_real[14] = 6393;   expected_imag[14] = -32138;
        expected_real[15] = 3212;   expected_imag[15] = -32610;
        expected_real[16] = 0;      expected_imag[16] = -32768;
        expected_real[17] = -3212;  expected_imag[17] = -32610;
        expected_real[18] = -6393;  expected_imag[18] = -32138;
        expected_real[19] = -9512;  expected_imag[19] = -31357;
        expected_real[20] = -12540; expected_imag[20] = -30274;
        expected_real[21] = -15447; expected_imag[21] = -28899;
        expected_real[22] = -18205; expected_imag[22] = -27246;
        expected_real[23] = -20788; expected_imag[23] = -25330;
        expected_real[24] = -23170; expected_imag[24] = -23170;
        expected_real[25] = -25330; expected_imag[25] = -20788;
        expected_real[26] = -27246; expected_imag[26] = -18205;
        expected_real[27] = -28899; expected_imag[27] = -15447;
        expected_real[28] = -30274; expected_imag[28] = -12540;
        expected_real[29] = -31357; expected_imag[29] = -9512;
        expected_real[30] = -32138; expected_imag[30] = -6393;
        expected_real[31] = -32610; expected_imag[31] = -3212;

        for (i = 0; i < 32; i = i + 1) begin
            k = i;
            #1;

            if ((twiddle_real !== expected_real[i]) ||
                (twiddle_imag !== expected_imag[i])) begin

                $display(
                    "FAIL k=%0d: got (%0d, %0d), expected (%0d, %0d)",
                    i, twiddle_real, twiddle_imag,
                    expected_real[i], expected_imag[i]
                );

                errors = errors + 1;
            end
            else begin
                $display(
                    "PASS k=%0d: (%0d, %0d)",
                    i, twiddle_real, twiddle_imag
                );
            end
        end

        if (errors == 0)
            $display("ALL 32 TWIDDLE ROM TESTS PASSED");
        else
            $display("TWIDDLE ROM TEST FAILED: %0d errors", errors);

        $finish;
    end

endmodule