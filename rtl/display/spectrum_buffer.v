`timescale 1ns/1ps

// Spectrum store. Changes vs. previous version (behavior preserved):
//  - no reset loop on the memory (that forced 1024 FFs + a 64:1 mux);
//    the array is zero-initialised at configuration instead, so it maps to
//    distributed RAM. frame_ready still gates the display until all 64
//    bins have been written, so initial contents are never shown.
//  - read and write live in one reset-free block (RAM inference);
//    control state (write_count, frame_ready) keeps its reset.
module spectrum_buffer #(
    parameter integer NUM_BINS = 64,
    parameter integer ADDR_WIDTH = 6
)(
    input  wire                  clk,
    input  wire                  rst,

    input  wire                  fft_valid,
    input  wire [ADDR_WIDTH-1:0] output_bin,
    input  wire [15:0]           magnitude_in,

    input  wire [ADDR_WIDTH-1:0] read_addr,
    output reg  [15:0]           magnitude_out,

    output reg                   frame_ready
);

    (* ram_style = "distributed" *) reg [15:0] bins [0:NUM_BINS-1];
    reg [ADDR_WIDTH-1:0] write_count;

    integer i;
    initial begin
        for (i = 0; i < NUM_BINS; i = i + 1)
            bins[i] = 16'd0;
    end

    // Memory: synchronous read (old data on same-address write), write on valid.
    always @(posedge clk) begin
        magnitude_out <= bins[read_addr];
        if (fft_valid)
            bins[output_bin] <= magnitude_in;
    end

    // Control.
    always @(posedge clk) begin
        if (rst) begin
            write_count <= {ADDR_WIDTH{1'b0}};
            frame_ready <= 1'b0;
        end else if (fft_valid && !frame_ready) begin
            if (write_count == NUM_BINS - 1) begin
                write_count <= {ADDR_WIDTH{1'b0}};
                frame_ready <= 1'b1;
            end else begin
                write_count <= write_count + 1'b1;
            end
        end
    end

endmodule