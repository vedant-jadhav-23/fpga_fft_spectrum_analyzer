`timescale 1ns/1ps

module tb_sdf_stage;
    localparam integer INPUT_CYCLES = 128;
    localparam integer EXPECTED_OUTPUTS = 92;

    reg clk = 1'b0;
    reg rst = 1'b1;
    reg signed [15:0] din_r = 0;
    reg signed [15:0] din_i = 0;
    reg din_valid = 1'b0;
    wire signed [15:0] dout_r;
    wire signed [15:0] dout_i;
    wire dout_valid;

    reg [32:0] input_vec [0:INPUT_CYCLES-1];
    reg [31:0] expected_vec [0:EXPECTED_OUTPUTS-1];

    integer i;
    integer output_count = 0;

    always #5 clk = ~clk;

    sdf_stage #(.N_STAGE(4), .TW_STEP(8)) dut (
        .clk(clk), .rst(rst),
        .din_r(din_r), .din_i(din_i), .din_valid(din_valid),
        .dout_r(dout_r), .dout_i(dout_i), .dout_valid(dout_valid)
    );

    // Sample after nonblocking assignments have updated the DUT outputs.
    always @(posedge clk) begin
        #1;
        if (!rst && dout_valid) begin
            if (output_count >= EXPECTED_OUTPUTS) begin
                $display("FAIL: stage emitted too many outputs");
                $fatal(1);
            end
            if ({dout_r, dout_i} !== expected_vec[output_count]) begin
                $display("FAIL stage output %0d: got (%0d,%0d), expected (%0d,%0d)",
                    output_count, $signed(dout_r), $signed(dout_i),
                    $signed(expected_vec[output_count][31:16]),
                    $signed(expected_vec[output_count][15:0]));
                $fatal(1);
            end
            output_count = output_count + 1;
        end
    end

    initial begin
$readmemh("D:/dcd_project/fpga_fft_spectrum_analyzer-1/vectors/tb_sdf_stage_input.hex", input_vec);
$readmemh("D:/dcd_project/fpga_fft_spectrum_analyzer-1/vectors/tb_sdf_stage_expected.hex", expected_vec);

        repeat (3) @(negedge clk);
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

        repeat (3) @(posedge clk);
        #2;
        if (output_count != EXPECTED_OUTPUTS) begin
            $display("FAIL: expected %0d stage outputs, observed %0d",
                     EXPECTED_OUTPUTS, output_count);
            $fatal(1);
        end

        $display("PASS: sdf_stage matched all %0d Python-reference outputs, including valid gaps.",
                 output_count);
        $finish;
    end
endmodule
