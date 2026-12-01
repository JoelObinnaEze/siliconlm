`ifndef MODEL_BINARY_LANES
    `define MODEL_BINARY_LANES 8
`endif
`ifndef MODEL_DENSE_LANES
    `define MODEL_DENSE_LANES 1
`endif
`ifndef MODEL_SIGN_WIDTH
    `define MODEL_SIGN_WIDTH ((`MODEL_BINARY_LANES == 16) ? 16 : 8)
`endif
