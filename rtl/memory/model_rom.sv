module model_rom #(
    parameter integer WIDTH = 8,
    parameter integer DEPTH = 256,
    parameter FILE = "signs.mem",
    parameter integer ADDRESS = $clog2(DEPTH)
) (
    input wire clk,
    input wire enable,
    input wire [ADDRESS-1:0] address,
    output logic [WIDTH-1:0] data
);
    logic [WIDTH-1:0] contents [0:DEPTH-1];
    initial $readmemh(FILE, contents);
    always_ff @(posedge clk)
        if (enable) data <= contents[address];
endmodule
