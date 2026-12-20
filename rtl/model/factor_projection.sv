`include "model_params.svh"

`ifdef MODEL_FACTORS
module factor_projection #(
    parameter integer D = `MODEL_DIM,
    parameter integer F = `MODEL_HIDDEN,
    parameter integer IW = $clog2(F),
    parameter integer RW = $clog2(`MODEL_FACTORS)
) (
    input wire clk, rst, start, ready,
    input wire [2:0] matrix,
    input wire signed [7:0] input_value,
    output wire [IW-1:0] input_index,
    output wire enabled, valid, accumulating, scale_issue,
    output logic signed [7:0] y
`ifdef SIM_TRACE
    , input integer trace_fd, trace_position, trace_layer
`endif
);
    `include "numerics.svh"
    typedef enum logic [3:0] {
        IDLE, INPUT_READ, INPUT_PRODUCT, INPUT_STORE, REDUCE,
        OUTPUT_READ, OUTPUT_PRODUCT, OUTPUT_STORE, EMIT
    } state_t;
    state_t state;
    logic phase;
    logic [IW-1:0] index, reduction_row;
    logic [7:0] part;
    logic signed [7:0] sample;
    logic signed [15:0] scaled [0:F-1];
    logic signed [23:0] inner [0:`MODEL_FACTORS-1];
    logic signed [31:0] acc;
    logic [15:0] scale_reg;
    logic signed [48:0] product;
    wire [5:0] rank;
    wire [15:0] scale;
    wire hit;
    wire signed [31:0] term;
    wire [7:0] input_count = matrix == 3'd5 ? 8'(F) : 8'(D);
    wire [7:0] output_count = matrix == 3'd4 ? 8'(F) : 8'(D);
    wire [7:0] reduction_count = phase ? 8'(rank) : input_count;
    wire signed [31:0] next_acc = acc + term;
    wire signed [31:0] multiplicand = phase ? acc : 32'(sample);
    wire signed [63:0] wide_product = 64'(product);
    wire signed [15:0] quantized_input = 16'(round_shift(wide_product, 8));
    wire [47:0] tile_input;
    for (genvar lane = 0; lane < 2; lane = lane+1) begin : g_lane
        wire [IW-1:0] addr = (IW'(part) << 1) | IW'(lane);
        assign tile_input[24*lane+:24] = phase ? inner[addr[RW-1:0]] : 24'(scaled[addr]);
    end
    factor_constants constants (.matrix(matrix), .phase(phase),
        .index(phase ? reduction_row : index), .rank(rank), .scale(scale));
    factor_tile tile (.x(tile_input), .row(16'({matrix, phase, reduction_row})), .part(part),
        .hit(hit), .sum(term));

    assign input_index = index;
    assign enabled = rank != 0;
    assign valid = state == EMIT;
    assign accumulating = state == REDUCE;
    assign scale_issue = state == INPUT_READ || state == OUTPUT_READ;

    always_ff @(posedge clk) begin
        if (rst) state <= IDLE;
        else case (state)
            IDLE: if (start) begin
                index <= 0;
                reduction_row <= 0;
                part <= 0;
                phase <= 0;
                acc <= 0;
                state <= INPUT_READ;
            end
            INPUT_READ: begin
                scale_reg <= scale;
                sample <= input_value;
                state <= INPUT_PRODUCT;
            end
            INPUT_PRODUCT, OUTPUT_PRODUCT: begin
                product <= multiplicand * $signed({1'b0, scale_reg});
                state <= phase ? OUTPUT_STORE : INPUT_STORE;
            end
            INPUT_STORE: begin
                scaled[index] <= quantized_input;
                index <= index + 1'b1;
                state <= index == IW'(input_count-1'b1) ? REDUCE : INPUT_READ;
            end
            REDUCE: begin
                acc <= next_acc;
                part <= part + 1'b1;
                if (part == (reduction_count >> 1)-1'b1) begin
                    part <= 0;
                    if (phase) state <= OUTPUT_READ;
                    else begin
                        inner[reduction_row[RW-1:0]] <= 24'(next_acc);
                        acc <= 0;
                        if (reduction_row == IW'(rank-1'b1)) begin
                            phase <= 1;
                            reduction_row <= 0;
                        end else reduction_row <= reduction_row + 1'b1;
                    end
                end
            end
            OUTPUT_READ: begin
                scale_reg <= scale;
                state <= OUTPUT_PRODUCT;
            end
            OUTPUT_STORE: begin
                y <= sat8(round_shift(wide_product, 24));
                state <= EMIT;
            end
            EMIT: if (ready) begin
                acc <= 0;
                reduction_row <= reduction_row + 1'b1;
                state <= reduction_row == IW'(output_count-1'b1) ? IDLE : REDUCE;
            end
            default: state <= IDLE;
        endcase
    end

`ifndef SYNTHESIS
    always @(posedge clk) if (!rst && accumulating) assert (hit);
`endif
`ifdef SIM_TRACE
    always @(posedge clk) if (!rst && trace_fd != 0) begin
        if (state == INPUT_STORE)
            $fdisplay(trace_fd, "%0d %0d factor_%0d_pre %0d %0d", trace_position, trace_layer,
                matrix, index, $signed(quantized_input));
        if (state == REDUCE && !phase && part == (reduction_count >> 1)-1'b1)
            $fdisplay(trace_fd, "%0d %0d factor_%0d_first %0d %0d", trace_position, trace_layer,
                matrix, reduction_row, $signed(next_acc));
        if (state == OUTPUT_READ)
            $fdisplay(trace_fd, "%0d %0d factor_%0d_second %0d %0d", trace_position, trace_layer,
                matrix, reduction_row, $signed(acc));
    end
`endif
endmodule
`endif
