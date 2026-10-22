
`timescale 1ns/1ps

module tb_sdf_stage;

    reg clk = 0;
    reg rst = 1;
    reg signed [15:0] din_r = 0;
    reg signed [15:0] din_i = 0;
    reg din_valid = 0;

    wire signed [15:0] dout_r;
    wire signed [15:0] dout_i;
    wire dout_valid;

    integer i;
    integer valid_count = 0;

    always #5 clk = ~clk;

    sdf_stage #(
        .N_STAGE(4),
        .TW_STEP(8)
    ) dut (
        .clk(clk),
        .rst(rst),
        .din_r(din_r),
        .din_i(din_i),
        .din_valid(din_valid),
        .dout_r(dout_r),
        .dout_i(dout_i),
        .dout_valid(dout_valid)
    );

    always @(posedge clk) begin
        if (!rst && dout_valid) begin
            valid_count = valid_count + 1;
            $display("OUT: real=%0d imag=%0d",
                     $signed(dout_r), $signed(dout_i));
        end
    end

    initial begin
        $dumpfile("build/tb_sdf_stage.vcd");
        $dumpvars(0, tb_sdf_stage);

        repeat (3) @(negedge clk);
        rst = 0;

        // Send 20 valid samples.
        for (i = 0; i < 20; i = i + 1) begin
            @(negedge clk);
            din_valid = 1;
            din_r = i * 100;
            din_i = 0;
        end

        @(negedge clk);
        din_valid = 0;
        din_r = 0;
        din_i = 0;

        repeat (3) @(negedge clk);

        // Four initial samples are needed to prime the stage.
        // For 20 accepted inputs, expected valid outputs = 16.
        if (valid_count != 16) begin
            $display("FAIL: expected 16 valid outputs, got %0d",
                     valid_count);
            $finish;
        end

        $display("PASS: stage startup and valid count");
        $finish;
    end

endmodule
