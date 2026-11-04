
`timescale 1ns/1ps

module tb_fft_spectrum_top;

    reg clk100 = 0;
    reg rst = 1;
    reg [6:0] sw = 7'd5;

    wire vga_hsync;
    wire vga_vsync;
    wire [3:0] vga_red;
    wire [3:0] vga_green;
    wire [3:0] vga_blue;

    integer tone_count = 0;
    integer mux_count = 0;
    integer controller_count = 0;
    integer fft_count = 0;
    integer buffer_count = 0;
    integer errors = 0;

    reg [63:0] seen_bins;

    fft_spectrum_top dut (
        .clk100(clk100),
        .rst(rst),
        .sw(sw),
        .vga_hsync(vga_hsync),
        .vga_vsync(vga_vsync),
        .vga_red(vga_red),
        .vga_green(vga_green),
        .vga_blue(vga_blue)
    );

    always #5 clk100 = ~clk100;

    // Monitor the complete signal path.
    always @(posedge clk100) begin
        if (rst) begin
            tone_count = 0;
            mux_count = 0;
            controller_count = 0;
            fft_count = 0;
            buffer_count = 0;
            seen_bins = 64'd0;
        end
        else begin

            if (dut.tone_valid)
                tone_count = tone_count + 1;

            if (dut.selected_valid)
                mux_count = mux_count + 1;

            if (dut.fft_input_valid)
                controller_count = controller_count + 1;

            if (dut.fft_output_valid) begin
                fft_count = fft_count + 1;

                if ((^dut.fft_real === 1'bx) ||
                    (^dut.fft_imag === 1'bx) ||
                    (^dut.magnitude_value === 1'bx) ||
                    (^dut.fft_output_bin === 1'bx)) begin

                    $display("FAIL: Unknown FFT/magnitude output");
                    errors = errors + 1;
                end
                else if (!seen_bins[dut.fft_output_bin]) begin
                    seen_bins[dut.fft_output_bin] = 1'b1;
                end
            end

            if (dut.fft_output_valid)
                buffer_count = buffer_count + 1;
        end
    end

    initial begin
        $display("--------------------------------------");
        $display("TOP-LEVEL INTEGRATION TEST");
        $display("--------------------------------------");

        // ======================================
        // TEST 1: TONE GENERATOR MODE
        // ======================================

        $display("TEST 1: Tone generator mode");

        sw = 7'b0000101;  // SW[6]=0, tone bin 5

        repeat (5) @(negedge clk100);
        rst = 0;

        // Wait for a complete spectrum buffer frame.
        wait (dut.buffer_frame_ready == 1'b1);
        #1;

        if (tone_count >= 64)
            $display("PASS: tone generator produced samples");
        else begin
            $display("FAIL: tone generator sample count = %0d",
                     tone_count);
            errors = errors + 1;
        end

        if (mux_count >= 64)
            $display("PASS: input mux forwarded tone samples");
        else begin
            $display("FAIL: input mux sample count = %0d",
                     mux_count);
            errors = errors + 1;
        end

        if (controller_count >= 64)
            $display("PASS: sample controller forwarded samples");
        else begin
            $display("FAIL: sample controller sample count = %0d",
                     controller_count);
            errors = errors + 1;
        end

        if (fft_count >= 64)
            $display("PASS: FFT produced valid outputs");
        else begin
            $display("FAIL: FFT output count = %0d", fft_count);
            errors = errors + 1;
        end

        if (seen_bins == 64'hFFFFFFFFFFFFFFFF)
            $display("PASS: all 64 FFT bins received");
        else begin
            $display("FAIL: missing FFT bins");
            errors = errors + 1;
        end

        if (buffer_count >= 64 && dut.buffer_frame_ready)
            $display("PASS: spectrum buffer received a complete frame");
        else begin
            $display("FAIL: spectrum buffer frame incomplete");
            errors = errors + 1;
        end

        // ======================================
        // TEST 2: MICROPHONE MODE
        // ======================================

        $display("--------------------------------------");
        $display("TEST 2: Inactive microphone mode");

        // Reset counters and internal modules.
        @(negedge clk100);
        rst = 1;
        sw = 7'b1000101;  // SW[6]=1

        repeat (5) @(negedge clk100);
        rst = 0;

        // Allow two sample intervals.
        repeat (26000) @(negedge clk100);
        #1;

        if (tone_count > 0)
            $display("PASS: tone generator continues producing samples");
        else begin
            $display("FAIL: tone generator produced no samples");
            errors = errors + 1;
        end

        if (mux_count == 0)
            $display("PASS: microphone selection blocks tone samples");
        else begin
            $display("FAIL: tone samples passed during microphone selection");
            errors = errors + 1;
        end

        if (controller_count == 0 && fft_count == 0)
            $display("PASS: no samples reached the FFT");
        else begin
            $display("FAIL: unexpected FFT input/output activity");
            errors = errors + 1;
        end

        // ======================================
        // FINAL RESULT
        // ======================================

        $display("--------------------------------------");

        if (errors == 0)
            $display("ALL TOP-LEVEL INTEGRATION TESTS PASSED");
        else
            $display("INTEGRATION TESTS FAILED: %0d errors", errors);

        $display("--------------------------------------");

        $finish;
    end

    // Timeout for tone-mode frame generation.
    initial begin
        #25000000;

        if (rst == 0 && sw[6] == 0 &&
            !dut.buffer_frame_ready) begin

            $display("FAIL: timeout waiting for spectrum frame");
            $display("Tone samples: %0d", tone_count);
            $display("Mux samples: %0d", mux_count);
            $display("Controller samples: %0d", controller_count);
            $display("FFT outputs: %0d", fft_count);
            $finish;
        end
    end

endmodule
