module tangnano20k_micro #(
    parameter integer BACKEND = 1,
    parameter integer FIXED_LANES = 16,
    parameter integer CLOCK_HZ = 27000000
) (
    input wire clk,
    input wire reset_button,
    input wire uart_rx_pin,
    output wire uart_tx_pin,
    output wire led
);
    micro_uart #(.BACKEND(BACKEND), .FIXED_LANES(FIXED_LANES), .CLOCK_HZ(CLOCK_HZ)) controller (
        .clk(clk), .reset_button(reset_button), .uart_rx_pin(uart_rx_pin), .uart_tx_pin(uart_tx_pin),
        .led(led), .ram_clk(), .ram_cke(), .ram_cmd(), .ram_addr(), .ram_bank(), .ram_dq_in(32'b0),
        .ram_dq_out(), .ram_dq_enable()
    );
endmodule
