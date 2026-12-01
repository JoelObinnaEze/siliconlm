module kv_cache #(
    parameter integer DEPTH = 8192,
    parameter integer ADDRESS = $clog2(DEPTH)
) (
    input wire clk,
    input wire rst,
    input wire read,
    input wire write,
    input wire [ADDRESS-1:0] address,
    input wire value_bank,
    input wire signed [7:0] data_in,
    output wire signed [7:0] data_out,
    output logic response_valid
);
    logic signed [7:0] keys [0:DEPTH-1];
    logic signed [7:0] values [0:DEPTH-1];
    logic signed [7:0] key_out, value_out;
    logic bank_out;
    always_ff @(posedge clk) begin
        if (write && !value_bank) keys[address] <= data_in;
        if (write && value_bank) values[address] <= data_in;
        if (read && !value_bank) key_out <= keys[address];
        if (read && value_bank) value_out <= values[address];
        if (read) bank_out <= value_bank;
        response_valid <= !rst && read;
    end
    assign data_out = bank_out ? value_out : key_out;
`ifndef SYNTHESIS
    always @(posedge clk)
        if (!rst) assert (!(read && write));
`endif
endmodule
