
`timescale 1ns/1ps

module fft_spectrum_top (
    input  wire       clk100,
    input  wire       rst,
    input  wire [6:0] sw,

    output wire       vga_hsync,
    output wire       vga_vsync,
    output wire [3:0] vga_red,
    output wire [3:0] vga_green,
    output wire [3:0] vga_blue
);

    wire sample_tick;
    wire pixel_tick;

    // ========================================================
    // 1. TWO-STAGE SWITCH SYNCHRONIZER
    // ========================================================

    (* ASYNC_REG = "TRUE" *) reg [6:0] sw_meta;
    (* ASYNC_REG = "TRUE" *) reg [6:0] sw_sync;

    always @(posedge clk100) begin
        if (rst) begin
            sw_meta <= 7'b0;
            sw_sync <= 7'b0;
        end else begin
            sw_meta <= sw;
            sw_sync <= sw_meta;
        end
    end

    // Use synchronized switches throughout the design.
    wire signed [15:0] tone_sample;
    wire tone_valid;

    wire signed [15:0] selected_sample;
    wire selected_valid;

    wire signed [15:0] fft_input_sample;
    wire fft_input_valid;
    wire frame_start;
    wire frame_done;

    wire signed [15:0] fft_real;
    wire signed [15:0] fft_imag;
    wire fft_output_valid;
    wire [5:0] fft_output_bin;

    wire [15:0] magnitude_value;
    wire magnitude_valid;
    wire [5:0] magnitude_bin;
    wire [15:0] buffer_magnitude;
    wire buffer_frame_ready;

    wire [9:0] pixel_x;
    wire [9:0] pixel_y;
    wire video_on;

    // Delayed VGA coordinates.
    reg [9:0] pixel_x_d;
    reg [9:0] pixel_y_d;
    reg video_on_d;

    wire [5:0] buffer_read_addr;

    wire bar_on;
    wire baseline_on;

    wire [3:0] color_r, color_g, color_b;
    reg [3:0] vga_red_q, vga_green_q, vga_blue_q;

    // VGA output pipeline alignment.
    localparam integer PIX_LAT = 5;

    reg [PIX_LAT-1:0] hsync_pipe, vsync_pipe;
    wire hsync_raw, vsync_raw;

    // ========================================================
    // 2. SPECTRUM BUFFER READ ADDRESS
    // ========================================================

    assign buffer_read_addr =
        (pixel_x < 10'd640) ? (pixel_x / 10) : 6'd63;

    // ========================================================
    // 3. CLOCK ENABLE GENERATOR
    // ========================================================

    clock_enable_gen clock_enable_inst (
        .clk(clk100),
        .rst(rst),
        .sample_tick(sample_tick),
        .pixel_tick(pixel_tick)
    );

    // ========================================================
    // 4. TONE GENERATOR
    // ========================================================

    tone_generator tone_generator_inst (
        .clk(clk100),
        .rst(rst),
        .sample_tick(sample_tick),
        .tone_bin(sw_sync[5:0]),
        .sample_out(tone_sample),
        .sample_valid(tone_valid)
    );

    // ========================================================
    // 5. INPUT MULTIPLEXER
    // ========================================================

    input_mux input_mux_inst (
        .source_select(sw_sync[6]),
        .tone_sample_in(tone_sample),
        .tone_valid_in(tone_valid),
        .mic_sample_in(16'sd0),
        .mic_valid_in(1'b0),
        .sample_out(selected_sample),
        .sample_valid_out(selected_valid)
    );

    // ========================================================
    // 6. SAMPLE CONTROLLER
    // ========================================================

    sample_controller sample_controller_inst (
        .clk(clk100),
        .rst(rst),
        .sample_in(selected_sample),
        .sample_valid_in(selected_valid),
        .sample_out(fft_input_sample),
        .sample_valid_out(fft_input_valid),
        .frame_start_out(frame_start),
        .frame_done_out(frame_done)
    );

    // ========================================================
    // 7. FFT CORE
    // ========================================================

    fft64_core fft64_core_inst (
        .clk(clk100),
        .rst(rst),
        .din_r(fft_input_sample),
        .din_i(16'sd0),
        .din_valid(fft_input_valid),
        .dout_r(fft_real),
        .dout_i(fft_imag),
        .dout_valid(fft_output_valid),
        .output_bin(fft_output_bin)
    );

    // ========================================================
    // 8. MAGNITUDE PIPELINE
    // ========================================================

    magnitude_pipe magnitude_inst (
        .clk(clk100),
        .rst(rst),
        .fft_real(fft_real),
        .fft_imag(fft_imag),
        .in_valid(fft_output_valid),
        .in_bin(fft_output_bin),
        .magnitude_out(magnitude_value),
        .out_valid(magnitude_valid),
        .out_bin(magnitude_bin)
    );

    // ========================================================
    // 9. SPECTRUM BUFFER
    // ========================================================

    spectrum_buffer spectrum_buffer_inst (
        .clk(clk100),
        .rst(rst),
        .fft_valid(magnitude_valid),
        .output_bin(magnitude_bin),
        .magnitude_in(magnitude_value),
        .read_addr(buffer_read_addr),
        .magnitude_out(buffer_magnitude),
        .frame_ready(buffer_frame_ready)
    );

    // ========================================================
    // 10. VGA SYNCHRONIZATION
    // ========================================================

    vga_sync vga_sync_inst (
        .clk(clk100),
        .rst(rst),
        .pixel_tick(pixel_tick),
        .hsync(hsync_raw),
        .vsync(vsync_raw),
        .video_on(video_on),
        .pixel_x(pixel_x),
        .pixel_y(pixel_y)
    );

    // ========================================================
    // 11. VGA COORDINATE PIPELINE
    // ========================================================

    always @(posedge clk100) begin
        if (rst) begin
            pixel_x_d <= 10'd0;
            pixel_y_d <= 10'd0;
            video_on_d <= 1'b0;
        end else begin
            pixel_x_d <= pixel_x;
            pixel_y_d <= pixel_y;
            video_on_d <= video_on;
        end
    end

    // ========================================================
    // 12. SPECTRUM RENDERER
    // ========================================================

    spectrum_renderer spectrum_renderer_inst (
        .clk(clk100),
        .pixel_x(pixel_x_d),
        .pixel_y(pixel_y_d),
        .video_on(video_on_d && buffer_frame_ready),
        .magnitude_in(buffer_magnitude),
        .bar_on(bar_on),
        .baseline_on(baseline_on)
    );

    // ========================================================
    // 13. VGA COLOR GENERATOR
    // ========================================================

    vga_color vga_color_inst (
        .video_on(1'b1),
        .bar_on(bar_on),
        .baseline_on(baseline_on),
        .vga_red(color_r),
        .vga_green(color_g),
        .vga_blue(color_b)
    );

    // ========================================================
    // 14. REGISTERED VGA OUTPUTS
    // ========================================================

    always @(posedge clk100) begin
        if (rst) begin
            vga_red_q   <= 4'h0;
            vga_green_q <= 4'h0;
            vga_blue_q  <= 4'h0;

            hsync_pipe <= {PIX_LAT{1'b1}};
            vsync_pipe <= {PIX_LAT{1'b1}};
        end else begin
            vga_red_q   <= color_r;
            vga_green_q <= color_g;
            vga_blue_q  <= color_b;

            hsync_pipe <= {
                hsync_pipe[PIX_LAT-2:0],
                hsync_raw
            };

            vsync_pipe <= {
                vsync_pipe[PIX_LAT-2:0],
                vsync_raw
            };
        end
    end

    assign vga_red   = vga_red_q;
    assign vga_green = vga_green_q;
    assign vga_blue  = vga_blue_q;

    assign vga_hsync = hsync_pipe[PIX_LAT-1];
    assign vga_vsync = vsync_pipe[PIX_LAT-1];

endmodule
