`include "model_params.svh"
`include "lane_params.svh"

module inference_core #(
    parameter integer BACKEND = `MODEL_BACKEND,
    parameter integer C = `MODEL_CONTEXT,
    parameter integer SAW = $clog2(`MODEL_SIGN_BYTES),
    parameter integer WATCHDOG = 27000000
) (
    input wire clk,
    input wire rst,
    input wire request_valid,
    output wire request_ready,
    input wire [15:0] request_id,
    input wire [15:0] prompt_len,
    input wire [15:0] generate_len,
    input wire prompt_valid,
    output wire prompt_ready,
    input wire [7:0] prompt_data,
    output wire output_valid,
    input wire output_ready,
    output wire [7:0] output_data,
    output wire [15:0] output_index,
    output wire result_valid,
    input wire result_ready,
    output logic [15:0] result_id,
    output wire [15:0] generated_count,
    output logic [7:0] error_code,
    output wire [767:0] counters,
    output wire [639:0] activity_counters,
    output wire external_request,
    input wire external_ready,
    output wire [SAW-1:0] external_address,
    input wire external_valid,
    output wire external_accept,
    output wire external_cancel,
    input wire [`MODEL_SIGN_WIDTH-1:0] external_data,
    input wire external_read_command,
    input wire [3:0] external_read_bytes
);
    localparam integer PW = $clog2(C);
    localparam integer SW = $clog2(WATCHDOG+1);
`ifdef MODEL_SYSTOLIC_PREFILL
    typedef enum logic [3:0] {IDLE, LOAD, START, RUN, OUTPUT_BYTE, RESULT, PREP_START, PREP_RUN, PREP_DRAIN} state_t;
`else
    typedef enum logic [2:0] {IDLE, LOAD, START, RUN, OUTPUT_BYTE, RESULT} state_t;
`endif
    state_t state;
    logic [PW-1:0] p_len, g_len, loaded, position, generated;
`ifdef MODEL_SYSTOLIC_PREFILL
    wire use_batch = p_len >= PW'(`MODEL_SYSTOLIC_PREFILL);
    wire prep_ready;
    wire prepping = state == PREP_START || state == PREP_RUN || state == PREP_DRAIN;
