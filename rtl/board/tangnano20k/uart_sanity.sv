module uart_sanity #(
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
    wire rst, rx_valid, tx_ready;
    wire [7:0] rx_data;
    logic valid, received;
    logic [7:0] data;
    reset_sync reset_unit (.clk(clk), .reset_n(!reset_button), .rst(rst));
    uart_rx #(.BIT_TICKS(BIT_TICKS)) serial_in (
        .clk(clk), .rst(rst), .rx(uart_rx_pin), .valid(rx_valid), .data(rx_data)
    );
    uart_tx #(.BIT_TICKS(BIT_TICKS)) serial_out (
        .clk(clk), .rst(rst), .valid(valid), .ready(tx_ready), .data(data), .tx(uart_tx_pin)
    );
    always_ff @(posedge clk) begin
        if (rst) begin
            valid <= 0;
            received <= 0;
        end else begin
            if (tx_ready) valid <= 0;
            if (rx_valid && (!valid || tx_ready)) begin
                valid <= 1;
                data <= rx_data;
                received <= !received;
            end
        end
    end
    assign led = !received;
endmodule
