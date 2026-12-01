function automatic logic signed [7:0] sat8(input logic signed [31:0] value);
    if (value > 127) return 8'sd127;
    if (value < -128) return -8'sd128;
    return value[7:0];
endfunction

function automatic logic signed [31:0] round_shift(
    input logic signed [63:0] value, input integer bits
);
    logic [63:0] magnitude, rounded;
    begin
        magnitude = value[63] ? $unsigned(-value) : $unsigned(value);
        rounded = (magnitude + (64'd1 << (bits-1))) >> bits;
        return value[63] ? -$signed(rounded[31:0]) : $signed(rounded[31:0]);
    end
endfunction

function automatic logic signed [7:0] scale_dot(
    input logic signed [31:0] sum, input logic [15:0] scale
);
    logic signed [63:0] product;
    begin
        product = sum * $signed({1'b0, scale});
        return sat8(round_shift(product, 16));
    end
endfunction
