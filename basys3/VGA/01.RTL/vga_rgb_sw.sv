`timescale 1ns / 1ps

module vga_rgb_sw(
    input logic sw_color_bar,
    input logic de,
    input logic [9:0] x_pixel,
    input logic [9:0] y_pixel,
    output logic [3:0] port_red,
    output logic [3:0] port_green,
    output logic [3:0] port_blue
    );
    
    logic [3:0] red, green, blue;

    assign port_red = (sw_color_bar && de) ? red : 4'b0000;
    assign port_green = (sw_color_bar && de) ? green : 4'b0000;
    assign port_blue = (sw_color_bar && de) ? blue : 4'b0000;

        always_comb begin
        if((x_pixel < 91) && (y_pixel < 320)) begin // white
            red = 4'hb;
            green = 4'hb;
            blue = 4'hb;
        end 
        if ((x_pixel >= 91) && (x_pixel < 182) && (y_pixel < 320)) begin // yellow
            red = 4'hb;
            green = 4'hb;
            blue = 4'h0;
        end
        if ((x_pixel >= 182) && (x_pixel < 273) && (y_pixel < 320)) begin // cyan
            red = 4'h0;
            green = 4'hb;
            blue = 4'hb;
        end
        if ((x_pixel >= 273) && (x_pixel < 364) && (y_pixel < 320)) begin // green
            red = 4'h0;
            green = 4'hb;
            blue = 4'h0;
        end
        if ((x_pixel >= 364) && (x_pixel < 455) && (y_pixel < 320)) begin // magenta
            red = 4'hb;
            green = 4'h0;
            blue = 4'hb;
        end
        if ((x_pixel >= 455) && (x_pixel < 546) && (y_pixel < 320)) begin // red
            red = 4'hb;
            green = 4'h0;
            blue = 4'h0;
        end
        if ((x_pixel >= 546) && (x_pixel <= 639) && (y_pixel < 320)) begin // blue
            red = 4'h0;
            green = 4'h0;
            blue = 4'hb;
        end
        if ((x_pixel < 91) && (y_pixel >= 320) && (y_pixel  < 360)) begin
            red = 4'h0;
            green = 4'h0;
            blue = 4'hb;
        end
        if ((x_pixel >= 91) && (x_pixel < 182) && (y_pixel >= 320) && (y_pixel  < 360)) begin
            red = 4'h1;
            green = 4'h1;
            blue = 4'h1;
        end
        if ((x_pixel >= 182) && (x_pixel < 273) && (y_pixel >= 320) && (y_pixel  < 360)) begin
            red = 4'hb;
            green = 4'h0;
            blue = 4'hb;
        end
        if ((x_pixel >= 273) && (x_pixel < 364) && (y_pixel >= 320) && (y_pixel  < 360)) begin
            red = 4'h1;
            green = 4'h1;
            blue = 4'h1;
        end
        if ((x_pixel >= 364) && (x_pixel < 455) && (y_pixel >= 320) && (y_pixel  < 360)) begin
            red = 4'h0;
            green = 4'hb;
            blue = 4'hb;
        end
        if ((x_pixel >= 455) && (x_pixel < 546) && (y_pixel >= 320) && (y_pixel  < 360)) begin
            red = 4'h1;
            green = 4'h1;
            blue = 4'h1;
        end
        if ((x_pixel >= 546) && (x_pixel <= 639) && (y_pixel >= 320) && (y_pixel  < 360)) begin
            red = 4'hb;
            green = 4'hb;
            blue = 4'hb;
        end
        if ((x_pixel < 113) && (y_pixel >= 360) && (y_pixel <= 479)) begin
            red = 4'h0;
            green = 4'h3;
            blue = 4'h6;
        end
        if ((x_pixel >= 113) && (x_pixel < 226) && (y_pixel >= 360) && (y_pixel <= 479)) begin
            red = 4'hf;
            green = 4'hf;
            blue = 4'hf;
        end
        if ((x_pixel >= 226) && (x_pixel < 339) && (y_pixel >= 360) && (y_pixel <= 479)) begin
            red = 4'h4;
            green = 4'h1;
            blue = 4'h7;
        end
        if ((x_pixel >= 339) && (x_pixel < 455) && (y_pixel >= 360) && (y_pixel <= 479)) begin
            red = 4'h1;
            green = 4'h1;
            blue = 4'h1;
        end
        if ((x_pixel >= 455) && (x_pixel < 485) && (y_pixel >= 360) && (y_pixel <= 479)) begin
            red = 4'h0;
            green = 4'h0;
            blue = 4'h0;
        end
        if ((x_pixel >= 485) && (x_pixel < 515) && (y_pixel >= 360) && (y_pixel <= 479)) begin
            red = 4'h1;
            green = 4'h1;
            blue = 4'h1;
        end
        if ((x_pixel >= 515) && (x_pixel < 546) && (y_pixel >= 360) && (y_pixel <= 479)) begin
            red = 4'h2;
            green = 4'h2;
            blue = 4'h2;
        end
        if ((x_pixel >= 546) && (x_pixel <= 639) && (y_pixel >= 360) && (y_pixel <= 479)) begin
            red = 4'h0;
            green = 4'h0;
            blue = 4'h0;
        end
    end
endmodule
