
`timescale 1ns/1ps

module spectrum_renderer #(
    parameter integer NUM_BINS = 64,
    parameter integer SCREEN_WIDTH = 640,
    parameter integer SCREEN_HEIGHT = 480,
    parameter integer BASELINE_Y = 440,
    parameter integer MAX_BAR_HEIGHT = 400,
    parameter integer BAR_WIDTH = 8
)(
    input  wire [9:0]  pixel_x,
    input  wire [9:0]  pixel_y,
    input  wire        video_on,

    // Magnitude of the bin selected for the current pixel
    input  wire [15:0] magnitude_in,

    output reg  [5:0]  bin_addr,
    output reg         bar_on,
    output reg         baseline_on
);

    localparam integer PIXELS_PER_BIN = SCREEN_WIDTH / NUM_BINS;

    reg [15:0] scaled_height;

    always @(*) begin
        bin_addr = pixel_x / PIXELS_PER_BIN;
        bar_on = 1'b0;
        baseline_on = 1'b0;
        scaled_height = 0;

        // Scale 16-bit magnitude to the display height.
        // This maps 0..65535 to 0..MAX_BAR_HEIGHT.
        scaled_height =
            (magnitude_in * MAX_BAR_HEIGHT) / 65535;

        if (video_on) begin
            if ((pixel_y == BASELINE_Y) &&
                (pixel_x < SCREEN_WIDTH))
                baseline_on = 1'b1;

            if ((pixel_x < SCREEN_WIDTH) &&
                (pixel_y < BASELINE_Y) &&
                ((pixel_x % PIXELS_PER_BIN) < BAR_WIDTH) &&
                (pixel_y >= BASELINE_Y - scaled_height) &&
                (scaled_height != 0))
                bar_on = 1'b1;
        end
    end

endmodule
