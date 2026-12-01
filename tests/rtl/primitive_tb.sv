`include "micro_params.svh"

module primitive_tb;
    logic clk = 0;
    always #5 clk = !clk;
    string wave_path;
    initial if ($value$plusargs("WAVE=%s", wave_path)) begin
        $dumpfile(wave_path);
        $dumpvars(2, primitive_tb);
    end
    logic rst = 1, start = 0, output_ready = 1;
    logic [127:0] x;
    wire [3:0] busy, valid;
    wire signed [7:0] value [0:3];
    wire [3:0] row [0:3];
    wire word_request, word_accept;
    wire [4:0] word_address;
    wire word_valid, external_read, provision_finished, word_ready;
    wire [7:0] word_data;
    wire [3:0] read_bytes;
    logic provision = 0;
    logic [31:0] cycle = 0;
    integer reads = 0;

    external_fixture #(.SIZE(32), .FILE("micro_signs.mem"), .CRC(`MICRO_SIGN_CRC)) rom (
        .clk(clk), .rst(rst), .start_provision(provision), .provision_finished(provision_finished),
        .sign_request(word_request), .sign_ready(word_ready), .sign_address(word_address),
        .sign_valid(word_valid), .sign_accept(word_accept), .cancel_read(1'b0),
        .sign_data(word_data), .read_command(external_read), .read_bytes(read_bytes)
    );
    always @(posedge clk) begin
        cycle <= cycle + 1;
        if (external_read) reads <= reads + 1;
    end

    for (genvar v = 0; v < 4; v = v+1) begin : g_backend
        wire request, accept;
        wire [4:0] address;
        micro_kernel #(.BACKEND(v == 3 ? 2 : v), .FIXED_LANES(v == 3 ? 8 : 16)) kernel (
            .clk(clk), .rst(rst), .start(start), .x(x), .busy(busy[v]),
            .word_request(request), .word_ready(word_ready), .word_address(address),
            .word_valid(word_valid), .word_accept(accept), .word_data(word_data),
            .output_valid(valid[v]), .output_ready(output_ready), .output_row(row[v]),
            .output_value(value[v])
        );
        if (v == 0) begin : g_external
            assign word_request = request;
            assign word_accept = accept;
            assign word_address = address;
        end
    end

    logic math_start = 0, sqrt_op;
    logic signed [31:0] numerator;
    logic [18:0] denominator;
    wire math_busy, math_done;
    wire signed [31:0] result;
    math_unit math (.clk(clk), .rst(rst), .start(math_start), .sqrt_op(sqrt_op),
        .numerator(numerator), .denominator(denominator), .busy(math_busy),
        .done(math_done), .result(result));

    logic dense_valid = 0, dense_ready = 0;
    wire dense_result_valid;
    wire signed [31:0] dense_result;
    dense_dot dense (.clk(clk), .rst(rst), .valid(dense_valid), .ready(),
        .first(1'b1), .last(1'b1), .a(32'h807f8080), .b(32'h017f8080), .mask(4'b0111),
        .result_valid(dense_result_valid), .result_ready(dense_ready), .result(dense_result));

    integer file_handle, math_file, input_count, checked [0:3], n, d, op, answer, baseline_reads, first_cycle;
    logic [127:0] expected;

    initial begin
        repeat (2) @(negedge clk);
        rst = 0;
        dense_valid = 1;
        @(negedge clk);
        dense_valid = 0;
        repeat (3) begin
            @(negedge clk);
            assert (dense_result_valid && dense_result == 48897) else $fatal(1, "dense result");
        end
        dense_ready = 1;
        @(negedge clk);
        assert (!dense_result_valid) else $fatal(1, "dense result not consumed");
        math_file = $fopen("math_vectors.txt", "r");
        assert (math_file != 0) else $fatal(1, "math fixtures missing");
        while ($fscanf(math_file, "%d %d %d %d", op, n, d, answer) == 4) begin
            math_start = 1;
            sqrt_op = op != 0;
            numerator = n;
            denominator = 19'(d);
            @(negedge clk);
            math_start = 0;
            assert (math_busy) else $fatal(1, "operation did not start");
            while (!math_done) @(negedge clk);
            assert (result == answer) else $fatal(1, "math %0d %0d %0d result %0d expected %0d",
                op, n, d, result, answer);
            @(negedge clk);
        end
        $fclose(math_file);

        x = '1;
        start = 1;
        @(negedge clk);
        start = 0;
        repeat (7) @(negedge clk);
        rst = 1;
        @(negedge clk);
        rst = 0;
        assert (busy == 0) else $fatal(1, "reset did not abort");
        provision = 1;
        repeat (2) @(negedge clk);
        provision = 0;
        while (!provision_finished) @(negedge clk);
        baseline_reads = reads;

        file_handle = $fopen("micro_vectors.txt", "r");
        assert (file_handle != 0) else $fatal(1, "micro fixtures missing");
        input_count = 0;
        while ($fscanf(file_handle, "%h %h", x, expected) == 2) begin
            start = 1;
            first_cycle = int'(cycle);
            for (int b=0; b<4; b=b+1) checked[b] = 0;
            @(negedge clk);
            start = 0;
            while (busy != 0) begin
                output_ready = input_count == 0 || (cycle % 5) < 2;
                @(posedge clk);
                for (int b=0; b<4; b=b+1) if (valid[b]) begin
                    assert (int'(row[b]) == checked[b] && value[b] == expected[8*checked[b]+:8])
                        else $fatal(1, "backend %0d case %0d row %0d expected %h actual %h",
                            b, input_count, row[b], expected[8*checked[b]+:8], value[b]);
                    if (output_ready) begin
                        checked[b] = checked[b] + 1;
                        if (input_count == 0 && checked[b] == 16)
                            $display("MICRO_CYCLES %0d %0d", b, int'(cycle)-first_cycle);
                    end
                end
                @(negedge clk);
            end
            for (int b=0; b<4; b=b+1)
                assert (checked[b] == 16) else $fatal(1, "missing rows");
            input_count = input_count + 1;
        end
        $fclose(file_handle);
        assert (input_count > 0 && reads - baseline_reads == 2 * input_count)
            else $fatal(1, "external burst count");
        $display("Verified %0d vectors across three RTL micro-kernel backends and matched 8-lane fixed compute", input_count);
        $finish;
    end
    initial begin #1000000; $fatal(1, "primitive timeout"); end
endmodule
