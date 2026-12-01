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
    logic signed [31:0] partial, total;
    wire signed [15:0] product [0:LANES-1];

    for (genvar i = 0; i < LANES; i = i + 1) begin : g_lane
        assign product[i] = $signed(a[i*8+:8]) * $signed(b[i*8+:8]);
    end
    always_comb begin
        partial = 0;
        for (integer i = 0; i < LANES; i = i+1)
            if (mask[i]) partial = partial + {{16{product[i][15]}}, product[i]};
        total = (first ? 32'sd0 : accumulator) + partial;
    end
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
