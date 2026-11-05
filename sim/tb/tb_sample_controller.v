
`timescale 1ns/1ps

module tb_spectrum_renderer;

    reg [9:0] pixel_x;
    reg [9:0] pixel_y;
    reg video_on;
    reg [15:0] magnitude_in;

    wire [5:0] bin_addr;
    wire bar_on;
    wire baseline_on;

    integer errors = 0;

    spectrum_renderer dut (
        .pixel_x(pixel_x),
        .pixel_y(pixel_y),
        .video_on(video_on),
        .magnitude_in(magnitude_in),
        .bin_addr(bin_addr),
        .bar_on(bar_on),
        .baseline_on(baseline_on)
    );

    task check_result;
        input [5:0] expected_bin;
        input expected_bar;
        input expected_baseline;
        input [200*8-1:0] test_name;
        begin
            #1;

            if (bin_addr !== expected_bin ||
                bar_on !== expected_bar ||
                baseline_on !== expected_baseline) begin

                $display("FAIL: %0s", test_name);
                $display("  Expected: bin=%0d bar=%b baseline=%b",
                         expected_bin, expected_bar, expected_baseline);
                $display("  Actual:   bin=%0d bar=%b baseline=%b",
                         bin_addr, bar_on, baseline_on);

                errors = errors + 1;
            end
            else begin
                $display("PASS: %0s", test_name);
            end
        end
    endtask

    initial begin

        // Initialize inputs.
        pixel_x = 0;
        pixel_y = 0;
        video_on = 1;
        magnitude_in = 0;

        // TEST 1: Bin 0, maximum magnitude.
        pixel_x = 4;
        pixel_y = 240;
        magnitude_in = 16'hFFFF;
        check_result(0, 1, 0, "Bin 0 maximum-height bar");

        // TEST 2: Bin 1 begins at x=10.
        pixel_x = 12;
        pixel_y = 240;
        magnitude_in = 16'hFFFF;
        check_result(1, 1, 0, "Bin 1 bar");

        // TEST 3: Bin 63 at the final screen pixel.
        pixel_x = 639;
        pixel_y = 240;
        magnitude_in = 16'hFFFF;
        check_result(63, 1, 0, "Bin 63 final pixel");

        // TEST 4: Horizontal gap between bins.
        pixel_x = 8;
        pixel_y = 240;
        magnitude_in = 16'hFFFF;
        check_result(0, 0, 0, "Horizontal gap");

        // TEST 5: Zero magnitude.
        pixel_x = 4;
        pixel_y = 240;
        magnitude_in = 0;
        check_result(0, 0, 0, "Zero magnitude");

        // TEST 6: Maximum-height bar begins at y=40.
        pixel_x = 4;
        pixel_y = 40;
        magnitude_in = 16'hFFFF;
        check_result(0, 1, 0, "Maximum bar upper boundary");

        // TEST 7: Maximum-height bar ends at y=439.
        pixel_y = 439;
        check_result(0, 1, 0, "Maximum bar lower boundary");

        // TEST 8: Pixel above the bar.
        pixel_y = 39;
        check_result(0, 0, 0, "Pixel above maximum bar");

        // TEST 9: Pixel below the baseline.
        pixel_y = 441;
        check_result(0, 0, 0, "Pixel below baseline");

        // TEST 10: Baseline at y=440.
        pixel_x = 100;
        pixel_y = 440;
        magnitude_in = 16'hFFFF;
        check_result(10, 0, 1, "Baseline position");

        // TEST 11: Screen boundary x=640.
        pixel_x = 640;
        pixel_y = 240;
        magnitude_in = 16'hFFFF;
        check_result(0, 0, 0, "Outside horizontal screen");

        // TEST 12: Video disabled.
        pixel_x = 100;
        pixel_y = 240;
        video_on = 0;
        check_result(10, 0, 0, "Video disabled");

        // TEST 13: Minimum nonzero magnitude.
        video_on = 1;
        pixel_x = 4;
        pixel_y = 440;
        magnitude_in = 1;
        check_result(0, 0, 1, "Minimum nonzero magnitude at baseline");

        // TEST 14: Small magnitude should not create a visible bar.
        pixel_y = 439;
        check_result(0, 0, 0, "Small magnitude below baseline");

        // Final result.
        if (errors == 0)
            $display("ALL SPECTRUM RENDERER TESTS PASSED");
        else
            $display("SPECTRUM RENDERER TESTS FAILED: %0d errors",
                     errors);

        $finish;
    end

endmodule
