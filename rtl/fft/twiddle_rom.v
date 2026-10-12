module twiddle_rom (
    input  wire [4:0] k,
    output reg signed [15:0] twiddle_real,
    output reg signed [15:0] twiddle_imag
);

    always @(*) begin
        case (k)
            5'd0:  begin twiddle_real =  16'sd32767; twiddle_imag =      16'sd0; end
            5'd1:  begin twiddle_real =  16'sd32610; twiddle_imag =  -16'sd3212; end
            5'd2:  begin twiddle_real =  16'sd32138; twiddle_imag =  -16'sd6393; end
            5'd3:  begin twiddle_real =  16'sd31357; twiddle_imag =  -16'sd9512; end
            5'd4:  begin twiddle_real =  16'sd30274; twiddle_imag = -16'sd12540; end
            5'd5:  begin twiddle_real =  16'sd28899; twiddle_imag = -16'sd15447; end
            5'd6:  begin twiddle_real =  16'sd27246; twiddle_imag = -16'sd18205; end
            5'd7:  begin twiddle_real =  16'sd25330; twiddle_imag = -16'sd20788; end
            5'd8:  begin twiddle_real =  16'sd23170; twiddle_imag = -16'sd23170; end
            5'd9:  begin twiddle_real =  16'sd20788; twiddle_imag = -16'sd25330; end
            5'd10: begin twiddle_real =  16'sd18205; twiddle_imag = -16'sd27246; end
            5'd11: begin twiddle_real =  16'sd15447; twiddle_imag = -16'sd28899; end
            5'd12: begin twiddle_real =  16'sd12540; twiddle_imag = -16'sd30274; end
            5'd13: begin twiddle_real =   16'sd9512; twiddle_imag = -16'sd31357; end
            5'd14: begin twiddle_real =   16'sd6393; twiddle_imag = -16'sd32138; end
            5'd15: begin twiddle_real =   16'sd3212; twiddle_imag = -16'sd32610; end
            5'd16: begin twiddle_real =      16'sd0; twiddle_imag = -16'sd32768; end
            5'd17: begin twiddle_real =  -16'sd3212; twiddle_imag = -16'sd32610; end
            5'd18: begin twiddle_real =  -16'sd6393; twiddle_imag = -16'sd32138; end
            5'd19: begin twiddle_real =  -16'sd9512; twiddle_imag = -16'sd31357; end
            5'd20: begin twiddle_real = -16'sd12540; twiddle_imag = -16'sd30274; end
            5'd21: begin twiddle_real = -16'sd15447; twiddle_imag = -16'sd28899; end
            5'd22: begin twiddle_real = -16'sd18205; twiddle_imag = -16'sd27246; end
            5'd23: begin twiddle_real = -16'sd20788; twiddle_imag = -16'sd25330; end
            5'd24: begin twiddle_real = -16'sd23170; twiddle_imag = -16'sd23170; end
            5'd25: begin twiddle_real = -16'sd25330; twiddle_imag = -16'sd20788; end
            5'd26: begin twiddle_real = -16'sd27246; twiddle_imag = -16'sd18205; end
            5'd27: begin twiddle_real = -16'sd28899; twiddle_imag = -16'sd15447; end
            5'd28: begin twiddle_real = -16'sd30274; twiddle_imag = -16'sd12540; end
            5'd29: begin twiddle_real = -16'sd31357; twiddle_imag =  -16'sd9512; end
            5'd30: begin twiddle_real = -16'sd32138; twiddle_imag =  -16'sd6393; end
            5'd31: begin twiddle_real = -16'sd32610; twiddle_imag =  -16'sd3212; end
            default: begin twiddle_real = 16'sd0; twiddle_imag = 16'sd0; end
        endcase
    end

endmodule