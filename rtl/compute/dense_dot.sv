module dense_dot #(
    parameter integer LANES = 4
) (
    input  wire clk,
    input  wire rst,
    input  wire valid,
    output wire ready,
    input  wire first,
    input  wire last,
    input  wire [LANES*8-1:0] a,
    input  wire [LANES*8-1:0] b,
    input  wire [LANES-1:0] mask,
    output logic result_valid,
    input  wire result_ready,
    output logic signed [31:0] result
);
    logic signed [31:0] accumulator;
    wire signed [31:0] partial;
    wire signed [31:0] total = (first ? 32'sd0 : accumulator) + partial;
    dense_terms #(.LANES(LANES)) terms (.a(a), .b(b), .mask(mask), .sum(partial));
    assign ready = !result_valid || result_ready;
    always_ff @(posedge clk) begin
        if (rst) begin
            accumulator <= 0;
            result_valid <= 0;
            result <= 0;
        end else begin
            if (result_ready) result_valid <= 0;
            if (valid && ready) begin
                accumulator <= total;
                if (last) begin
                    result <= total;
                    result_valid <= 1;
                end
            end
        end
    end
endmodule
