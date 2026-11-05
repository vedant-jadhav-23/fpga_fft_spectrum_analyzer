`timescale 1ns/1ps

// Shift-register delay line.
// USE_RESET=1 (default): every element is cleared on rst (original behavior).
// USE_RESET=0: no reset on the data path, so Vivado can infer SRLs.
//   Safe in sdf_stage: output is only consumed after all DEPTH entries have
//   been written, and stage control state is still reset.
module delay_line #(
    parameter WIDTH = 32,
    parameter DEPTH = 32,
    parameter USE_RESET = 1
)(
    input  wire             clk,
    input  wire             rst,
    input  wire             en,
    input  wire [WIDTH-1:0] din,
    output wire [WIDTH-1:0] dout
);

    (* shreg_extract = "yes" *) reg [WIDTH-1:0] shift_reg [0:DEPTH-1];
    integer i;

    // Output the oldest stored sample.
    assign dout = shift_reg[DEPTH-1];

    generate
        if (USE_RESET != 0) begin : g_with_reset
            always @(posedge clk) begin
                if (rst) begin
                    for (i = 0; i < DEPTH; i = i + 1)
                        shift_reg[i] <= {WIDTH{1'b0}};
                end
                else if (en) begin
                    shift_reg[0] <= din;
                    for (i = 1; i < DEPTH; i = i + 1)
                        shift_reg[i] <= shift_reg[i-1];
                end
            end
        end else begin : g_no_reset
            always @(posedge clk) begin
                if (en) begin
                    shift_reg[0] <= din;
                    for (i = 1; i < DEPTH; i = i + 1)
                        shift_reg[i] <= shift_reg[i-1];
                end
            end
        end
    endgenerate

endmodule