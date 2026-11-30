`timescale 1ns / 1ps

module spi_master (
    input        clk,
    input        rst_n,
    // internal signals
    input  [7:0] clk_div,
    input        start,
    input  [7:0] tx_data,
    output [7:0] rx_data,
    output       busy,
    output       done,
    // external signals
    output       sclk,
    output       mosi,
    input        miso,
    output       csn
);
    // ====================================================================
    // Local Parameters
    // ====================================================================
    localparam IDLE = 0, START = 1, DATA = 2, STOP = 3;

    reg [1:0] state;

    reg sclk_r, busy_r, done_r, mosi_r, csn_r;
    reg [7:0] tx_shift_reg, rx_shift_reg, rx_data_r;
    reg [2:0] bit_cnt;
    reg half_tick;
    reg step;
    reg [7:0] clk_div_r, half_tick_cnt;

    assign sclk = sclk_r;
    assign busy = busy_r;
    assign done = done_r;
    assign mosi = mosi_r;
    assign csn = csn_r;
    assign rx_data = rx_data_r;

    // 분주기(clock div)
    // SCLK = sys_clk / (2 * (clk_div + 1))
    // clk_div = (sysclk / SCLK) / 2 - 1
    // SCLK = 1Mbps => 100_000_000 / (2 * 49 + 1))
    // clk_div = (100_000_000 / 1_000_000) / 2 - 1
    always @(posedge clk, negedge rst_n) begin
        if (!rst_n) begin
            half_tick <= 1'b0;
            half_tick_cnt <= 0;
        end else begin
            if (state == DATA) begin
                if (half_tick_cnt == clk_div_r) begin
                    half_tick_cnt <= 0;
                    half_tick <= 1'b1;
                end else begin
                    half_tick_cnt <= half_tick_cnt + 1;
                    half_tick <= 1'b0;
                end
            end else begin
                half_tick <= 1'b0;
                half_tick_cnt <= 0;
            end
        end
    end

    always @(posedge clk, negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE;
            sclk_r <= 1'b0;
            busy_r <= 1'b0;
            done_r <= 1'b0;
            csn_r <= 1'b1;
            mosi_r <= 1'b1;
            tx_shift_reg <= 7'd0;
            rx_shift_reg <= 7'd0;
            bit_cnt <= 3'd0;
            sclk_r  <= 1'b0;
            step    <= 1'b0;
            //rx_data_r   <= 7'hff;
            clk_div_r   <= 0;
        end else begin
            case (state)
                IDLE: begin
                    sclk_r <= 1'b0;
                    mosi_r <= 1'b1;
                    csn_r  <= 1'b1;
                    busy_r <= 1'b0;
                    done_r <= 1'b0;
                    if (start) begin
                        state   <= START;
                        clk_div_r   <= clk_div;
                        tx_shift_reg <= tx_data;
                        busy_r  <= 1'b1;
                        csn_r   <= 1'b0;
                        bit_cnt <= 3'd0;
                        step    <= 1'b0;
                    end
                end
                START: begin
                    state <= DATA;
                    mosi_r <= tx_shift_reg[7];
                    tx_shift_reg <= tx_shift_reg << 1;
                end
                DATA: begin
                    if (half_tick) begin
                        sclk_r <= ~sclk_r;
                        if (!step) begin  // 수신 구간
                            step <= 1'b1;
                            rx_shift_reg <= {rx_shift_reg[6:0], miso};
                        end else begin  // 송신 구간
                            step <= 1'b0;
                            if (bit_cnt < 3'd7) begin
                                mosi_r <= tx_shift_reg[7];
                                tx_shift_reg <= tx_shift_reg << 1;
                                bit_cnt <= bit_cnt + 1;
                            end else begin
                                state <= STOP;
                                rx_data_r <= rx_shift_reg;
                            end
                        end
                    end
                end
                STOP: begin
                    state  <= IDLE;
                    sclk_r <= 1'b0;
                    busy_r <= 1'b0;
                    csn_r  <= 1'b1;
                    done_r <= 1'b1;
                    mosi_r <= 1'b1;
                end
                default: begin
                    state <= IDLE;
                end
            endcase
        end
    end
endmodule
