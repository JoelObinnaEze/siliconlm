module reset_sync (
    input wire clk,
    input wire reset_n,
    output wire rst
);
    (* async_reg = "true" *) logic [1:0] reset_pipe = 0;
    always_ff @(posedge clk) reset_pipe <= {reset_pipe[0], reset_n};
    assign rst = !reset_pipe[1];
endmodule
