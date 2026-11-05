`timescale 1ns/1ps

// NEW. delay_line with USE_RESET=0: correct depth, ordering and enable hold.
// No reset-clearing is expected; output is checked only after the line is full.
module tb_delay_line_noreset;
    reg clk = 1'b0;
    reg rst = 1'b0;
    reg en = 1'b0;
    reg [7:0] din = 0;
    wire [7:0] dout;

    always #5 clk = ~clk;

    delay_line #(.WIDTH(8), .DEPTH(4), .USE_RESET(0)) dut (
        .clk(clk), .rst(rst), .en(en), .din(din), .dout(dout)
    );

    task step;
        input en_value;
        input [7:0] data_value;
        input check_value;
        input [7:0] expected_value;
        begin
            @(negedge clk);
            en = en_value;
            din = data_value;
            @(posedge clk);
            #1;
            if (check_value && dout !== expected_value) begin
                $display("FAIL delay_line_noreset: en=%b din=%0d got=%0d expected=%0d",
                         en_value, data_value, dout, expected_value);
                $fatal(1);
            end
        end
    endtask

    initial begin
        step(1'b1, 8'd10, 1'b0, 8'd0);
        step(1'b1, 8'd20, 1'b0, 8'd0);
        step(1'b1, 8'd30, 1'b0, 8'd0);
        step(1'b1, 8'd40, 1'b1, 8'd10);
        step(1'b1, 8'd50, 1'b1, 8'd20);
        // Enable low holds state and output; rst is ignored in this mode.
        step(1'b0, 8'd99, 1'b1, 8'd20);
        step(1'b0, 8'd98, 1'b1, 8'd20);
        step(1'b1, 8'd60, 1'b1, 8'd30);
        step(1'b1, 8'd70, 1'b1, 8'd40);
        $display("PASS: delay_line USE_RESET=0 depth, ordering and enable hold.");
        $finish;
    end
endmodule