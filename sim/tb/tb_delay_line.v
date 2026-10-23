`timescale 1ns/1ps

module tb_delay_line;
    reg clk = 1'b0;
    reg rst = 1'b1;
    reg en = 1'b1;
    reg [7:0] din = 0;
    wire [7:0] dout;

    always #5 clk = ~clk;

    delay_line #(.WIDTH(8), .DEPTH(4)) dut (
        .clk(clk), .rst(rst), .en(en), .din(din), .dout(dout)
    );

    task step;
        input rst_value;
        input en_value;
        input [7:0] data_value;
        input check_value;
        input [7:0] expected_value;
        begin
            @(negedge clk);
            rst = rst_value;
            en = en_value;
            din = data_value;
            @(posedge clk);
            #1;
            if (check_value && dout !== expected_value) begin
                $display("FAIL delay_line: en=%b din=%0d got=%0d expected=%0d",
                         en_value, data_value, dout, expected_value);
                $fatal(1);
            end
        end
    endtask

    initial begin
        // Synchronous reset clears every delay element.
        step(1'b1, 1'b1, 8'd99, 1'b1, 8'd0);
        step(1'b0, 1'b1, 8'd10, 1'b0, 8'd0);
        step(1'b0, 1'b1, 8'd20, 1'b0, 8'd0);
        step(1'b0, 1'b1, 8'd30, 1'b0, 8'd0);
        step(1'b0, 1'b1, 8'd40, 1'b1, 8'd10);
        step(1'b0, 1'b1, 8'd50, 1'b1, 8'd20);

        // An enable-low cycle must preserve the delay state and output.
        step(1'b0, 1'b0, 8'd99, 1'b1, 8'd20);
        step(1'b0, 1'b1, 8'd60, 1'b1, 8'd30);

        // Reset again after activity.
        step(1'b1, 1'b0, 8'd77, 1'b1, 8'd0);
        step(1'b0, 1'b1, 8'd1, 1'b0, 8'd0);
        step(1'b0, 1'b1, 8'd2, 1'b0, 8'd0);
        step(1'b0, 1'b1, 8'd3, 1'b0, 8'd0);
        step(1'b0, 1'b1, 8'd4, 1'b1, 8'd1);

        $display("PASS: delay_line reset, depth, ordering, and enable hold tests.");
        $finish;
    end
endmodule
