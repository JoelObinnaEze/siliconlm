`include "model_params.svh"

module sign_store #(
    parameter integer SIZE = `MODEL_SIGN_BYTES,
    parameter integer AW = $clog2(SIZE),
    parameter integer WIDTH = 8,
    parameter logic [31:0] EXPECTED_CRC = `MODEL_SIGN_CRC
) (
    input wire clk,
    input wire rst,
    input wire sign_request,
    output wire sign_ready,
    input wire [AW-1:0] sign_address,
    output wire sign_valid,
    input wire sign_accept,
    output wire [WIDTH-1:0] sign_data,
    input wire cancel_read,
    input wire provision_start,
    input wire provision_verify,
    input wire [31:0] provision_arg,
    input wire [8:0] provision_length,
    output wire [7:0] payload_index,
    input wire [7:0] payload_data,
    output logic provisioned,
    output wire provision_done,
    output logic verify_failed,
    output logic [31:0] readback_crc,
    output wire [127:0] readback_tail,
    output wire mem_valid,
    output wire mem_write,
    output wire [20:0] mem_word,
    output wire [127:0] write_data,
    input wire mem_ready,
    input wire mem_done,
    input wire [127:0] read_data,
    output wire inference_read
);
    typedef enum logic [3:0] {
        IDLE, FETCH_CMD, FETCH_WAIT, REPLY,
        LOAD_READ, LOAD_BYTE, LOAD_CMD, LOAD_WAIT,
        VERIFY_CMD, VERIFY_WAIT, VERIFY_BYTE, COMPLETE
    } state_t;
    state_t state;
    logic [AW-5:0] burst_address, buffered_address;
    logic [AW-1:0] previous, requested;
    logic buffer_valid, cancelled;
    logic [127:0] buffer;
    logic [8:0] load_remaining;
    logic [7:0] load_index;
    logic [3:0] lane;
    logic [31:0] checksum, host_crc;
    logic [127:0] load_buffer;
    wire [7:0] verify_data = buffer[8*lane+:8];
    wire [31:0] updated_crc = crc32_byte(checksum, verify_data);
    localparam integer WORD_BYTES = WIDTH/8;
    wire sequential_read = {1'b0, sign_address} == {1'b0, previous} + (AW+1)'(WORD_BYTES);
    assign sign_ready = state == IDLE && provisioned && !provision_start && !cancel_read;
    assign sign_valid = state == REPLY;
    assign sign_data = buffer[8*requested[3:0]+:WIDTH];
    assign provision_done = state == COMPLETE;
    assign payload_index = load_index;
    assign readback_tail = buffer;
    assign mem_valid = state == FETCH_CMD || state == LOAD_CMD || state == VERIFY_CMD;
    assign mem_write = state == LOAD_CMD;
    assign mem_word = {21'(burst_address)} << 2;
    assign write_data = load_buffer;
    assign inference_read = state == FETCH_CMD || state == FETCH_WAIT;

`ifndef SYNTHESIS
    always @(posedge clk)
        if (!rst && sign_request && sign_ready)
            assert ((sign_address & AW'(WORD_BYTES-1)) == 0) else $fatal(1, "unaligned sign read");
`endif

    function automatic logic [31:0] crc32_byte(input logic [31:0] crc, input logic [7:0] data);
        logic [31:0] value;
        begin
            value = crc ^ {24'b0, data};
            for (integer i=0; i<8; i=i+1)
                value = (value >> 1) ^ (value[0] ? 32'hedb88320 : 32'h0);
            return value;
        end
    endfunction

    always_ff @(posedge clk) begin
        if (rst) begin
            state <= IDLE;
            provisioned <= 0;
            buffer_valid <= 0;
            cancelled <= 0;
        end else begin
            if (cancel_read) begin
                buffer_valid <= 0;
                cancelled <= 1;
            end
            case (state)
                IDLE: if (provision_start) begin
                    provisioned <= 0;
                    buffer_valid <= 0;
                    verify_failed <= 0;
                    checksum <= 32'hffffffff;
                    host_crc <= provision_arg;
                    burst_address <= provision_verify ? '0 : provision_arg[AW-1:4];
                    load_remaining <= provision_length;
                    load_index <= 0;
                    lane <= 0;
                    state <= provision_verify ? VERIFY_CMD : LOAD_READ;
                end else if (sign_ready && sign_request) begin
                    requested <= sign_address;
                    previous <= sign_address;
                    burst_address <= sign_address[AW-1:4];
                    cancelled <= 0;
                    if (buffer_valid && sequential_read && buffered_address == sign_address[AW-1:4])
                        state <= REPLY;
                    else state <= FETCH_CMD;
                end
                FETCH_CMD: if (mem_ready) state <= FETCH_WAIT;
                FETCH_WAIT: if (mem_done) begin
                    buffer <= read_data;
                    buffered_address <= burst_address;
                    buffer_valid <= !cancelled && !cancel_read;
                    state <= cancelled || cancel_read ? IDLE : REPLY;
                end
                REPLY: if (sign_accept || cancel_read) state <= IDLE;
                LOAD_READ: state <= LOAD_BYTE;
                LOAD_BYTE: begin
                    load_buffer[8*lane+:8] <= payload_data;
                    load_remaining <= load_remaining - 1'b1;
                    load_index <= load_index + 1'b1;
                    lane <= lane + 1'b1;
                    state <= (&lane) ? LOAD_CMD : LOAD_READ;
                end
                LOAD_CMD: if (mem_ready) state <= LOAD_WAIT;
                LOAD_WAIT: if (mem_done) begin
                    burst_address <= burst_address + 1'b1;
                    state <= load_remaining == 0 ? COMPLETE : LOAD_READ;
                end
                VERIFY_CMD: if (mem_ready) state <= VERIFY_WAIT;
                VERIFY_WAIT: if (mem_done) begin
                    buffer <= read_data;
                    state <= VERIFY_BYTE;
                end
                VERIFY_BYTE: begin
                    checksum <= updated_crc;
                    lane <= lane + 1'b1;
                    if (&lane) begin
                        burst_address <= burst_address + 1'b1;
                        if (burst_address == (AW-4)'(SIZE/16-1)) begin
                            readback_crc <= ~updated_crc;
                            provisioned <= ~updated_crc == host_crc && ~updated_crc == EXPECTED_CRC;
                            verify_failed <= ~updated_crc != host_crc || ~updated_crc != EXPECTED_CRC;
                            state <= COMPLETE;
                        end else state <= VERIFY_CMD;
                    end
                end
                COMPLETE: state <= IDLE;
                default: state <= IDLE;
            endcase
        end
    end
endmodule
