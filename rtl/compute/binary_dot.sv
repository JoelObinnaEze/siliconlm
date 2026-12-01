module binary_dot #(
    parameter integer LANES = 8
) (
    input  wire [LANES*8-1:0] activations,
    input  wire [LANES-1:0] signs,
    input  wire [LANES-1:0] mask,
    output logic signed [31:0] sum
);
    localparam integer TERM_BITS = 9 + $clog2(LANES);
    wire signed [TERM_BITS-1:0] tree [1:2*LANES-1];
    for (genvar i = 0; i < LANES; i = i + 1) begin : g_lane
        wire signed [TERM_BITS-1:0] operand = {{(TERM_BITS-8){activations[i*8+7]}}, activations[i*8+:8]};
        assign tree[LANES+i] = !mask[i] ? '0 : signs[i] ? operand : -operand;
    end
    for (genvar i = 1; i < LANES; i = i + 1) begin : g_node
        assign tree[i] = tree[2*i] + tree[2*i+1];
    end
    assign sum = {{(32-TERM_BITS){tree[1][TERM_BITS-1]}}, tree[1]};
endmodule
