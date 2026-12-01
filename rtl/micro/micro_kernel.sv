module micro_kernel #(
    parameter integer BACKEND = 1,
    parameter integer FIXED_LANES = 16
) (
    input wire clk,
    input wire rst,
    input wire start,
    input wire [127:0] x,
    output wire busy,
    output wire word_request,
    input wire word_ready,
    output wire [4:0] word_address,
    input wire word_valid,
    output wire word_accept,
    input wire [7:0] word_data,
    output wire output_valid,
    input wire output_ready,
    output wire [3:0] output_row,
    output logic signed [7:0] output_value
);
    `include "numerics.svh"
    typedef enum logic [2:0] {IDLE, REQUEST, ACCUMULATE, SCALE, EMIT} state_t;
    state_t state;
    logic [127:0] vector;
    logic [3:0] row;
    logic word_index;
    logic signed [31:0] accumulator;
    wire [15:0] scale;
    wire req_ready, rsp_valid;
    wire [7:0] signs;
    wire signed [31:0] terms, fixed_sum;
    wire fixed_hit;
    wire [63:0] issue_vector = word_index ? vector[127:64] : vector[63:0];

    assign busy = state != IDLE;
    assign output_valid = state == EMIT;
    assign output_row = row;
    assign word_address = {row, word_index};
    assign word_request = BACKEND == 0 && state == REQUEST;
    assign word_accept = BACKEND == 0 && state == ACCUMULATE;
    model_rom #(.WIDTH(16), .DEPTH(16), .FILE("micro_scales.mem")) scales (
        .clk(clk), .enable(state == REQUEST), .address(row), .data(scale)
    );
    if (BACKEND == 1) begin : g_resident
        logic [7:0] contents [0:31];
        logic [7:0] data;
        initial $readmemh("micro_signs.mem", contents);
        always_ff @(posedge clk)
            if (state == REQUEST) data <= contents[word_address];
        assign signs = data;
        assign rsp_valid = 1;
        assign req_ready = 1;
    end else begin : g_no_rom
        assign signs = word_data;
        assign rsp_valid = word_valid;
        assign req_ready = word_ready;
    end
    if (BACKEND == 2 && FIXED_LANES == 8) begin : g_fixed_8
        micro_fixed_8 tile (.x(issue_vector), .row({11'b0, row, word_index}), .hit(fixed_hit), .sum(fixed_sum));
    end else if (BACKEND == 2) begin : g_fixed
        micro_fixed tile (.x(vector), .row({12'b0, row}), .hit(fixed_hit), .sum(fixed_sum));
    end else begin : g_dynamic
        assign fixed_hit = 0;
        assign fixed_sum = 0;
    end
    binary_dot dot (.activations(issue_vector),
                    .signs(signs), .mask(8'hff), .sum(terms));

    always_ff @(posedge clk) begin
        if (rst) begin
            state <= IDLE;
            row <= 0;
            word_index <= 0;
            output_value <= 0;
        end else case (state)
            IDLE: if (start) begin
                vector <= x;
                row <= 0;
                word_index <= 0;
                accumulator <= 0;
                state <= REQUEST;
            end
            REQUEST: if (fixed_hit) begin
                accumulator <= accumulator + fixed_sum;
                if (FIXED_LANES == 8) word_index <= ~word_index;
                state <= FIXED_LANES == 8 && !word_index ? REQUEST : SCALE;
            end else if (req_ready) state <= ACCUMULATE;
            ACCUMULATE: if (rsp_valid) begin
                accumulator <= accumulator + terms;
                word_index <= ~word_index;
                state <= word_index ? SCALE : REQUEST;
            end
            SCALE: begin
                output_value <= scale_dot(accumulator, scale);
                state <= EMIT;
            end
            EMIT: if (output_ready) begin
                accumulator <= 0;
                row <= row + 1'b1;
                state <= row == 15 ? IDLE : REQUEST;
            end
            default: state <= IDLE;
        endcase
    end
endmodule
