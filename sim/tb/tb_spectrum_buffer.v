
`timescale 1ns/1ps

module tb_spectrum_buffer;

    reg clk = 0;
    reg rst = 1;

    reg fft_valid = 0;
    reg [5:0] output_bin = 0;
    reg [15:0] magnitude_in = 0;

    reg [5:0] read_addr = 0;
    wire [15:0] magnitude_out;
    wire frame_ready;

    integer errors = 0;
    integer i;

    reg [15:0] expected [0:63];

    spectrum_buffer dut (
        .clk(clk),
        .rst(rst),
        .fft_valid(fft_valid),
        .output_bin(output_bin),
        .magnitude_in(magnitude_in),
        .read_addr(read_addr),
        .magnitude_out(magnitude_out),
        .frame_ready(frame_ready)
    );

    always #5 clk = ~clk;

    initial begin
        $display("Starting spectrum buffer readback tests...");

        // Initialize expected values.
        for (i = 0; i < 64; i = i + 1)
            expected[i] = 16'd1000 + (i * 16'd100);

        // Reset.
        repeat (2) @(negedge clk);
        rst = 0;

        // Write all 64 bins in reverse order.
        for (i = 63; i >= 0; i = i - 1) begin
            @(negedge clk);
            fft_valid = 1;
            output_bin = i;
            magnitude_in = expected[i];
        end

        @(negedge clk);
        fft_valid = 0;

        #1;

        if (frame_ready)
            $display("PASS: frame_ready asserted after 64 writes");
        else begin
            $display("FAIL: frame_ready not asserted");
            errors = errors + 1;
        end

        // Read all 64 bins.
        for (i = 0; i < 64; i = i + 1) begin
            @(negedge clk);
            read_addr = i;

            @(posedge clk);
            #1;

            if (magnitude_out !== expected[i]) begin
                $display("FAIL: bin=%0d expected=%0d actual=%0d",
                         i, expected[i], magnitude_out);
                errors = errors + 1;
            end
        end

        if (errors == 0)
            $display("ALL SPECTRUM BUFFER READBACK TESTS PASSED");
        else
            $display("SPECTRUM BUFFER TESTS FAILED: %0d errors", errors);

        $finish;
    end

endmodule
