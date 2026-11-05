`timescale 1ns/1ps

// Updated for the pipelined renderer: has a clk port, no bin_addr output,
// and 3 clocks of latency. Each check holds inputs for 5 clocks.
module tb_spectrum_renderer;

    reg clk = 0;
    reg [9:0] pixel_x;
    reg [9:0] pixel_y;
    reg video_on;
    reg [15:0] magnitude_in;

    wire bar_on;
    wire baseline_on;

    integer errors;

    always #5 clk = ~clk;

    spectrum_renderer dut (
        .clk(clk),
        .pixel_x(pixel_x),
        .pixel_y(pixel_y),
        .video_on(video_on),
        .magnitude_in(magnitude_in),
        .bar_on(bar_on),
        .baseline_on(baseline_on)
    );

    task apply;
        input [9:0] x;
        input [9:0] y;
        input [15:0] mag;
        begin
            pixel_x = x; pixel_y = y; magnitude_in = mag;
            repeat (5) @(posedge clk);
            #1;
        end
    endtask

    initial begin
        errors = 0;
        pixel_x = 0; pixel_y = 0; video_on = 1; magnitude_in = 0;

        $display("==================================");
        $display("SPECTRUM RENDERER BAR TEST");
        $display("==================================");

        // Height = floor(16385*400/65535) = 100, top at y=340.
        apply(10'd50, 10'd400, 16'd16385);
        if (bar_on) $display("PASS: Pixel inside bar");
        else begin $display("FAIL: Pixel inside bar not detected"); errors = errors + 1; end

        apply(10'd50, 10'd300, 16'd16385);
        if (!bar_on) $display("PASS: Pixel above bar is off");
        else begin $display("FAIL: Pixel above bar is on"); errors = errors + 1; end

        apply(10'd58, 10'd400, 16'd16385);
        if (!bar_on) $display("PASS: Horizontal gap");
        else begin $display("FAIL: Horizontal gap is on"); errors = errors + 1; end

        apply(10'd50, 10'd400, 16'd0);
        if (!bar_on) $display("PASS: Zero magnitude produces no bar");
        else begin $display("FAIL: Zero magnitude produced a bar"); errors = errors + 1; end

        apply(10'd50, 10'd440, 16'd16385);
        if (baseline_on) $display("PASS: Baseline detected");
        else begin $display("FAIL: Baseline not detected"); errors = errors + 1; end

        // Maximum magnitude: height 400, top at y=40.
        apply(10'd0, 10'd40, 16'hFFFF);
        if (bar_on) $display("PASS: Max bar top row");
        else begin $display("FAIL: Max bar top row"); errors = errors + 1; end
        apply(10'd0, 10'd39, 16'hFFFF);
        if (!bar_on) $display("PASS: Row above max bar is off");
        else begin $display("FAIL: Row above max bar is on"); errors = errors + 1; end

        // video_on low suppresses everything.
        video_on = 0;
        apply(10'd50, 10'd440, 16'd16385);
        if (!baseline_on && !bar_on) $display("PASS: video_on low blanks output");
        else begin $display("FAIL: output active with video_on low"); errors = errors + 1; end

        $display("----------------------------------");
        if (errors == 0) $display("ALL SPECTRUM RENDERER TESTS PASSED");
        else $display("SPECTRUM RENDERER TESTS FAILED: %0d errors", errors);
        $display("----------------------------------");
        $finish;
    end

endmodule