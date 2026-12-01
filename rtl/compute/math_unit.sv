// Integer floor square root or signed rounded division, one request at a time.
module math_unit (
    input  wire clk,
    input  wire rst,
    input  wire start,
    input  wire sqrt_op,
    input  wire signed [31:0] numerator,
    input  wire [18:0] denominator,
    output logic busy,
    output logic done,
    output logic signed [31:0] result
);
    logic square_root, negative;
    logic [5:0] remaining;
    logic [31:0] source, quotient;
    logic [19:0] remainder;
    logic [18:0] divisor;
    logic [31:0] abs_numerator, half_divisor;
    logic [19:0] shifted, trial, residual;
    logic [31:0] digit;

    always_comb begin
        abs_numerator = numerator[31] ? $unsigned(-numerator) : $unsigned(numerator);
        half_divisor = {14'b0, denominator[18:1]};
        if (square_root) begin
            shifted = {remainder[17:0], source[31:30]};
            trial = {2'b00, quotient[15:0], 2'b01};
        end else begin
            shifted = {remainder[18:0], source[31]};
            trial = {1'b0, divisor};
        end
        residual = shifted >= trial ? shifted - trial : shifted;
        digit = {quotient[30:0], shifted >= trial};
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            busy <= 0;
            done <= 0;
            result <= 0;
        end else begin
            done <= 0;
            if (start && !busy) begin
                square_root <= sqrt_op;
                negative <= !sqrt_op && numerator[31];
                divisor <= denominator;
                source <= sqrt_op ? $unsigned(numerator) : abs_numerator + half_divisor;
                quotient <= 0;
                remainder <= 0;
                remaining <= sqrt_op ? 6'd16 : 6'd32;
                busy <= 1;
            end else if (busy) begin
                remainder <= residual;
                quotient <= digit;
                source <= square_root ? source << 2 : source << 1;
                remaining <= remaining - 1'b1;
                if (remaining == 1) begin
                    result <= negative ? -$signed(digit) : $signed(digit);
                    busy <= 0;
                    done <= 1;
                end
            end
        end
    end
`ifndef SYNTHESIS
    always @(posedge clk)
        if (!rst && start && !busy && !sqrt_op) assert (denominator != 0);
`endif
endmodule
