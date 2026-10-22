
`timescale 1ns/1ps

module vga_sync (
    input  wire       clk,
    input  wire       rst,

    output reg [9:0]  pixel_x,
    output reg [9:0]  pixel_y,
    output wire       hsync,
    output wire       vsync,
    output wire       video_on
);

    // 640x480 VGA timing at approximately 60 Hz.
    // Pixel clock should be approximately 25.175 MHz.
    localparam H_VISIBLE = 640;
    localparam H_FRONT   = 16;
    localparam H_SYNC    = 96;
    localparam H_BACK    = 48;
    localparam H_TOTAL   = 800;

    localparam V_VISIBLE = 480;
    localparam V_FRONT   = 10;
    localparam V_SYNC    = 2;
    localparam V_BACK    = 33;
    localparam V_TOTAL   = 525;

    reg [9:0] h_count;
    reg [9:0] v_count;

    always @(posedge clk) begin
        if (rst) begin
            h_count <= 0;
            v_count <= 0;
        end else begin
            if (h_count == H_TOTAL - 1) begin
                h_count <= 0;

                if (v_count == V_TOTAL - 1)
                    v_count <= 0;
                else
                    v_count <= v_count + 1'b1;
            end else begin
                h_count <= h_count + 1'b1;
            end
        end
    end

    // Coordinates identify the current timing position.
    always @(*) begin
        pixel_x = h_count;
        pixel_y = v_count;
    end

    // VGA sync pulses are active-low.
    assign hsync = ~((h_count >= H_VISIBLE + H_FRONT) &&
                     (h_count <  H_VISIBLE + H_FRONT + H_SYNC));

    assign vsync = ~((v_count >= V_VISIBLE + V_FRONT) &&
                     (v_count <  V_VISIBLE + V_FRONT + V_SYNC));

    assign video_on = (h_count < H_VISIBLE) &&
                      (v_count < V_VISIBLE);

endmodule
