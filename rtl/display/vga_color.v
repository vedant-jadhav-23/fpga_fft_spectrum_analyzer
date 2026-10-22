
`timescale 1ns/1ps

module vga_color (
    input  wire       video_on,
    input  wire       bar_on,
    input  wire       baseline_on,

    output reg [3:0]  vga_red,
    output reg [3:0]  vga_green,
    output reg [3:0]  vga_blue
);

    always @(*) begin
        // Default: black
        vga_red   = 4'h0;
        vga_green = 4'h0;
        vga_blue  = 4'h0;

        if (video_on) begin
            if (bar_on) begin
                // Green spectrum bars
                vga_red   = 4'h0;
                vga_green = 4'hF;
                vga_blue  = 4'h2;
            end else if (baseline_on) begin
                // White spectrum baseline
                vga_red   = 4'hF;
                vga_green = 4'hF;
                vga_blue  = 4'hF;
            end
        end
    end

endmodule
