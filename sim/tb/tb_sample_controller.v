
`timescale 1ns/1ps

module tb_sample_controller;

    reg clk;
    reg rst;
    reg signed [15:0] sample_in;
    reg sample_valid_in;

    wire signed [15:0] sample_out;
    wire sample_valid_out;
    wire frame_start_out;
    wire frame_done_out;

    integer errors = 0;
    integer accepted_samples = 0;
    integer frame_start_count = 0;
    integer frame_done_count = 0;
    integer i;

    sample_controller dut (
        .clk(clk),
        .rst(rst),
        .sample_in(sample_in),
        .sample_valid_in(sample_valid_in),
        .sample_out(sample_out),
        .sample_valid_out(sample_valid_out),
        .frame_start_out(frame_start_out),
        .frame_done_out(frame_done_out)
    );

    // 100 MHz clock
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // Count output events after each rising edge.
    always @(posedge clk) begin
        #1;
        if (!rst) begin
            if (sample_valid_out)
                accepted_samples = accepted_samples + 1;

            if (frame_start_out)
                frame_start_count = frame_start_count + 1;

            if (frame_done_out)
                frame_done_count = frame_done_count + 1;
        end
    end

    initial begin
        rst = 1;
        sample_in = 0;
        sample_valid_in = 0;

        $display("======================================");
        $display("SAMPLE CONTROLLER TESTBENCH");
        $display("======================================");

        // TEST 1: Reset
        repeat (3) @(posedge clk);
        #2;

        if (sample_out == 0 &&
            sample_valid_out == 0 &&
            frame_start_out == 0 &&
            frame_done_out == 0) begin
            $display("PASS: Reset initializes all outputs");
        end else begin
            $display("FAIL: Reset initialization");
            errors = errors + 1;
        end

        rst = 0;

        // TEST 2: First valid sample starts frame
        @(negedge clk);
        sample_in = 16'sd1000;
        sample_valid_in = 1;

        @(posedge clk);
        #2;

        if (sample_out == 16'sd1000 &&
            sample_valid_out == 1 &&
            frame_start_out == 1 &&
            frame_done_out == 0) begin
            $display("PASS: First valid sample starts frame");
        end else begin
            $display("FAIL: First valid sample");
            errors = errors + 1;
        end

        // TEST 3: Second valid sample
        @(negedge clk);
        sample_in = 16'sd2000;
        sample_valid_in = 1;

        @(posedge clk);
        #2;

        if (sample_out == 16'sd2000 &&
            sample_valid_out == 1 &&
            frame_start_out == 0 &&
            frame_done_out == 0) begin
            $display("PASS: Frame-start pulse lasts one cycle");
        end else begin
            $display("FAIL: Frame-start pulse width");
            errors = errors + 1;
        end

        // TEST 4: Invalid sample is rejected
        @(negedge clk);
        sample_in = 16'sd3000;
        sample_valid_in = 0;

        @(posedge clk);
        #2;

        if (sample_valid_out == 0 &&
            frame_start_out == 0 &&
            frame_done_out == 0 &&
            sample_out == 16'sd2000) begin
            $display("PASS: Invalid sample is rejected");
        end else begin
            $display("FAIL: Invalid sample handling");
            errors = errors + 1;
        end

        // TEST 5: Accept samples 3 through 63.
        // Two valid samples have already been accepted.
        for (i = 3; i <= 63; i = i + 1) begin
            @(negedge clk);
            sample_in = i;
            sample_valid_in = 1;

            @(posedge clk);
            #2;

            if (sample_valid_out !== 1'b1 ||
                frame_start_out !== 1'b0 ||
                frame_done_out !== 1'b0 ||
                sample_out !== i) begin
                $display("FAIL: Sample %0d handling", i);
                errors = errors + 1;
            end
        end

        $display("PASS: Samples 3 through 63 accepted in order");

        // TEST 6: 64th accepted sample completes frame
        @(negedge clk);
        sample_in = 16'sd6400;
        sample_valid_in = 1;

        @(posedge clk);
        #2;

        if (sample_out == 16'sd6400 &&
            sample_valid_out == 1 &&
            frame_start_out == 0 &&
            frame_done_out == 1) begin
            $display("PASS: 64th sample completes frame");
        end else begin
            $display("FAIL: Frame completion");
            errors = errors + 1;
        end

        // TEST 7: 65th accepted sample starts next frame
        @(negedge clk);
        sample_in = 16'sd7000;
        sample_valid_in = 1;

        @(posedge clk);
        #2;

        if (sample_out == 16'sd7000 &&
            sample_valid_out == 1 &&
            frame_start_out == 1 &&
            frame_done_out == 0) begin
            $display("PASS: Next frame starts after 64 samples");
        end else begin
            $display("FAIL: Next frame start");
            errors = errors + 1;
        end

        // TEST 8: Invalid cycle does not change output
        @(negedge clk);
        sample_in = 16'sd8000;
        sample_valid_in = 0;

        @(posedge clk);
        #2;

        if (sample_valid_out == 0 &&
            frame_start_out == 0 &&
            frame_done_out == 0 &&
            sample_out == 16'sd7000) begin
            $display("PASS: Invalid cycle does not change output");
        end else begin
            $display("FAIL: Invalid cycle handling");
            errors = errors + 1;
        end

        // TEST 9: Reset during operation
        @(negedge clk);
        rst = 1;
        sample_valid_in = 0;

        @(posedge clk);
        #2;

        if (sample_out == 0 &&
            sample_valid_out == 0 &&
            frame_start_out == 0 &&
            frame_done_out == 0) begin
            $display("PASS: Reset clears controller outputs");
        end else begin
            $display("FAIL: Reset during operation");
            errors = errors + 1;
        end

        rst = 0;

        // TEST 10: First sample after reset starts new frame
        @(negedge clk);
        sample_in = -16'sd1234;
        sample_valid_in = 1;

        @(posedge clk);
        #2;

        if (sample_out == -16'sd1234 &&
            sample_valid_out == 1 &&
            frame_start_out == 1 &&
            frame_done_out == 0) begin
            $display("PASS: First sample after reset starts new frame");
        end else begin
            $display("FAIL: First sample after reset");
            errors = errors + 1;
        end

        // Stop stimulus
        @(negedge clk);
        sample_valid_in = 0;

        @(posedge clk);
        #2;

        // TEST 11: Verify total event counts
        if (accepted_samples == 66) begin
            $display("PASS: Total accepted sample count = 66");
        end else begin
            $display("FAIL: Expected 66 accepted samples, got %0d",
                     accepted_samples);
            errors = errors + 1;
        end

        if (frame_start_count == 3) begin
            $display("PASS: Total frame-start pulse count = 3");
        end else begin
            $display("FAIL: Expected 3 frame-start pulses, got %0d",
                     frame_start_count);
            errors = errors + 1;
        end

        if (frame_done_count == 1) begin
            $display("PASS: Total frame-done pulse count = 1");
        end else begin
            $display("FAIL: Expected 1 frame-done pulse, got %0d",
                     frame_done_count);
            errors = errors + 1;
        end

        // Final results
        $display("");
        $display("======================================");
        $display("FINAL RESULTS");
        $display("======================================");
        $display("Accepted output samples: %0d", accepted_samples);
        $display("Frame start pulses: %0d", frame_start_count);
        $display("Frame done pulses: %0d", frame_done_count);
        $display("Errors: %0d", errors);

        if (errors == 0)
            $display("ALL SAMPLE CONTROLLER TESTS PASSED");
        else
            $display("SAMPLE CONTROLLER TESTS FAILED");

        $display("======================================");

        $finish;
    end

endmodule
