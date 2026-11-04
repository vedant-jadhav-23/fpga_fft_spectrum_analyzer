//<CodeBlock language="verilog" editable>
`timescale 1ns / 1ps
module tb_tone_generator;
reg clk = 1'b0;
    reg rst = 1'b1;
    reg sample_tick = 1'b0;
    reg [5:0] tone_bin = 6'd16;
wire signed [15:0] sample_out;
    wire sample_valid;
integer errors = 0;
    integer i;
tone_generator dut (
        .clk(clk),
        .rst(rst),
        .sample_tick(sample_tick),
        .tone_bin(tone_bin),
        .sample_out(sample_out),
        .sample_valid(sample_valid)
    );
    always #5 clk = ~clk;
task request_sample;
        input signed [15:0] expected;
        begin
            @(negedge clk);
            sample_tick = 1'b1;
@(posedge clk);
            #1;
            if (sample_valid !== 1'b1) begin
                $display("FAIL: sample_valid was not asserted");
                errors = errors + 1;
            end
if (sample_out !== expected) begin
                $display("FAIL: expected %0d, got %0d",
                         expected, sample_out);
                errors = errors + 1;
            end else begin
                $display("PASS: sample = %0d", sample_out);
            end
@(negedge clk);
            sample_tick = 1'b0;
@(posedge clk);
            #1;
            if (sample_valid !== 1'b0) begin
                $display("FAIL: valid did not return low");
                errors = errors + 1;
            end
        end
    endtask
initial begin
        // Reset.
        repeat (2) @(posedge clk);
        #1;
        if (sample_out !== 16'sd0 || sample_valid !== 1'b0) begin
            $display("FAIL: reset outputs");
            errors = errors + 1;
        end
@(negedge clk);
        rst = 1'b0;
// Bin 16 advances by one quarter-cycle each sample:
        // phase indices 0, 16, 32, 48, then 0.
        request_sample(16'sd0);
        request_sample(16'sd32767);
        request_sample(16'sd0);
        request_sample(-16'sd32768);
        request_sample(16'sd0);
// Bin 8: indices 0, 8, 16.
        @(negedge clk);
        rst = 1'b1;
        @(negedge clk);
        rst = 1'b0;
        tone_bin = 6'd8;
request_sample(16'sd0);
        request_sample(16'sd23170);
        request_sample(16'sd32767);
if (errors == 0)
            $display("ALL TONE GENERATOR TESTS PASSED");
        else
            $display("TONE GENERATOR TESTS FAILED: %0d errors", errors);
$finish;
    end
endmodule