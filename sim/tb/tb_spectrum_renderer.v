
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
        input expected_bar;
        input expected_baseline;
        input [5:0] expected_bin;
        input [8*50-1:0] test_name;

        begin
            #1;

            if (bar_on !== expected_bar ||
                baseline_on !== expected_baseline ||
                bin_addr !== expected_bin) begin

                $display("FAIL: %0s", test_name);
                $display("  bin=%0d bar=%b baseline=%b",
                         bin_addr, bar_on, baseline_on);
                errors = errors + 1;
            end
            else begin
                $display("PASS: %0s", test_name);
            end
        end
    endtask

    initial begin
        $display("Starting spectrum renderer tests...");

        // Test 1: Bin 0, full magnitude, top of bar.
        pixel_x = 0;
        pixel_y = 40;
        video_on = 1;
        magnitude_in = 16'hFFFF;
        check_result(1, 0, 0, "Bin 0 maximum-height bar");

        // Test 2: Bin 1.
        pixel_x = 10;
        pixel_y = 200;
        magnitude_in = 16'hFFFF;
        check_result(1, 0, 1, "Bin 1 selection");

        // Test 3: Horizontal gap.
        pixel_x = 8;
        pixel_y = 200;
        magnitude_in = 16'hFFFF;
        check_result(0, 0, 0, "Horizontal bar gap");

       // Test 4: Last bin, inside the bar area.
pixel_x = 630;
pixel_y = 200;
magnitude_in = 16'hFFFF;
check_result(1, 0, 63, "Bin 63 selection");

        // Test 5: Zero magnitude.
        pixel_x = 20;
        pixel_y = 200;
        magnitude_in = 0;
        check_result(0, 0, 2, "Zero magnitude");

        // Test 6: Baseline.
        pixel_x = 20;
        pixel_y = 440;
        magnitude_in = 16'hFFFF;
        check_result(0, 1, 2, "Baseline");

        // Test 7: Outside visible area.
        pixel_x = 20;
        pixel_y = 450;
        magnitude_in = 16'hFFFF;
        check_result(0, 0, 2, "Below baseline");

        // Test 8: Video disabled.
        pixel_x = 20;
        pixel_y = 200;
        video_on = 0;
        magnitude_in = 16'hFFFF;
        check_result(0, 0, 2, "Video disabled");

        // Test 9: Off-screen horizontal coordinate.
        pixel_x = 640;
        pixel_y = 200;
        video_on = 1;
        check_result(0, 0, 0, "Outside horizontal screen");

        if (errors == 0)
            $display("ALL SPECTRUM RENDERER TESTS PASSED");
        else
            $display("SPECTRUM RENDERER TESTS FAILED: %0d errors", errors);

        $finish;
    end

endmodule
