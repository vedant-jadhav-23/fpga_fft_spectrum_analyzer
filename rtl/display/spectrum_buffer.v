
`timescale 1ns/1ps

module spectrum_buffer #(
    parameter integer NUM_BINS = 64,
    parameter integer ADDR_WIDTH = 6
)(
    input  wire                  clk,
    input  wire                  rst,

    // FFT output stream
    input  wire                  fft_valid,
    input  wire [ADDR_WIDTH-1:0] output_bin,
    input  wire [15:0]           magnitude_in,

    // VGA read interface
    input  wire [ADDR_WIDTH-1:0] read_addr,
    output reg  [15:0]           magnitude_out,

    // Asserted after NUM_BINS valid FFT outputs
    output reg                   frame_ready
);

    reg [15:0] bins [0:NUM_BINS-1];

    reg [ADDR_WIDTH-1:0] write_count;

    integer i;

    always @(posedge clk) begin

        if (rst) begin
            write_count <= 0;
            frame_ready <= 0;
            magnitude_out <= 0;

            for (i = 0; i < NUM_BINS; i = i + 1)
                bins[i] <= 0;

        end else begin

            // Synchronous read: one clock-cycle latency.
            magnitude_out <= bins[read_addr];

            if (fft_valid) begin

                // Store magnitude at its actual FFT frequency bin.
                if (output_bin < NUM_BINS)
                    bins[output_bin] <= magnitude_in;

                // Count accepted FFT outputs.
                if (!frame_ready) begin
                    if (write_count == NUM_BINS - 1) begin
                        write_count <= 0;
                        frame_ready <= 1'b1;
                    end else begin
                        write_count <= write_count + 1'b1;
                    end
                end

            end
        end
    end

endmodule
