module kv_cache #(
    parameter integer DEPTH = 8192,
    parameter integer LANES = 1,
    parameter integer ADDRESS = $clog2(DEPTH),
    parameter integer KEY_BITS = 8,
    parameter integer VALUE_BITS = 8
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
    function automatic [3:0] compress(input logic signed [7:0] sample);
        logic signed [8:0] wide;
        logic [8:0] magnitude;
        logic [3:0] rounded;
        begin
            wide = 9'(sample);
            magnitude = (wide < 0 ? $unsigned(-wide) : $unsigned(wide)) + 9'd8;
            rounded = magnitude[7:4];
            compress = wide < 0 ? -rounded : rounded[3] ? 4'd7 : rounded;
        end
    endfunction
    wire [KEY_BITS-1:0] key_code;
    wire [VALUE_BITS-1:0] value_code;
    if (KEY_BITS == 4) assign key_code = compress(data_in);
    else assign key_code = data_in;
    if (VALUE_BITS == 4) assign value_code = compress(data_in);
    else assign value_code = data_in;
    logic [VALUE_BITS-1:0] values [0:DEPTH-1];
    wire [8*LANES-1:0] key_out;
    logic [VALUE_BITS-1:0] value_out;
    logic bank_out;
    localparam integer BANK_ADDR = ADDRESS-$clog2(LANES);
    wire [BANK_ADDR-1:0] key_address = address[ADDRESS-1:$clog2(LANES)];
    for (genvar i = 0; i < LANES; i = i+1) begin : g_key_bank
        logic [KEY_BITS-1:0] keys [0:DEPTH/LANES-1];
        logic [KEY_BITS-1:0] data;
        always_ff @(posedge clk) begin
            if (write && !value_bank && (address & ADDRESS'(LANES-1)) == ADDRESS'(i))
                keys[key_address] <= key_code;
            if (read && !value_bank) data <= keys[key_address];
        end
        assign key_out[8*i+:8] = {data, {(8-KEY_BITS){1'b0}}};
    end
    always_ff @(posedge clk) begin
        if (write && value_bank) values[address] <= value_code;
        if (read && value_bank) value_out <= values[address];
        if (read) bank_out <= value_bank;
        response_valid <= !rst && read;
    end
    assign data_out = bank_out ? {{8*(LANES-1){1'b0}}, value_out, {(8-VALUE_BITS){1'b0}}} : key_out;
`ifndef SYNTHESIS
    always @(posedge clk)
        if (!rst) assert (!(read && write));
`endif
endmodule
