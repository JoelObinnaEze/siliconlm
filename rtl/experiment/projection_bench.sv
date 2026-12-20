module projection_bench #(
    parameter bit SYSTOLIC = 0,
    parameter integer WIDTH = 8
) (
    input wire clk, rst,
    input wire [4:0] tokens,
    input wire phase,
    input wire [6:0] columns, channels,
    input wire signed [WIDTH-1:0] in_data,
    input wire in_valid,
    output wire in_ready,
    output wire [3:0] out_token,
    output wire [5:0] out_channel,
    output wire signed [31:0] out_acc,
    output wire out_valid,
    input wire out_ready,
    output wire compute_cycle, clear_cycle
);
    typedef enum logic [2:0] {LOAD, CLEAR, FETCH, COMPUTE, WRITE, PAR_WRITE} state_t;
    state_t state;
    logic [4:0] count;
    logic [3:0] base_token, load_token;
    logic [5:0] base_channel, load_col;
    logic [6:0] wave;
    logic [1:0] out_r, out_c;
    localparam integer AW = WIDTH + 7;
    logic signed [AW-1:0] accum [0:3][0:3];
    wire [4:0] valid_rows = count - 5'(base_token);
    wire [1:0] last_r = valid_rows >= 4 ? 2'd3 : 2'(valid_rows)-1'b1;
    wire last_channel = 7'(out_channel) == channels-1'b1;
    wire [6:0] prefetch = state == COMPUTE ? wave + 1'b1 : 0;
    wire [4*WIDTH-1:0] bank_data [0:3];
    for (genvar r = 0; r < 4; r = r+1) begin : g_bank
        wire [5:0] feature = 6'(prefetch-7'(r));
        wire [5:0] address = SYSTOLIC ? {base_token[3:2], feature[5:2]} : {out_token[3:2], prefetch[3:0]};
        for (genvar c = 0; c < 4; c = c+1) begin : g_feature
            (* ram_style = "block" *) logic signed [WIDTH-1:0] samples [0:63];
            logic signed [WIDTH-1:0] data;
            always_ff @(posedge clk) begin
                if (state == LOAD && in_valid && load_token[1:0] == 2'(r) && load_col[1:0] == 2'(c))
                    samples[{load_token[3:2], load_col[5:2]}] <= in_data;
                if (state == FETCH || state == COMPUTE) data <= samples[address];
            end
            assign bank_data[r][WIDTH*c+:WIDTH] = data;
        end
    end
    assign in_ready = state == LOAD;
    assign out_valid = state == WRITE || state == PAR_WRITE;
    assign out_token = base_token + 4'(out_r);
    assign out_channel = base_channel + 6'(out_c);
    assign out_acc = 32'(accum[out_r][out_c]);
    assign compute_cycle = state == COMPUTE;
    assign clear_cycle = state == CLEAR || state == FETCH;
    if (SYSTOLIC) begin : g_array
        logic signed [WIDTH-1:0] right [0:3][0:3];
        logic down [0:3][0:3];
        wire [3:0] top_sign;
        for (genvar c = 0; c < 4; c = c+1) begin : g_coeff
            wire [5:0] coefficient_channel = base_channel + 6'(c);
            q_sign coefficient (.row({phase, coefficient_channel}), .k(6'(wave-7'(c))), .positive(top_sign[c]));
        end
        for (genvar r = 0; r < 4; r = r+1) begin : g_row
            for (genvar c = 0; c < 4; c = c+1) begin : g_col
                wire signed [WIDTH-1:0] operand;
                wire positive;
                wire wave_valid;
                if (c == 0) begin : g_first
                    wire [1:0] feature_lane = 2'(wave-7'(r));
                    assign operand = bank_data[r][WIDTH*feature_lane+:WIDTH];
                end
                else assign operand = right[r][c-1];
                if (r == 0) assign positive = top_sign[c];
                else assign positive = down[r-1][c];
                if (r+c == 0) assign wave_valid = wave < columns;
                else assign wave_valid = wave >= 7'(r+c) && wave < columns + 7'(r+c);
                always_ff @(posedge clk) begin
                    if (state == CLEAR) accum[r][c] <= 0;
                    if (state == COMPUTE) begin
                        right[r][c] <= operand;
                        down[r][c] <= positive;
                        if (r < valid_rows && wave_valid)
                            accum[r][c] <= positive ? accum[r][c] + AW'(operand) : accum[r][c] - AW'(operand);
                    end
                end
            end
        end
    end else begin : g_parallel
        wire [4*WIDTH-1:0] x = bank_data[out_token[1:0]];
        wire signed [31:0] partial;
        wire hit;
        prefill_fixed_tile tiled (.x(x), .row(16'({phase, out_channel})), .part(8'(wave)), .hit(hit), .sum(partial));
        always_ff @(posedge clk) begin
            if (state == CLEAR) accum[out_r][out_c] <= 0;
            if (state == COMPUTE) accum[out_r][out_c] <= accum[out_r][out_c] + AW'(partial);
        end
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            state <= LOAD;
            load_token <= 0;
            load_col <= 0;
        end else case (state)
            LOAD: if (in_valid) begin
                if (load_token == 0 && load_col == 0) count <= tokens;
                load_col <= load_col + 1'b1;
                if (7'(load_col) == columns-1'b1) begin
                    load_col <= 0;
                    load_token <= load_token + 1'b1;
                    if (5'(load_token)+1'b1 == count) begin
                        base_token <= 0;
                        base_channel <= 0;
                        out_r <= 0;
                        out_c <= 0;
                        state <= CLEAR;
                    end
                end
            end
            CLEAR: begin
                wave <= 0;
                state <= FETCH;
            end
            FETCH: state <= COMPUTE;
            COMPUTE: begin
                wave <= wave + 1'b1;
                if (SYSTOLIC && wave == columns + 7'd2 + 7'(last_r)) state <= WRITE;
                if (!SYSTOLIC && wave == (columns >> 2)-1'b1) state <= PAR_WRITE;
            end
            WRITE, PAR_WRITE: if (out_ready) begin
                if (out_c != 3) out_c <= out_c + 1'b1;
                else begin
                    out_c <= 0;
                    if (out_r != last_r) out_r <= out_r + 1'b1;
                    else begin
                        out_r <= 0;
                        base_channel <= last_channel ? 0 : base_channel + 6'd4;
                        if (last_channel) base_token <= base_token + 4'd4;
                    end
                end
                if (last_channel && out_r == last_r && 5'(base_token)+5'(out_r)+1'b1 == count) begin
                    load_token <= 0;
                    state <= LOAD;
                end else if (!SYSTOLIC || (out_c == 3 && out_r == last_r)) state <= CLEAR;
            end
            default: state <= LOAD;
        endcase
    end
endmodule
