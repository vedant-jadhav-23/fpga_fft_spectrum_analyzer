
`timescale 1ns/1ps

module sdf_stage #(
    parameter integer N_STAGE = 32,
    parameter integer TW_STEP = 1
)(
    input  wire clk,
    input  wire rst,
    input  wire signed [15:0] din_r,
    input  wire signed [15:0] din_i,
    input  wire din_valid,
    output reg signed [15:0] dout_r,
    output reg signed [15:0] dout_i,
    output reg dout_valid
);

    localparam integer COUNT_W =
        (N_STAGE <= 1) ? 1 : $clog2(2*N_STAGE);

    localparam integer SEEN_W =
        (N_STAGE <= 1) ? 1 : $clog2(N_STAGE+1);

    reg [COUNT_W-1:0] count;
    reg [SEEN_W-1:0] samples_seen;

    wire compute_phase = (count >= N_STAGE);

    // Delay line: {real, imag}
    wire [31:0] delay_out;
    wire [31:0] delay_in;

    wire signed [15:0] delayed_r = delay_out[31:16];
    wire signed [15:0] delayed_i = delay_out[15:0];

    // Radix-2 DIF butterfly
    wire signed [16:0] sum_r, sum_i;
    wire signed [16:0] diff_r, diff_i;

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

    // Fixed scaling: divide both branches by 2.
    wire signed [15:0] scaled_sum_r  = sum_r  >>> 1;
    wire signed [15:0] scaled_sum_i  = sum_i  >>> 1;
    wire signed [15:0] scaled_diff_r = diff_r >>> 1;
    wire signed [15:0] scaled_diff_i = diff_i >>> 1;

    // Combinational twiddle ROM.
    reg [4:0] twiddle_addr;
    wire signed [15:0] twiddle_real;
    wire signed [15:0] twiddle_imag;

    twiddle_rom u_twiddle (
        .k(twiddle_addr),
        .twiddle_real(twiddle_real),
        .twiddle_imag(twiddle_imag)
    );

    // Complex multiplication in Q1.15.
    wire signed [31:0] p_rr =
        $signed(scaled_diff_r) * $signed(twiddle_real);
    wire signed [31:0] p_ii =
        $signed(scaled_diff_i) * $signed(twiddle_imag);
    wire signed [31:0] p_ri =
        $signed(scaled_diff_r) * $signed(twiddle_imag);
    wire signed [31:0] p_ir =
        $signed(scaled_diff_i) * $signed(twiddle_real);

    wire signed [32:0] product_r =
        {p_rr[31], p_rr} - {p_ii[31], p_ii};
    wire signed [32:0] product_i =
        {p_ri[31], p_ri} + {p_ir[31], p_ir};

    // Q2.30 -> Q1.15:
    // nearest rounding, ties away from zero, then saturation.
    function automatic signed [15:0] q30_to_q15;
        input signed [32:0] value;
        reg signed [33:0] magnitude;
        reg signed [33:0] rounded;
        begin
            if (value < 0)
                magnitude = -$signed(value);
            else
                magnitude = value;

            rounded = (magnitude + 34'sd16384) >>> 15;

            if (value < 0)
                rounded = -rounded;

            if (rounded > 34'sd32767)
                q30_to_q15 = 16'sh7FFF;
            else if (rounded < -34'sd32768)
                q30_to_q15 = 16'sh8000;
            else
                q30_to_q15 = rounded[15:0];
        end
    endfunction

    wire signed [15:0] rotated_r = q30_to_q15(product_r);
    wire signed [15:0] rotated_i = q30_to_q15(product_i);

    // R2SDF feedback:
    // fill phase -> store input
    // compute phase -> store sum
    assign delay_in = compute_phase
                    ? {scaled_sum_r, scaled_sum_i}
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
            count        <= 0;
            samples_seen <= 0;
            twiddle_addr <= 0;
            dout_r       <= 0;
            dout_i       <= 0;
            dout_valid   <= 0;
        end else begin
            dout_valid <= 1'b0;

            if (din_valid) begin
                if (samples_seen < N_STAGE)
                    samples_seen <= samples_seen + 1'b1;

                // First N_STAGE inputs prime the delay line.
                dout_valid <= (samples_seen >= N_STAGE);

                if (compute_phase) begin
                    dout_r <= rotated_r;
                    dout_i <= rotated_i;

                    if (count == 2*N_STAGE-1)
                        twiddle_addr <= 0;
                    else if (TW_STEP != 0) begin
                        if ((twiddle_addr + TW_STEP) >= 32)
                            twiddle_addr <=
                                twiddle_addr + TW_STEP - 32;
                        else
                            twiddle_addr <=
                                twiddle_addr + TW_STEP;
                    end
                end else begin
                    dout_r <= delayed_r;
                    dout_i <= delayed_i;
                end

                if (count == 2*N_STAGE-1)
                    count <= 0;
                else
                    count <= count + 1'b1;
            end
        end
    end

endmodule
