
`timescale 1 ns / 1 ps

	module spi_v1_0 #
	(
		// Users to add parameters here

		// User parameters ends
		// Do not modify the parameters beyond this line


		// Parameters of Axi Slave Bus Interface S00_AXI
		parameter integer C_S00_AXI_DATA_WIDTH	= 32,
		parameter integer C_S00_AXI_ADDR_WIDTH	= 4
	)
	(
		// Users to add ports here

		output       sclk,
    	output       mosi,
    	input        miso,
    	output       csn,
		// User ports ends
		// Do not modify the ports beyond this line


		// Ports of Axi Slave Bus Interface S00_AXI
		input wire  s00_axi_aclk,
		input wire  s00_axi_aresetn,
		input wire [C_S00_AXI_ADDR_WIDTH-1 : 0] s00_axi_awaddr,
		input wire [2 : 0] s00_axi_awprot,
		input wire  s00_axi_awvalid,
		output wire  s00_axi_awready,
		input wire [C_S00_AXI_DATA_WIDTH-1 : 0] s00_axi_wdata,
		input wire [(C_S00_AXI_DATA_WIDTH/8)-1 : 0] s00_axi_wstrb,
		input wire  s00_axi_wvalid,
		output wire  s00_axi_wready,
		output wire [1 : 0] s00_axi_bresp,
		output wire  s00_axi_bvalid,
		input wire  s00_axi_bready,
		input wire [C_S00_AXI_ADDR_WIDTH-1 : 0] s00_axi_araddr,
		input wire [2 : 0] s00_axi_arprot,
		input wire  s00_axi_arvalid,
		output wire  s00_axi_arready,
		output wire [C_S00_AXI_DATA_WIDTH-1 : 0] s00_axi_rdata,
		output wire [1 : 0] s00_axi_rresp,
		output wire  s00_axi_rvalid,
		input wire  s00_axi_rready
	);

	// ===============================================================
    // signals
    // ===============================================================
        wire [7:0] clk_div;
    	wire       start;
    	wire [7:0] tx_data;
    	wire [7:0] rx_data;
    	wire       busy;
    	wire       done;

// Instantiation of Axi Bus Interface S00_AXI
	spi_v1_0_S00_AXI # ( 
		.C_S_AXI_DATA_WIDTH(C_S00_AXI_DATA_WIDTH),
		.C_S_AXI_ADDR_WIDTH(C_S00_AXI_ADDR_WIDTH)
	) spi_v1_0_S00_AXI_inst (
		.clk_div(clk_div),
    	.start(start),
    	.tx_data(tx_data),
    	.rx_data(rx_data),
    	.busy(busy),
    	.done(done),
		.S_AXI_ACLK(s00_axi_aclk),
		.S_AXI_ARESETN(s00_axi_aresetn),
		.S_AXI_AWADDR(s00_axi_awaddr),
		.S_AXI_AWPROT(s00_axi_awprot),
		.S_AXI_AWVALID(s00_axi_awvalid),
		.S_AXI_AWREADY(s00_axi_awready),
		.S_AXI_WDATA(s00_axi_wdata),
		.S_AXI_WSTRB(s00_axi_wstrb),
		.S_AXI_WVALID(s00_axi_wvalid),
		.S_AXI_WREADY(s00_axi_wready),
		.S_AXI_BRESP(s00_axi_bresp),
		.S_AXI_BVALID(s00_axi_bvalid),
		.S_AXI_BREADY(s00_axi_bready),
		.S_AXI_ARADDR(s00_axi_araddr),
		.S_AXI_ARPROT(s00_axi_arprot),
		.S_AXI_ARVALID(s00_axi_arvalid),
		.S_AXI_ARREADY(s00_axi_arready),
		.S_AXI_RDATA(s00_axi_rdata),
		.S_AXI_RRESP(s00_axi_rresp),
		.S_AXI_RVALID(s00_axi_rvalid),
		.S_AXI_RREADY(s00_axi_rready)
	);

spi_master u_spi_master(
    .clk(s00_axi_aclk),
    .rst_n(s00_axi_aresetn),
    // internal signals
    .clk_div(clk_div),
    .start(start),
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

	// Add user logic here

	// User logic ends

	endmodule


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
