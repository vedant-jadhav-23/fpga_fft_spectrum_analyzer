`timescale 1ns/1ps

module tb_spectrum_buffer;

reg clk = 0;
    reg rst = 1;
    reg fft_valid = 0;
    reg [15:0] magnitude_in = 0;
    reg [5:0] read_addr = 0;

wire [15:0] magnitude_out;
    wire frame_ready;

integer i;
    integer errors = 0;

spectrum_buffer dut (
        .clk(clk),
        .rst(rst),
        .fft_valid(fft_valid),
        .magnitude_in(magnitude_in),
        .read_addr(read_addr),
        .magnitude_out(magnitude_out),
        .frame_ready(frame_ready)
    );

    always #5 clk = ~clk;

initial begin
        repeat (2) @(negedge clk);
        rst = 0;

// Write all 64 locations with values 100 through 163.
        for (i = 0; i<64; i = i + 1) begin
            @(negedge clk);
            fft_valid = 1;
            magnitude_in = i + 100;
        end

@(negedge clk);
        fft_valid = 0;

if (frame_ready !== 1'b1) begin
            $display("FAIL: frame_ready did not assert");
            errors = errors + 1;
        end

// Read back all stored bins.
        for (i = 0; i<64; i = i + 1) begin
            @(negedge clk);
            read_addr = i;
            @(negedge clk);

if (magnitude_out !== i + 100) begin
                $display("FAIL: bin %0d got %0d expected %0d",
                         i, magnitude_out, i + 100);
                errors = errors + 1;
            end
        end

if (errors == 0)
            $display("ALL SPECTRUM BUFFER TESTS PASSED");
        else
            $display("SPECTRUM BUFFER TESTS FAILED: %0d errors", errors);

$finish;
    end

endmodule