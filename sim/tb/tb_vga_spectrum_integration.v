`timescale 1ns/1ps

// Updated for the pipelined renderer. Mirrors the top-level wiring:
// buffer read address = pixel_x/10, coordinates delayed 1 clock before the
// renderer, renderer 3 clocks, vga_color with video_on tied high.
module tb_vga_spectrum_integration;

    reg clk = 0;
    reg rst = 1;

    reg fft_valid = 0;
    reg [5:0] output_bin = 0;
    reg [15:0] magnitude_in = 0;

    reg [9:0] pixel_x = 0;
    reg [9:0] pixel_y = 200;
    reg video_on = 1;

    reg [9:0] pixel_x_d = 0;
    reg [9:0] pixel_y_d = 0;
    reg       video_on_d = 0;

    wire [5:0]  read_addr = (pixel_x < 10'd640) ? (pixel_x / 10) : 6'd63;
    wire [15:0] buffer_magnitude;
    wire frame_ready;
    wire bar_on;
    wire baseline_on;
    wire [3:0] red, green, blue;

    integer errors = 0;
    integer i;

    always #5 clk = ~clk;

    always @(posedge clk) begin
        pixel_x_d  <= pixel_x;
        pixel_y_d  <= pixel_y;
        video_on_d <= video_on;
    end

    spectrum_buffer buffer_inst (
        .clk(clk), .rst(rst),
        .fft_valid(fft_valid), .output_bin(output_bin), .magnitude_in(magnitude_in),
        .read_addr(read_addr), .magnitude_out(buffer_magnitude),
        .frame_ready(frame_ready)
    );

    spectrum_renderer renderer_inst (
        .clk(clk),
        .pixel_x(pixel_x_d), .pixel_y(pixel_y_d),
        .video_on(video_on_d && frame_ready),
        .magnitude_in(buffer_magnitude),
        .bar_on(bar_on), .baseline_on(baseline_on)
    );

    vga_color color_inst (
        .video_on(1'b1),
        .bar_on(bar_on), .baseline_on(baseline_on),
        .vga_red(red), .vga_green(green), .vga_blue(blue)
    );

    task settle;
        begin
            repeat (6) @(posedge clk);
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
            settle;
            if (bar_on !== expected_bar) begin
                $display("FAIL: %0s bar=%b expected=%b", test_name, bar_on, expected_bar);
                errors = errors + 1;
            end else
                $display("PASS: %0s", test_name);
        end
    endtask

    initial begin
        $display("Starting VGA spectrum integration tests...");

        repeat (2) @(negedge clk);
        rst = 0;

        // Bins 0 and 32 maximum, all others zero.
        for (i = 0; i < 64; i = i + 1) begin
            @(negedge clk);
            fft_valid = 1;
            output_bin = i;
            magnitude_in = (i == 0 || i == 32) ? 16'hFFFF : 16'd0;
        end
        @(negedge clk);
        fft_valid = 0;
        #1;

        if (frame_ready) $display("PASS: buffer frame ready");
        else begin $display("FAIL: buffer frame not ready"); errors = errors + 1; end

        check_bar(10'd0,   10'd200, 1'b1, "Bin 0 maximum bar");
        check_bar(10'd10,  10'd200, 1'b0, "Bin 1 zero magnitude");
        check_bar(10'd320, 10'd200, 1'b1, "Bin 32 maximum bar");
        check_bar(10'd630, 10'd200, 1'b0, "Bin 63 zero magnitude");
        check_bar(10'd8,   10'd200, 1'b0, "Horizontal gap");

        pixel_x = 10'd0; pixel_y = 10'd440;
        settle;
        if (baseline_on && red == 4'hF && green == 4'hF && blue == 4'hF)
            $display("PASS: baseline produces white");
        else begin $display("FAIL: baseline color"); errors = errors + 1; end

        pixel_x = 10'd10; pixel_y = 10'd200;
        settle;
        if (!bar_on && !baseline_on && red == 4'h0 && green == 4'h0 && blue == 4'h0)
            $display("PASS: background produces black");
        else begin $display("FAIL: background color"); errors = errors + 1; end

        video_on = 0;
        settle;
        if (red == 4'h0 && green == 4'h0 && blue == 4'h0)
            $display("PASS: disabled video produces black");
        else begin $display("FAIL: disabled video color"); errors = errors + 1; end

        if (errors == 0) $display("ALL VGA SPECTRUM INTEGRATION TESTS PASSED");
        else $display("VGA SPECTRUM INTEGRATION TESTS FAILED: %0d errors", errors);
        $finish;
    end

endmodule