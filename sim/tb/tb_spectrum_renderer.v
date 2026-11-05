
`timescale 1ns/1ps

module tb_spectrum_renderer;

    reg [9:0] pixel_x;
    reg [9:0] pixel_y;
    reg video_on;
    reg [15:0] magnitude_in;

    wire [5:0] bin_addr;
    wire bar_on;
    wire baseline_on;

    integer errors;

    spectrum_renderer dut (
        .pixel_x(pixel_x),
        .pixel_y(pixel_y),
        .video_on(video_on),
        .magnitude_in(magnitude_in),
        .bin_addr(bin_addr),
        .bar_on(bar_on),
        .baseline_on(baseline_on)
    );

    initial begin

        errors = 0;

        pixel_x = 0;
        pixel_y = 0;
        video_on = 1;
        magnitude_in = 0;

        $display("==================================");
        $display("SPECTRUM RENDERER BAR TEST");
        $display("==================================");

        // Test 1: Bin 5 address
        pixel_x = 50;
        pixel_y = 400;
        magnitude_in = 16'd16385;
        #10;

        if (bin_addr == 5)
            $display("PASS: Bin 5 address");
        else begin
            $display("FAIL: Bin address = %d", bin_addr);
            errors = errors + 1;
        end

        // Test 2: Pixel inside expected bar
        // Height approximately 100, top around y=340.
        pixel_x = 50;
        pixel_y = 400;
        magnitude_in = 16'd16385;
        #10;

        if (bar_on)
            $display("PASS: Pixel inside bar");
        else begin
            $display("FAIL: Pixel inside bar not detected");
            errors = errors + 1;
        end

        // Test 3: Pixel above bar
        pixel_x = 50;
        pixel_y = 300;
        #10;

        if (!bar_on)
            $display("PASS: Pixel above bar is off");
        else begin
            $display("FAIL: Pixel above bar is on");
            errors = errors + 1;
        end

        // Test 4: Horizontal gap
        pixel_x = 58;
        pixel_y = 400;
        #10;

        if (!bar_on)
            $display("PASS: Horizontal gap");
        else begin
            $display("FAIL: Horizontal gap is on");
            errors = errors + 1;
        end

        // Test 5: Zero magnitude
        pixel_x = 50;
        pixel_y = 400;
        magnitude_in = 0;
        #10;

        if (!bar_on)
            $display("PASS: Zero magnitude produces no bar");
        else begin
            $display("FAIL: Zero magnitude produced a bar");
            errors = errors + 1;
        end

        // Test 6: Baseline
        pixel_x = 50;
        pixel_y = 440;
        magnitude_in = 16'd16385;
        #10;

        if (baseline_on)
            $display("PASS: Baseline detected");
        else begin
            $display("FAIL: Baseline not detected");
            errors = errors + 1;
        end

        // Final result
        $display("----------------------------------");

        if (errors == 0)
            $display("ALL SPECTRUM RENDERER TESTS PASSED");
        else
            $display("SPECTRUM RENDERER TESTS FAILED: %0d errors",
                     errors);

        $display("----------------------------------");

        $finish;

    end

endmodule
