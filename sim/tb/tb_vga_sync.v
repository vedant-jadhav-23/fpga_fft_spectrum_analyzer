
`timescale 1ns/1ps

module tb_vga_sync;

    reg clk = 0;
    reg rst = 1;
    reg pixel_tick = 0;

    wire hsync;
    wire vsync;
    wire video_on;
    wire [9:0] pixel_x;
    wire [9:0] pixel_y;

    integer errors = 0;
    integer i;

    vga_sync dut (
        .clk(clk),
        .rst(rst),
        .pixel_tick(pixel_tick),
        .hsync(hsync),
        .vsync(vsync),
        .video_on(video_on),
        .pixel_x(pixel_x),
        .pixel_y(pixel_y)
    );

    always #5 clk = ~clk;

    // Generate one pixel-enable pulse.
    task advance_pixel;
        begin
            @(negedge clk);
            pixel_tick = 1'b1;
            @(negedge clk);
            pixel_tick = 1'b0;
            #1;
        end
    endtask

    // Advance a specified number of pixels.
    task advance_pixels;
        input integer count;
        integer k;
        begin
            for (k = 0; k < count; k = k + 1)
                advance_pixel;
        end
    endtask

    initial begin
        $display("Starting VGA sync tests...");

        // Reset.
        repeat (2) @(negedge clk);
        #1;

        if (pixel_x == 0 && pixel_y == 0 && video_on)
            $display("PASS: reset and initial visible pixel");
        else begin
            $display("FAIL: reset state");
            errors = errors + 1;
        end

        rst = 0;

        // No pixel enable: counters must hold.
        repeat (5) @(negedge clk);
        #1;

        if (pixel_x == 0 && pixel_y == 0)
            $display("PASS: counters hold without pixel_tick");
        else begin
            $display("FAIL: counters changed without pixel_tick");
            errors = errors + 1;
        end

        // First pixel.
        advance_pixel;

        if (pixel_x == 1 && pixel_y == 0)
            $display("PASS: horizontal counter increments");
        else begin
            $display("FAIL: horizontal increment");
            errors = errors + 1;
        end

        // End of first line.
        advance_pixels(798);

        if (pixel_x == 799 && pixel_y == 0)
            $display("PASS: horizontal counter reaches 799");
        else begin
            $display("FAIL: horizontal end position");
            errors = errors + 1;
        end

        // Horizontal wrap.
        advance_pixel;

        if (pixel_x == 0 && pixel_y == 1)
            $display("PASS: horizontal wrap increments vertical counter");
        else begin
            $display("FAIL: horizontal wrap");
            errors = errors + 1;
        end

        // Return to start of line 0.
        rst = 1;
        @(negedge clk);
        #1;
        rst = 0;

        // Check last visible horizontal pixel.
        advance_pixels(639);

        if (pixel_x == 639 && video_on)
            $display("PASS: last visible horizontal pixel");
        else begin
            $display("FAIL: last visible horizontal pixel");
            errors = errors + 1;
        end

        // First horizontal blanking pixel.
        advance_pixel;

        if (pixel_x == 640 && !video_on)
            $display("PASS: horizontal blanking starts at 640");
        else begin
            $display("FAIL: horizontal blanking boundary");
            errors = errors + 1;
        end

        // Horizontal sync starts at 656.
        advance_pixels(16);

        if (!hsync)
            $display("PASS: horizontal sync asserted at 656");
        else begin
            $display("FAIL: horizontal sync start");
            errors = errors + 1;
        end

        // Horizontal sync ends at 752.
        advance_pixels(96);

        if (hsync)
            $display("PASS: horizontal sync deasserted at 752");
        else begin
            $display("FAIL: horizontal sync end");
            errors = errors + 1;
        end

        // Reset and test vertical boundaries.
        rst = 1;
        @(negedge clk);
        #1;
        rst = 0;

        // Advance to the first pixel of line 479.
        advance_pixels(479 * 800);

        if (pixel_x == 0 && pixel_y == 479 && video_on)
            $display("PASS: last visible line");
        else begin
            $display("FAIL: last visible line");
            errors = errors + 1;
        end

        // Line 480 is vertical blanking.
        advance_pixels(800);

        if (pixel_x == 0 && pixel_y == 480 && !video_on)
            $display("PASS: vertical blanking starts at line 480");
        else begin
            $display("FAIL: vertical blanking boundary");
            errors = errors + 1;
        end

        // Vertical sync starts at line 490.
        advance_pixels(10 * 800);

        if (pixel_y == 490 && !vsync)
            $display("PASS: vertical sync asserted at line 490");
        else begin
            $display("FAIL: vertical sync start");
            errors = errors + 1;
        end

        // Vertical sync ends at line 492.
        advance_pixels(2 * 800);

        if (pixel_y == 492 && vsync)
            $display("PASS: vertical sync deasserted at line 492");
        else begin
            $display("FAIL: vertical sync end");
            errors = errors + 1;
        end

        // End of complete frame.
        advance_pixels((525 - 492) * 800);

        if (pixel_x == 0 && pixel_y == 0)
            $display("PASS: complete frame wraparound");
        else begin
            $display("FAIL: frame wraparound");
            errors = errors + 1;
        end

        if (errors == 0)
            $display("ALL VGA SYNC TESTS PASSED");
        else
            $display("VGA SYNC TESTS FAILED: %0d errors", errors);

        $finish;
    end

endmodule
