
module input_mux (
    input  wire               source_select,

    input  wire signed [15:0]  tone_sample_in,
    input  wire                tone_valid_in,

    input  wire signed [15:0]  mic_sample_in,
    input  wire                mic_valid_in,

    output reg  signed [15:0]  sample_out,
    output reg                 sample_valid_out
);

    always @(*) begin
        // Safe defaults: no valid sample.
        sample_out       = 16'sd0;
        sample_valid_out = 1'b0;

        if (source_select == 1'b0) begin
            sample_out       = tone_sample_in;
            sample_valid_out = tone_valid_in;
        end
        else begin
            sample_out       = mic_sample_in;
            sample_valid_out = mic_valid_in;
        end
    end

endmodule
