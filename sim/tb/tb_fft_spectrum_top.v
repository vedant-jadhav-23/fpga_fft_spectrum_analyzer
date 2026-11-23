
`timescale 1ns/1ps

module tb_fft_spectrum_top;

    reg clk100;
    reg rst;
    reg [6:0] sw;

    wire vga_hsync;
    wire vga_vsync;
    wire [3:0] vga_red;
    wire [3:0] vga_green;
    wire [3:0] vga_blue;

    reg  m_data_tb = 1'b0;
    wire m_clk_tb;
    wire m_lrsel_tb;

    integer fft_count;
    integer visible_count;
    integer baseline_coordinate_count;
    integer baseline_enable_count;
    integer baseline_renderer_count;
    integer baseline_rgb_count;

    integer bin5_coordinate_count;
    integer bin5_enable_count;
    integer bin5_magnitude_count;
    integer bin5_bar_count;
    integer bin5_rgb_count;

    integer bin59_coordinate_count;
    integer bin59_enable_count;
    integer bin59_magnitude_count;
    integer bin59_bar_count;
    integer bin59_rgb_count;

    integer buffer_ready_seen;
    integer i;

    reg [63:0] seen_bins;

    fft_spectrum_top dut (
        .clk100(clk100),
        .rst(rst),
        .sw(sw),
        .m_clk(m_clk_tb),
        .m_data(m_data_tb),
        .m_lrsel(m_lrsel_tb),
        .vga_hsync(vga_hsync),
        .vga_vsync(vga_vsync),
        .vga_red(vga_red),
        .vga_green(vga_green),
        .vga_blue(vga_blue)
    );

    // 100 MHz master clock
    initial begin
        clk100 = 1'b0;
        forever #5 clk100 = ~clk100;
    end

    initial begin

        rst = 1'b1;
        sw = 7'b0000101;

        fft_count = 0;
        visible_count = 0;

        baseline_coordinate_count = 0;
        baseline_enable_count = 0;
        baseline_renderer_count = 0;
        baseline_rgb_count = 0;

        bin5_coordinate_count = 0;
        bin5_enable_count = 0;
        bin5_magnitude_count = 0;
        bin5_bar_count = 0;
        bin5_rgb_count = 0;

        bin59_coordinate_count = 0;
        bin59_enable_count = 0;
        bin59_magnitude_count = 0;
        bin59_bar_count = 0;
        bin59_rgb_count = 0;

        buffer_ready_seen = 0;
        seen_bins = 64'd0;

        $display("======================================");
        $display("FFT-TO-VGA PATH DIAGNOSTIC");
        $display("======================================");

        repeat (10) @(posedge clk100);
        #1;
        rst = 1'b0;

        $display("PASS: Reset released");

        // Observe 25 ms of natural operation.
        repeat (5000000) begin

            @(posedge clk100);
            #1;

            // FFT output coverage
            if (dut.fft_output_valid) begin
                fft_count = fft_count + 1;

                if (dut.fft_output_bin < 64)
                    seen_bins[dut.fft_output_bin] = 1'b1;
            end

            if (dut.buffer_frame_ready)
                buffer_ready_seen = 1;

            if (dut.video_on_d)
                visible_count = visible_count + 1;

            // --------------------------------
            // BASELINE DIAGNOSTIC
            // --------------------------------

            if (dut.pixel_y_d == 440 &&
                dut.pixel_x_d < 640) begin

                baseline_coordinate_count =
                    baseline_coordinate_count + 1;

                if (dut.buffer_frame_ready &&
                    dut.video_on_d) begin

                    baseline_enable_count =
                        baseline_enable_count + 1;

                    if (dut.baseline_on)
                        baseline_renderer_count =
                            baseline_renderer_count + 1;

                    if ({vga_red, vga_green, vga_blue} == 12'hFFF)
                        baseline_rgb_count =
                            baseline_rgb_count + 1;
                end
            end

            // --------------------------------
            // BIN 5 DIAGNOSTIC
            // --------------------------------

            if (dut.pixel_x_d >= 50 &&
                dut.pixel_x_d < 58 &&
                dut.pixel_y_d < 440 &&
                dut.pixel_y_d >= 40) begin

                bin5_coordinate_count =
                    bin5_coordinate_count + 1;

                if (dut.buffer_frame_ready &&
                    dut.video_on_d) begin

                    bin5_enable_count =
                        bin5_enable_count + 1;

                    if (dut.buffer_magnitude != 0)
                        bin5_magnitude_count =
                            bin5_magnitude_count + 1;

                    if (dut.bar_on)
                        bin5_bar_count =
                            bin5_bar_count + 1;

                    if ({vga_red, vga_green, vga_blue} == 12'h0F2)
                        bin5_rgb_count =
                            bin5_rgb_count + 1;
                end
            end

            // --------------------------------
            // BIN 59 DIAGNOSTIC
            // --------------------------------

            if (dut.pixel_x_d >= 590 &&
                dut.pixel_x_d < 598 &&
                dut.pixel_y_d < 440 &&
                dut.pixel_y_d >= 40) begin

                bin59_coordinate_count =
                    bin59_coordinate_count + 1;

                if (dut.buffer_frame_ready &&
                    dut.video_on_d) begin

                    bin59_enable_count =
                        bin59_enable_count + 1;

                    if (dut.buffer_magnitude != 0)
                        bin59_magnitude_count =
                            bin59_magnitude_count + 1;

                    if (dut.bar_on)
                        bin59_bar_count =
                            bin59_bar_count + 1;

                    if ({vga_red, vga_green, vga_blue} == 12'h0F2)
                        bin59_rgb_count =
                            bin59_rgb_count + 1;
                end
            end

        end

        // --------------------------------
        // PRINT RESULTS
        // --------------------------------

        $display("");
        $display("======================================");
        $display("FFT AND BUFFER");
        $display("======================================");

        $display("FFT outputs: %0d", fft_count);
        $display("Buffer ready: %0d", buffer_ready_seen);

        if (seen_bins == 64'hFFFFFFFFFFFFFFFF)
            $display("PASS: All 64 FFT bins observed");
        else
            $display("FAIL: Missing FFT bins");

        $display("");
        $display("======================================");
        $display("BASELINE PATH");
        $display("======================================");

        $display("Baseline coordinate opportunities: %0d",
                 baseline_coordinate_count);

        $display("Buffer-ready and video-enable opportunities: %0d",
                 baseline_enable_count);

        $display("Renderer baseline assertions: %0d",
                 baseline_renderer_count);

        $display("White RGB outputs: %0d",
                 baseline_rgb_count);

        $display("");
        $display("======================================");
        $display("BIN 5 PATH");
        $display("======================================");

        $display("Coordinate opportunities: %0d",
                 bin5_coordinate_count);

        $display("Enabled opportunities: %0d",
                 bin5_enable_count);

        $display("Nonzero magnitude observations: %0d",
                 bin5_magnitude_count);

        $display("Renderer bar assertions: %0d",
                 bin5_bar_count);

        $display("Green RGB outputs: %0d",
                 bin5_rgb_count);

        $display("");
        $display("======================================");
        $display("BIN 59 PATH");
        $display("======================================");

        $display("Coordinate opportunities: %0d",
                 bin59_coordinate_count);

        $display("Enabled opportunities: %0d",
                 bin59_enable_count);

        $display("Nonzero magnitude observations: %0d",
                 bin59_magnitude_count);

        $display("Renderer bar assertions: %0d",
                 bin59_bar_count);

        $display("Green RGB outputs: %0d",
                 bin59_rgb_count);

        $display("");
        $display("======================================");
        $display("FINAL DIAGNOSTIC SUMMARY");
        $display("======================================");

        if (fft_count >= 64)
            $display("PASS: FFT operation");
        else
            $display("FAIL: FFT operation");

        if (baseline_coordinate_count > 0)
            $display("PASS: Baseline coordinates reached");
        else
            $display("FAIL: Baseline coordinates not reached");

        if (baseline_enable_count > 0)
            $display("PASS: Baseline enable condition reached");
        else
            $display("FAIL: Baseline enable condition not reached");

        if (baseline_renderer_count > 0)
            $display("PASS: Baseline renderer output");
        else
            $display("FAIL: Baseline renderer output");

        if (baseline_rgb_count > 0)
            $display("PASS: Baseline RGB output");
        else
            $display("FAIL: Baseline RGB output");

        if (bin5_bar_count > 0 || bin59_bar_count > 0)
            $display("PASS: At least one natural spectrum bar rendered");
        else
            $display("FAIL: No natural spectrum bars rendered");

        if (bin5_rgb_count > 0 || bin59_rgb_count > 0)
            $display("PASS: At least one natural green bar output");
        else
            $display("FAIL: No natural green bar RGB output");

        $display("");
        $display("DIAGNOSTIC COMPLETE");
        $display("======================================");

        $finish;

    end

endmodule
