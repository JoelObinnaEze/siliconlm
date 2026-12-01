module uart_tx #(
    parameter integer BIT_TICKS = 234
) (
    input wire clk,
    input wire rst,
    input wire valid,
    output wire ready,
    input wire [7:0] data,
    output wire tx
);
    localparam integer TW = $clog2(BIT_TICKS);
    logic [TW-1:0] timer;
    logic [3:0] bits;
    logic [9:0] shift;
    assign ready = bits == 0;
    assign tx = ready ? 1'b1 : shift[0];

    always_ff @(posedge clk) begin
        if (rst) bits <= 0;
        else if (ready && valid) begin
            timer <= TW'(BIT_TICKS-1);
            bits <= 10;
            shift <= {1'b1, data, 1'b0};
        end else if (!ready) begin
            if (timer != 0) timer <= timer - 1'b1;
            else begin
                timer <= TW'(BIT_TICKS-1);
                bits <= bits - 1'b1;
                shift <= {1'b1, shift[9:1]};
            end
        end
    end
endmodule
