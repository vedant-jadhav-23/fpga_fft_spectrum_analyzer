`timescale 1ns/1ps

module tb_vga_color;

    reg video_on;
    reg bar_on;
    reg baseline_on;

    wire [3:0] vga_red;
    wire [3:0] vga_green;
    wire [3:0] vga_blue;

    integer errors = 0;

    vga_color dut (
        .video_on(video_on),
        .bar_on(bar_on),
        .baseline_on(baseline_on),
        .vga_red(vga_red),
        .vga_green(vga_green),
        .vga_blue(vga_blue)
    );

    task check_color;
        input v;
        input b;
        input base;
        input [3:0] er;
        input [3:0] eg;
        input [3:0] eb;
        begin
            video_on = v;
            bar_on = b;
            baseline_on = base;
            #1;

            if ({vga_red, vga_green, vga_blue} !== {er, eg, eb}) begin
                $display("FAIL: video=%b bar=%b baseline=%b RGB=%h%h%h Expected=%h%h%h",
                         v, b, base,
                         vga_red, vga_green, vga_blue,
                         er, eg, eb);
                errors = errors + 1;
            end
            else begin
                $display("PASS: video=%b bar=%b baseline=%b RGB=%h%h%h",
                         v, b, base, vga_red, vga_green, vga_blue);
            end
        end
    endtask

    initial begin
        check_color(0, 0, 0, 0, 0, 0);
        check_color(1, 0, 0, 0, 0, 0);
        check_color(1, 1, 0, 0, 15, 2);
        check_color(1, 0, 1, 15, 15, 15);

        // Bars take priority if both are asserted.
        check_color(1, 1, 1, 0, 15, 2);

        if (errors == 0)
            $display("ALL VGA COLOR TESTS PASSED");
        else
            $display("VGA COLOR TESTS FAILED: %0d errors", errors);

        $finish;
    end

endmodule