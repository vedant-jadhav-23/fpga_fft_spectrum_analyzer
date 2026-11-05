
`timescale 1ns / 1ps

module tb_reset_sync;

    reg clk;
    reg arst;
    wire srst;

    integer errors;

    reset_sync uut (
        .clk(clk),
        .arst(arst),
        .srst(srst)
    );

    // 100 MHz clock: 10 ns period.
    always #5 clk = ~clk;

    initial begin
        clk = 1'b0;
        arst = 1'b0;
        errors = 0;

        // ---------------------------------
        // Test 1: Asynchronous reset assert
        // ---------------------------------
        #2;
        arst = 1'b1;
        #1;

        if (srst !== 1'b1) begin
            $display("FAIL: asynchronous reset assertion");
            errors = errors + 1;
        end
        else begin
            $display("PASS: asynchronous reset assertion");
        end

        // ---------------------------------
        // Test 2: Release reset between edges
        // ---------------------------------
        @(negedge clk);
        arst = 1'b0;
        #1;

        if (srst !== 1'b1) begin
            $display("FAIL: reset released too early");
            errors = errors + 1;
        end
        else begin
            $display("PASS: reset remains asserted after release");
        end

        // ---------------------------------
        // Test 3: First rising edge
        // ---------------------------------
        @(posedge clk);
        #1;

        if (srst !== 1'b1) begin
            $display("FAIL: reset released after one clock");
            errors = errors + 1;
        end
        else begin
            $display("PASS: reset remains asserted after first clock");
        end

        // ---------------------------------
        // Test 4: Second rising edge
        // ---------------------------------
        @(posedge clk);
        #1;

        if (srst !== 1'b0) begin
            $display("FAIL: reset did not release after second clock");
            errors = errors + 1;
        end
        else begin
            $display("PASS: reset released after second clock");
        end

        // ---------------------------------
        // Test 5: Assert reset again
        // ---------------------------------
        @(negedge clk);
        arst = 1'b1;
        #1;

        if (srst !== 1'b1) begin
            $display("FAIL: second asynchronous reset assertion");
            errors = errors + 1;
        end
        else begin
            $display("PASS: second asynchronous reset assertion");
        end

        // ---------------------------------
        // Final result
        // ---------------------------------
        if (errors == 0)
            $display("ALL RESET SYNCHRONIZER TESTS PASSED");
        else
            $display("RESET SYNCHRONIZER TESTS FAILED: %0d errors", errors);

        $finish;
    end

endmodule
