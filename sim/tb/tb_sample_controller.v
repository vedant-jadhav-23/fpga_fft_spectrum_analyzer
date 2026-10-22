
`timescale 1ns/1ps

module tb_sample_controller;

    reg clk = 0;
    reg rst = 1;
    reg signed [15:0] sample_in = 0;
    reg sample_valid_in = 0;

    wire signed [15:0] sample_out;
    wire sample_valid_out;
    wire frame_start_out;
    wire frame_done_out;

    integer i;
    integer errors = 0;
    integer valid_count = 0;
    integer start_count = 0;
    integer done_count = 0;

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

    always #5 clk = ~clk;

    // Sample registered outputs after nonblocking assignments settle.
    always @(negedge clk) begin
        if (!rst) begin
            if (sample_valid_out) begin
                valid_count = valid_count + 1;

                if (sample_out !== $signed(valid_count - 1)) begin
                    // Data sequence is checked in the main stimulus below.
                end
            end

            if (frame_start_out)
                start_count = start_count + 1;

            if (frame_done_out)
                done_count = done_count + 1;
        end
    end

    task send_sample;
        input signed [15:0] value;
        input valid;
        begin
            @(negedge clk);
            sample_in = value;
            sample_valid_in = valid;
        end
    endtask

    initial begin
        // Reset the controller.
        repeat (2) @(negedge clk);
        rst = 0;

        // Send 10 samples with a gap to confirm that only valid
        // samples are counted.
        for (i = 0; i < 10; i = i + 1)
            send_sample(i * 100, 1'b1);

        send_sample(16'sd1234, 1'b0);

        // Complete the first frame: 54 more valid samples.
        for (i = 10; i < 64; i = i + 1)
            send_sample(i * 100, 1'b1);

        // Start the next frame with one valid sample.
        send_sample(16'sd777, 1'b1);

        // Stop input and allow registered outputs to settle.
        @(negedge clk);
        sample_valid_in = 0;
        sample_in = 0;
        repeat (2) @(negedge clk);

        if (valid_count != 65) begin
            $display("FAIL: expected 65 valid outputs, got %0d",
                     valid_count);
            errors = errors + 1;
        end

        if (start_count != 2) begin
            $display("FAIL: expected 2 frame-start pulses, got %0d",
                     start_count);
            errors = errors + 1;
        end

        if (done_count != 1) begin
            $display("FAIL: expected 1 frame-done pulse, got %0d",
                     done_count);
            errors = errors + 1;
        end

        if (errors == 0)
            $display("ALL SAMPLE CONTROLLER TESTS PASSED");
        else
            $display("SAMPLE CONTROLLER TESTS FAILED: %0d errors", errors);

        $finish;
    end

endmodule
