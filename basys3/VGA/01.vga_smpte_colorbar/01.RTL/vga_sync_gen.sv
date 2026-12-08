`timescale 1ns / 1ps

module vga_sync_gen (
    input logic clk,
    input logic rst,

    output logic h_sync,
    output logic v_sync,
    output logic de,
    output logic [9:0] x_pixel,
    output logic [9:0] y_pixel
);

    wire rst_locked;
    wire locked, pclk;
    wire [9:0] h_count, v_count;

    pclk_gen_25MHz #(
        .SYS_CLK_HZ(100_000_000),
        .PCLK_HZ   (25_100_000)
    ) u_pclk_gen_25MHz (
        .clk (clk),
        .rst (rst),
        .locked(locked),
        .pclk(pclk)
    );

    assign rst_locked = rst | ~locked;

    pixel_counter #(
        .HORIZONTAL_MAX(800),
        .VERTICAL_MAX  (525)
    ) u_pixel_counter (
        .clk(pclk),
        .rst(rst_locked),
        .pclk(1'b1),
        .h_count(h_count),  // column
        .v_count(v_count)  // row
    );

    vga_decoder #(
        .HORIZONTAL_MAX(800),
        .VERTICAL_MAX  (525)
    ) u_vga_decoder (
        .h_count(h_count),
        .v_count(v_count),
        .h_sync (h_sync),
        .v_sync (v_sync),
        .de     (de),       // display area
        .x_pixel(x_pixel),
        .y_pixel(y_pixel)
    );

endmodule

module pclk_gen_25MHz #(
    parameter SYS_CLK_HZ = 100_000_000,
    parameter PCLK_HZ    = 25_100_000
) (
    input logic clk,
    input logic rst,

    output logic locked,
    output logic pclk
);

    clk_wiz_0 vga_pclk_gen (
        // Clock out ports
        .clk_out1(pclk),    // output clk_out1
        // Status and control signals
        .reset   (rst),     // input reset
        .locked  (locked),  // output locked
        // Clock in ports
        .clk_in1 (clk)
    );  // input clk_in1

    // localparam DIV_RATIO = SYS_CLK_HZ / PCLK_HZ;

    // logic [$clog2(DIV_RATIO) -1 : 0] p_cnt;

    // always_ff @(posedge clk, posedge rst) begin
    //     if (rst) begin
    //         p_cnt <= 0;
    //     end else begin
    //         if (p_cnt == 3) begin
    //             p_cnt <= 0;
    //             pclk  <= 1'b1;
    //         end else begin
    //             p_cnt <= p_cnt + 1;
    //             pclk  <= 1'b0;
    //         end
    //     end
    // end
endmodule

module pixel_counter #(
    parameter HORIZONTAL_MAX = 800,
    parameter VERTICAL_MAX   = 525
) (
    input  logic                               clk,
    input  logic                               rst,
    input  logic                               pclk,
    output logic [$clog2(HORIZONTAL_MAX) -1:0] h_count,  // column
    output logic [  $clog2(VERTICAL_MAX) -1:0] v_count   // row
);

    // horizontal pixel counter
    always_ff @(posedge clk, posedge rst) begin
        if (rst) begin
            h_count <= 0;
        end else begin
            if (pclk) begin
                if (h_count == HORIZONTAL_MAX - 1) begin
                    h_count <= 0;
                end else begin
                    h_count <= h_count + 1;
                end
            end
        end
    end

    // vertical line counter
    always_ff @(posedge clk, posedge rst) begin
        if (rst) begin
            v_count <= 0;
        end else begin
            if (pclk) begin
                if (h_count == HORIZONTAL_MAX - 1) begin
                    if (v_count == VERTICAL_MAX - 1) begin
                        v_count <= 0;
                    end else begin
                        v_count <= v_count + 1;
                    end
                end
            end
        end
    end
endmodule

module vga_decoder #(
    parameter HORIZONTAL_MAX = 800,
    parameter VERTICAL_MAX   = 525
) (
    input  logic [$clog2(HORIZONTAL_MAX) -1:0] h_count,
    input  logic [  $clog2(VERTICAL_MAX) -1:0] v_count,
    output logic                               h_sync,
    output logic                               v_sync,
    output logic                               de,       // display area
    output logic [$clog2(HORIZONTAL_MAX) -1:0] x_pixel,
    output logic [  $clog2(VERTICAL_MAX) -1:0] y_pixel
);

    localparam H_Visible_area = 640;
    localparam H_Front_porch = 16;
    localparam H_Sync_pulse = 96;
    localparam H_Back_porch = 48;
    localparam H_Whole_line = 800;

    localparam V_Visible_area = 480;
    localparam V_Front_porch = 10;
    localparam V_Sync_pulse = 2;
    localparam V_Back_porch = 33;
    localparam V_Whole_line = 525;


    assign x_pixel = h_count;
    assign y_pixel = v_count;
    assign h_sync   = !((h_count >= (H_Visible_area + H_Front_porch))
                       && (h_count < (H_Whole_line - H_Back_porch)));
    assign v_sync   = !((v_count >= (V_Visible_area + V_Front_porch))
                       && (v_count < (V_Whole_line - V_Back_porch)));
    assign de = (h_count < H_Visible_area) && (v_count < V_Visible_area);

endmodule
