`timescale 1ns / 1ps

module top_vga_rgb(
    input logic clk,
    input logic rst,
    input logic sw_color_bar,
    output logic h_sync,
    output logic v_sync,
    output logic [3:0] port_red,
    output logic [3:0] port_green,
    output logic [3:0] port_blue
    );

    logic de;
    logic [9:0] x_pixel;
    logic [9:0] y_pixel;


    vga_sync_gen u_vga_sync_gen(
    .clk(clk),
    .rst(rst),
    .h_sync(h_sync),
    .v_sync(v_sync),
    .de(de),
    .x_pixel(x_pixel),
    .y_pixel(y_pixel)
);

vga_rgb_sw u_vga_rgb_sw(
    .sw_color_bar(sw_color_bar),
    .de(de),
    .x_pixel(x_pixel),
    .y_pixel(y_pixel),
    .port_red(port_red),
    .port_green(port_green),
    .port_blue(port_blue)
    );
endmodule
