`include "model_params.svh"

module storage_probe (
    input wire clk,
    input wire rst,
    input wire enable,
    input wire write,
    input wire select_v,
    input wire [13:0] address,
    input wire signed [7:0] data,
    input wire [63:0] vector,
    output wire signed [7:0] kv,
    output wire kv_valid,
    output wire [7:0] embedding,
    output logic [7:0] scratch_data,
    output wire signed [31:0] dot
);
    localparam integer KV_DEPTH = `MODEL_LAYERS * `MODEL_CONTEXT * `MODEL_DIM;
    localparam integer EMBED_DEPTH = `MODEL_DIM * `MODEL_VOCAB;
    wire [7:0] signs;
    logic [7:0] scratch [0:2047];
    model_rom #(.DEPTH(EMBED_DEPTH), .FILE("embedding.mem")) rom (
        .clk(clk), .enable(enable), .address(address[$clog2(EMBED_DEPTH)-1:0]), .data(embedding)
    );
    model_rom #(.DEPTH(`MODEL_ROM_BYTES), .FILE("signs.mem")) sign_data (
        .clk(clk), .enable(enable), .address(address[$clog2(`MODEL_ROM_BYTES)-1:0]), .data(signs)
    );
    kv_cache #(.DEPTH(KV_DEPTH)) cache (
        .clk(clk), .rst(rst), .read(enable && !write), .write(enable && write),
        .address(address[$clog2(KV_DEPTH)-1:0]), .value_bank(select_v),
        .data_in(data), .data_out(kv), .response_valid(kv_valid)
    );
    always_ff @(posedge clk) begin
        if (enable && write) scratch[address[10:0]] <= data;
        if (enable && !write) scratch_data <= scratch[address[10:0]];
    end
    binary_dot dot_unit (.activations(vector), .signs(signs), .mask(8'hff), .sum(dot));
endmodule
