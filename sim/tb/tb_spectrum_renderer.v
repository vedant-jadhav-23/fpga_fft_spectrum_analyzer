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

initial begin
        // Bin 0 occupies x=0..7.
        pixel_x = 4;
        pixel_y = 240;
        video_on = 1;
        magnitude_in = 16'hFFFF;
        #1;

if (bin_addr != 0 || bar_on != 1) begin
            $display("FAIL: expected full-height bar in bin 0");
            errors = errors + 1;
        end

// Bin 1 starts at x=8.
        pixel_x = 12;
        #1;
        if (bin_addr != 1 || bar_on != 1) begin
            $display("FAIL: expected bar in bin 1");
            errors = errors + 1;
        end

// Zero magnitude must produce no bar.
        magnitude_in = 0;
        #1;
        if (bar_on != 0) begin
            $display("FAIL: zero magnitude produced a bar");
            errors = errors + 1;
        end

// Baseline is visible at y=440.
        pixel_x = 100;
        pixel_y = 440;
        #1;
        if (baseline_on != 1) begin
            $display("FAIL: expected baseline");
            errors = errors + 1;
        end

// Outside the active video region must be blank.
        video_on = 0;
        #1;
        if (bar_on != 0 || baseline_on != 0) begin
            $display("FAIL: rendering active while video_on is low");
            errors = errors + 1;
        end

if (errors == 0)
            $display("ALL SPECTRUM RENDERER TESTS PASSED");
        else
            $display("SPECTRUM RENDERER TESTS FAILED: %0d errors", errors);

$finish;
    end

endmodule