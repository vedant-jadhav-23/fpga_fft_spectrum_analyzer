`timescale 1ns/1ps

module tb_vga_sync;

reg clk = 0;
    reg rst = 1;

wire [9:0] pixel_x;
    wire [9:0] pixel_y;
    wire hsync;
    wire vsync;
    wire video_on;

integer errors = 0;
    integer i;

vga_sync dut (
        .clk(clk),
        .rst(rst),
        .pixel_x(pixel_x),
        .pixel_y(pixel_y),
        .hsync(hsync),
        .vsync(vsync),
        .video_on(video_on)
    );

    always #5 clk = ~clk;

initial begin
        repeat (2) @(negedge clk);
        rst = 0;

// Check the first visible pixel.
        @(negedge clk);
        if (pixel_x != 0 || pixel_y != 0 || video_on != 1'b1) begin
            $display("FAIL: incorrect initial visible pixel");
            errors = errors + 1;
        end

// Advance to the end of the first visible line.
        for (i = 0; i<640; i = i + 1)
            @(negedge clk);

if (video_on !== 1'b0) begin
            $display("FAIL: video_on should be low in horizontal blanking");
            errors = errors + 1;
        end

// Reset and check reset position deterministically.
        rst = 1;
        @(negedge clk);
        rst = 0;
        @(negedge clk);

if (pixel_x != 0 || pixel_y != 0) begin
            $display("FAIL: counters did not restart at zero");
            errors = errors + 1;
        end

if (errors == 0)
            $display("ALL VGA SYNC TESTS PASSED");
        else
            $display("VGA SYNC TESTS FAILED: %0d errors", errors);

$finish;
    end

endmodule