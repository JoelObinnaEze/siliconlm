`include "model_params.svh"

module sim_protocol_top (
    input wire clk,
    input wire rst,
    input wire rx_valid,
    input wire [7:0] rx_data,
    output wire tx_valid,
    input wire tx_ready,
    output wire [7:0] tx_data,
    output wire busy,
    output wire error,
    output wire [31:0] memory_reads,
    output wire [31:0] memory_read_beats,
    output wire [31:0] memory_writes,
    output wire [31:0] memory_refreshes
);
    if (`MODEL_BACKEND == 0) begin : g_ext
        wire ram_clk, ram_cke, ram_dq_enable;
        wire [2:0] ram_cmd;
        wire [10:0] ram_addr;
        wire [1:0] ram_bank;
        wire [31:0] ram_dq_out, ram_dq_in;
        external_protocol #(.RX_TIMEOUT(2048)) engine (.*);
        sdram_model #(.WORDS(`MODEL_SIGN_BYTES/4)) memory (
            .clk(ram_clk), .rst(rst), .cke(ram_cke), .cmd(ram_cmd), .address(ram_addr), .bank(ram_bank),
            .write_data(ram_dq_out), .write_enable(ram_dq_enable), .read_data(ram_dq_in),
            .reads(memory_reads), .read_beats(memory_read_beats), .writes(memory_writes),
            .refreshes(memory_refreshes)
        );
    end else begin : g_on_chip
        protocol_engine #(.RX_TIMEOUT(2048)) engine (
            .clk(clk), .rst(rst), .rx_valid(rx_valid), .rx_data(rx_data), .tx_valid(tx_valid),
            .tx_ready(tx_ready), .tx_data(tx_data), .busy(busy), .error(error),
            .provisioning_ready(1'b1), .provision_start(), .provision_verify(), .provision_arg(),
            .provision_length(), .provision_payload_index(8'b0), .provision_payload_data(),
            .provision_done(1'b0), .provision_failed(1'b0), .provision_detail(16'b0),
            .external_request(), .external_ready(1'b0),
            .external_address(), .external_valid(1'b0), .external_accept(), .external_cancel(),
            .external_data(8'b0), .external_read_command(1'b0), .external_read_bytes(4'b0)
        );
        assign memory_reads = 0;
        assign memory_read_beats = 0;
        assign memory_writes = 0;
        assign memory_refreshes = 0;
    end
endmodule
