module projection_compare #(
    parameter bit SYSTOLIC = 0,
    parameter integer RANK = 0
) (
    input wire clk, rst,
    input wire [4:0] tokens,
    input wire signed [7:0] in_data,
    input wire in_valid,
    output wire in_ready,
    output wire [3:0] out_token,
    output wire [5:0] out_channel,
    output wire signed [31:0] out_acc,
    output wire signed [7:0] out_data,
    output wire out_valid,
    input wire out_ready,
    output wire compute_cycle, clear_cycle, intermediate_cycle,
    output wire first_valid,
    output wire signed [23:0] scaled_input
);
    `include "numerics.svh"
    wire [15:0] out_scale;
    q_scale scales (.channel(out_channel), .scale(out_scale));
    if (RANK == 0) begin : g_single
        assign out_data = scale_dot(out_acc, out_scale);
        assign intermediate_cycle = 0;
        assign first_valid = 0;
        assign scaled_input = 0;
        projection_bench #(.SYSTOLIC(SYSTOLIC)) engine (
            .clk(clk), .rst(rst), .tokens(tokens), .phase(1'b0), .columns(7'd64), .channels(7'd64),
            .in_data(in_data), .in_valid(in_valid), .in_ready(in_ready), .out_token(out_token),
            .out_channel(out_channel), .out_acc(out_acc), .out_valid(out_valid), .out_ready(out_ready),
            .compute_cycle(compute_cycle), .clear_cycle(clear_cycle)
        );
    end else begin : g_two_pass
        localparam integer RW = $clog2(RANK);
        logic phase, feeding;
        logic [5:0] input_col;
        logic [RW-1:0] feed_col;
        logic [3:0] feed_token;
        logic first_sample;
        logic [4:0] saved_count;
        logic signed [23:0] intermediate [0:15][0:RANK-1];
        wire engine_in_ready, engine_out_valid;
        wire [15:0] in_scale;
        wire last_token = 5'(out_token)+1'b1 == saved_count;
        wire signed [24:0] input_product = in_data * $signed({1'b0, in_scale});
        wire signed [48:0] output_product = out_acc * $signed({1'b0, out_scale});
        wire signed [23:0] scaled = 24'(round_shift(64'(input_product), 8));
        wire signed [23:0] engine_input = phase ? intermediate[feed_token][feed_col] : scaled;
        assign in_ready = !phase && engine_in_ready;
        assign out_valid = phase && engine_out_valid;
        assign out_data = sat8(round_shift(64'(output_product), 24));
        assign intermediate_cycle = (!phase && engine_out_valid) || (phase && feeding);
        assign first_valid = !phase && engine_out_valid;
        assign scaled_input = scaled;
        q_in_scale input_scales (.channel(input_col), .scale(in_scale));
        projection_bench #(.SYSTOLIC(SYSTOLIC), .WIDTH(24)) engine (
            .clk(clk), .rst(rst), .tokens(phase ? saved_count : tokens), .phase(phase),
            .columns(phase ? 7'(RANK) : 7'd64), .channels(phase ? 7'd64 : 7'(RANK)),
            .in_data(engine_input), .in_valid(phase ? feeding : in_valid), .in_ready(engine_in_ready),
            .out_token(out_token), .out_channel(out_channel), .out_acc(out_acc),
            .out_valid(engine_out_valid), .out_ready(!phase || out_ready),
            .compute_cycle(compute_cycle), .clear_cycle(clear_cycle)
        );
        always_ff @(posedge clk) begin
            if (rst) begin
                phase <= 0;
                input_col <= 0;
                feeding <= 0;
                first_sample <= 1;
            end else begin
                if (in_ready && in_valid) begin
                    input_col <= input_col + 1'b1;
                    if (first_sample) begin
                        saved_count <= tokens;
                        first_sample <= 0;
                    end
                end
                if (!phase && engine_out_valid) begin
                    intermediate[out_token][out_channel[RW-1:0]] <= 24'(out_acc);
                    if (last_token && out_channel == 6'(RANK-1)) begin
                        phase <= 1;
                        feeding <= 1;
                        feed_col <= 0;
                        feed_token <= 0;
                    end
                end
                if (phase && feeding && engine_in_ready) begin
                    feed_col <= feed_col + 1'b1;
                    if (feed_col == RW'(RANK-1)) begin
                        feed_col <= 0;
                        feed_token <= feed_token + 1'b1;
                        if (5'(feed_token)+1'b1 == saved_count) feeding <= 0;
                    end
                end
                if (out_valid && out_ready && last_token && out_channel == 63) begin
                    phase <= 0;
                    first_sample <= 1;
                end
            end
        end
    end
endmodule
