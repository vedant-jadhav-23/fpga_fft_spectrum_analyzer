
`timescale 1ns/1ps

module spectrum_buffer #(
    parameter integer NUM_BINS = 64,
    parameter integer ADDR_WIDTH = 6
)(
    input  wire        clk,
    input  wire        rst,

    // Incoming FFT magnitude stream
    input  wire        fft_valid,
    input  wire [15:0] magnitude_in,

    // Read port for the VGA renderer
    input  wire [ADDR_WIDTH-1:0] read_addr,
    output reg  [15:0] magnitude_out,

    // Indicates that NUM_BINS valid values have been stored
    output reg         frame_ready
);

    reg [15:0] bins [0:NUM_BINS-1];
    reg [ADDR_WIDTH-1:0] write_addr;

    integer i;

    always @(posedge clk) begin
        if (rst) begin
            write_addr <= 0;
            frame_ready <= 0;
            magnitude_out <= 0;

            for (i = 0; i < NUM_BINS; i = i + 1)
                bins[i] <= 0;
        end else begin
            // Synchronous read for simple, predictable timing
            magnitude_out <= bins[read_addr];

            if (fft_valid) begin
                bins[write_addr] <= magnitude_in;

                if (write_addr == NUM_BINS-1) begin
                    write_addr <= 0;
                    frame_ready <= 1'b1;
                end else begin
                    write_addr <= write_addr + 1'b1;
                end
            end
        end
    end

endmodule
