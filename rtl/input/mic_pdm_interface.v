`timescale 1ns/1ps

// ADMP421 PDM interface.
//  - Generates M_CLK = clk / CLK_DIV (default 100 MHz / 50 = 2 MHz, 50% duty).
//  - M_LRSEL is held low (LEFT channel). In left mode the mic drives data
//    after the falling edge of M_CLK and it stays valid through the rising
//    edge, so we sample at the END of the low phase (just before the rising
//    edge), ~240 ns after the mic starts driving.
//  - M_DATA is passed through a 2-FF synchronizer.
//  - Outputs pdm_bit / pdm_valid: one 1-cycle valid pulse per PDM clock.
module mic_pdm_interface #(
    parameter integer CLK_DIV = 50          // must be even
)(
    input  wire clk,
    input  wire rst,

    input  wire m_data_in,                  // pin M_DATA
    output reg  m_clk_out,                  // pin M_CLK
    output wire m_lrsel_out,                // pin M_LRSEL

    output reg  pdm_bit,
    output reg  pdm_valid
);

    localparam integer HALF  = CLK_DIV / 2;
    localparam integer CNT_W = $clog2(CLK_DIV);

    reg [CNT_W-1:0] cnt;

    (* ASYNC_REG = "TRUE" *) reg d_meta;
    (* ASYNC_REG = "TRUE" *) reg d_sync;

    assign m_lrsel_out = 1'b0;              // LEFT channel

    always @(posedge clk) begin
        d_meta <= m_data_in;
        d_sync <= d_meta;

        if (rst) begin
            cnt       <= {CNT_W{1'b0}};
            m_clk_out <= 1'b0;
            pdm_bit   <= 1'b0;
            pdm_valid <= 1'b0;
        end else begin
            pdm_valid <= 1'b0;

            if (cnt == CLK_DIV - 1)
                cnt <= {CNT_W{1'b0}};
            else
                cnt <= cnt + 1'b1;

            // Low for cnt = 0..HALF-1, high for cnt = HALF..CLK_DIV-1
            // (m_clk_out is one cycle behind the compare).
            m_clk_out <= (cnt >= HALF - 1) && (cnt <= CLK_DIV - 2);

            // Capture in the last cycle of the low phase.
            if (cnt == HALF - 1) begin
                pdm_bit   <= d_sync;
                pdm_valid <= 1'b1;
            end
        end
    end

endmodule