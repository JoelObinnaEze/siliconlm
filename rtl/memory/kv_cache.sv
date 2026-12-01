module kv_cache #(
    parameter integer DEPTH = 8192,
    parameter integer LANES = 1,
    parameter integer ADDRESS = $clog2(DEPTH)
) (
    input wire clk,
    input wire rst,
    input wire read,
    input wire write,
    input wire [ADDRESS-1:0] address,
    input wire value_bank,
    input wire signed [7:0] data_in,
    output wire [8*LANES-1:0] data_out,
    output logic response_valid
);
    logic signed [7:0] values [0:DEPTH-1];
    wire [8*LANES-1:0] key_out;
    logic [7:0] value_out;
    logic bank_out;
    localparam integer BANK_ADDR = ADDRESS-$clog2(LANES);
    wire [BANK_ADDR-1:0] key_address = address[ADDRESS-1:$clog2(LANES)];
    for (genvar i = 0; i < LANES; i = i+1) begin : g_key_bank
        logic [7:0] keys [0:DEPTH/LANES-1];
        logic [7:0] data;
        always_ff @(posedge clk) begin
            if (write && !value_bank && (address & ADDRESS'(LANES-1)) == ADDRESS'(i))
                keys[key_address] <= data_in;
            if (read && !value_bank) data <= keys[key_address];
        end
        assign key_out[8*i+:8] = data;
    end
    always_ff @(posedge clk) begin
        if (write && value_bank) values[address] <= data_in;
        if (read && value_bank) value_out <= values[address];
        if (read) bank_out <= value_bank;
        response_valid <= !rst && read;
    end
    assign data_out = bank_out ? {{8*(LANES-1){1'b0}}, value_out} : key_out;
`ifndef SYNTHESIS
    always @(posedge clk)
        if (!rst) assert (!(read && write));
`endif
endmodule
