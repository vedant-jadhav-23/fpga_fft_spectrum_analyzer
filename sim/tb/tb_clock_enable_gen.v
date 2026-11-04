
`timescale 1ns/1ps

module tb_clock_enable_gen;

    reg clk = 0;
    reg rst = 1;

    wire sample_tick;
    wire pixel_tick;

    integer cycle_count = 0;
    integer sample_pulses = 0;
    integer pixel_pulses = 0;
    integer errors = 0;

    integer last_sample_cycle = 0;
    integer last_pixel_cycle = 0;

    clock_enable_gen dut (
        .clk(clk),
        .rst(rst),
        .sample_tick(sample_tick),
        .pixel_tick(pixel_tick)
    );

    // 100 MHz clock: 10 ns period.
    always #5 clk = ~clk;

    // Monitor registered outputs after positive-edge updates settle.
    always @(negedge clk) begin
        if (rst) begin
            cycle_count = 0;
            sample_pulses = 0;
            pixel_pulses = 0;
            last_sample_cycle = 0;
            last_pixel_cycle = 0;
        end
        else begin
            cycle_count = cycle_count + 1;

            // Check sample tick interval.
            if (sample_tick) begin
                sample_pulses = sample_pulses + 1;

                if (sample_pulses > 1) begin
                    if ((cycle_count - last_sample_cycle) != 12500) begin
                        $display("FAIL: sample tick interval = %0d",
                                 cycle_count - last_sample_cycle);
                        errors = errors + 1;
                    end
                end

                last_sample_cycle = cycle_count;
            end

            // Check pixel tick interval.
            if (pixel_tick) begin
                pixel_pulses = pixel_pulses + 1;

                if (pixel_pulses > 1) begin
                    if ((cycle_count - last_pixel_cycle) != 4) begin
                        $display("FAIL: pixel tick interval = %0d",
                                 cycle_count - last_pixel_cycle);
                        errors = errors + 1;
                    end
                end

                last_pixel_cycle = cycle_count;
            end
        end
    end

    initial begin

        $display("Starting clock enable generator tests...");

        // Apply reset.
        repeat (2) @(negedge clk);
        rst = 0;

        // Wait for exactly 26000 master-clock cycles.
        repeat (26000) @(negedge clk);

        // Check sample tick count.
        if (sample_pulses != 2) begin
            $display("FAIL: expected 2 sample pulses, got %0d",
                     sample_pulses);
            errors = errors + 1;
        end
        else begin
            $display("PASS: 2 sample pulses generated");
        end

        // Check pixel tick count.
        if (pixel_pulses != 6500) begin
            $display("FAIL: expected 6500 pixel pulses, got %0d",
                     pixel_pulses);
            errors = errors + 1;
        end
        else begin
            $display("PASS: 6500 pixel pulses generated");
        end

        // Final result.
        if (errors == 0)
            $display("ALL CLOCK ENABLE TESTS PASSED");
        else
            $display("CLOCK ENABLE TESTS FAILED: %0d errors", errors);

        $finish;

    end

endmodule
