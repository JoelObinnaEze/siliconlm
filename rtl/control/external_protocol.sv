`include "model_params.svh"
`include "lane_params.svh"

module external_protocol #(
    parameter integer CLOCK_HZ = 27000000,
    parameter integer RX_TIMEOUT = CLOCK_HZ/10
) (
    input wire clk,
    input wire rst,
    input wire rx_valid,
    input wire [7:0] rx_data,
    output wire tx_valid,
    input wire tx_ready,
    output wire [7:0] tx_data,
    output wire busy,
    output wire error,
    output wire ram_clk,
    output wire ram_cke,
    output wire [2:0] ram_cmd,
    output wire [10:0] ram_addr,
    output wire [1:0] ram_bank,
    input wire [31:0] ram_dq_in,
    output wire [31:0] ram_dq_out,
    output wire ram_dq_enable
);
    localparam integer SAW = $clog2(`MODEL_SIGN_BYTES);
    wire external_request, external_ready, external_valid, external_accept, external_cancel;
    wire [SAW-1:0] external_address;
    wire [`MODEL_SIGN_WIDTH-1:0] external_data;
    wire provisioned, provision_start, provision_verify, provision_done, verify_failed;
    wire [31:0] provision_arg;
    wire [31:0] readback_crc;
    wire [8:0] provision_length;
    wire [7:0] payload_index, payload_data;
    wire mem_valid, mem_ready, mem_write, mem_done, inference_read;
    wire [20:0] mem_word;
    wire [127:0] write_data, read_data;
    wire read_command, read_beat;

    protocol_engine #(.CLOCK_HZ(CLOCK_HZ), .RX_TIMEOUT(RX_TIMEOUT)) protocol (
        .clk(clk), .rst(rst), .rx_valid(rx_valid), .rx_data(rx_data), .tx_valid(tx_valid),
        .tx_ready(tx_ready), .tx_data(tx_data), .busy(busy), .error(error),
        .provisioning_ready(provisioned), .provision_start(provision_start), .provision_verify(provision_verify),
        .provision_arg(provision_arg), .provision_length(provision_length), .provision_payload_index(payload_index),
        .provision_payload_data(payload_data), .provision_done(provision_done), .provision_failed(verify_failed),
        .provision_detail(readback_crc[15:0]),
        .external_request(external_request), .external_ready(external_ready), .external_address(external_address),
        .external_valid(external_valid), .external_accept(external_accept), .external_cancel(external_cancel),
        .external_data(external_data), .external_read_command(read_command && inference_read),
        .external_read_bytes(read_beat && inference_read ? 4'd4 : 4'd0)
    );
    sign_store #(.WIDTH(`MODEL_SIGN_WIDTH)) signs (
        .clk(clk), .rst(rst), .sign_request(external_request), .sign_ready(external_ready),
        .sign_address(external_address), .sign_valid(external_valid), .sign_accept(external_accept),
        .sign_data(external_data), .cancel_read(external_cancel), .provision_start(provision_start),
        .provision_verify(provision_verify), .provision_arg(provision_arg), .provision_length(provision_length),
        .payload_index(payload_index), .payload_data(payload_data), .provisioned(provisioned),
        .provision_done(provision_done), .verify_failed(verify_failed), .readback_crc(readback_crc), .readback_tail(),
        .mem_valid(mem_valid), .mem_write(mem_write), .mem_word(mem_word), .write_data(write_data),
        .mem_ready(mem_ready), .mem_done(mem_done), .read_data(read_data), .inference_read(inference_read)
    );
    sdram_controller #(.CLOCK_HZ(CLOCK_HZ)) ram (
        .clk(clk), .rst(rst), .req_valid(mem_valid), .req_ready(mem_ready), .req_write(mem_write),
        .req_word(mem_word), .write_data(write_data), .read_data(read_data), .done(mem_done),
        .read_command(read_command), .read_beat(read_beat), .write_command(), .write_beat(),
        .refresh_command(), .ram_clk(ram_clk), .ram_cke(ram_cke), .ram_cmd(ram_cmd), .ram_addr(ram_addr),
        .ram_bank(ram_bank), .ram_dq_in(ram_dq_in), .ram_dq_out(ram_dq_out), .ram_dq_enable(ram_dq_enable)
    );
endmodule
