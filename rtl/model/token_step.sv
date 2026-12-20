`include "model_params.svh"
`include "lane_params.svh"

module token_step #(
    parameter integer BACKEND = `MODEL_BACKEND,
    parameter integer D = `MODEL_DIM,
    parameter integer L = `MODEL_LAYERS,
    parameter integer F = `MODEL_HIDDEN,
    parameter integer C = `MODEL_CONTEXT,
    parameter integer PW = $clog2(C),
    parameter integer SAW = $clog2(`MODEL_SIGN_BYTES)
) (
    input wire clk,
    input wire rst,
    input wire start,
    input wire [7:0] token_id,
    input wire [PW-1:0] position,
    input wire emit_logits,
    output wire busy,
    output wire done,
    output logic [7:0] next_token,
    output wire sign_request,
    input wire sign_ready,
    output wire [SAW-1:0] sign_address,
    input wire sign_valid,
    output wire sign_accept,
    input wire [`MODEL_SIGN_WIDTH-1:0] sign_data,
    output wire fixed_row,
    output wire [7:0] fixed_terms,
    output wire [1:0] parameter_issues,
    output wire read_kv, write_kv, compute_active, memory_wait,
    output wire activation_access, head_active
`ifdef MODEL_SYSTOLIC_PREFILL
    , input wire prepare, use_prepared, input wire [4:0] prep_count, output wire prep_ready
`endif
);
    `include "numerics.svh"
    localparam integer DW = $clog2(D);
    localparam integer FW = $clog2(F);
    localparam integer LW = L > 1 ? $clog2(L) : 1;
    localparam integer WW = $clog2(F/8);
    localparam integer SW = $clog2(`MODEL_ROWS);
    localparam integer NW = $clog2((2*L+1)*D);
    localparam integer KW = $clog2(L*C*D);
    localparam integer VW = $clog2(C*D);
    localparam integer EW = $clog2(`MODEL_VOCAB*D);
    localparam integer BINARY_LANES = `MODEL_BINARY_LANES;
    localparam integer DENSE_LANES = `MODEL_DENSE_LANES;
    localparam integer WORD_BYTES = `MODEL_SIGN_WIDTH/8;
    localparam integer GROUPS = `MODEL_SIGN_WIDTH/BINARY_LANES;
    localparam integer GW = GROUPS > 1 ? $clog2(GROUPS) : 1;
    localparam integer EAW = EW-$clog2(DENSE_LANES);

    typedef enum logic [4:0] {
        IDLE, EMBED_READ, EMBED_WRITE,
        NORM_SUM, NORM_SQRT, NORM_ROOT_WAIT, NORM_GAIN, NORM_PRODUCT, NORM_DIV, NORM_DIV_WAIT,
        LINEAR_ROW, LINEAR_ROUTE, LINEAR_READ, LINEAR_ACCUM, LINEAR_SCALE, LINEAR_WRITE,
        ATTENTION_START, ATTENTION_WAIT,
        HEAD_READ, HEAD_ACCUM, HEAD_COMPARE, FINISH, FACTOR_WAIT, RESTORE_READ, RESTORE_WRITE
    } state_t;
    typedef enum logic [2:0] {Q, K, V, O, UP, DOWN} matrix_t;
    typedef enum logic [1:0] {PRE_ATTN, PRE_FFN, FINAL_NORM} norm_t;
    state_t state;
    matrix_t matrix;
    norm_t norm_phase;
    logic [LW-1:0] layer;
    logic [PW-1:0] pos;
    logic [7:0] token, candidate;
    logic project;
    logic [DW-1:0] channel;
    logic [FW-1:0] row;
    logic [SW-1:0] scale_row;
    logic [WW-1:0] word_index;
    logic [GW-1:0] sign_group;
    logic [SAW-1:0] sign_base;
    logic signed [7:0] x [0:D-1];
    logic signed [7:0] z [0:D-1];
    logic signed [7:0] h [0:F-1];
    logic signed [7:0] q [0:D-1];
    logic [20:0] energy;
    logic [18:0] norm_root;
    logic signed [23:0] norm_product;
    logic signed [15:0] binary_acc;
    logic signed [7:0] y;
    logic signed [31:0] logit, best;
    logic [7:0] winner;

    wire [7:0] embed_data, pos_data;
    wire [8*DENSE_LANES-1:0] embed_word;
    wire [15:0] gain_data, scale_data;
    wire [EW-1:0] embed_address = EW'({state == EMBED_READ ? token : candidate, channel});
    assign embed_data = embed_word[8*(int'(channel) & (DENSE_LANES-1))+:8];
    wire [NW-1:0] gain_address = (norm_phase == FINAL_NORM ? NW'(2*L*D) :
        (NW'(layer) << (DW+1)) + (norm_phase == PRE_FFN ? NW'(D) : NW'(0))) + NW'(channel);
    wire signed [8:0] embed_sum = $signed({embed_data[7], embed_data}) +
                                  $signed({pos_data[7], pos_data});
    wire signed [7:0] embed_value = sat8({{23{embed_sum[8]}}, embed_sum});
    wire signed [8:0] residual_sum = $signed({x[row[DW-1:0]][7], x[row[DW-1:0]]}) +
                                     $signed({y[7], y});
    wire signed [7:0] residual_value = sat8({{23{residual_sum[8]}}, residual_sum});
    wire signed [7:0] activated = y[7] ? 8'sd0 : y;
    wire signed [15:0] square = x[channel] * x[channel];
    wire [31:0] radicand = (32'(energy) + D) << (16-DW);
    wire math_busy, math_done;
    wire signed [31:0] math_result;
    wire signed [7:0] norm_value = sat8(math_result);
    wire [7:0] best_token = logit > best ? candidate : winner;
    wire signed [31:0] head_sum;
    wire [8*DENSE_LANES-1:0] head_vector, q_vector;

    wire [8*BINARY_LANES-1:0] issue_vector;
    wire [BINARY_LANES-1:0] issue_signs;
    wire last_group = sign_group == GW'(GROUPS-1);
    wire signed [31:0] binary_sum, fixed_sum;
    wire fixed_hit;
`ifdef MODEL_FIXED_TILED
    logic [7:0] fixed_part;
`ifdef MODEL_FIXED_TILE_LANES
    localparam integer TILE_LANES = `MODEL_FIXED_TILE_LANES;
`else
    localparam integer TILE_LANES = 4;
`endif
    wire fixed_last_part = fixed_part == (matrix == DOWN ? 8'(F/TILE_LANES-1) : 8'(D/TILE_LANES-1));
`else
    wire fixed_last_part = 1'b1;
`endif
    wire fixed_issue = state == LINEAR_ROUTE && fixed_hit;
    wire [SAW-1:0] mapped_base;
    wire [DW-1:0] attn_channel;
    wire [PW-1:0] attn_pos;
    wire attn_read, attn_value, attn_valid, attn_done;
    wire signed [7:0] attn_out;
    wire [8*DENSE_LANES-1:0] cache_data;
    wire cache_valid;
    wire cache_write = state == LINEAR_WRITE && (matrix == K || matrix == V);
    wire [KW-1:0] cache_address = (KW'(layer) << VW) |
        (cache_write ? KW'({pos, row[DW-1:0]}) : KW'({attn_pos, attn_channel}));
`ifdef SIM_TRACE
    integer trace_fd = 0;
`endif
    wire factor_enabled, factor_valid, factor_accumulating, factor_scale_issue;
    wire signed [7:0] factor_y;
    wire prep_input, prep_first, prep_output, prep_compute;
    wire [7:0] prep_terms;
`ifdef MODEL_SYSTOLIC_PREFILL
    wire prep_accept;
    wire [3:0] prep_token;
    wire [5:0] prep_channel;
    wire signed [7:0] prep_q;
    wire signed [31:0] prep_acc;
    wire signed [23:0] prep_scaled;
    (* ram_style = "block" *) logic signed [7:0] saved_x [0:C*D-1];
    (* ram_style = "block" *) logic signed [7:0] saved_z [0:C*D-1];
    (* ram_style = "block" *) logic signed [7:0] saved_q [0:C*D-1];
    logic signed [7:0] restored_x, restored_z, restored_q;
    assign prep_input = prepare && norm_phase == PRE_ATTN && state == NORM_DIV_WAIT && math_done;
    assign prep_ready = prep_output && 5'(prep_token)+1'b1 == prep_count && prep_channel == 63;
    assign prep_terms = prep_first ? 8'(D) : prep_output ? 8'(`MODEL_PREFILL_RANK) : 8'd0;
    projection_compare #(.SYSTOLIC(1), .RANK(`MODEL_PREFILL_RANK)) prefill (
        .clk(clk), .rst(rst), .tokens(prep_count), .in_data(norm_value), .in_valid(prep_input),
        .in_ready(prep_accept), .out_token(prep_token), .out_channel(prep_channel), .out_acc(prep_acc),
        .out_data(prep_q), .out_valid(prep_output), .out_ready(1'b1), .compute_cycle(prep_compute),
        .clear_cycle(), .intermediate_cycle(), .first_valid(prep_first), .scaled_input(prep_scaled)
    );
    always_ff @(posedge clk) begin
        if (prepare && state == EMBED_WRITE) saved_x[{pos, channel}] <= embed_value;
        if (prep_input) saved_z[{pos, channel}] <= norm_value;
        if (prep_output) saved_q[{prep_token, prep_channel}] <= prep_q;
        if (state == RESTORE_READ) begin
            restored_x <= saved_x[{pos, channel}];
            restored_z <= saved_z[{pos, channel}];
            restored_q <= saved_q[{pos, channel}];
        end
    end
`ifndef SYNTHESIS
    always @(posedge clk) if (!rst && prep_input) assert (prep_accept);
`endif
`else
    assign prep_input = 0, prep_first = 0, prep_output = 0, prep_compute = 0, prep_terms = 0;
`endif
`ifdef MODEL_FACTORS
    wire [FW-1:0] factor_index;
    factor_projection #(.D(D), .F(F)) factors (
        .clk(clk), .rst(rst), .matrix(matrix),
        .start(state == LINEAR_ROW && factor_enabled && row == 0),
        .ready(state == FACTOR_WAIT), .input_index(factor_index),
        .input_value(matrix == DOWN ? h[factor_index] : z[factor_index[DW-1:0]]),
        .enabled(factor_enabled), .valid(factor_valid), .accumulating(factor_accumulating),
        .scale_issue(factor_scale_issue), .y(factor_y)
`ifdef SIM_TRACE
        , .trace_fd(trace_fd), .trace_position(int'(pos)), .trace_layer(int'(layer))
`endif
    );
`else
    assign factor_enabled = 0, factor_valid = 0, factor_accumulating = 0, factor_scale_issue = 0;
    assign factor_y = 0;
`endif

    assign busy = state != IDLE;
    assign done = state == FINISH;
    assign sign_request = BACKEND != 3 && state == LINEAR_READ;
    assign sign_accept = BACKEND != 3 && state == LINEAR_ACCUM && last_group;
    assign sign_address = mapped_base + SAW'(word_index);
    assign fixed_row = (fixed_issue && fixed_last_part) || (state == FACTOR_WAIT && factor_valid) || prep_output;
`ifdef MODEL_FIXED_TILED
    assign fixed_terms = fixed_issue ? 8'(TILE_LANES) : factor_accumulating ? 8'd2 : prep_terms;
`else
    assign fixed_terms = fixed_issue ? (matrix == DOWN ? 8'(F) : 8'(D)) : 8'd0;
`endif
    assign parameter_issues = state == EMBED_READ ? 2'd2 :
        (state == NORM_GAIN || (state == LINEAR_ROW && !factor_enabled) ||
         state == HEAD_READ || factor_scale_issue || prep_input || prep_output) ? 2'd1 : 2'd0;
    assign read_kv = attn_read;
    assign write_kv = cache_write;
    assign head_active = state >= HEAD_READ && state <= HEAD_COMPARE;
    assign memory_wait = (state == LINEAR_READ && !sign_ready) || (state == LINEAR_ACCUM && !sign_valid);
    assign activation_access = state == EMBED_WRITE || state == NORM_SUM || state == NORM_PRODUCT ||
        (state == NORM_DIV_WAIT && math_done) || fixed_issue || (state == LINEAR_ACCUM && sign_valid) ||
        state == LINEAR_WRITE || factor_accumulating || factor_scale_issue || prep_compute ||
        state == RESTORE_READ || state == RESTORE_WRITE ||
        (state == ATTENTION_WAIT && (attn_read || attn_valid)) || state == HEAD_ACCUM;
    assign compute_active = (state >= NORM_SUM && state <= NORM_DIV_WAIT && state != NORM_GAIN) ||
        fixed_issue || (state == LINEAR_ACCUM && sign_valid) || state == LINEAR_SCALE ||
        state == ATTENTION_WAIT || state == HEAD_ACCUM || state == HEAD_COMPARE || state == FACTOR_WAIT ||
        prep_compute;

`ifdef MODEL_PARAMETER_LOGIC
    learned_constants constants (
        .clk(clk),
        .embedding_enable(state == EMBED_READ || state == HEAD_READ),
        .embedding_address(embed_address[EW-1:EW-EAW]), .embedding_data(embed_word),
        .position_enable(state == EMBED_READ), .position_address({pos, channel}), .position_data(pos_data),
        .norm_enable(state == NORM_GAIN), .norm_address(gain_address), .norm_data(gain_data),
        .scales_enable(state == LINEAR_ROW && !factor_enabled), .scales_address(scale_row), .scales_data(scale_data)
    );
`else
    model_rom #(.DEPTH(`MODEL_VOCAB*D/DENSE_LANES), .WIDTH(8*DENSE_LANES), .FILE("embedding.mem")) embedding (
        .clk(clk), .enable(state == EMBED_READ || state == HEAD_READ),
        .address(embed_address[EW-1:EW-EAW]), .data(embed_word)
    );
    model_rom #(.DEPTH(C*D), .FILE("position.mem")) positions (
        .clk(clk), .enable(state == EMBED_READ), .address({pos, channel}), .data(pos_data)
    );
    model_rom #(.DEPTH((2*L+1)*D), .WIDTH(16), .FILE("norm.mem")) gains (
        .clk(clk), .enable(state == NORM_GAIN), .address(gain_address), .data(gain_data)
    );
    model_rom #(.DEPTH(`MODEL_ROWS), .WIDTH(16), .FILE("scales.mem")) scales (
        .clk(clk), .enable(state == LINEAR_ROW), .address(scale_row), .data(scale_data)
    );
`endif
    if (BACKEND == 2 && `MODEL_MAP != 0) begin : g_row_map
        wire [15:0] address;
        model_rom #(.DEPTH(`MODEL_ROWS), .WIDTH(16), .FILE("row_map.mem")) row_map (
            .clk(clk), .enable(state == LINEAR_ROW), .address(scale_row), .data(address)
        );
        assign mapped_base = SAW'(address);
    end else if (BACKEND == 2) begin : g_compact
        assign mapped_base = sign_base - SAW'(4*(D/8));
    end else begin : g_canonical
        assign mapped_base = sign_base;
    end
    if (BACKEND == 2 || BACKEND == 3) begin : g_fixed
`ifdef MODEL_FIXED_TILED
        wire [8*TILE_LANES-1:0] fixed_input;
        for (genvar i = 0; i < TILE_LANES; i = i+1) begin : g_part_input
            wire [FW-1:0] index = (FW'(fixed_part) << $clog2(TILE_LANES)) | FW'(i);
            assign fixed_input[8*i+:8] = matrix == DOWN ? h[index] : z[index[DW-1:0]];
        end
        fixed_tile tile (.x(fixed_input), .row(16'(scale_row)), .part(fixed_part), .hit(fixed_hit), .sum(fixed_sum));
`else
        wire [F*8-1:0] fixed_input;
        for (genvar i = 0; i < F; i = i+1) begin : g_element
            if (i < D) assign fixed_input[8*i+:8] = matrix == DOWN ? h[i] : z[i];
            else assign fixed_input[8*i+:8] = h[i];
        end
        fixed_tile tile (.x(fixed_input), .row(16'(scale_row)), .hit(fixed_hit), .sum(fixed_sum));
`endif
    end else begin : g_dynamic
        assign fixed_hit = 0;
        assign fixed_sum = 0;
    end
    for (genvar i = 0; i < BINARY_LANES; i = i+1) begin : g_binary_lane
        wire [FW-1:0] index = {word_index, 3'b0} + FW'(sign_group)*FW'(BINARY_LANES) + FW'(i);
        assign issue_vector[i*8+:8] = matrix == DOWN ? h[index] : z[index[DW-1:0]];
        assign issue_signs[i] = sign_data[int'(sign_group)*BINARY_LANES+i];
    end
    binary_dot #(.LANES(BINARY_LANES)) dot (
        .activations(issue_vector), .signs(issue_signs), .mask({BINARY_LANES{1'b1}}), .sum(binary_sum)
    );
    for (genvar i = 0; i < DENSE_LANES; i = i+1) begin : g_dense_lane
        assign head_vector[i*8+:8] = z[channel + DW'(i)];
        assign q_vector[i*8+:8] = q[attn_channel + DW'(i)];
    end
    dense_terms #(.LANES(DENSE_LANES)) head_terms (
        .a(head_vector), .b(embed_word), .mask({DENSE_LANES{1'b1}}), .sum(head_sum)
    );

    math_unit norm_math (.clk(clk), .rst(rst), .start(state == NORM_SQRT || state == NORM_DIV),
        .sqrt_op(state == NORM_SQRT), .numerator(state == NORM_SQRT ? $signed(radicand) :
            $signed({{4{norm_product[23]}}, norm_product, 4'b0})), .denominator(norm_root),
        .busy(math_busy), .done(math_done), .result(math_result));
    kv_cache #(.DEPTH(L*C*D), .LANES(DENSE_LANES)
`ifdef MODEL_KV_KEY_BITS
        , .KEY_BITS(`MODEL_KV_KEY_BITS), .VALUE_BITS(`MODEL_KV_VALUE_BITS)
`endif
    ) cache (.clk(clk), .rst(rst), .read(attn_read), .write(cache_write),
        .address(cache_address), .value_bank(cache_write ? matrix == V : attn_value),
        .data_in(y), .data_out(cache_data), .response_valid(cache_valid));

`ifdef SIM_TRACE
    integer cycle_fd = 0;
    string trace_path;
    string cycle_path;
    integer stage_ticks [0:4];
    initial if ($value$plusargs("TRACE=%s", trace_path)) trace_fd = $fopen(trace_path, "w");
    initial if ($value$plusargs("STAGE_CYCLES=%s", cycle_path)) begin
        cycle_fd = $fopen(cycle_path, "w");
        $fdisplay(cycle_fd, "position embed norm linear attention head");
    end
    final if (trace_fd != 0) $fclose(trace_fd);
    final if (cycle_fd != 0) $fclose(cycle_fd);
    always @(posedge clk) if (cycle_fd != 0) begin
        if (rst || (state == IDLE && start)) begin
            for (int i=0; i<5; i=i+1) stage_ticks[i] <= 0;
        end else if (state == FINISH) begin
            $fdisplay(cycle_fd, "%0d %0d %0d %0d %0d %0d", pos,
                stage_ticks[0], stage_ticks[1], stage_ticks[2], stage_ticks[3], stage_ticks[4]);
        end else begin
            if (state >= EMBED_READ && state <= EMBED_WRITE) stage_ticks[0] <= stage_ticks[0] + 1;
            if (state >= NORM_SUM && state <= NORM_DIV_WAIT) stage_ticks[1] <= stage_ticks[1] + 1;
            if ((state >= LINEAR_ROW && state <= LINEAR_WRITE) || state == FACTOR_WAIT)
                stage_ticks[2] <= stage_ticks[2] + 1;
            if (state >= ATTENTION_START && state <= ATTENTION_WAIT) stage_ticks[3] <= stage_ticks[3] + 1;
            if (state >= HEAD_READ && state <= HEAD_COMPARE) stage_ticks[4] <= stage_ticks[4] + 1;
        end
    end
`endif
    attention attn (.clk(clk), .rst(rst), .start(state == ATTENTION_START), .position(pos),
        .q_channel(attn_channel), .q_data(q_vector), .cache_read(attn_read), .cache_value(attn_value),
        .cache_pos(attn_pos), .cache_valid(cache_valid), .cache_data(cache_data),
        .channel_data(attn_out), .output_valid(attn_valid), .done(attn_done)
`ifdef SIM_TRACE
        , .trace_fd(trace_fd), .trace_layer(int'(layer))
`endif
    );

    always_ff @(posedge clk) begin
        if (rst) begin
            state <= IDLE;
            next_token <= 0;
        end else case (state)
            IDLE: if (start) begin
                token <= token_id;
                pos <= position;
                project <= emit_logits;
                channel <= 0;
                layer <= 0;
                scale_row <= 0;
                sign_base <= 0;
                norm_phase <= PRE_ATTN;
                state <=
`ifdef MODEL_SYSTOLIC_PREFILL
                    use_prepared ? RESTORE_READ :
`endif
                    EMBED_READ;
            end
`ifdef MODEL_SYSTOLIC_PREFILL
            RESTORE_READ: state <= RESTORE_WRITE;
            RESTORE_WRITE: begin
                x[channel] <= restored_x;
                z[channel] <= restored_z;
                q[channel] <= restored_q;
                channel <= channel + 1'b1;
                if (&channel) begin
                    matrix <= K;
                    row <= 0;
                    scale_row <= SW'(D);
                    sign_base <= SAW'(D*D/8);
                    state <= LINEAR_ROW;
                end else state <= RESTORE_READ;
            end
`endif
            EMBED_READ: state <= EMBED_WRITE;
            EMBED_WRITE: begin
                x[channel] <= embed_value;
                channel <= channel + 1'b1;
                energy <= 0;
                state <= (&channel) ? NORM_SUM : EMBED_READ;
            end
            NORM_SUM: begin
                energy <= energy + {5'b0, $unsigned(square)};
                channel <= channel + 1'b1;
                if (&channel) state <= NORM_SQRT;
            end
            NORM_SQRT: if (!math_busy) state <= NORM_ROOT_WAIT;
            NORM_ROOT_WAIT: if (math_done) begin
                norm_root <= math_result[18:0];
                state <= NORM_GAIN;
            end
            NORM_GAIN: state <= NORM_PRODUCT;
            NORM_PRODUCT: begin
                norm_product <= x[channel] * $signed(gain_data);
                state <= NORM_DIV;
            end
            NORM_DIV: if (!math_busy) state <= NORM_DIV_WAIT;
            NORM_DIV_WAIT: if (math_done) begin
                z[channel] <= norm_value;
                channel <= channel + 1'b1;
                if (&channel) begin
                    row <= 0;
                    if (norm_phase == FINAL_NORM) begin
                        candidate <= 0;
                        logit <= 0;
                        winner <= 0;
                        best <= -32'sd2147483648;
                        state <= HEAD_READ;
                    end
`ifdef MODEL_SYSTOLIC_PREFILL
                    else if (prepare && norm_phase == PRE_ATTN) state <= FINISH;
`endif
                    else begin
                        matrix <= norm_phase == PRE_ATTN ? Q : UP;
                        state <= LINEAR_ROW;
                    end
                end else state <= NORM_GAIN;
            end
            LINEAR_ROW: begin
                binary_acc <= 0;
                word_index <= 0;
                sign_group <= 0;
`ifdef MODEL_FIXED_TILED
                fixed_part <= 0;
`endif
                state <= factor_enabled ? FACTOR_WAIT : LINEAR_ROUTE;
            end
            FACTOR_WAIT: if (factor_valid) begin
                y <= factor_y;
                state <= LINEAR_WRITE;
            end
            LINEAR_ROUTE: if (fixed_hit) begin
`ifdef MODEL_FIXED_TILED
                binary_acc <= binary_acc + 16'(fixed_sum);
                fixed_part <= fixed_part + 1'b1;
                if (fixed_last_part) state <= LINEAR_SCALE;
`else
                binary_acc <= 16'(fixed_sum);
                state <= LINEAR_SCALE;
`endif
            end else state <= BACKEND == 3 ? FINISH : LINEAR_READ;
            LINEAR_READ: if (sign_ready) state <= LINEAR_ACCUM;
            LINEAR_ACCUM: if (sign_valid) begin
                binary_acc <= binary_acc + 16'(binary_sum);
                if (last_group) begin
                    sign_group <= 0;
                    word_index <= word_index + WW'(WORD_BYTES);
                    if (word_index == (matrix == DOWN ? WW'(F/8-WORD_BYTES) : WW'(D/8-WORD_BYTES)))
                        state <= LINEAR_SCALE;
                    else state <= LINEAR_READ;
                end else sign_group <= sign_group + 1'b1;
            end
            LINEAR_SCALE: begin
                y <= scale_dot({{16{binary_acc[15]}}, binary_acc}, scale_data);
                state <= LINEAR_WRITE;
            end
            LINEAR_WRITE: begin
                scale_row <= scale_row + 1'b1;
                sign_base <= sign_base + (matrix == DOWN ? SAW'(F/8) : SAW'(D/8));
                row <= row + 1'b1;
                if (matrix == Q) q[row[DW-1:0]] <= y;
                if (matrix == O || matrix == DOWN) x[row[DW-1:0]] <= residual_value;
                if (matrix == UP) h[row] <= activated;
                if (row == (matrix == UP ? FW'(F-1) : FW'(D-1))) begin
                    row <= 0;
                    channel <= 0;
                    energy <= 0;
                    case (matrix)
                        Q: begin matrix <= K; state <= LINEAR_ROW; end
                        K: begin matrix <= V; state <= LINEAR_ROW; end
                        V: state <= ATTENTION_START;
                        O: begin norm_phase <= PRE_FFN; state <= NORM_SUM; end
                        UP: begin matrix <= DOWN; state <= LINEAR_ROW; end
                        DOWN: if (layer == LW'(L-1)) begin
                            norm_phase <= FINAL_NORM;
                            state <= project ? NORM_SUM : FINISH;
                        end else begin
                            layer <= layer + 1'b1;
                            norm_phase <= PRE_ATTN;
                            state <= NORM_SUM;
                        end
                        default: state <= FINISH;
                    endcase
                end else state <= LINEAR_ROW;
            end
            ATTENTION_START: state <= ATTENTION_WAIT;
            ATTENTION_WAIT: begin
                if (attn_valid) z[attn_channel] <= attn_out;
                if (attn_done) begin
                    matrix <= O;
                    state <= LINEAR_ROW;
                end
            end
            HEAD_READ: state <= HEAD_ACCUM;
            HEAD_ACCUM: begin
                logit <= logit + head_sum;
                channel <= channel + DW'(DENSE_LANES);
                state <= channel == DW'(D-DENSE_LANES) ? HEAD_COMPARE : HEAD_READ;
            end
            HEAD_COMPARE: begin
                if (logit > best) begin
                    best <= logit;
                    winner <= candidate;
                end
                candidate <= candidate + 1'b1;
                logit <= 0;
                if (candidate == 8'(`MODEL_VOCAB-1)) begin
                    next_token <= best_token;
                    state <= FINISH;
                end else state <= HEAD_READ;
            end
            FINISH: state <= IDLE;
            default: state <= IDLE;
        endcase
    end

`ifndef SYNTHESIS
    if (BACKEND == 3) begin : g_hardwired_assert
        always @(posedge clk) if (!rst) begin
            if (state == LINEAR_ROUTE) assert (fixed_hit);
            assert (state != LINEAR_READ && state != LINEAR_ACCUM);
            assert (!sign_request && !sign_accept);
        end
    end
`endif

`ifdef SIM_TRACE
    always @(posedge clk) if (!rst && trace_fd != 0) begin
        if (state == IDLE && start && position == 0
`ifdef MODEL_SYSTOLIC_PREFILL
            && !use_prepared
`endif
        ) $fdisplay(trace_fd, "request");
`ifdef MODEL_SYSTOLIC_PREFILL
        if (prep_input)
            $fdisplay(trace_fd, "%0d 0 factor_0_pre %0d %0d", pos, channel, $signed(prep_scaled));
        if (prep_first)
            $fdisplay(trace_fd, "%0d 0 factor_0_first %0d %0d", prep_token, prep_channel, $signed(prep_acc));
        if (prep_output) begin
            $fdisplay(trace_fd, "%0d 0 factor_0_second %0d %0d", prep_token, prep_channel, $signed(prep_acc));
            $fdisplay(trace_fd, "%0d 0 q %0d %0d", prep_token, prep_channel, $signed(prep_q));
        end
`endif
        if (state == EMBED_WRITE) $fdisplay(trace_fd, "%0d -1 embedding %0d %0d", pos,
            channel, $signed(embed_value));
        if (state == NORM_DIV_WAIT && math_done) case (norm_phase)
            PRE_ATTN: $fdisplay(trace_fd, "%0d %0d norm_attn %0d %0d", pos, layer, channel, $signed(norm_value));
            PRE_FFN: $fdisplay(trace_fd, "%0d %0d norm_ffn %0d %0d", pos, layer, channel, $signed(norm_value));
            FINAL_NORM: $fdisplay(trace_fd, "%0d -1 norm_final %0d %0d", pos, channel, $signed(norm_value));
            default: ;
        endcase
        if (state == LINEAR_WRITE) case (matrix)
            Q: $fdisplay(trace_fd, "%0d %0d q %0d %0d", pos, layer, row, $signed(y));
            K: $fdisplay(trace_fd, "%0d %0d k %0d %0d", pos, layer, row, $signed(y));
            V: $fdisplay(trace_fd, "%0d %0d v %0d %0d", pos, layer, row, $signed(y));
            O: begin
                $fdisplay(trace_fd, "%0d %0d o %0d %0d", pos, layer, row, $signed(y));
                $fdisplay(trace_fd, "%0d %0d residual_attn %0d %0d", pos, layer, row, $signed(residual_value));
            end
            UP: begin
                $fdisplay(trace_fd, "%0d %0d up %0d %0d", pos, layer, row, $signed(y));
                $fdisplay(trace_fd, "%0d %0d relu %0d %0d", pos, layer, row, $signed(activated));
            end
            DOWN: begin
                $fdisplay(trace_fd, "%0d %0d down %0d %0d", pos, layer, row, $signed(y));
                $fdisplay(trace_fd, "%0d %0d residual_ffn %0d %0d", pos, layer, row, $signed(residual_value));
            end
            default: ;
        endcase
        if (state == HEAD_COMPARE) begin
            $fdisplay(trace_fd, "%0d -1 logits %0d %0d", pos, candidate, $signed(logit));
            if (candidate == 8'(`MODEL_VOCAB-1))
                $fdisplay(trace_fd, "%0d -1 winner 0 %0d", pos, best_token);
        end
    end
`endif
endmodule
