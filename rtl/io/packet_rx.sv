module packet_rx #(
    parameter integer STORE = 68,
    parameter integer TIMEOUT = 2700000,
    parameter integer AW = $clog2(STORE)
) (
    input wire clk,
    input wire rst,
    input wire byte_valid,
    input wire [7:0] byte_data,
    output wire frame_valid,
    input wire frame_ready,
    output logic [7:0] opcode,
    output logic [15:0] request_id,
    output logic [15:0] payload_len,
    output logic [47:0] prefix,
    output logic [7:0] error_code,
    input wire [AW-1:0] read_address,
    output logic [7:0] read_data
);
    `include "crc16.svh"
    localparam integer TW = $clog2(TIMEOUT+1);
    typedef enum logic [3:0] {
        MAGIC_S, MAGIC_L, VERSION, OPCODE, ID_LOW, ID_HIGH, LENGTH_LOW, LENGTH_HIGH,
        PAYLOAD, CRC_LOW, CRC_HIGH, HOLD
    } state_t;
    state_t state;
    logic [TW-1:0] idle_cycles;
    logic [10:0] received;
    logic [15:0] crc;
    logic [7:0] crc_low;
    logic wrong_version;
    logic [7:0] payload [0:STORE-1];
    wire [15:0] length_in = {byte_data, payload_len[7:0]};
    assign frame_valid = state == HOLD;

    always_ff @(posedge clk) begin
        if (state == PAYLOAD && byte_valid && int'(received) < STORE)
            payload[received[AW-1:0]] <= byte_data;
        read_data <= payload[read_address];
    end
    always_ff @(posedge clk) begin
        if (rst) begin
            state <= MAGIC_S;
            idle_cycles <= 0;
            error_code <= 0;
        end else if (state == HOLD) begin
            if (frame_ready) state <= MAGIC_S;
        end else if (byte_valid) begin
            idle_cycles <= 0;
            if (state >= VERSION && state <= PAYLOAD)
                crc <= crc16_byte(crc, byte_data);
            case (state)
                MAGIC_S: if (byte_data == 8'h53) state <= MAGIC_L;
                MAGIC_L: if (byte_data == 8'h4c) begin
                    crc <= 16'hffff;
                    prefix <= 0;
                    request_id <= 0;
                    error_code <= 0;
                    state <= VERSION;
                end else if (byte_data != 8'h53) state <= MAGIC_S;
                VERSION: begin wrong_version <= byte_data != 1; state <= OPCODE; end
                OPCODE: begin opcode <= byte_data; state <= ID_LOW; end
                ID_LOW: begin request_id[7:0] <= byte_data; state <= ID_HIGH; end
                ID_HIGH: begin request_id[15:8] <= byte_data; state <= LENGTH_LOW; end
                LENGTH_LOW: begin payload_len[7:0] <= byte_data; state <= LENGTH_HIGH; end
                LENGTH_HIGH: begin
                    payload_len <= length_in;
                    received <= 0;
                    if (length_in > 1024) begin
                        error_code <= 2;
                        state <= HOLD;
                    end else state <= length_in == 0 ? CRC_LOW : PAYLOAD;
                end
                PAYLOAD: begin
                    case (received)
                        0: prefix[7:0] <= byte_data;
                        1: prefix[15:8] <= byte_data;
                        2: prefix[23:16] <= byte_data;
                        3: prefix[31:24] <= byte_data;
                        4: prefix[39:32] <= byte_data;
                        5: prefix[47:40] <= byte_data;
                        default: ;
                    endcase
                    received <= received + 1'b1;
                    if ({5'b0, received} + 1'b1 == payload_len) state <= CRC_LOW;
                end
                CRC_LOW: begin crc_low <= byte_data; state <= CRC_HIGH; end
                CRC_HIGH: begin
                    if ({byte_data, crc_low} != crc) error_code <= 3;
                    else if (wrong_version) error_code <= 1;
                    state <= HOLD;
                end
                default: state <= MAGIC_S;
            endcase
        end else if (state != MAGIC_S) begin
            if (idle_cycles == TW'(TIMEOUT-1)) begin
                if (state == MAGIC_L) state <= MAGIC_S;
                else begin
                    error_code <= 8;
                    state <= HOLD;
                end
            end else idle_cycles <= idle_cycles + 1'b1;
        end
    end
endmodule
