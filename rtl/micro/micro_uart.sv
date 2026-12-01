`include "micro_params.svh"

module micro_uart #(
    parameter integer BACKEND = 1,
    parameter integer FIXED_LANES = 16,
    parameter integer CLOCK_HZ = 27000000
) (
    input wire clk,
    input wire reset_button,
    input wire uart_rx_pin,
    output wire uart_tx_pin,
    output wire led,
    output wire ram_clk,
    output wire ram_cke,
    output wire [2:0] ram_cmd,
    output wire [10:0] ram_addr,
    output wire [1:0] ram_bank,
    input wire [31:0] ram_dq_in,
    output wire [31:0] ram_dq_out,
    output wire ram_dq_enable
);
    localparam integer TICKS = (CLOCK_HZ + 57600)/115200;
    typedef enum logic [2:0] {
        RECEIVE_WEIGHTS, LOAD, WAIT_LOAD, VERIFY, WAIT_VERIFY, STATUS, RECEIVE_VECTOR, RUN
    } state_t;
    state_t state;
    wire rst, rx_valid, tx_ready, kernel_valid;
    wire [7:0] rx_data;
    wire signed [7:0] kernel_output;
    wire kernel_busy;
    wire [3:0] output_row;
    logic [4:0] count;
    logic [255:0] bytes_in;
    wire start = state == RECEIVE_VECTOR && rx_valid && count == 15;
    wire [127:0] input_vector = {rx_data, bytes_in[119:0]};
    wire provision_done, provisioned;
    wire [31:0] readback_crc;
    wire [127:0] readback_tail;
    logic [4:0] status_index;
    wire [167:0] status = {readback_tail, readback_crc, provisioned ? 8'ha5 : 8'hff};
    wire [7:0] status_byte = status[8*status_index+:8];
    wire req, ready, valid, accept;
    wire [4:0] address;
    wire [7:0] sign_data;

    reset_sync reset_unit (.clk(clk), .reset_n(!reset_button), .rst(rst));
    uart_rx #(.BIT_TICKS(TICKS)) receiver (
        .clk(clk), .rst(rst), .rx(uart_rx_pin), .valid(rx_valid), .data(rx_data)
    );
    uart_tx #(.BIT_TICKS(TICKS)) transmitter (
        .clk(clk), .rst(rst), .valid(state == STATUS || kernel_valid),
        .ready(tx_ready), .data(state == STATUS ? status_byte : kernel_output),
        .tx(uart_tx_pin)
    );
    micro_kernel #(.BACKEND(BACKEND), .FIXED_LANES(FIXED_LANES)) kernel (
        .clk(clk), .rst(rst), .start(start), .x(input_vector), .busy(kernel_busy),
        .word_request(req), .word_ready(ready), .word_address(address),
        .word_valid(valid), .word_accept(accept), .word_data(sign_data),
        .output_valid(kernel_valid), .output_ready(tx_ready), .output_row(output_row),
        .output_value(kernel_output)
    );
    assign led = !(kernel_busy || state == WAIT_LOAD || state == WAIT_VERIFY);

    if (BACKEND == 0) begin : g_memory
        wire [7:0] payload_index;
        wire mem_valid, mem_write, mem_ready, mem_done;
        wire [20:0] mem_word;
        wire [127:0] wr, rd;
        sign_store #(.SIZE(32), .EXPECTED_CRC(`MICRO_SIGN_CRC)) store (
            .clk(clk), .rst(rst), .sign_request(req), .sign_ready(ready),
            .sign_address(address), .sign_valid(valid), .sign_accept(accept), .sign_data(sign_data),
            .cancel_read(1'b0), .provision_start(state == LOAD || state == VERIFY),
            .provision_verify(state == VERIFY), .provision_arg(state == VERIFY ? `MICRO_SIGN_CRC : 32'd0),
            .provision_length(9'd32), .payload_index(payload_index),
            .payload_data(bytes_in[8*payload_index[4:0]+:8]),
            .provisioned(provisioned), .provision_done(provision_done), .verify_failed(),
            .readback_crc(readback_crc),
            .readback_tail(readback_tail),
            .mem_valid(mem_valid), .mem_write(mem_write), .mem_word(mem_word), .write_data(wr),
            .mem_ready(mem_ready), .mem_done(mem_done), .read_data(rd), .inference_read()
        );
        sdram_controller #(.CLOCK_HZ(CLOCK_HZ)) sdram (
            .clk(clk), .rst(rst), .req_valid(mem_valid), .req_ready(mem_ready), .req_write(mem_write),
            .req_word(mem_word), .write_data(wr), .read_data(rd), .done(mem_done),
            .read_command(), .read_beat(), .write_command(), .write_beat(), .refresh_command(),
            .ram_clk(ram_clk), .ram_cke(ram_cke), .ram_cmd(ram_cmd), .ram_addr(ram_addr),
            .ram_bank(ram_bank), .ram_dq_in(ram_dq_in), .ram_dq_out(ram_dq_out), .ram_dq_enable(ram_dq_enable)
        );
    end else begin : g_no_memory
        assign ready = 0;
        assign valid = 0;
        assign sign_data = 0;
        assign provision_done = 0;
        assign provisioned = 1;
        assign readback_crc = 0;
        assign readback_tail = 0;
        assign {ram_clk, ram_cke, ram_cmd, ram_addr, ram_bank, ram_dq_out, ram_dq_enable} = '0;
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            state <= BACKEND == 0 ? RECEIVE_WEIGHTS : RECEIVE_VECTOR;
            count <= 0;
        end else case (state)
            RECEIVE_WEIGHTS, RECEIVE_VECTOR: if (rx_valid) begin
                bytes_in[8*count+:8] <= rx_data;
                count <= count + 1'b1;
                if (state == RECEIVE_WEIGHTS && (&count)) state <= LOAD;
                if (start) begin
                    state <= RUN;
                    count <= 0;
                end
            end
            LOAD: state <= WAIT_LOAD;
            WAIT_LOAD: if (provision_done) state <= VERIFY;
            VERIFY: state <= WAIT_VERIFY;
            WAIT_VERIFY: if (provision_done) begin
                status_index <= 0;
                state <= STATUS;
            end
            STATUS: if (tx_ready) begin
                status_index <= status_index + 1'b1;
                if (status_index == 20) state <= provisioned ? RECEIVE_VECTOR : RECEIVE_WEIGHTS;
            end
            RUN: if (kernel_valid && tx_ready && (&output_row)) state <= RECEIVE_VECTOR;
            default: state <= RECEIVE_VECTOR;
        endcase
    end
endmodule
