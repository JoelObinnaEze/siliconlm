module sign_rom #(
    parameter integer DEPTH = 256,
    parameter integer WIDTH = 8,
    parameter integer ADDRESS = $clog2(DEPTH)
) (
    input  wire clk,
    input  wire rst,
    input  wire req_valid,
    output wire req_ready,
    input  wire [ADDRESS-1:0] req_address,
    output logic rsp_valid,
    input  wire rsp_ready,
    output wire [WIDTH-1:0] rsp_data
);
    wire accept = req_valid && req_ready;
    assign req_ready = !rsp_valid || rsp_ready;
    model_rom #(.DEPTH(DEPTH), .WIDTH(WIDTH), .ADDRESS(ADDRESS), .FILE("signs.mem")) rom (
        .clk(clk), .enable(accept), .address(req_address), .data(rsp_data)
    );
    always_ff @(posedge clk) begin
        if (rst) rsp_valid <= 0;
        else if (req_ready) rsp_valid <= req_valid;
    end
`ifndef SYNTHESIS
    always @(posedge clk)
        if (!rst && accept) assert (int'(req_address) < DEPTH);
`endif
endmodule
