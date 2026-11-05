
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

    integer fft_output_count;
    integer rgb_active_count;
    integer hsync_count;
    integer vsync_count;
    integer missing_bins;

    integer baseline_count;
    integer bar_count;
    integer visible_pixel_count;
    integer max_pixel_y;

    integer i;
    integer bin_count [0:63];

    reg bin5_bar_pass;
    reg bin59_bar_pass;
    reg baseline_direct_pass;

    reg [15:0] bin5_magnitude;
    reg [15:0] bin59_magnitude;

    // Device under test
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

    // 100 MHz clock
    always #5 clk100 = ~clk100;

    // Monitor complete system activity
    always @(posedge clk100) begin
        if (!rst) begin

            // FFT output monitoring
            if (dut.fft_output_valid) begin
                fft_output_count =
                    fft_output_count + 1;

                bin_count[dut.fft_output_bin] =
                    bin_count[dut.fft_output_bin] + 1;
            end

            // VGA coverage
            if (dut.video_on)
                visible_pixel_count =
                    visible_pixel_count + 1;

            if (dut.pixel_y > max_pixel_y)
                max_pixel_y = dut.pixel_y;

            // Renderer monitoring
            if (dut.video_on_d && dut.buffer_frame_ready) begin

                if (dut.baseline_on)
                    baseline_count = baseline_count + 1;

                if (dut.bar_on)
                    bar_count = bar_count + 1;

                if ((vga_red != 0) ||
                    (vga_green != 0) ||
                    (vga_blue != 0))
                    rgb_active_count = rgb_active_count + 1;

            end
        end
    end

    // Horizontal sync monitor
    always @(posedge vga_hsync) begin
        if (!rst)
            hsync_count = hsync_count + 1;
    end

    // Vertical sync monitor
    always @(posedge vga_vsync) begin
        if (!rst)
            vsync_count = vsync_count + 1;
    end

    initial begin

        // Initialize
        clk100 = 0;
        rst = 1;
        sw = 7'b0000101;

        fft_output_count = 0;
        rgb_active_count = 0;
        hsync_count = 0;
        vsync_count = 0;
        missing_bins = 0;

        baseline_count = 0;
        bar_count = 0;
        visible_pixel_count = 0;
        max_pixel_y = 0;

        bin5_bar_pass = 0;
        bin59_bar_pass = 0;
        baseline_direct_pass = 0;

        bin5_magnitude = 0;
        bin59_magnitude = 0;

        for (i = 0; i < 64; i = i + 1)
            bin_count[i] = 0;

        $display("");
        $display("======================================");
        $display("FULL FFT-TO-VGA INTEGRATION TEST");
        $display("======================================");

        // Reset
        repeat (10) @(posedge clk100);
        @(negedge clk100);
        rst = 0;

        $display("PASS: Reset released");
        $display("Input: Tone generator");
        $display("Tone bin: 5");

        // Allow FFT and VGA to operate
        #25000000;

        // Check FFT and buffer status
        $display("");
        $display("========== SYSTEM STATUS ==========");

        $display("FFT outputs = %0d", fft_output_count);
        $display("Buffer ready = %b", dut.buffer_frame_ready);
        $display("HSync transitions = %0d", hsync_count);
        $display("VSync transitions = %0d", vsync_count);
        $display("Visible pixel samples = %0d",
                 visible_pixel_count);
        $display("Maximum pixel_y = %0d", max_pixel_y);
        $display("Baseline pixels = %0d", baseline_count);
        $display("Live bar pixels = %0d", bar_count);
        $display("Live non-black RGB samples = %0d",
                 rgb_active_count);

        // Check all 64 FFT bins
        for (i = 0; i < 64; i = i + 1) begin
            if (bin_count[i] == 0) begin
                $display("FAIL: FFT bin %0d missing", i);
                missing_bins = missing_bins + 1;
            end
        end

        if (missing_bins == 0)
            $display("PASS: All 64 FFT bins received");

        // ---------------------------------------
        // TEST BIN 5 THROUGH THE REAL BUFFER
        // ---------------------------------------

        $display("");
        $display("========== LIVE BIN 5 TEST ==========");

        // Select bin 5 on the real spectrum buffer read port.
        force dut.buffer_read_addr = 6'd5;

        // Allow synchronous buffer read to complete.
        repeat (2) @(posedge clk100);
        #1;

        bin5_magnitude = dut.buffer_magnitude;

        // Present a pixel inside the expected bin-5 bar.
        force dut.pixel_x_d = 10'd50;
        force dut.pixel_y_d = 10'd400;
        force dut.video_on_d = 1'b1;

        #10;

        $display("Bin 5 magnitude = %0d", bin5_magnitude);
        $display("Renderer bar_on = %b", dut.bar_on);
        $display("RGB = %h %h %h",
                 vga_red, vga_green, vga_blue);

        if ((bin5_magnitude > 0) &&
            (dut.bar_on == 1'b1) &&
            (vga_green != 0)) begin

            bin5_bar_pass = 1'b1;
            $display("PASS: Bin 5 magnitude reaches renderer and produces bar");

        end else begin

            $display("FAIL: Bin 5 bar test");

        end

        // Release coordinates but keep bin 5 selected.
        release dut.pixel_x_d;
        release dut.pixel_y_d;
        release dut.video_on_d;

        // ---------------------------------------
        // TEST BIN 59 THROUGH THE REAL BUFFER
        // ---------------------------------------

        $display("");
        $display("========== LIVE BIN 59 TEST ==========");

        force dut.buffer_read_addr = 6'd59;

        repeat (2) @(posedge clk100);
        #1;

        bin59_magnitude = dut.buffer_magnitude;

        // Pixel inside bin-59 bar.
        force dut.pixel_x_d = 10'd590;
        force dut.pixel_y_d = 10'd400;
        force dut.video_on_d = 1'b1;

        #10;

        $display("Bin 59 magnitude = %0d", bin59_magnitude);
        $display("Renderer bar_on = %b", dut.bar_on);
        $display("RGB = %h %h %h",
                 vga_red, vga_green, vga_blue);

        if ((bin59_magnitude > 0) &&
            (dut.bar_on == 1'b1) &&
            (vga_green != 0)) begin

            bin59_bar_pass = 1'b1;
            $display("PASS: Bin 59 magnitude reaches renderer and produces bar");

        end else begin

            $display("FAIL: Bin 59 bar test");

        end

        // Release forced signals
        release dut.pixel_x_d;
        release dut.pixel_y_d;
        release dut.video_on_d;
        release dut.buffer_read_addr;

        // ---------------------------------------
        // TEST BASELINE
        // ---------------------------------------

        $display("");
        $display("========== BASELINE TEST ==========");

        force dut.pixel_x_d = 10'd100;
        force dut.pixel_y_d = 10'd440;
        force dut.video_on_d = 1'b1;

        #10;

        $display("Baseline_on = %b", dut.baseline_on);
        $display("RGB = %h %h %h",
                 vga_red, vga_green, vga_blue);

        if ((dut.baseline_on == 1'b1) &&
            (vga_red == 4'hF) &&
            (vga_green == 4'hF) &&
            (vga_blue == 4'hF)) begin

            baseline_direct_pass = 1'b1;
            $display("PASS: Baseline produces white");

        end else begin

            $display("FAIL: Baseline test");

        end

        release dut.pixel_x_d;
        release dut.pixel_y_d;
        release dut.video_on_d;

        // ---------------------------------------
        // FINAL RESULTS
        // ---------------------------------------

        $display("");
        $display("========== FINAL RESULTS ==========");

        if (fft_output_count >= 64)
            $display("PASS: FFT outputs");
        else
            $display("FAIL: FFT outputs");

        if (missing_bins == 0)
            $display("PASS: All 64 FFT bins");
        else
            $display("FAIL: Missing FFT bins");

        if (dut.buffer_frame_ready)
            $display("PASS: Spectrum buffer ready");
        else
            $display("FAIL: Spectrum buffer");

        if (hsync_count > 0)
            $display("PASS: Horizontal sync");
        else
            $display("FAIL: Horizontal sync");

        if (vsync_count > 0)
            $display("PASS: Vertical sync");
        else
            $display("FAIL: Vertical sync");

        if (bin5_bar_pass)
            $display("PASS: Live bin 5 bar");
        else
            $display("FAIL: Live bin 5 bar");

        if (bin59_bar_pass)
            $display("PASS: Live bin 59 bar");
        else
            $display("FAIL: Live bin 59 bar");

        if (baseline_direct_pass)
            $display("PASS: Baseline rendering");
        else
            $display("FAIL: Baseline rendering");

        if ((fft_output_count >= 64) &&
            (missing_bins == 0) &&
            (dut.buffer_frame_ready == 1'b1) &&
            (hsync_count > 0) &&
            (vsync_count > 0) &&
            bin5_bar_pass &&
            bin59_bar_pass &&
            baseline_direct_pass) begin

            $display("");
            $display("======================================");
            $display("FULL FFT-TO-VGA CONNECTION PASSED");
            $display("======================================");

        end else begin

            $display("");
            $display("======================================");
            $display("FULL FFT-TO-VGA CONNECTION FAILED");
            $display("======================================");

        end

        $finish;

    end

endmodule
