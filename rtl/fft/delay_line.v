
module delay_line #(
    parameter WIDTH = 32,
    parameter DEPTH = 32
)(
    input  wire             clk,
    input  wire             rst,
    input  wire             en,
    input  wire [WIDTH-1:0] din,
    output wire [WIDTH-1:0] dout
);

    reg [WIDTH-1:0] shift_reg [0:DEPTH-1];
    integer i;

    // Output the oldest stored sample.
    assign dout = shift_reg[DEPTH-1];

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

endmodule
