
`timescale 1ns/1ps

module reset_sync (
    input  wire clk,
    input  wire arst,
    output wire srst
);

    // Mark synchronizer registers for FPGA implementation.
    (* ASYNC_REG = "TRUE" *)
    reg [1:0] reset_pipe;

    // Asynchronous reset assertion.
    // Synchronous reset deassertion after two clock edges.
    always @(posedge clk or posedge arst) begin
        if (arst)
            reset_pipe <= 2'b11;
        else
            reset_pipe <= {reset_pipe[0], 1'b0};
    end

    assign srst = reset_pipe[1];

endmodule
