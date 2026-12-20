module projection_route #(
    parameter integer CLOCK_HZ = 27000000,
    parameter bit SYSTOLIC = 0,
    parameter integer RANK = 0
) (
    input wire clk, reset_button, uart_rx_pin,
    output wire uart_tx_pin, led
);
    logic [7:0] input_shift;
    logic [2:0] input_count;
    wire ready, valid;
    wire [3:0] token;
    wire [5:0] channel;
    wire signed [31:0] accumulator;
    wire signed [7:0] data;
    logic parity;
    always_ff @(posedge clk) begin
        if (!reset_button) begin
            input_count <= 0;
            parity <= 0;
        end else begin
            if (ready) begin
                input_shift <= {input_shift[6:0], uart_rx_pin};
                input_count <= input_count + 1'b1;
            end
            if (valid && uart_rx_pin) parity <= parity ^ ^{token, channel, accumulator, data};
        end
    end
    assign uart_tx_pin = parity;
    assign led = ready;
    projection_compare #(.SYSTOLIC(SYSTOLIC), .RANK(RANK)) projection (
        .clk(clk), .rst(!reset_button), .tokens({1'b0, input_shift[3:0]} + 5'd1),
        .in_data(input_shift), .in_valid(input_count == 7), .in_ready(ready),
        .out_token(token), .out_channel(channel), .out_acc(accumulator), .out_data(data),
        .out_valid(valid), .out_ready(uart_rx_pin), .compute_cycle(), .clear_cycle(), .intermediate_cycle(),
        .first_valid(), .scaled_input()
    );
endmodule