`else
    wire prepping = 0;
`endif
    logic [7:0] prompt [0:C-1];
    logic [7:0] generated_byte;
    logic invalid_prompt;
    logic [SW-1:0] watchdog_count;
    // All counters are bounded by the watchdog, reset on acceptance, then held through result.
    logic [SW-1:0] core_cycles, first_cycles, stall_cycles, read_commands;
    logic [SW+2:0] read_bytes;
    logic [SW-1:0] rom_reads, fixed_rows;
    logic [PW:0] steps, projections;
    wire accept = request_valid && request_ready;
    wire active = state == LOAD || state == START || state == RUN || state == OUTPUT_BYTE || prepping;
    wire expired = active && watchdog_count == SW'(WATCHDOG);
    wire core_tick = state == LOAD || state == START || state == RUN || prepping;
    wire emits = position >= p_len - 1'b1;
    wire [7:0] token_in = position < p_len ? prompt[position] : generated_byte;
    wire [7:0] token_out;
    wire token_busy, token_done, fixed_row, sign_request, sign_ready, sign_valid, sign_accept;
    wire [SAW-1:0] sign_address;
    wire [`MODEL_SIGN_WIDTH-1:0] sign_data;
    wire [SW-1:0] decode_cycles = first_cycles != 0 ? core_cycles - first_cycles : SW'(0);
    wire bad_length = prompt_len == 0 || generate_len == 0 ||
        {1'b0, prompt_len} + {1'b0, generate_len} > 17'(C);
    wire invalid_token = |(prompt_data >> $clog2(`MODEL_VOCAB));
    wire read_kv, write_kv, compute_active, memory_wait, activation_access, head_active;
    wire [1:0] parameter_issues;
    wire [7:0] fixed_terms;

    assign request_ready = state == IDLE;
    assign prompt_ready = state == LOAD;
    assign output_valid = state == OUTPUT_BYTE;
    assign output_data = generated_byte;
    assign output_index = 16'(generated);
    assign result_valid = state == RESULT;
    assign generated_count = 16'(generated);
    assign external_cancel = BACKEND == 0 && expired;
    assign counters = {64'd0, 64'd0, 64'(read_bytes), 64'(read_commands),
        64'(fixed_rows), 64'(rom_reads), 64'(projections), 64'(steps), 64'(stall_cycles),
        64'(decode_cycles), 64'(first_cycles), 64'(core_cycles)};

`ifdef MODEL_ACTIVITY
    logic [SW+7:0] fixed_term_count;
    logic [SW:0] parameter_count;
    logic [SW-1:0] kv_reads, kv_writes, activation_cycles, compute_cycles, memory_cycles, control_cycles;
    logic [SW-1:0] prefill_cycles;
`ifdef MODEL_PARAMETER_LOGIC
    wire [63:0] learned_reads = 0, selector_issues = 64'(parameter_count);
`else
    wire [63:0] learned_reads = 64'(parameter_count), selector_issues = 0;
`endif
    assign activity_counters = {64'(prefill_cycles), 64'(activation_cycles), 64'(control_cycles), 64'(memory_cycles),
        64'(compute_cycles), 64'(kv_writes), 64'(kv_reads), 64'(fixed_term_count), selector_issues, learned_reads};
    always_ff @(posedge clk) begin
        if (rst || accept) begin
            fixed_term_count <= 0;
            parameter_count <= 0;
            kv_reads <= 0;
            kv_writes <= 0;
            activation_cycles <= 0;
            compute_cycles <= 0;
            memory_cycles <= 0;
            control_cycles <= 0;
            prefill_cycles <= 0;
        end else if (core_tick && !expired) begin
            fixed_term_count <= fixed_term_count + (SW+8)'(fixed_terms);
            parameter_count <= parameter_count + (SW+1)'(parameter_issues);
            if (read_kv) kv_reads <= kv_reads + 1'b1;
            if (write_kv) kv_writes <= kv_writes + 1'b1;
            if (activation_access) activation_cycles <= activation_cycles + 1'b1;
            if (generated == 0 && !head_active) prefill_cycles <= prefill_cycles + 1'b1;
            if (memory_wait) memory_cycles <= memory_cycles + 1'b1;
            else if (compute_active) compute_cycles <= compute_cycles + 1'b1;
            else control_cycles <= control_cycles + 1'b1;
        end
    end
`else
    assign activity_counters = '0;
`endif

    if (BACKEND == 0) begin : g_external
        assign external_request = sign_request;
        assign external_address = sign_address;
        assign external_accept = sign_accept;
        assign sign_ready = external_ready;
        assign sign_valid = external_valid;
        assign sign_data = external_data;
    end else if (`MODEL_ROM_BYTES > 0) begin : g_resident
        localparam integer WORD_BYTES = `MODEL_SIGN_WIDTH/8;
        localparam integer WORDS = `MODEL_ROM_BYTES/WORD_BYTES;
        localparam integer AW = WORDS > 1 ? $clog2(WORDS) : 1;
        sign_rom #(.DEPTH(WORDS), .WIDTH(`MODEL_SIGN_WIDTH), .ADDRESS(AW)) weights (
            .clk(clk), .rst(rst || expired), .req_valid(sign_request), .req_ready(sign_ready),
            .req_address(AW'(sign_address >> $clog2(WORD_BYTES))), .rsp_valid(sign_valid),
            .rsp_ready(sign_accept), .rsp_data(sign_data)
        );
        assign external_request = 0;
        assign external_address = 0;
        assign external_accept = 0;
    end else begin : g_fully_specialized
        assign sign_ready = 0;
        assign sign_valid = 0;
        assign sign_data = 0;
        assign external_request = 0;
        assign external_address = 0;
        assign external_accept = 0;
    end
    token_step #(.BACKEND(BACKEND)) token_engine (
        .clk(clk), .rst(rst || expired),
        .start(state == START
`ifdef MODEL_SYSTOLIC_PREFILL
            || state == PREP_START
`endif
        ), .token_id(token_in), .position(position), .emit_logits(emits),
        .busy(token_busy), .done(token_done), .next_token(token_out),
        .sign_request(sign_request), .sign_ready(sign_ready), .sign_address(sign_address),
        .sign_valid(sign_valid), .sign_accept(sign_accept), .sign_data(sign_data), .fixed_row(fixed_row),
        .fixed_terms(fixed_terms), .parameter_issues(parameter_issues), .read_kv(read_kv), .write_kv(write_kv),
        .compute_active(compute_active), .memory_wait(memory_wait), .activation_access(activation_access),
        .head_active(head_active)
`ifdef MODEL_SYSTOLIC_PREFILL
        , .prepare(state == PREP_START || state == PREP_RUN),
        .use_prepared(use_batch && !prepping && position < p_len), .prep_count(5'(p_len)), .prep_ready(prep_ready)
`endif
    );

    always_ff @(posedge clk) begin
        if (rst) begin
            state <= IDLE;
            error_code <= 0;
        end else begin
            if (accept) begin
                result_id <= request_id;
                error_code <= bad_length ? 8'd7 : 8'd0;
                p_len <= PW'(prompt_len);
                g_len <= PW'(generate_len);
                loaded <= 0;
                position <= 0;
                generated <= 0;
                invalid_prompt <= 0;
                watchdog_count <= 0;
                core_cycles <= 0;
                first_cycles <= 0;
                stall_cycles <= 0;
                steps <= 0;
                projections <= 0;
                rom_reads <= 0;
                fixed_rows <= 0;
                read_commands <= 0;
                read_bytes <= 0;
                state <= bad_length ? RESULT : LOAD;
            end else if (expired) begin
                error_code <= 8'd8;
                state <= RESULT;
            end else begin
                if (active) watchdog_count <= watchdog_count + 1'b1;
                if (core_tick) core_cycles <= core_cycles + 1'b1;
                if (state == OUTPUT_BYTE && !output_ready) stall_cycles <= stall_cycles + 1'b1;
                if (BACKEND != 0 && sign_request && sign_ready) rom_reads <= rom_reads + 1'b1;
                if (BACKEND == 0 && active) begin
                    if (external_read_command) read_commands <= read_commands + 1'b1;
                    read_bytes <= read_bytes + (SW+3)'(external_read_bytes);
                end
                if (fixed_row) fixed_rows <= fixed_rows + 1'b1;
                case (state)
                    LOAD: if (prompt_valid) begin
                        prompt[loaded] <= prompt_data;
                        loaded <= loaded + 1'b1;
                        invalid_prompt <= invalid_prompt || invalid_token;
                        if (loaded + 1'b1 == p_len) begin
                            if (invalid_prompt || invalid_token) begin
                                error_code <= 8'd7;
                                state <= RESULT;
                            end else begin
`ifdef MODEL_SYSTOLIC_PREFILL
                                state <= use_batch ? PREP_START : START;
`else
                                state <= START;
`endif
                            end
                        end
                    end
                    START: if (!token_busy) state <= RUN;
`ifdef MODEL_SYSTOLIC_PREFILL
                    PREP_START: if (!token_busy) state <= PREP_RUN;
                    PREP_RUN: if (token_done) begin
                        if (position + 1'b1 == p_len) state <= PREP_DRAIN;
                        else begin
                            position <= position + 1'b1;
                            state <= PREP_START;
                        end
                    end
                    PREP_DRAIN: if (prep_ready) begin
                        position <= 0;
                        state <= START;
                    end
`endif
                    RUN: if (token_done) begin
                        steps <= steps + 1'b1;
                        if (emits) begin
                            projections <= projections + 1'b1;
                            generated_byte <= token_out;
                            if (generated == 0) first_cycles <= core_cycles + 1'b1;
                            state <= OUTPUT_BYTE;
                        end else begin
                            position <= position + 1'b1;
                            state <= START;
                        end
                    end
                    OUTPUT_BYTE: if (output_ready) begin
                        generated <= generated + 1'b1;
                        position <= position + 1'b1;
                        state <= generated + 1'b1 == g_len ? RESULT : START;
                    end
                    RESULT: if (result_ready) state <= IDLE;
                    default: ;
                endcase
            end
        end
    end

`ifndef SYNTHESIS
    always @(posedge clk) if (!rst) begin
        if (state == START) assert (!token_busy);
        if (output_valid) assert (generated < g_len);
        if (BACKEND != 0) assert (!external_request && !external_accept);
        if (result_valid && error_code == 0) begin
            assert (generated == g_len);
            assert (steps == (PW+1)'(p_len) + (PW+1)'(g_len) - 1'b1);
            assert (projections == (PW+1)'(g_len));
        end
    end
`endif
endmodule
