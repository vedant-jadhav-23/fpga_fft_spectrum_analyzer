
`timescale 1ns/1ps

module tb_input_mux;

    reg source_select;
    reg signed [15:0] tone_sample_in;
    reg tone_valid_in;
    reg signed [15:0] mic_sample_in;
    reg mic_valid_in;

    wire signed [15:0] sample_out;
    wire sample_valid_out;

    input_mux dut (
        .source_select(source_select),
        .tone_sample_in(tone_sample_in),
        .tone_valid_in(tone_valid_in),
        .mic_sample_in(mic_sample_in),
        .mic_valid_in(mic_valid_in),
        .sample_out(sample_out),
        .sample_valid_out(sample_valid_out)
    );

    task check_output;
        input expected_valid;
        input signed [15:0] expected_sample;
        input integer test_number;
        begin
            #1;
            if (sample_valid_out !== expected_valid ||
                sample_out !== expected_sample) begin
                $display("FAIL test %0d", test_number);
                $display("  expected valid=%b sample=%0d",
                         expected_valid, expected_sample);
                $display("  actual   valid=%b sample=%0d",
                         sample_valid_out, sample_out);
                $fatal(1);
            end
            else begin
                $display("PASS test %0d: valid=%b sample=%0d",
                         test_number, sample_valid_out, sample_out);
            end
        end
    endtask

    initial begin
        source_select = 1'b0;
        tone_sample_in = 16'sd12345;
        tone_valid_in = 1'b1;
        mic_sample_in = -16'sd2345;
        mic_valid_in = 1'b1;

        check_output(1'b1, 16'sd12345, 1);

        source_select = 1'b1;
        check_output(1'b1, -16'sd2345, 2);

        // Selected microphone sample is invalid.
        mic_valid_in = 1'b0;
        check_output(1'b0, -16'sd2345, 3);

        // Switch back to the valid tone source.
        source_select = 1'b0;
        check_output(1'b1, 16'sd12345, 4);

        // A negative tone sample must remain signed and unchanged.
        tone_sample_in = -16'sd16384;
        check_output(1'b1, -16'sd16384, 5);

        // An invalid selected tone must not be marked valid.
        tone_valid_in = 1'b0;
        check_output(1'b0, -16'sd16384, 6);

        $display("ALL INPUT MUX TESTS PASSED");
        $finish;
    end

endmodule
