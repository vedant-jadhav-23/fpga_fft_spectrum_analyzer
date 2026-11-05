`timescale 1ns/1ps

module tb_fft64_core;
    localparam integer INPUT_CYCLES = 422;
    localparam integer EXPECTED_OUTPUTS = 321;

    reg clk = 1'b0;
    reg rst = 1'b1;
    reg signed [15:0] din_r = 0;
    reg signed [15:0] din_i = 0;
    reg din_valid = 1'b0;

    wire signed [15:0] dout_r;
    wire signed [15:0] dout_i;
    wire dout_valid;
    wire [5:0] output_bin;

    reg [32:0] input_vec [0:INPUT_CYCLES-1];
    reg [37:0] expected_vec [0:EXPECTED_OUTPUTS-1];

    integer i;
    integer output_count = 0;

    always #5 clk = ~clk;

    fft64_core dut (
        .clk(clk), .rst(rst),
        .din_r(din_r), .din_i(din_i), .din_valid(din_valid),
        .dout_r(dout_r), .dout_i(dout_i), .dout_valid(dout_valid),
        .output_bin(output_bin)
    );

    // Compare every valid output against the bit-accurate Python model.
    // Packed expected word: {natural_bin[5:0], real[15:0], imag[15:0]}.
    always @(posedge clk) begin
        #1;
        if (!rst && dout_valid) begin
            if (output_count >= EXPECTED_OUTPUTS) begin
                $display("FAIL: core emitted more than %0d outputs", EXPECTED_OUTPUTS);
                $fatal(1);
            end
            if ({output_bin, dout_r, dout_i} !== expected_vec[output_count]) begin
                $display("FAIL core output %0d: bin=%0d value=(%0d,%0d); expected bin=%0d value=(%0d,%0d)",
                    output_count, output_bin, $signed(dout_r), $signed(dout_i),
                    expected_vec[output_count][37:32],
                    $signed(expected_vec[output_count][31:16]),
                    $signed(expected_vec[output_count][15:0]));
                $fatal(1);
            end
            output_count = output_count + 1;
        end
    end

    initial begin
     //   $readmemh("vectors/tb_fft64_core_input.hex", input_vec);
   //     $readmemh("vectors/tb_fft64_core_expected.hex", expected_vec);
$readmemh("D:/dcd_project/fpga_fft_spectrum_analyzer-1/vectors/tb_fft64_core_input.hex", input_vec);
$readmemh("D:/dcd_project/fpga_fft_spectrum_analyzer-1/vectors/tb_fft64_core_expected.hex", expected_vec);
        repeat (4) @(negedge clk);
        rst = 1'b0;

        for (i = 0; i < INPUT_CYCLES; i = i + 1) begin
            @(negedge clk);
            din_valid = input_vec[i][32];
            din_r = $signed(input_vec[i][31:16]);
            din_i = $signed(input_vec[i][15:0]);
        end

        @(negedge clk);
        din_valid = 1'b0;
        din_r = 16'sd0;
        din_i = 16'sd0;

        // Drain the six-stage pipeline plus the registered core output.
        repeat (20) @(posedge clk);
        #2;
        if (output_count != EXPECTED_OUTPUTS) begin
            $display("FAIL: expected %0d core outputs, observed %0d",
                     EXPECTED_OUTPUTS, output_count);
            $fatal(1);
        end

        $display("PASS: fft64_core matched all %0d Python-reference outputs.",
                 output_count);
        $display("Coverage: zero, impulse, bin-5 tone, two-tone input, complex stress and alternating-sign frames, valid gaps, and bin ordering.");
        $finish;
    end
endmodule
