module tangnano20k_micro_external #(
    parameter integer CLOCK_HZ = 27000000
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
    wire [31:0] dq;
    wire drive;
    micro_uart #(.BACKEND(0), .CLOCK_HZ(CLOCK_HZ)) controller (
        .clk(clk), .reset_button(reset_button), .uart_rx_pin(uart_rx_pin), .uart_tx_pin(uart_tx_pin),
        .led(led), .ram_clk(O_sdram_clk), .ram_cke(O_sdram_cke),
        .ram_cmd({O_sdram_ras_n,O_sdram_cas_n,O_sdram_wen_n}),
        .ram_addr(O_sdram_addr), .ram_bank(O_sdram_ba), .ram_dq_in(IO_sdram_dq),
        .ram_dq_out(dq), .ram_dq_enable(drive)
    );
    assign O_sdram_cs_n = 0;
    assign O_sdram_dqm = 0;
    assign IO_sdram_dq = drive ? dq : 32'bz;
endmodule
