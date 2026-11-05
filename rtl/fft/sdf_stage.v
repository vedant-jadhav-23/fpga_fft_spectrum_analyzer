`timescale 1ns/1ps

// One radix-2 DIF single-path delay-feedback stage, multicycle version.
//
// Arithmetic and schedule are unchanged from the single-cycle version
// (same fill/compute phases, scaling, twiddle addressing, rounding).
// Only the timing changed: each accepted sample is processed over 5 clocks
// with registers between operations, and state/delay line update at the end.
//
//   E0: din_valid sampled, input latched (in_*_q)
//   E1: butterfly + half-scale + saturate registered
//   E2/E3/E4: complex_mult_pipe (products, combine, round/sat)
//   E5: p5 high -> delay line shifts, output register + counters update
//
// CONTRACT: consecutive din_valid pulses must be >= 6 clocks apart.
// (System sample rate is 8 kHz at 100 MHz = 12500 clocks.) Violations are
// flagged in simulation. Output pulses keep the same spacing as the inputs.

module sdf_stage #(
    parameter integer N_STAGE = 32,
    parameter integer TW_STEP = 1
)(
    input  wire clk,
    input  wire rst,
    input  wire signed [15:0] din_r,
    input  wire signed [15:0] din_i,
    input  wire din_valid,
    output reg  signed [15:0] dout_r,
    output reg  signed [15:0] dout_i,
    output reg  dout_valid
);

    localparam integer COUNT_W =
        (N_STAGE <= 1) ? 1 : $clog2(2*N_STAGE);
    localparam integer SEEN_W =
        (N_STAGE <= 1) ? 1 : $clog2(N_STAGE+1);
    localparam [5:0] TW_INC = TW_STEP;

    reg [COUNT_W-1:0] phase_count;
    reg [SEEN_W-1:0]  samples_seen;
    reg [4:0]         twiddle_addr;

    // Strobe chain: p5 is the "finish" event.
    reg p1, p2, p3, p4, p5;

    wire compute_phase = (phase_count >= N_STAGE);

    // Latched input sample (held until the next accepted sample).
    reg signed [15:0] in_r_q, in_i_q;

    // Delay line (tail is stable between finish events).
    wire [31:0] delay_out;
    wire [31:0] delay_in;
    wire signed [15:0] delayed_r = $signed(delay_out[31:16]);
    wire signed [15:0] delayed_i = $signed(delay_out[15:0]);

    wire signed [16:0] sum_r, sum_i, diff_r, diff_i;

    butterfly u_butterfly (
        .a_real(delayed_r), .a_imag(delayed_i),
        .b_real(in_r_q),    .b_imag(in_i_q),
        .sum_real(sum_r), .sum_imag(sum_i),
        .diff_real(diff_r), .diff_imag(diff_i)
    );

    // Divide by two: round to nearest, ties away from zero; saturate to 16 bits.
    function automatic signed [15:0] scale_half_sat;
        input signed [16:0] value;
        reg signed [17:0] extended_value;
        reg signed [17:0] rounded_value;
        begin
            extended_value = {value[16], value};
            if (extended_value < 0)
                rounded_value = extended_value >>> 1;
            else
                rounded_value = (extended_value + 18'sd1) >>> 1;

            if (rounded_value > 18'sd32767)
                scale_half_sat = 16'sh7fff;
            else if (rounded_value < -18'sd32768)
                scale_half_sat = 16'sh8000;
            else
                scale_half_sat = rounded_value[15:0];
        end
    endfunction

    // Registered scaled butterfly outputs (free-running; inputs are stable).
    reg signed [15:0] sum_r_q, sum_i_q, diff_r_q, diff_i_q;

    always @(posedge clk) begin
        sum_r_q  <= scale_half_sat(sum_r);
        sum_i_q  <= scale_half_sat(sum_i);
        diff_r_q <= scale_half_sat(diff_r);
        diff_i_q <= scale_half_sat(diff_i);
    end

    // Twiddle ROM + pipelined complex multiply.
    wire signed [15:0] twiddle_real, twiddle_imag;

    twiddle_rom u_twiddle (
        .k(twiddle_addr),
        .twiddle_real(twiddle_real),
        .twiddle_imag(twiddle_imag)
    );

    wire signed [15:0] rotated_diff_r, rotated_diff_i;

    complex_mult_pipe u_complex_mult (
        .clk(clk),
        .a_real(diff_r_q), .a_imag(diff_i_q),
        .b_real(twiddle_real), .b_imag(twiddle_imag),
        .product_real(rotated_diff_r),
        .product_imag(rotated_diff_i)
    );

    // Compute phase: feed the twiddled difference back.
    // Fill phase: store the incoming sample.
    assign delay_in = compute_phase
                    ? {rotated_diff_r, rotated_diff_i}
                    : {in_r_q, in_i_q};

    delay_line #(
        .WIDTH(32),
        .DEPTH(N_STAGE),
        .USE_RESET(0)
    ) u_delay (
        .clk(clk),
        .rst(rst),
        .en(p5),
        .din(delay_in),
        .dout(delay_out)
    );

    // Input latch (no reset needed).
    always @(posedge clk) begin
        if (din_valid) begin
            in_r_q <= din_r;
            in_i_q <= din_i;
        end
    end

    wire [5:0] tw_next = {1'b0, twiddle_addr} + TW_INC;

    always @(posedge clk) begin
        if (rst) begin
            phase_count  <= {COUNT_W{1'b0}};
            samples_seen <= {SEEN_W{1'b0}};
            twiddle_addr <= 5'd0;
            {p1, p2, p3, p4, p5} <= 5'b00000;
            dout_r <= 16'sd0;
            dout_i <= 16'sd0;
            dout_valid <= 1'b0;
        end else begin
            p1 <= din_valid;
            p2 <= p1;
            p3 <= p2;
            p4 <= p3;
            p5 <= p4;

            dout_valid <= 1'b0;

            if (p5) begin
                dout_valid <= (samples_seen >= N_STAGE);

                if (compute_phase) begin
                    // Sum branch leaves now; twiddled difference was fed back.
                    dout_r <= sum_r_q;
                    dout_i <= sum_i_q;
                    twiddle_addr <= tw_next[4:0];   // TW_STEP=0 keeps it at 0
                end else begin
                    // Emit the stored (previously fed-back) sample.
                    dout_r <= delayed_r;
                    dout_i <= delayed_i;
                end

                if (samples_seen < N_STAGE)
                    samples_seen <= samples_seen + 1'b1;

                if (phase_count == (2*N_STAGE-1)) begin
                    phase_count  <= {COUNT_W{1'b0}};
                    twiddle_addr <= 5'd0;
                end else begin
                    phase_count <= phase_count + 1'b1;
                end
            end
        end
    end

    // Simulation-only guard for the input-spacing contract.
    // synthesis translate_off
    always @(posedge clk) begin
        if (!rst && din_valid && (p1 | p2 | p3 | p4 | p5)) begin
            $display("ERROR sdf_stage(N=%0d): din_valid arrived <6 clocks after previous sample", N_STAGE);
            $fatal(1);
        end
    end
    // synthesis translate_on

endmodule