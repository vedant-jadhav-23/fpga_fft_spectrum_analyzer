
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
    wire [15:0] buffer_magnitude;
    wire buffer_frame_ready;

    wire [9:0] pixel_x;
    wire [9:0] pixel_y;
    wire video_on;

    // Delayed VGA coordinates: align with synchronous buffer read
    reg [9:0] pixel_x_d;
    reg [9:0] pixel_y_d;
    reg       video_on_d;

    wire [5:0] buffer_read_addr;
    wire [5:0] renderer_bin_addr;

    wire bar_on;
    wire baseline_on;

    // Read the bin corresponding to the current VGA pixel.
    // Each bin occupies 10 horizontal pixels.
    assign buffer_read_addr =
        (pixel_x < 10'd640) ? (pixel_x / 10) : 6'd63;

    // 1. Clock enable generator
    clock_enable_gen clock_enable_inst (
        .clk(clk100),
        .rst(rst),
        .sample_tick(sample_tick),
        .pixel_tick(pixel_tick)
    );

    // 2. Tone generator
    tone_generator tone_generator_inst (
        .clk(clk100),
        .rst(rst),
        .sample_tick(sample_tick),
        .tone_bin(sw[5:0]),
        .sample_out(tone_sample),
        .sample_valid(tone_valid)
    );

    // 3. Input multiplexer
    input_mux input_mux_inst (
        .source_select(sw[6]),
        .tone_sample_in(tone_sample),
        .tone_valid_in(tone_valid),
        .mic_sample_in(16'sd0),
        .mic_valid_in(1'b0),
        .sample_out(selected_sample),
        .sample_valid_out(selected_valid)
    );

    // 4. Sample controller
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

    // 5. FFT core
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

    // 6. Magnitude calculator
    magnitude magnitude_inst (
        .fft_real(fft_real),
        .fft_imag(fft_imag),
        .magnitude_out(magnitude_value)
    );

    // 7. Spectrum buffer
    spectrum_buffer spectrum_buffer_inst (
        .clk(clk100),
        .rst(rst),
        .fft_valid(fft_output_valid),
        .output_bin(fft_output_bin),
        .magnitude_in(magnitude_value),
        .read_addr(buffer_read_addr),
        .magnitude_out(buffer_magnitude),
        .frame_ready(buffer_frame_ready)
    );

    // 8. VGA synchronization
    vga_sync vga_sync_inst (
        .clk(clk100),
        .rst(rst),
        .pixel_tick(pixel_tick),
        .hsync(vga_hsync),
        .vsync(vga_vsync),
        .video_on(video_on),
        .pixel_x(pixel_x),
        .pixel_y(pixel_y)
    );

    // 9. Delay VGA coordinates by one master-clock cycle.
    // The buffer reads synchronously, so its output corresponds
    // to the coordinates captured on the same clock edge.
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

    // 10. Spectrum renderer
    spectrum_renderer spectrum_renderer_inst (
        .pixel_x(pixel_x_d),
        .pixel_y(pixel_y_d),
        .video_on(video_on_d && buffer_frame_ready),
        .magnitude_in(buffer_magnitude),
        .bin_addr(renderer_bin_addr),
        .bar_on(bar_on),
        .baseline_on(baseline_on)
    );

    // 11. VGA color generator
    vga_color vga_color_inst (
        .video_on(video_on_d && buffer_frame_ready),
        .bar_on(bar_on),
        .baseline_on(baseline_on),
        .vga_red(vga_red),
        .vga_green(vga_green),
        .vga_blue(vga_blue)
    );

endmodule
