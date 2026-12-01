module dense_terms #(
    parameter integer LANES = 1
) (
    input wire [LANES*8-1:0] a,
    input wire [LANES*8-1:0] b,
    input wire [LANES-1:0] mask,
    output logic signed [31:0] sum
);
    wire signed [15:0] product [0:LANES-1];
    for (genvar i = 0; i < LANES; i = i + 1) begin : g_lane
        assign product[i] = $signed(a[i*8+:8]) * $signed(b[i*8+:8]);
    end
    always_comb begin
        sum = 0;
        for (integer i = 0; i < LANES; i = i+1)
            if (mask[i]) sum = sum + {{16{product[i][15]}}, product[i]};
    end
endmodule
