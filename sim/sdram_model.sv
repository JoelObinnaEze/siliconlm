// Behavioral SDR device used for verification. No synthesizable memory fallback.
module sdram_model #(
    parameter integer WORDS = 2048
) (
    input wire clk,
    input wire rst,
    input wire cke,
    input wire [2:0] cmd,
    input wire [10:0] address,
    input wire [1:0] bank,
    input wire [31:0] write_data,
    input wire write_enable,
    output logic [31:0] read_data,
    output integer reads,
    output integer read_beats,
    output integer writes,
    output integer refreshes
);
    localparam logic [2:0] NOP = 3'b111, PRECHARGE = 3'b010, REFRESH = 3'b001,
        MODE = 3'b000, ACTIVATE = 3'b011, READ = 3'b101, WRITE = 3'b100;
    logic [31:0] contents [0:WORDS-1];
    logic [10:0] row;
    logic [1:0] active_bank;
    logic open_row, mode_set, precharged;
    integer cycle, last_refresh, activated, busy_until;
    integer beat_address, beats_left, first_beat, init_refreshes;
    logic reading;
    wire [20:0] word_address = {bank, row, address[7:0]};

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            mode_set <= 0;
            open_row <= 0;
            precharged <= 0;
            cycle <= 0;
            last_refresh <= 0;
            activated <= 0;
            init_refreshes <= 0;
            busy_until <= 0;
            beats_left <= 0;
            first_beat <= 0;
            reads <= 0;
            read_beats <= 0;
            writes <= 0;
            refreshes <= 0;
            read_data <= 0;
        end else if (cke) begin
            cycle <= cycle + 1;
            if (mode_set) assert (cycle - last_refresh < 150)
                else $fatal(1, "SDRAM refresh deadline missed");
            if (beats_left != 0 && cycle >= first_beat) begin
                assert (cmd == NOP && write_enable != reading)
                    else $fatal(1, "SDRAM burst bus contention or missing data");
                assert (beat_address < WORDS) else $fatal(1, "SDRAM burst address");
                if (reading) begin
                    read_data <= contents[beat_address];
                    read_beats <= read_beats + 1;
                end else contents[beat_address] <= write_data;
                beat_address <= beat_address + 1;
                beats_left <= beats_left - 1;
                if (beats_left == 1) begin
                    open_row <= 0;
                    busy_until <= cycle + (reading ? 4 : 5);
                end
            end
            if (cmd != NOP) begin
                assert (cycle >= busy_until) else $fatal(1, "SDRAM command violated recovery timing");
                case (cmd)
                    PRECHARGE: begin
                        assert (address[10] && cycle >= 2700) else $fatal(1, "SDRAM init precharge");
                        precharged <= 1;
                        busy_until <= cycle + 3;
                    end
                    REFRESH: begin
                        assert (precharged && !open_row && beats_left == 0)
                            else $fatal(1, "SDRAM refresh while open");
                        busy_until <= cycle + 9;
                        last_refresh <= cycle;
                        if (!mode_set) init_refreshes <= init_refreshes + 1;
                        else refreshes <= refreshes + 1;
                    end
                    MODE: begin
                        assert (init_refreshes >= 2 && address == 11'h032 && bank == 0)
                            else $fatal(1, "SDRAM mode register");
                        busy_until <= cycle + 3;
                        mode_set <= 1;
                    end
                    ACTIVATE: begin
                        assert (mode_set && !open_row) else $fatal(1, "SDRAM activate on open bank");
                        row <= address;
                        active_bank <= bank;
                        open_row <= 1;
                        activated <= cycle;
                    end
                    READ, WRITE: begin
                        assert (open_row && active_bank == bank && cycle - activated >= 3 &&
                                address[10] && address[1:0] == 0 && int'(word_address) + 3 < WORDS)
                            else $fatal(1, "SDRAM column request");
                        reading <= cmd == READ;
                        if (cmd == READ) begin
                            assert (!write_enable) else $fatal(1, "SDRAM read with host driving");
                            reads <= reads + 1;
                            beats_left <= 4;
                            first_beat <= cycle + 2;
                            beat_address <= int'(word_address);
                        end else begin
                            assert (write_enable) else $fatal(1, "SDRAM write without host driving");
                            writes <= writes + 1;
                            contents[int'(word_address)] <= write_data;
                            beats_left <= 3;
                            first_beat <= cycle + 1;
                            beat_address <= int'(word_address) + 1;
                        end
                    end
                    default: $fatal(1, "unsupported SDRAM command");
                endcase
            end
        end
    end
endmodule
