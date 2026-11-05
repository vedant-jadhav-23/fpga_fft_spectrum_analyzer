
`timescale 1ns/1ps

module tb_vga_spectrum_integration;

    reg clk = 0;
    reg rst = 1;

    reg fft_valid = 0;
    reg [5:0] output_bin = 0;
    reg [15:0] magnitude_in = 0;

    reg [9:0] pixel_x = 0;
    reg [9:0] pixel_y = 200;
    reg video_on = 1;

    wire [5:0] bin_addr;
    wire [15:0] buffer_magnitude;
    wire frame_ready;

    wire bar_on;
    wire baseline_on;

    wire [3:0] red;
    wire [3:0] green;
    wire [3:0] blue;

    integer errors = 0;
    integer i;

    spectrum_buffer buffer_inst (
        .clk(clk),
        .rst(rst),
        .fft_valid(fft_valid),
        .output_bin(output_bin),
        .magnitude_in(magnitude_in),
        .read_addr(bin_addr),
        .magnitude_out(buffer_magnitude),
        .frame_ready(frame_ready)
    );

    spectrum_renderer renderer_inst (
        .pixel_x(pixel_x),
        .pixel_y(pixel_y),
        .video_on(video_on),
        .magnitude_in(buffer_magnitude),
        .bin_addr(bin_addr),
        .bar_on(bar_on),
        .baseline_on(baseline_on)
    );

    vga_color color_inst (
        .video_on(video_on),
        .bar_on(bar_on),
        .baseline_on(baseline_on),
        .vga_red(red),
        .vga_green(green),
        .vga_blue(blue)
    );

    always #5 clk = ~clk;

    // Wait for the synchronous buffer read to settle.
    task settle_pixel;
        begin
            @(posedge clk);
            #1;
        end
    endtask

    task check_bar;
        input [9:0] x;
        input [9:0] y;
        input expected_bar;
        input [8*40-1:0] test_name;

        begin
            pixel_x = x;
            pixel_y = y;

            // Allow the buffer read to complete.
            settle_pixel;
            #1;

            if (bar_on !== expected_bar) begin
                $display("FAIL: %0s bar=%b expected=%b",
                         test_name, bar_on, expected_bar);
                errors = errors + 1;
            end
            else begin
                $display("PASS: %0s", test_name);
            end
        end
    endtask

    initial begin
        $display("Starting VGA spectrum integration tests...");

        // Reset buffer.
        repeat (2) @(negedge clk);
        rst = 0;

        // Write known magnitudes.
        // Bin 0 and bin 32 have maximum magnitude.
        // Other bins have zero magnitude.
        for (i = 0; i < 64; i = i + 1) begin
            @(negedge clk);
            fft_valid = 1;
            output_bin = i;

            if (i == 0 || i == 32)
                magnitude_in = 16'hFFFF;
            else
                magnitude_in = 16'd0;
        end

        @(negedge clk);
        fft_valid = 0;

        #1;

        if (frame_ready)
            $display("PASS: buffer frame ready");
        else begin
            $display("FAIL: buffer frame not ready");
            errors = errors + 1;
        end

        // Bin 0: maximum bar.
        check_bar(10'd0, 10'd200, 1'b1, "Bin 0 maximum bar");

        // Bin 1: zero magnitude.
        check_bar(10'd10, 10'd200, 1'b0, "Bin 1 zero magnitude");

        // Bin 32: maximum bar.
        check_bar(10'd320, 10'd200, 1'b1, "Bin 32 maximum bar");

        // Bin 63: zero magnitude.
        check_bar(10'd630, 10'd200, 1'b0, "Bin 63 zero magnitude");

        // Horizontal gap.
        check_bar(10'd8, 10'd200, 1'b0, "Horizontal gap");

        // Baseline color.
        pixel_x = 10'd0;
        pixel_y = 10'd440;
        settle_pixel;
        #1;

        if (baseline_on && red == 4'hF &&
            green == 4'hF && blue == 4'hF)
            $display("PASS: baseline produces white");
        else begin
            $display("FAIL: baseline color");
            errors = errors + 1;
        end

        // Background color.
        pixel_x = 10'd10;
        pixel_y = 10'd200;
        settle_pixel;
        #1;

        if (!bar_on && !baseline_on &&
            red == 4'h0 && green == 4'h0 && blue == 4'h0)
            $display("PASS: background produces black");
        else begin
            $display("FAIL: background color");
            errors = errors + 1;
        end

        // Video disabled.
        video_on = 0;
        #1;

        if (red == 4'h0 && green == 4'h0 && blue == 4'h0)
            $display("PASS: disabled video produces black");
        else begin
            $display("FAIL: disabled video color");
            errors = errors + 1;
        end

        if (errors == 0)
            $display("ALL VGA SPECTRUM INTEGRATION TESTS PASSED");
        else
            $display("VGA SPECTRUM INTEGRATION TESTS FAILED: %0d errors",
                     errors);

        $finish;
    end

endmodule
