`timescale 1ns/1ps

// PDM -> 16-bit PCM decimator.
//   2 MHz PDM (1 bit, mapped to +1/-1)
//   -> 4th-order CIC, R=125            -> 16 kHz   (gain 125^4 ~ 2^27.9)
//   -> 5-tap [1 4 6 4 1] FIR, decimate by 2 -> 8 kHz (gain 16)
//   -> DC blocker  y[n] = x[n]-x[n-1] + (63/64) y[n-1]
//   -> shift by (BASE_SHIFT - GAIN_BOOST), saturate to signed 16 bits.
//
// Assumes pdm_valid is one pulse per PDM clock with exactly 250 pulses per
// output sample (2 MHz -> 8 kHz). Total gain is ~2^31.9, so BASE_SHIFT=17
// maps PDM full scale to ~0.91 of Q1.15 full scale at GAIN_BOOST=0.
// Valid spacing is exactly 12500 clocks (matches clock_enable_gen).
module mic_decimator #(
    parameter integer GAIN_BOOST = 6        // extra gain = 2^GAIN_BOOST (0..12)
)(
    input  wire clk,
    input  wire rst,

    input  wire pdm_bit,
    input  wire pdm_valid,

    output reg signed [15:0] mic_sample_out,
    output reg               mic_valid_out
);

    localparam integer CIC_R      = 125;
    localparam integer BASE_SHIFT = 17;
    localparam integer SHIFT      = BASE_SHIFT - GAIN_BOOST;

    // ---------------------------------------------------------------
    // CIC integrators (2 MHz rate). 32 bits >= 1 + 4*log2(125) = 29 bits.
    // Modular (wrapping) arithmetic is intentional in a CIC.
    // ---------------------------------------------------------------
    reg signed [31:0] i1, i2, i3, i4;
    reg [6:0]         dec_cnt;
    reg signed [31:0] cic_in;
    reg               v0;

    wire signed [31:0] pdm_pm1 = pdm_bit ? 32'sd1 : -32'sd1;

    // ---------------------------------------------------------------
    // CIC combs (16 kHz rate), one stage per clock.
    // ---------------------------------------------------------------
    reg signed [31:0] d1, d2, d3, d4;
    reg signed [31:0] c1, c2, c3, c4;
    reg               v1, v2, v3, v4;

    // ---------------------------------------------------------------
    // FIR + decimate by 2
    // ---------------------------------------------------------------
    reg signed [35:0] s0, s1, s2, s3, s4;
    reg               ph;
    reg               fir_a, fir_b, fir_c;
    reg signed [35:0] p1, p2, fir;

    // ---------------------------------------------------------------
    // DC blocker + output
    // ---------------------------------------------------------------
    reg signed [41:0] x1, y, t1, t2;
    reg               dc_b, out_go;

    wire signed [41:0] y_scaled = y >>> SHIFT;

    always @(posedge clk) begin
        if (rst) begin
            i1 <= 0; i2 <= 0; i3 <= 0; i4 <= 0;
            dec_cnt <= 0; cic_in <= 0;
            v0 <= 0; v1 <= 0; v2 <= 0; v3 <= 0; v4 <= 0;
            d1 <= 0; d2 <= 0; d3 <= 0; d4 <= 0;
            c1 <= 0; c2 <= 0; c3 <= 0; c4 <= 0;
            s0 <= 0; s1 <= 0; s2 <= 0; s3 <= 0; s4 <= 0;
            ph <= 1'b0;
            fir_a <= 0; fir_b <= 0; fir_c <= 0;
            p1 <= 0; p2 <= 0; fir <= 0;
            x1 <= 0; y <= 0; t1 <= 0; t2 <= 0;
            dc_b <= 0; out_go <= 0;
            mic_sample_out <= 16'sd0;
            mic_valid_out  <= 1'b0;
        end else begin
            // ---------------- CIC integrators + decimation counter
            v0 <= 1'b0;
            if (pdm_valid) begin
                i1 <= i1 + pdm_pm1;
                i2 <= i2 + i1;
                i3 <= i3 + i2;
                i4 <= i4 + i3;

                if (dec_cnt == CIC_R - 1) begin
                    dec_cnt <= 7'd0;
                    cic_in  <= i4;
                    v0      <= 1'b1;
                end else begin
                    dec_cnt <= dec_cnt + 1'b1;
                end
            end

            // ---------------- CIC combs, one per clock
            v1 <= v0; v2 <= v1; v3 <= v2; v4 <= v3;
            if (v0) begin c1 <= cic_in - d1; d1 <= cic_in; end
            if (v1) begin c2 <= c1     - d2; d2 <= c1;     end
            if (v2) begin c3 <= c2     - d3; d3 <= c2;     end
            if (v3) begin c4 <= c3     - d4; d4 <= c3;     end

            // ---------------- FIR shift register, decimate by 2
            fir_a <= 1'b0;
            if (v4) begin
                s0 <= c4;
                s1 <= s0;
                s2 <= s1;
                s3 <= s2;
                s4 <= s3;
                ph    <= ~ph;
                fir_a <= ph;        // every second sample produces an output
            end

            // FIR sum in two registered steps: 1*s0 + 4*s1 + 6*s2 + 4*s3 + 1*s4
            fir_b <= fir_a;
            if (fir_a) begin
                p1 <= s0 + s4 + ((s1 + s3) <<< 2);
                p2 <= (s2 <<< 2) + (s2 <<< 1);
            end

            fir_c <= fir_b;
            if (fir_b)
                fir <= p1 + p2;

            // ---------------- DC blocker, two steps
            dc_b <= fir_c;
            if (fir_c) begin
                t1 <= fir - x1;
                t2 <= y - (y >>> 6);
                x1 <= fir;
            end

            out_go <= dc_b;
            if (dc_b)
                y <= t1 + t2;

            // ---------------- Scale + saturate to signed 16-bit
            mic_valid_out <= 1'b0;
            if (out_go) begin
                if (y_scaled > 42'sd32767)
                    mic_sample_out <= 16'sh7FFF;
                else if (y_scaled < -42'sd32768)
                    mic_sample_out <= 16'sh8000;
                else
                    mic_sample_out <= y_scaled[15:0];
                mic_valid_out <= 1'b1;
            end
        end
    end

endmodule