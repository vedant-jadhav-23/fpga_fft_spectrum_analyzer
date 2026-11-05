
`timescale 1ns/1ps

module clock_enable_gen (
    input  wire clk,
    input  wire rst,

    output reg sample_tick,
    output reg pixel_tick
);

    // 100 MHz / 8 kHz = 12,500
    localparam integer SAMPLE_DIV = 12500;

    // 100 MHz / 25 MHz = 4
    localparam integer PIXEL_DIV = 4;

    reg [13:0] sample_count;
    reg [1:0] pixel_count;

    always @(posedge clk) begin
        if (rst) begin
            sample_count <= 0;
            pixel_count  <= 0;
            sample_tick  <= 0;
            pixel_tick   <= 0;
        end else begin

            // Default: one-cycle enable pulses.
            sample_tick <= 0;
            pixel_tick  <= 0;

            // Generate 8 kHz sample enable.
            if (sample_count == SAMPLE_DIV - 1) begin
                sample_count <= 0;
                sample_tick <= 1;
            end else begin
                sample_count <= sample_count + 1'b1;
            end

            // Generate 25 MHz pixel enable.
            if (pixel_count == PIXEL_DIV - 1) begin
                pixel_count <= 0;
                pixel_tick <= 1;
            end else begin
                pixel_count <= pixel_count + 1'b1;
            end

        end
    end

endmodule
