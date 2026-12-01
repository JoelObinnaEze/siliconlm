module packet_tx (
    input wire clk,
    input wire rst,
    input wire start,
    output wire idle,
    input wire [7:0] opcode,
    input wire [15:0] request_id,
    input wire [6:0] payload_len,
    output wire [6:0] payload_index,
    input wire [7:0] payload_data,
    output wire byte_valid,
    input wire byte_ready,
    output logic [7:0] byte_data
);
    `include "crc16.svh"
    typedef enum logic [3:0] {
        IDLE, MAGIC_S, MAGIC_L, VERSION, OPCODE, ID_LOW, ID_HIGH,
        LENGTH_LOW, LENGTH_HIGH, PAYLOAD, CRC_LOW, CRC_HIGH
    } state_t;
    state_t state;
    logic [15:0] crc;
    logic [6:0] position;
    assign idle = state == IDLE;
    assign byte_valid = state != IDLE;
    assign payload_index = position;

    always_comb case (state)
        MAGIC_S: byte_data = 8'h53;
        MAGIC_L: byte_data = 8'h4c;
        VERSION: byte_data = 1;
        OPCODE: byte_data = opcode;
        ID_LOW: byte_data = request_id[7:0];
        ID_HIGH: byte_data = request_id[15:8];
        LENGTH_LOW: byte_data = {1'b0,payload_len};
        LENGTH_HIGH: byte_data = 0;
        PAYLOAD: byte_data = payload_data;
        CRC_LOW: byte_data = crc[7:0];
        CRC_HIGH: byte_data = crc[15:8];
        default: byte_data = 0;
    endcase

    always_ff @(posedge clk) begin
        if (rst) state <= IDLE;
        else if (state == IDLE && start) begin
            state <= MAGIC_S;
            crc <= 16'hffff;
            position <= 0;
        end else if (byte_valid && byte_ready) begin
            if (state >= VERSION && state <= PAYLOAD) crc <= crc16_byte(crc, byte_data);
            case (state)
                MAGIC_S: state <= MAGIC_L;
                MAGIC_L: state <= VERSION;
                VERSION: state <= OPCODE;
                OPCODE: state <= ID_LOW;
                ID_LOW: state <= ID_HIGH;
                ID_HIGH: state <= LENGTH_LOW;
                LENGTH_LOW: state <= LENGTH_HIGH;
                LENGTH_HIGH: state <= payload_len == 0 ? CRC_LOW : PAYLOAD;
                PAYLOAD: begin
                    position <= position + 1'b1;
                    if (position + 1'b1 == payload_len) state <= CRC_LOW;
                end
                CRC_LOW: state <= CRC_HIGH;
                CRC_HIGH: state <= IDLE;
                default: state <= IDLE;
            endcase
        end
    end
endmodule
