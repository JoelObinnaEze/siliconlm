`include "model_params.svh"
`include "lane_params.svh"

module attention #(
    parameter integer D = `MODEL_DIM,
    parameter integer C = `MODEL_CONTEXT,
    parameter integer DH = `MODEL_HEAD_DIM,
    parameter integer DW = $clog2(D),
    parameter integer PW = $clog2(C),
    parameter integer LANES = `MODEL_DENSE_LANES
) (
    input wire clk,
    input wire rst,
    input wire start,
    input wire [PW-1:0] position,
    output wire [DW-1:0] q_channel,
    input wire [8*LANES-1:0] q_data,
    output wire cache_read,
    output wire cache_value,
    output wire [PW-1:0] cache_pos,
    output wire signed [7:0] channel_data,
    input wire cache_valid,
    input wire [8*LANES-1:0] cache_data,
    output wire output_valid,
    output wire done
`ifdef SIM_TRACE
    , input integer trace_fd, input integer trace_layer
`endif
);
    `include "numerics.svh"
    localparam integer HDW = $clog2(DH);
    localparam integer HEADS = D/DH;
    localparam integer HW = HEADS > 1 ? $clog2(HEADS) : 1;
    typedef enum logic [3:0] {
        IDLE, SCORE_READ, SCORE_DOT, SCORE_SAVE,
        WEIGHT_SCORE, WEIGHT_LUT, WEIGHT_SAVE, WEIGHT_END,
        VALUE_READ, VALUE_DOT, VALUE_DIV, VALUE_WAIT, FINISH
    } state_t;
    state_t state;
    logic [PW-1:0] time_index, pos;
    logic [HW-1:0] head;
    logic [HDW-1:0] channel;
    logic signed [19:0] score_sum;
    logic signed [13:0] maximum, score_q;
    logic signed [13:0] scores [0:C-1];
    logic [12:0] weights [0:C-1], weight_q;
    logic [18:0] denominator;
    logic signed [26:0] value_sum;
    logic lut_in_range;
    wire signed [35:0] score_product = score_sum * $signed(16'(`MODEL_ATTN_MUL));
    wire signed [31:0] rounded_score = round_shift({{28{score_product[35]}}, score_product}, 20);
    wire signed [13:0] score = rounded_score[13:0];
    wire signed [14:0] gap = $signed({maximum[13], maximum}) - $signed({score_q[13], score_q});
    wire [12:0] lut_data;
    wire [12:0] weight = lut_in_range ? lut_data : 13'd0;
    wire signed [31:0] score_term;
    wire signed [21:0] value_term = $signed({1'b0, weight_q}) * $signed(cache_data[7:0]);
    wire divided, math_busy;
    wire signed [31:0] division;

    assign q_channel = (DW'(head) << HDW) | DW'(channel);
    assign cache_pos = time_index;
    assign cache_read = state == SCORE_READ || state == VALUE_READ;
    assign cache_value = state == VALUE_READ;
    assign output_valid = state == VALUE_WAIT && divided;
    assign done = state == FINISH;
    assign channel_data = sat8(division);

    dense_terms #(.LANES(LANES)) score_terms (
        .a(q_data), .b(cache_data), .mask({LANES{1'b1}}), .sum(score_term)
    );

    model_rom #(.WIDTH(13), .DEPTH(129), .FILE("exp_lut.mem")) exponential (
        .clk(clk), .enable(state == WEIGHT_LUT && gap <= 128),
        .address(gap[7:0]), .data(lut_data)
    );
    math_unit divider (
        .clk(clk), .rst(rst), .start(state == VALUE_DIV), .sqrt_op(1'b0),
        .numerator({{5{value_sum[26]}}, value_sum}), .denominator(denominator),
        .busy(math_busy), .done(divided), .result(division)
    );

    always_ff @(posedge clk) begin
        if (state == SCORE_SAVE) scores[time_index] <= score;
        if (state == WEIGHT_SCORE) score_q <= scores[time_index];
        if (state == WEIGHT_SAVE) weights[time_index] <= weight;
        if (state == VALUE_READ) weight_q <= weights[time_index];
    end
    always_ff @(posedge clk) begin
        if (rst) begin
            state <= IDLE;
        end else case (state)
            IDLE: if (start) begin
                pos <= position;
                head <= 0;
                channel <= 0;
                time_index <= 0;
                score_sum <= 0;
                maximum <= -14'sd8192;
                state <= SCORE_READ;
            end
            SCORE_READ: state <= SCORE_DOT;
            SCORE_DOT: if (cache_valid) begin
                score_sum <= score_sum + 20'(score_term);
                channel <= channel + HDW'(LANES);
                state <= channel == HDW'(DH-LANES) ? SCORE_SAVE : SCORE_READ;
            end
            SCORE_SAVE: begin
                if (score > maximum) maximum <= score;
                score_sum <= 0;
                if (time_index == pos) begin
                    time_index <= 0;
                    denominator <= 0;
                    state <= WEIGHT_SCORE;
                end else begin
                    time_index <= time_index + 1'b1;
                    state <= SCORE_READ;
                end
            end
            WEIGHT_SCORE: state <= WEIGHT_LUT;
            WEIGHT_LUT: begin
                lut_in_range <= gap <= 128;
                state <= WEIGHT_SAVE;
            end
            WEIGHT_SAVE: begin
                denominator <= denominator + {6'b0, weight};
                if (time_index == pos) begin
                    time_index <= 0;
                    value_sum <= 0;
                    state <= WEIGHT_END;
                end else begin
                    time_index <= time_index + 1'b1;
                    state <= WEIGHT_SCORE;
                end
            end
            WEIGHT_END: state <= VALUE_READ;
            VALUE_READ: state <= VALUE_DOT;
            VALUE_DOT: if (cache_valid) begin
                value_sum <= value_sum + {{5{value_term[21]}}, value_term};
                if (time_index == pos) begin
                    time_index <= 0;
                    state <= VALUE_DIV;
                end else begin
                    time_index <= time_index + 1'b1;
                    state <= VALUE_READ;
                end
            end
            VALUE_DIV: if (!math_busy) state <= VALUE_WAIT;
            VALUE_WAIT: if (divided) begin
                value_sum <= 0;
                channel <= channel + 1'b1;
                if (&channel) begin
                    head <= head + 1'b1;
                    maximum <= -14'sd8192;
                    state <= head == HW'(HEADS-1) ? FINISH : SCORE_READ;
                end else state <= VALUE_READ;
            end
            FINISH: state <= IDLE;
            default: state <= IDLE;
        endcase
    end

`ifndef SYNTHESIS
    always @(posedge clk) if (!rst) begin
        if (cache_read) assert (time_index <= pos) else $fatal(1, "future cache read");
        if (state == VALUE_DIV) assert (denominator != 0) else $fatal(1, "zero softmax weight");
        if (state == WEIGHT_LUT) assert (gap >= 0) else $fatal(1, "softmax maximum");
    end
`endif

`ifdef SIM_TRACE
    always @(posedge clk) if (!rst && trace_fd != 0) begin
        if (state == SCORE_SAVE) $fdisplay(trace_fd, "%0d %0d score %0d %0d", pos,
            trace_layer, int'(head) * C + int'(time_index), $signed(score));
        if (state == WEIGHT_SAVE) $fdisplay(trace_fd, "%0d %0d weight %0d %0d", pos,
            trace_layer, int'(head) * C + int'(time_index), weight);
        if (state == WEIGHT_END) $fdisplay(trace_fd, "%0d %0d denominator %0d %0d",
            pos, trace_layer, head, denominator);
        if (output_valid) $fdisplay(trace_fd, "%0d %0d attention %0d %0d",
            pos, trace_layer, q_channel, $signed(channel_data));
    end
`endif
endmodule
