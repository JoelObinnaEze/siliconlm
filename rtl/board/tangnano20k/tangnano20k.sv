`include "model_params.svh"

module tangnano20k #(
    parameter integer CLOCK_HZ = 27000000,
    parameter integer BAUD = 115200
) (
    input wire clk,
    input wire reset_button,
    input wire uart_rx_pin,
    output wire uart_tx_pin,
    output wire led
);
    localparam integer BIT_TICKS = (CLOCK_HZ + BAUD/2)/BAUD;
    wire rst, rx_valid, tx_valid, tx_ready, busy, error;
    wire [7:0] rx_data, tx_data;
    reset_sync reset_unit (.clk(clk), .reset_n(!reset_button), .rst(rst));
    uart_rx #(.BIT_TICKS(BIT_TICKS)) serial_in (
        .clk(clk), .rst(rst), .rx(uart_rx_pin), .valid(rx_valid), .data(rx_data)
    );
    uart_tx #(.BIT_TICKS(BIT_TICKS)) serial_out (
        .clk(clk), .rst(rst), .valid(tx_valid), .ready(tx_ready), .data(tx_data), .tx(uart_tx_pin)
    );
    protocol_engine #(.CLOCK_HZ(CLOCK_HZ)) controller (
        .clk(clk), .rst(rst), .rx_valid(rx_valid), .rx_data(rx_data),
        .tx_valid(tx_valid), .tx_ready(tx_ready), .tx_data(tx_data), .busy(busy), .error(error),
        .provisioning_ready(1'b1), .provision_start(), .provision_verify(), .provision_arg(),
        .provision_length(), .provision_payload_index(8'b0), .provision_payload_data(),
        .provision_done(1'b0), .provision_failed(1'b0), .provision_detail(16'b0),
        .external_request(), .external_ready(1'b0),
        .external_address(), .external_valid(1'b0), .external_accept(), .external_cancel(), .external_data(8'b0),
        .external_read_command(1'b0), .external_read_bytes(4'b0)
    );
    assign led = !(busy || error);
endmodule
