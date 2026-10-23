`timescale 1ns/1ps

// One radix-2 DIF single-path delay-feedback stage.
//
// Accepted samples are counted only when din_valid is high. The first
// N_STAGE accepted samples fill the delay line. During the next N_STAGE
// accepted samples, each delayed/current pair produces:
//   - scaled sum: emitted immediately
//   - scaled difference * W: fed back into the delay line
// During the following fill phase, those stored twiddled differences are
// emitted in order. This produces the DIF stream order for each stage.
//
// Stage scaling uses round-to-nearest, ties away from zero, when dividing
// the full-width butterfly result by two. Narrowing is explicit/saturating.
// Twiddle multiplication uses complex_mult's Q1.15 rounding/saturation.
module sdf_stage #(
    parameter integer N_STAGE = 32,
    parameter integer TW_STEP = 1
)(
    input  wire clk,
    input  wire rst,       // active-high synchronous reset
    input  wire signed [15:0] din_r,
    input  wire signed [15:0] din_i,
    input  wire din_valid,
    output reg  signed [15:0] dout_r,
    output reg  signed [15:0] dout_i,
    output reg  dout_valid
);

    localparam integer COUNT_W = (N_STAGE <= 1) ? 1 : $clog2(2*N_STAGE);
    localparam integer SEEN_W  = (N_STAGE <= 1) ? 1 : $clog2(N_STAGE+1);

    reg [COUNT_W-1:0] phase_count;
    reg [SEEN_W-1:0] samples_seen;
    reg [4:0] twiddle_addr;

    wire compute_phase = (phase_count >= N_STAGE);

    wire [31:0] delay_out;
    wire [31:0] delay_in;
    wire signed [15:0] delayed_r = $signed(delay_out[31:16]);
    wire signed [15:0] delayed_i = $signed(delay_out[15:0]);

    wire signed [16:0] sum_r, sum_i, diff_r, diff_i;

    butterfly u_butterfly (
        .a_real(delayed_r),
        .a_imag(delayed_i),
        .b_real(din_r),
        .b_imag(din_i),
        .sum_real(sum_r),
        .sum_imag(sum_i),
        .diff_real(diff_r),
        .diff_imag(diff_i)
    );

    function automatic signed [15:0] scale_half_sat;
        input signed [16:0] value;
        reg signed [17:0] extended_value;
        reg [17:0] magnitude;
        reg [17:0] rounded_magnitude;
        reg signed [18:0] rounded_value;
        begin
            extended_value = {value[16], value};
            if (extended_value < 0)
                magnitude = -extended_value;
            else
                magnitude = extended_value;

            // For integer x, round(x/2) to nearest; exact .5 ties go
            // away from zero. Adding one to |x| before shifting does this.
            rounded_magnitude = (magnitude + 18'd1) >> 1;
            if (extended_value < 0)
                rounded_value = -$signed({1'b0, rounded_magnitude});
            else
                rounded_value = $signed({1'b0, rounded_magnitude});

            if (rounded_value > 19'sd32767)
                scale_half_sat = 16'sh7fff;
            else if (rounded_value < -19'sd32768)
                scale_half_sat = 16'sh8000;
            else
                scale_half_sat = rounded_value[15:0];
        end
    endfunction

    wire signed [15:0] scaled_sum_r  = scale_half_sat(sum_r);
    wire signed [15:0] scaled_sum_i  = scale_half_sat(sum_i);
    wire signed [15:0] scaled_diff_r = scale_half_sat(diff_r);
    wire signed [15:0] scaled_diff_i = scale_half_sat(diff_i);

    wire signed [15:0] twiddle_real;
    wire signed [15:0] twiddle_imag;
    twiddle_rom u_twiddle (
        .k(twiddle_addr),
        .twiddle_real(twiddle_real),
        .twiddle_imag(twiddle_imag)
    );

    wire signed [15:0] rotated_diff_r;
    wire signed [15:0] rotated_diff_i;
    complex_mult u_complex_mult (
        .a_real(scaled_diff_r),
        .a_imag(scaled_diff_i),
        .b_real(twiddle_real),
        .b_imag(twiddle_imag),
        .product_real(rotated_diff_r),
        .product_imag(rotated_diff_i)
    );

    // In compute phase, feed the twiddled difference back. During fill
    // phase, store the incoming sample. The delay line shifts only on
    // accepted samples, so valid gaps pause the entire stage schedule.
    assign delay_in = compute_phase
                    ? {rotated_diff_r, rotated_diff_i}
                    : {din_r, din_i};

    delay_line #(
        .WIDTH(32),
        .DEPTH(N_STAGE)
    ) u_delay (
        .clk(clk),
        .rst(rst),
        .en(din_valid),
        .din(delay_in),
        .dout(delay_out)
    );

    always @(posedge clk) begin
        if (rst) begin
            phase_count <= {COUNT_W{1'b0}};
            samples_seen <= {SEEN_W{1'b0}};
            twiddle_addr <= 5'd0;
            dout_r <= 16'sd0;
            dout_i <= 16'sd0;
            dout_valid <= 1'b0;
        end else begin
            // A bubble is not an output transaction and does not advance
            // the phase, twiddle address, or delay-line contents.
            dout_valid <= 1'b0;

            if (din_valid) begin
                dout_valid <= (samples_seen >= N_STAGE);

                if (compute_phase) begin
                    // Sum branch is the immediate output branch in DIF SDF.
                    dout_r <= scaled_sum_r;
                    dout_i <= scaled_sum_i;

                    if (TW_STEP != 0) begin
                        if (phase_count == (2*N_STAGE-1))
                            twiddle_addr <= 5'd0;
                        else if ((twiddle_addr + TW_STEP) >= 32)
                            twiddle_addr <= twiddle_addr + TW_STEP - 32;
                        else
                            twiddle_addr <= twiddle_addr + TW_STEP;
                    end else begin
                        twiddle_addr <= 5'd0;
                    end
                end else begin
                    // This is the stored, twiddled difference from the
                    // preceding compute half. It is invalid only at startup.
                    dout_r <= delayed_r;
                    dout_i <= delayed_i;
                end

                if (samples_seen < N_STAGE)
                    samples_seen <= samples_seen + 1'b1;

                if (phase_count == (2*N_STAGE-1)) begin
                    phase_count <= {COUNT_W{1'b0}};
                    twiddle_addr <= 5'd0;
                end else begin
                    phase_count <= phase_count + 1'b1;
                end
            end
        end
    end

endmodule
