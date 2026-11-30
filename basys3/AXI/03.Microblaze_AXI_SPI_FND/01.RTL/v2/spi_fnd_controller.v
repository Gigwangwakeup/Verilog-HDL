`timescale 1ns / 1ps

module spi_fnd_controller (
    input clk,
    input rst_n,
    // spi
    input sclk,
    input mosi,
    output miso,
    input csn,
    // fnd controller
    output [7:0] fnd_data,
    output [3:0] fnd_com
);

    wire [7:0] tx_data, rx_data;
    wire busy, done;

    spi_slave u_spi_slave (
        // internal signals
        .tx_data(tx_data),
        .rx_data(rx_data),
        .busy(busy),
        .done(done),
        // external signals
        .sclk(sclk),
        .mosi(mosi),
        .miso(miso),
        .csn(csn)
    );

    fnd_controller u_fnd_controller (
        .clk(clk),
        .rst_n(rst_n),
        .tx_data(tx_data),
        .rx_data(rx_data),
        .busy(busy),
        .done(done),
        .fnd_com(fnd_com),
        .fnd_data(fnd_data)
    );
endmodule

module spi_slave (
    // internal signals
    input [7:0] tx_data,
    output [7:0] rx_data,
    output busy,
    output done,
    // external signals
    input sclk,
    input mosi,
    output miso,
    input csn
);
    // ====================================================================
    // signals
    // ====================================================================
    reg [2:0] rx_cnt = 0, tx_cnt = 0;
    reg [7:0] tx_shift_reg, rx_shift_reg;
    reg [7:0] rx_data_r = 0;
    reg busy_r = 0;
    reg rx_done = 0;

    // ====================================================================
    // assign
    // ====================================================================
    assign miso = (tx_cnt == 0) ? tx_data[7] : tx_shift_reg[7];
    assign busy = busy_r;
    assign done = rx_done;
    assign rx_data = rx_data_r;

    // ====================================================================
    // Main(spi_slave_v2(only run by SCLK))
    // ====================================================================
    always @(posedge sclk, posedge csn) begin  // 수신
        if (csn) begin
            busy_r <= 1'b0;
            rx_cnt <= 3'd0;
        end else begin
            busy_r       <= 1'b1;
            rx_shift_reg <= {rx_shift_reg[6:0], mosi};
            rx_cnt       <= rx_cnt + 1;
            if (rx_cnt == 3'd7) begin
                rx_data_r <= {rx_shift_reg[6:0], mosi};  // 8비트 완성
                rx_done   <= ~rx_done;
            end
        end
    end

    always @(negedge sclk, posedge csn) begin  // 송신
        if (csn) begin
            tx_cnt <= 0;
        end else begin
            tx_cnt <= tx_cnt + 1;
            if (tx_cnt == 3'd0) begin
                tx_shift_reg <= {tx_data[6:0], 1'b0};
            end else begin
                tx_shift_reg <= tx_shift_reg << 1;
            end
        end
    end

    // // syncronizer
    // always @(posedge clk, negedge rst_n) begin
    //     if (!rst_n) begin
    //         csn_r1    <= 1'b1;
    //         csn_r2    <= 1'b1;
    //         csn_sync  <= 1'b1;
    //         sclk_r1   <= 1'b0;
    //         sclk_r2   <= 1'b0;
    //         sclk_sync <= 1'b0;
    //     end else begin
    //         csn_r1   <= csn;
    //         csn_r2   <= csn_r1;
    //         csn_sync <= csn_r2;
    //         if (!csn_sync) begin
    //             sclk_r1   <= sclk;
    //             sclk_r2   <= sclk_r1;
    //             sclk_sync <= sclk_r2;
    //         end
    //     end
    // end

    // always @(posedge clk, negedge rst_n) begin
    //     if (!rst_n) begin
    //         // state <= IDLE;
    //         miso_r <= 1'b1;
    //         tx_shift_reg <= 0;
    //         busy_r <= 1'b0;
    //         done_r <= 1'b0;
    //     end else begin
    //         done_r <= 1'b0;
    //         if (csn_negedge) begin
    //             tx_shift_reg <= {tx_data[6:0],1'b0};
    //             miso_r <= tx_data[7];
    //             busy_r <= 1'b1;
    //         end else if (csn_posedge) begin
    //             busy_r <= 1'b0;
    //             done_r <= 1'b1;
    //             rx_data_r <= rx_shift_reg;
    //         end else if (!csn_sync && sclk_posedge) begin  // 수신
    //             rx_shift_reg <= {rx_shift_reg[6:0], mosi};
    //         end else if (!csn_sync && sclk_negedge) begin  // 송신
    //             miso_r <= tx_shift_reg[7];
    //             tx_shift_reg <= tx_shift_reg << 1;
    //         end
    //     end
    // end
endmodule


module fnd_controller (
    input clk,
    input rst_n,

    output [7:0] tx_data,
    input [7:0] rx_data,
    input busy,
    input done,

    output [3:0] fnd_com,
    output [7:0] fnd_data
);

    wire [3:0] fnd_sel;
    wire [7:0] digit_1, digit_10, digit_100, digit_1000, digit_data;
    wire [7:0] rxd;

    assign tx_data = rx_data;

    fnd_com_sel u_fnd_com_sel (
        .clk(clk),
        .rst_n(rst_n),
        .fnd_sel(fnd_sel)
    );

    spi_receiver u_spi_receiver(
        .clk(clk),
        .rst_n(rst_n),
        .rx_data(rx_data),
        .done(done),
        .rxd(rxd)
    );
    digit_splitter u_digit_splitter (
        .rx_data(rxd),
        .digit_1(digit_1),
        .digit_10(digit_10),
        .digit_100(digit_100),
        .digit_1000(digit_1000)
    );

    mux_4x1 u_mux_4x1 (
        .clk(clk),
        .rst_n(rst_n),
        .digit_1(digit_1),
        .digit_10(digit_10),
        .digit_100(digit_100),
        .digit_1000(digit_1000),
        .fnd_sel(fnd_sel),
        .digit_data(digit_data)
    );

    bcd u_bcd (
        .clk(clk),
        .rst_n(rst_n),
        .fnd_sel(fnd_sel),
        .digit_data(digit_data),
        .fnd_com(fnd_com),
        .fnd_data(fnd_data)
    );

endmodule

module bcd (
    input clk,
    input rst_n,

    input [3:0] fnd_sel,
    input [7:0] digit_data,

    output [3:0] fnd_com,
    output [7:0] fnd_data
);

    reg [3:0] fnd_com_r0, fnd_com_r1;
    reg [7:0] fnd_data_r;

    assign fnd_com  = fnd_com_r1;
    assign fnd_data = fnd_data_r;

    always @(posedge clk, negedge rst_n) begin
        if (!rst_n) begin
            fnd_com_r0 <= 4'hf;
            fnd_com_r1 <= 4'hf;
            fnd_data_r <= 0;
        end else begin
            fnd_com_r0 <= fnd_sel;
            fnd_com_r1 <= fnd_com_r0;
            case (digit_data)
                8'd0: begin
                    fnd_data_r <= 8'hc0;
                end
                8'd1: begin
                    fnd_data_r <= 8'hf9;
                end
                8'd2: begin
                    fnd_data_r <= 8'ha4;
                end
                8'd3: begin
                    fnd_data_r <= 8'hb0;
                end
                8'd4: begin
                    fnd_data_r <= 8'h99;
                end
                8'd5: begin
                    fnd_data_r <= 8'h92;
                end
                8'd6: begin
                    fnd_data_r <= 8'h82;
                end
                8'd7: begin
                    fnd_data_r <= 8'hf8;
                end
                8'd8: begin
                    fnd_data_r <= 8'h80;
                end
                8'd9: begin
                    fnd_data_r <= 8'h90;
                end
                default: begin
                    fnd_data_r <= 8'h88;
                end
            endcase
        end
    end

endmodule

module mux_4x1 (
    input clk,
    input rst_n,

    input [7:0] digit_1,
    input [7:0] digit_10,
    input [7:0] digit_100,
    input [7:0] digit_1000,
    input [3:0] fnd_sel,

    output [7:0] digit_data
);

    reg [7:0] digit_data_r;

    assign digit_data = digit_data_r;

    always @(posedge clk, negedge rst_n) begin
        if (!rst_n) begin
            digit_data_r <= 8'd0;
        end else begin
            case (fnd_sel)
                4'b1110: begin
                    digit_data_r <= digit_1;
                end
                4'b1101: begin
                    digit_data_r <= digit_10;
                end
                4'b1011: begin
                    digit_data_r <= digit_100;
                end
                4'b0111: begin
                    digit_data_r <= digit_1000;
                end
            endcase
        end
    end
endmodule

module fnd_com_sel (
    input clk,
    input rst_n,

    output [3:0] fnd_sel

);

    reg [1:0] fnd_sel_reg;
    reg [$clog2(100_000_000/480) -1 : 0] sel_cnt;

    assign fnd_sel = (fnd_sel_reg == 2'b00) ? 4'b1110 : 
                 (fnd_sel_reg == 2'b01) ? 4'b1101 :
                 (fnd_sel_reg == 2'b10) ? 4'b1011 : 4'b0111;



    always @(posedge clk, negedge rst_n) begin
        if (!rst_n) begin
            fnd_sel_reg <= 2'b0;
            sel_cnt <= 0;
        end else begin
            if (sel_cnt < 208333) begin
                sel_cnt <= sel_cnt + 1;
            end else begin
                sel_cnt <= 0;
                fnd_sel_reg <= fnd_sel_reg + 1;
            end
        end
    end



endmodule

module digit_splitter (
    input [7:0] rx_data,

    output [7:0] digit_1,
    output [7:0] digit_10,
    output [7:0] digit_100,
    output [7:0] digit_1000
);

    assign digit_1    = rx_data % 10;
    assign digit_10   = (rx_data / 10) % 10;
    assign digit_100  = (rx_data / 100) % 10;
    assign digit_1000 = rx_data / 1000;
endmodule

module spi_receiver (
    input clk,
    input rst_n,
    input [7:0] rx_data,
    input done,

    output [7:0] rxd
);
    reg done_prev, done_reg1, done_reg2;
    reg [7:0] rxd_r;
    always @(posedge clk, negedge rst_n) begin
        if(!rst_n) begin
            done_prev <= 0;
            done_reg1 <= 0;
            done_reg2 <= 0;
            rxd_r <= 8'd0;
        end else begin
            done_reg1 <= done;
            done_reg2 <= done_reg1;
            done_prev <= done_reg2;
            if(done_reg2 != done_prev) begin
                rxd_r <= rx_data;
            end
        end
    end
    assign rxd = rxd_r;
endmodule
