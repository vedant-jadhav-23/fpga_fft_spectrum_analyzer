
`timescale 1ns/1ps

module sample_controller (
    input  wire clk,
    input  wire rst,

    input  wire signed [15:0] sample_in,
    input  wire               sample_valid_in,

    output reg signed [15:0] sample_out,
    output reg                sample_valid_out,
    output reg                frame_start_out,
    output reg                frame_done_out
);

    reg [5:0] sample_count;

    always @(posedge clk) begin
        if (rst) begin
            sample_count     <= 6'd0;
            sample_out      <= 16'sd0;
            sample_valid_out <= 1'b0;
            frame_start_out  <= 1'b0;
            frame_done_out   <= 1'b0;
        end else begin
            // Default to one-cycle pulses.
            sample_valid_out <= 1'b0;
            frame_start_out  <= 1'b0;
            frame_done_out   <= 1'b0;

            // Count accepted samples, not clock cycles.
            if (sample_valid_in) begin
                sample_out       <= sample_in;
                sample_valid_out <= 1'b1;

                // First accepted sample of each 64-sample frame.
                if (sample_count == 6'd0)
                    frame_start_out <= 1'b1;

                // 64th accepted sample completes the frame.
                if (sample_count == 6'd63) begin
                    frame_done_out <= 1'b1;
                    sample_count   <= 6'd0;
                end else begin
                    sample_count <= sample_count + 1'b1;
                end
            end
        end
    end

endmodule

