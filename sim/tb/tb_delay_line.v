
`timescale 1ns/1ps

module tb_delay_line;

    reg clk = 0;
    reg rst = 1;
    reg en = 1;
    reg [7:0] din = 0;
    wire [7:0] dout;

    delay_line #(
        .WIDTH(8),
        .DEPTH(4)
    ) dut (
        .clk(clk),
        .rst(rst),
        .en(en),
        .din(din),
        .dout(dout)
    );

    always #5 clk = ~clk;

    task tick;
        begin
            @(posedge clk);
            #1;
        end
    endtask

    initial begin
        // Reset
        tick();
        rst = 0;

        // Fill the four-register delay line.
        din = 8'd10; tick();
        din = 8'd20; tick();
        din = 8'd30; tick();
        din = 8'd40; tick();

        if (dout !== 8'd10) begin
            $display("FAIL: expected 10, got %0d", dout);
            $finish;
        end

        // The oldest sample should now be 20.
        din = 8'd50; tick();

        if (dout !== 8'd20) begin
            $display("FAIL: expected 20, got %0d", dout);
            $finish;
        end

        // Disable shifting; output should hold.
        en = 0;
        din = 8'd99;
        tick();

        if (dout !== 8'd20) begin
            $display("FAIL: output changed while disabled");
            $finish;
        end

        $display("PASS: delay_line tests completed");
        $finish;
    end

endmodule
