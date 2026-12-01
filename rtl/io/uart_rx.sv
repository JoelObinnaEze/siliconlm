module uart_rx #(
    parameter integer BIT_TICKS = 234
) (
    input wire clk,
    input wire rst,
    input wire rx,
    output logic valid,
    output logic [7:0] data
);
    localparam integer TW = $clog2(BIT_TICKS);
    typedef enum logic [1:0] {IDLE, START_BIT, DATA_BITS, STOP_BIT} state_t;
    state_t state;
    (* async_reg = "true" *) logic sync_first, sync_rx;
    logic [TW-1:0] timer;
    logic [2:0] index;
    logic [7:0] shift;

    always_ff @(posedge clk) begin
        if (rst) begin
            sync_first <= 1;
            sync_rx <= 1;
            state <= IDLE;
            valid <= 0;
        end else begin
            sync_first <= rx;
            sync_rx <= sync_first;
            valid <= 0;
            if (state == IDLE) begin
                if (!sync_rx) begin
                    timer <= TW'(BIT_TICKS/2-1);
                    state <= START_BIT;
                end
            end else if (timer != 0) timer <= timer - 1'b1;
            else begin
                timer <= TW'(BIT_TICKS-1);
                case (state)
                    START_BIT: begin
                        index <= 0;
                        state <= sync_rx ? IDLE : DATA_BITS;
                    end
                    DATA_BITS: begin
                        shift[index] <= sync_rx;
                        index <= index + 1'b1;
                        if (&index) state <= STOP_BIT;
                    end
                    STOP_BIT: begin
                        valid <= sync_rx;
                        data <= shift;
                        state <= IDLE;
                    end
                    default: state <= IDLE;
                endcase
            end
        end
    end
endmodule
