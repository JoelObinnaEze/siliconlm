`include "model_params.svh"
`include "lane_params.svh"

module protocol_engine #(
    parameter integer CLOCK_HZ = 27000000,
    parameter integer RX_TIMEOUT = CLOCK_HZ/10,
    parameter integer C = `MODEL_CONTEXT,
    parameter integer SAW = $clog2(`MODEL_SIGN_BYTES)
) (
    input wire clk,
    input wire rst,
    input wire rx_valid,
    input wire [7:0] rx_data,
    output wire tx_valid,
    input wire tx_ready,
    output wire [7:0] tx_data,
    output wire busy,
    output logic error,
    input wire provisioning_ready,
    output wire provision_start,
    output wire provision_verify,
    output wire [31:0] provision_arg,
    output wire [8:0] provision_length,
    input wire [7:0] provision_payload_index,
    output wire [7:0] provision_payload_data,
    input wire provision_done,
    input wire provision_failed,
    input wire [15:0] provision_detail,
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
    localparam integer STORE = `MODEL_BACKEND == 0 ? 262 : C+4;
    localparam integer AW = $clog2(STORE);
    localparam logic [63:0] MODEL_ID = `MODEL_ID;
    localparam logic [63:0] BUILD_ID = `MODEL_BUILD_ID;
    localparam logic [7:0] GET_INFO = 8'h01, GENERATE = 8'h02, RESET_CONTEXT = 8'h03;
    localparam logic [7:0] LOAD_SIGNS = 8'h10, VERIFY_SIGNS = 8'h11;
    localparam logic [7:0] INFO = 8'h81, TOKEN = 8'h82, DONE = 8'h83, ACK = 8'h84, ERROR = 8'hff;
    typedef enum logic [2:0] {IDLE, CORE_REQUEST, PROMPT_READ, PROMPT_SEND, ACTIVE, PROVISION} state_t;
    state_t state;
    wire frame_valid, frame_ready;
    wire [7:0] opcode, rx_error, payload_byte;
    wire [15:0] frame_id, frame_length;
    wire [47:0] prefix;
    wire [15:0] plen = prefix[15:0];
    wire [15:0] glen = prefix[31:16];
    wire [15:0] chunk_len = prefix[47:32];
    logic [AW-1:0] prompt_index;
    wire request_ready, prompt_ready, output_valid, result_valid, output_ready, result_ready;
    wire [7:0] output_data, core_error;
    wire [15:0] output_index, generated, result_id;
    wire [767:0] counters;
    wire [639:0] activity_counters;
`ifdef MODEL_ACTIVITY
    localparam logic [7:0] GET_ACTIVITY = 8'h12, ACTIVITY = 8'h85;
    logic activity_valid;
`endif

    logic tx_start;
    wire tx_idle;
    logic [7:0] response_opcode;
    logic [15:0] response_id;
    logic [6:0] response_length;
    logic [23:0] response_short;
    logic [767:0] snapshot;
    wire [6:0] payload_index;
    logic [7:0] response_data;
    wire can_send = tx_idle && !tx_start;
    wire provisioned = `MODEL_BACKEND != 0 || provisioning_ready;
    wire accept_idle = state == IDLE && can_send && frame_valid;
    wire good_lengths = plen != 0 && glen != 0 && {1'b0, plen} + {1'b0, glen} <= 17'(C);
    wire matching_length = frame_length == plen + 16'd4;
    wire start_generation = rx_error == 0 && opcode == GENERATE && provisioned &&
        good_lengths && matching_length;
    wire prompt_last = 16'(prompt_index) + 1'b1 == plen;
    wire busy_reply = state == ACTIVE && can_send && frame_valid && !output_valid && !result_valid;
    wire load_layout = frame_length >= 6 && frame_length == chunk_len + 16'd6;
    wire load_range = chunk_len != 0 && chunk_len <= 256 && prefix[3:0] == 0 &&
        chunk_len[3:0] == 0 && {1'b0, prefix[31:0]} + 33'(chunk_len) <= 33'(`MODEL_SIGN_BYTES);
    wire [AW-1:0] read_address = state == PROVISION ?
        AW'(provision_payload_index) + AW'(6) : prompt_index + AW'(4);
    assign provision_start = `MODEL_BACKEND == 0 && accept_idle && rx_error == 0 &&
        ((opcode == LOAD_SIGNS && load_layout && load_range) || (opcode == VERIFY_SIGNS && frame_length == 4));
    assign provision_verify = opcode == VERIFY_SIGNS;
    assign provision_arg = prefix[31:0];
    assign provision_length = chunk_len[8:0];
    assign provision_payload_data = payload_byte;
    assign frame_ready = (accept_idle && !start_generation && !provision_start) ||
        (state == PROMPT_SEND && prompt_ready && prompt_last) || busy_reply ||
        (state == PROVISION && provision_done);
    assign output_ready = state == ACTIVE && can_send;
    assign result_ready = state == ACTIVE && can_send && !output_valid;
    assign busy = state != IDLE || !can_send;

    packet_rx #(.STORE(STORE), .TIMEOUT(RX_TIMEOUT)) receiver (
        .clk(clk), .rst(rst), .byte_valid(rx_valid), .byte_data(rx_data),
        .frame_valid(frame_valid), .frame_ready(frame_ready), .opcode(opcode),
        .request_id(frame_id), .payload_len(frame_length), .prefix(prefix),
        .error_code(rx_error), .read_address(read_address), .read_data(payload_byte)
    );
    packet_tx transmitter (
        .clk(clk), .rst(rst), .start(tx_start), .idle(tx_idle), .opcode(response_opcode),
        .request_id(response_id), .payload_len(response_length), .payload_index(payload_index),
        .payload_data(response_data), .byte_valid(tx_valid), .byte_ready(tx_ready), .byte_data(tx_data)
    );
    inference_core core (
        .clk(clk), .rst(rst), .request_valid(state == CORE_REQUEST), .request_ready(request_ready),
        .request_id(frame_id), .prompt_len(plen), .generate_len(glen),
        .prompt_valid(state == PROMPT_SEND), .prompt_ready(prompt_ready), .prompt_data(payload_byte),
        .output_valid(output_valid), .output_ready(output_ready), .output_data(output_data),
        .output_index(output_index), .result_valid(result_valid), .result_ready(result_ready),
        .result_id(result_id), .generated_count(generated), .error_code(core_error), .counters(counters),
        .activity_counters(activity_counters),
        .external_request(external_request), .external_ready(external_ready),
        .external_address(external_address), .external_valid(external_valid),
        .external_accept(external_accept), .external_cancel(external_cancel), .external_data(external_data),
        .external_read_command(external_read_command), .external_read_bytes(external_read_bytes)
    );

    always_comb begin
        response_data = 0;
        case (response_opcode)
            INFO: case (payload_index)
                0: response_data = 8'(`MODEL_PROFILE);
                1: response_data = 8'(`MODEL_BACKEND);
                2: response_data = 8'(`MODEL_DIM);
                4: response_data = 8'(`MODEL_LAYERS);
                5: response_data = 8'(`MODEL_HEADS);
                6: response_data = 8'(C);
                8, 9: response_data = 8'(`MODEL_VOCAB >> ((payload_index-7'd8)*8));
                10, 11, 12, 13: response_data = 8'($unsigned(CLOCK_HZ) >> ((payload_index-7'd10)*8));
                14, 15, 16, 17, 18, 19, 20, 21:
                    response_data = MODEL_ID[63 - 8*(payload_index-7'd14) -: 8];
                22, 23, 24, 25, 26, 27, 28, 29:
                    response_data = BUILD_ID[63 - 8*(payload_index-7'd22) -: 8];
                30: response_data = response_short[0] ? 8'd1 : 8'd0;
                default: ;
            endcase
            DONE: begin
                if (payload_index < 2) response_data = response_short[8*payload_index[0]+:8];
                else response_data = snapshot[8*(payload_index-7'd2)+:8];
            end
`ifdef MODEL_ACTIVITY
            ACTIVITY: response_data = activity_counters[8*payload_index+:8];
`endif
            default: response_data = response_short[8*payload_index[1:0]+:8];
        endcase
    end

    task automatic send(input logic [7:0] op, input logic [15:0] id,
                        input logic [6:0] length, input logic [23:0] data);
        begin
            response_opcode <= op;
            response_id <= id;
            response_length <= length;
            response_short <= data;
            tx_start <= 1;
            error <= op == ERROR;
        end
    endtask

    always_ff @(posedge clk) begin
        if (rst) begin
            state <= IDLE;
            tx_start <= 0;
            error <= 0;
`ifdef MODEL_ACTIVITY
            activity_valid <= 0;
`endif
        end else begin
            tx_start <= 0;
            case (state)
                IDLE: if (accept_idle) begin
                    if (rx_error != 0) send(ERROR, frame_id, 3, {16'b0, rx_error});
                    else case (opcode)
                        GET_INFO, RESET_CONTEXT: begin
                            if (frame_length != 0) send(ERROR, frame_id, 3, {frame_length, 8'd2});
                            else if (opcode == GET_INFO) send(INFO, frame_id, 31, {23'b0, provisioned});
                            else begin
                                send(ACK, frame_id, 1, {16'b0, RESET_CONTEXT});
`ifdef MODEL_ACTIVITY
                                activity_valid <= 0;
`endif
                            end
                        end
                        GENERATE: begin
                            if (!matching_length) send(ERROR, frame_id, 3, {frame_length, 8'd2});
                            else if (!good_lengths) send(ERROR, frame_id, 3, {16'(C), 8'd7});
                            else if (!provisioned) send(ERROR, frame_id, 3, {16'b0, 8'd6});
                            else begin
                                prompt_index <= 0;
                                error <= 0;
                                state <= CORE_REQUEST;
`ifdef MODEL_ACTIVITY
                                activity_valid <= 0;
`endif
                            end
                        end
                        LOAD_SIGNS, VERIFY_SIGNS: begin
                            if (`MODEL_BACKEND != 0) send(ERROR, frame_id, 3, {8'b0, opcode, 8'd4});
                            else if (provision_start) state <= PROVISION;
                            else if (opcode == LOAD_SIGNS && load_layout)
                                send(ERROR, frame_id, 3, {chunk_len, 8'd7});
                            else send(ERROR, frame_id, 3, {frame_length, 8'd2});
                        end
`ifdef MODEL_ACTIVITY
                        GET_ACTIVITY: begin
                            if (frame_length != 0) send(ERROR, frame_id, 3, {frame_length, 8'd2});
                            else if (!activity_valid) send(ERROR, frame_id, 3, {16'b0, 8'd6});
                            else send(ACTIVITY, frame_id, 80, '0);
                        end
`endif
                        default: send(ERROR, frame_id, 3, {8'b0, opcode, 8'd4});
                    endcase
                end
                CORE_REQUEST: if (request_ready) state <= PROMPT_READ;
                PROMPT_READ: state <= PROMPT_SEND;
                PROMPT_SEND: if (prompt_ready) begin
                    prompt_index <= prompt_index + 1'b1;
                    state <= prompt_last ? ACTIVE : PROMPT_READ;
                end
                ACTIVE: begin
                    if (output_valid && output_ready)
                        send(TOKEN, result_id, 3, {output_data, output_index});
                    else if (result_valid && result_ready) begin
                        snapshot <= counters;
                        if (core_error != 0) send(ERROR, result_id, 3, {16'b0, core_error});
                        else begin
                            send(DONE, result_id, 98, {8'b0, generated});
`ifdef MODEL_ACTIVITY
                            activity_valid <= 1;
`endif
                        end
                        state <= IDLE;
                    end else if (busy_reply) send(ERROR, frame_id, 3,
                        {16'b0, rx_error != 0 ? rx_error : 8'd5});
                end
                PROVISION: if (provision_done) begin
                    if (provision_failed) send(ERROR, frame_id, 3, {provision_detail, 8'd10});
                    else send(ACK, frame_id, 1, {16'b0, opcode});
                    state <= IDLE;
                end
                default: state <= IDLE;
            endcase
        end
    end
endmodule
