`timescale 1ns / 1ps

// spi_master <-> spi_slave 를 직접 연결해서 MISO(슬레이브 -> 마스터) 확인
module tb_spi_system;
    logic       clk = 0;
    logic       rst_n = 0;
    logic [7:0] clk_div = 8'd49;   // SCLK 1MHz
    logic       sclk, mosi, miso, csn;

    // 마스터 쪽
    logic       start = 0;
    logic [7:0] m_tx = 0, m_rx;
    logic       m_busy, m_done;

    // 슬레이브 쪽
    logic [7:0] s_tx = 0, s_rx;
    logic       s_busy, s_done;

    spi_master u_master (.tx_data(m_tx), .rx_data(m_rx), .busy(m_busy), .done(m_done), .*);
    spi_slave  u_slave  (.tx_data(s_tx), .rx_data(s_rx), .busy(s_busy), .done(s_done), .*);

    always #5 clk = ~clk;          // 100MHz

    // 1번 전송 : 마스터는 m 을, 슬레이브는 s 를 보냄
    task send(input [7:0] m, input [7:0] s);
        s_tx = s;
        @(negedge clk);
        m_tx  = m;
        start = 1;
        @(negedge clk);
        start = 0;
        @(posedge s_done);
        #1us;
        $display("MOSI: %h -> %h   MISO: %h -> %h   %s",
                 m, s_rx, s, m_rx, (m_rx == s) ? "OK" : "NG");
    endtask

    initial begin
        #100 rst_n = 1;
        #1us;
        send(8'h3C, 8'hA5);
        send(8'hC3, 8'h96);
        send(8'h00, 8'hFF);
        send(8'hFF, 8'h00);   // 이전 값(FF)이 남아서 섞이는지 확인
        send(8'h55, 8'h81);
        $finish;
    end
endmodule