`timescale 1ns/1ps

// Pipelined spectrum renderer (3 clocks latency, all outputs registered).
// Logic is identical to the old combinational version:
//   height = floor(mag * MAX_BAR_HEIGHT / 65535)
// computed exactly as  t = n+1;  (t + (t>>16)) >> 16   (checked for all
// 65536 magnitudes at MAX_BAR_HEIGHT=400). Divide-by-65535 is no longer a
// divider, and y >= BASELINE-height is done as y+height >= BASELINE.
//   A: n = mag*MAX_BAR_HEIGHT, column flags, coordinate/video_on pass-through
//   B: height
//   C: bar_on / baseline_on
module spectrum_renderer #(
    parameter integer NUM_BINS = 64,
    parameter integer SCREEN_WIDTH = 640,
    parameter integer SCREEN_HEIGHT = 480,
    parameter integer BASELINE_Y = 440,
    parameter integer MAX_BAR_HEIGHT = 400,
    parameter integer BAR_WIDTH = 8
)(
    input  wire        clk,
    input  wire [9:0]  pixel_x,
    input  wire [9:0]  pixel_y,
    input  wire        video_on,
    input  wire [15:0] magnitude_in,

    output reg         bar_on,
    output reg         baseline_on
);

    localparam integer PIXELS_PER_BIN = SCREEN_WIDTH / NUM_BINS;

    // Stage A
    reg [31:0] a_n;
    reg        a_von, a_col, a_base;
    reg [9:0]  a_y;

    always @(posedge clk) begin
        a_n    <= {16'd0, magnitude_in} * MAX_BAR_HEIGHT;
        a_von  <= video_on;
        a_col  <= (pixel_x < SCREEN_WIDTH) &&
                  ((pixel_x % PIXELS_PER_BIN) < BAR_WIDTH);
        a_base <= (pixel_y == BASELINE_Y) && (pixel_x < SCREEN_WIDTH);
        a_y    <= pixel_y;
    end

    // Stage B
    wire [31:0] a_t = a_n + 32'd1;
    reg [15:0] b_h;
    reg        b_von, b_col, b_base;
    reg [9:0]  b_y;

    always @(posedge clk) begin
        b_h    <= (a_t + (a_t >> 16)) >> 16;
        b_von  <= a_von;
        b_col  <= a_col;
        b_base <= a_base;
        b_y    <= a_y;
    end

    // Stage C
    wire [16:0] y_plus_h = {7'd0, b_y} + {1'b0, b_h};

    always @(posedge clk) begin
        baseline_on <= b_von && b_base;
        bar_on      <= b_von && b_col &&
                       (b_y < BASELINE_Y) &&
                       (y_plus_h >= BASELINE_Y) &&
                       (b_h != 16'd0);
    end

endmodule