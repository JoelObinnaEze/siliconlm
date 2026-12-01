module tangnano20k_external #(
    parameter integer CLOCK_HZ = 27000000,
    parameter integer BAUD = 115200
) (
    input wire clk,
    input wire reset_button,
    input wire uart_rx_pin,
    output wire uart_tx_pin,
    output wire led,
    output wire O_sdram_clk,
    output wire O_sdram_cke,
    output wire O_sdram_cs_n,
    output wire O_sdram_ras_n,
    output wire O_sdram_cas_n,
    output wire O_sdram_wen_n,
    output wire [3:0] O_sdram_dqm,
    output wire [10:0] O_sdram_addr,
    output wire [1:0] O_sdram_ba,
    inout wire [31:0] IO_sdram_dq
);
    localparam integer BIT_TICKS = (CLOCK_HZ + BAUD/2)/BAUD;
    wire rst, rx_valid, tx_valid, tx_ready, busy, error, dq_enable;
    wire [7:0] rx_data, tx_data;
    wire [31:0] dq_out;
    reset_sync reset_unit (.clk(clk), .reset_n(!reset_button), .rst(rst));
    uart_rx #(.BIT_TICKS(BIT_TICKS)) serial_in (
        .clk(clk), .rst(rst), .rx(uart_rx_pin), .valid(rx_valid), .data(rx_data)
    );
    uart_tx #(.BIT_TICKS(BIT_TICKS)) serial_out (
        .clk(clk), .rst(rst), .valid(tx_valid), .ready(tx_ready), .data(tx_data), .tx(uart_tx_pin)
    );
    external_protocol #(.CLOCK_HZ(CLOCK_HZ)) controller (
        .clk(clk), .rst(rst), .rx_valid(rx_valid), .rx_data(rx_data),
        .tx_valid(tx_valid), .tx_ready(tx_ready), .tx_data(tx_data), .busy(busy), .error(error),
        .ram_clk(O_sdram_clk), .ram_cke(O_sdram_cke), .ram_cmd({O_sdram_ras_n, O_sdram_cas_n, O_sdram_wen_n}),
        .ram_addr(O_sdram_addr), .ram_bank(O_sdram_ba), .ram_dq_in(IO_sdram_dq),
        .ram_dq_out(dq_out), .ram_dq_enable(dq_enable)
    );
    assign O_sdram_cs_n = 1'b0;
    assign O_sdram_dqm = 4'b0;
    assign IO_sdram_dq = dq_enable ? dq_out : 32'bz;
    assign led = !(busy || error);
endmodule
