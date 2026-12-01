// Commands launch while the forwarded SDR clock falls. One core clock later
// SDRAM samples them. Reads get a full core period to reach the capture flops.
module sdram_controller #(
    parameter integer CLOCK_HZ = 27000000,
    parameter integer POWERUP = (CLOCK_HZ/1000000)*100,
    parameter integer REFRESH_INTERVAL = (CLOCK_HZ/1000000)*7/2
) (
    input wire clk,
    input wire rst,
    input wire req_valid,
    output wire req_ready,
    input wire req_write,
    input wire [20:0] req_word,
    input wire [127:0] write_data,
    output logic [127:0] read_data,
    output logic done,
    output wire read_command,
    output wire read_beat,
    output wire write_command,
    output wire write_beat,
    output wire refresh_command,
    output wire ram_clk,
    output wire ram_cke,
    output logic [2:0] ram_cmd,
    output logic [10:0] ram_addr,
    output logic [1:0] ram_bank,
    input wire [31:0] ram_dq_in,
    output wire [31:0] ram_dq_out,
    output wire ram_dq_enable
);
    localparam logic [2:0] NOP = 3'b111, PRECHARGE = 3'b010, REFRESH = 3'b001,
        MODE = 3'b000, ACTIVATE = 3'b011, READ = 3'b101, WRITE = 3'b100;
    localparam integer TIMER_W = $clog2(POWERUP+1);
    localparam integer REFRESH_W = $clog2(REFRESH_INTERVAL+1);
    typedef enum logic [4:0] {
        POWER_ON, INITIAL_PRECHARGE, INITIAL_RP, INITIAL_REFRESH_1, INITIAL_RFC_1,
        INITIAL_REFRESH_2, INITIAL_RFC_2, INITIAL_MODE, INITIAL_MRD,
        IDLE, ROW_ACTIVATE, ROW_RCD, ISSUE_READ, WAIT_CAS, READ_BEATS,
        ISSUE_WRITE, WRITE_BEATS, CLOSE_ROW, ISSUE_REFRESH, WAIT_REFRESH
    } state_t;
    state_t state;
    logic [TIMER_W-1:0] wait_count;
    logic [REFRESH_W-1:0] refresh_age;
    logic [20:0] word_address;
    logic [127:0] burst_to_write;
    logic direction;
    logic [1:0] beat;
    logic phase;
    wire refresh_due = refresh_age == REFRESH_W'(REFRESH_INTERVAL);
    assign req_ready = phase && state == IDLE && !refresh_due;
    assign read_command = phase && state == ISSUE_READ;
    assign read_beat = phase && state == READ_BEATS;
    assign write_command = phase && state == ISSUE_WRITE;
    assign write_beat = phase && (state == ISSUE_WRITE || state == WRITE_BEATS);
    assign refresh_command = phase && state == ISSUE_REFRESH;
    assign ram_clk = phase;
    assign ram_cke = !rst;
    assign ram_dq_enable = !rst && (state == ISSUE_WRITE || state == WRITE_BEATS);
    assign ram_dq_out = burst_to_write[32*beat+:32];

    always_comb begin
        ram_cmd = NOP;
        ram_addr = 0;
        ram_bank = 0;
        if (!rst) case (state)
            INITIAL_PRECHARGE: begin ram_cmd = PRECHARGE; ram_addr[10] = 1; end
            INITIAL_REFRESH_1, INITIAL_REFRESH_2, ISSUE_REFRESH: ram_cmd = REFRESH;
            INITIAL_MODE: begin ram_cmd = MODE; ram_addr = 11'h032; end // CAS 3, sequential BL4
            ROW_ACTIVATE: begin
                ram_cmd = ACTIVATE;
                ram_bank = word_address[20:19];
                ram_addr = word_address[18:8];
            end
            ISSUE_READ, ISSUE_WRITE: begin
                ram_cmd = direction ? WRITE : READ;
                ram_bank = word_address[20:19];
                ram_addr = {1'b1, 2'b0, word_address[7:0]}; // auto-precharge
            end
            default: ;
        endcase
    end

    always_ff @(posedge clk) begin
        phase <= rst ? 1'b0 : !phase;
        done <= 0;
        if (rst) begin
            state <= POWER_ON;
            wait_count <= TIMER_W'(POWERUP);
            refresh_age <= 0;
        end else if (phase) begin
            if (state <= INITIAL_MRD || state == ISSUE_REFRESH) refresh_age <= 0;
            else if (!refresh_due) refresh_age <= refresh_age + 1'b1;
            if (wait_count != 0) wait_count <= wait_count - 1'b1;
            case (state)
                POWER_ON: if (wait_count == 0) state <= INITIAL_PRECHARGE;
                INITIAL_PRECHARGE: begin wait_count <= 2; state <= INITIAL_RP; end
                INITIAL_RP: if (wait_count == 0) state <= INITIAL_REFRESH_1;
                INITIAL_REFRESH_1: begin wait_count <= 8; state <= INITIAL_RFC_1; end
                INITIAL_RFC_1: if (wait_count == 0) state <= INITIAL_REFRESH_2;
                INITIAL_REFRESH_2: begin wait_count <= 8; state <= INITIAL_RFC_2; end
                INITIAL_RFC_2: if (wait_count == 0) state <= INITIAL_MODE;
                INITIAL_MODE: begin wait_count <= 2; state <= INITIAL_MRD; end
                INITIAL_MRD: if (wait_count == 0) state <= IDLE;
                IDLE: if (refresh_due) state <= ISSUE_REFRESH;
                else if (req_valid) begin
                    word_address <= req_word;
                    burst_to_write <= write_data;
                    direction <= req_write;
                    beat <= 0;
                    state <= ROW_ACTIVATE;
                end
                ROW_ACTIVATE: begin wait_count <= 1; state <= ROW_RCD; end
                ROW_RCD: if (wait_count == 0) state <= direction ? ISSUE_WRITE : ISSUE_READ;
                // CL3 data starts driving after the second following SDR edge.
                ISSUE_READ: begin wait_count <= 0; state <= WAIT_CAS; end
                WAIT_CAS: if (wait_count == 0) state <= READ_BEATS;
                READ_BEATS: begin
                    read_data[32*beat+:32] <= ram_dq_in;
                    beat <= beat + 1'b1;
                    if (&beat) begin wait_count <= 3; state <= CLOSE_ROW; end
                end
                ISSUE_WRITE: begin beat <= 1; state <= WRITE_BEATS; end
                WRITE_BEATS: begin
                    beat <= beat + 1'b1;
                    if (&beat) begin wait_count <= 4; state <= CLOSE_ROW; end
                end
                CLOSE_ROW: if (wait_count == 0) begin done <= 1; state <= IDLE; end
                ISSUE_REFRESH: begin wait_count <= 8; state <= WAIT_REFRESH; end
                WAIT_REFRESH: if (wait_count == 0) state <= IDLE;
                default: state <= POWER_ON;
            endcase
        end
    end

`ifndef SYNTHESIS
    always @(posedge clk)
        if (!rst && req_ready && req_valid) assert (req_word[1:0] == 0);
`endif
endmodule
