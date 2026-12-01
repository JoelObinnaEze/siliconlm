`include "model_params.svh"

module external_fixture #(
    parameter integer SIZE = `MODEL_SIGN_BYTES,
    parameter integer WIDTH = 8,
    parameter FILE = "signs.mem",
    parameter logic [31:0] CRC = `MODEL_SIGN_CRC,
    parameter integer AW = $clog2(SIZE)
) (
    input wire clk,
    input wire rst,
    input wire start_provision,
    output logic provision_finished,
    input wire sign_request,
    output wire sign_ready,
    input wire [AW-1:0] sign_address,
    output wire sign_valid,
    input wire sign_accept,
    input wire cancel_read,
    output wire [WIDTH-1:0] sign_data,
    output wire read_command,
    output wire [3:0] read_bytes
);
    logic [7:0] image [0:SIZE-1];
    logic start = 0, verify = 0;
    integer offset;
    logic [8:0] count;
    wire [7:0] payload_index;
    wire provisioned, done, verify_failed;
    wire mem_valid, mem_write, mem_ready, mem_done, inference_read;
    wire [20:0] mem_word;
    wire [127:0] wr, rd;
    wire ram_clk, ram_cke, ram_dq_enable, command, beat;
    wire [2:0] ram_cmd;
    wire [10:0] ram_addr;
    wire [1:0] ram_bank;
    wire [31:0] dq_in, dq_out;

    assign read_command = command && inference_read;
    assign read_bytes = beat && inference_read ? 4'd4 : 4'd0;
    sign_store #(.SIZE(SIZE), .WIDTH(WIDTH), .EXPECTED_CRC(CRC)) store (
        .clk(clk), .rst(rst), .sign_request(sign_request), .sign_ready(sign_ready),
        .sign_address(sign_address), .sign_valid(sign_valid), .sign_accept(sign_accept), .sign_data(sign_data),
        .cancel_read(cancel_read), .provision_start(start), .provision_verify(verify),
        .provision_arg(verify ? CRC : offset), .provision_length(count),
        .payload_index(payload_index), .payload_data(image[offset + int'(payload_index)]),
        .provisioned(provisioned), .provision_done(done), .verify_failed(verify_failed),
        .readback_crc(), .readback_tail(), .mem_valid(mem_valid), .mem_write(mem_write),
        .mem_word(mem_word), .write_data(wr), .mem_ready(mem_ready), .mem_done(mem_done),
        .read_data(rd), .inference_read(inference_read)
    );
    sdram_controller controller (
        .clk(clk), .rst(rst), .req_valid(mem_valid), .req_ready(mem_ready), .req_write(mem_write),
        .req_word(mem_word), .write_data(wr), .read_data(rd), .done(mem_done),
        .read_command(command), .read_beat(beat), .write_command(), .write_beat(), .refresh_command(),
        .ram_clk(ram_clk), .ram_cke(ram_cke), .ram_cmd(ram_cmd), .ram_addr(ram_addr), .ram_bank(ram_bank),
        .ram_dq_in(dq_in), .ram_dq_out(dq_out), .ram_dq_enable(ram_dq_enable)
    );
    sdram_model #(.WORDS(SIZE/4)) dram (
        .clk(ram_clk), .rst(rst), .cke(ram_cke), .cmd(ram_cmd), .address(ram_addr), .bank(ram_bank),
        .write_data(dq_out), .write_enable(ram_dq_enable), .read_data(dq_in),
        .reads(), .read_beats(), .writes(), .refreshes()
    );
    task automatic transfer;
        start = 1;
        @(negedge clk);
        start = 0;
        while (!done) @(negedge clk);
        @(negedge clk);
    endtask

    initial begin
        $readmemh(FILE, image);
        provision_finished = 0;
        forever begin
            @(posedge start_provision);
            @(negedge clk);
            provision_finished = 0;
            verify = 0;
            for (offset = 0; offset < SIZE; offset = offset + 256) begin
                count = SIZE - offset >= 256 ? 9'd256 : 9'(SIZE - offset);
                transfer();
            end
            offset = 0;
            verify = 1;
            transfer();
            if (!provisioned || verify_failed) $fatal(1, "test SDRAM image failed readback CRC");
            provision_finished = 1;
        end
    end
endmodule
