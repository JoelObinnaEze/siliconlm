module primitive_tb;
    logic clk = 0;
    always #5 clk = !clk;
    logic rst = 1, start = 0, output_ready = 1;
    logic [127:0] x;
    wire [2:0] busy, valid;
    wire signed [7:0] value [0:2];
    wire [3:0] row [0:2];
    wire word_request, word_accept;
    wire [4:0] word_address;
    logic word_valid = 0;
    logic [7:0] word_data;
    logic [7:0] external_memory [0:31];
    logic [2:0] delay_count = 0;
    logic [31:0] cycle = 0;
    wire word_ready = delay_count == 0 && !word_valid && cycle[0];
    integer reads = 0;

    initial $readmemh("micro_signs.mem", external_memory);
    always @(posedge clk) begin
        cycle <= cycle + 1;
        if (rst) begin
            word_valid <= 0;
            delay_count <= 0;
        end else begin
            if (word_request && word_ready) begin
                word_data <= external_memory[word_address];
                delay_count <= 3;
                reads <= reads + 1;
            end
            if (delay_count != 0) begin
                delay_count <= delay_count - 1;
                if (delay_count == 1) word_valid <= 1;
            end
            if (word_valid && word_accept) word_valid <= 0;
        end
    end

    for (genvar v = 0; v < 3; v = v+1) begin : g_backend
        wire request, accept;
        wire [4:0] address;
        micro_kernel #(.BACKEND(v)) kernel (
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

    integer file_handle, math_file, input_count, checked [0:2], n, d, op, answer, baseline_reads;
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
        baseline_reads = reads;

        file_handle = $fopen("micro_vectors.txt", "r");
        assert (file_handle != 0) else $fatal(1, "micro fixtures missing");
        input_count = 0;
        while ($fscanf(file_handle, "%h %h", x, expected) == 2) begin
            start = 1;
            for (int b=0; b<3; b=b+1) checked[b] = 0;
            @(negedge clk);
            start = 0;
            while (busy != 0) begin
                output_ready = (cycle % 5) < 2;
                @(posedge clk);
                for (int b=0; b<3; b=b+1) if (valid[b]) begin
                    assert (int'(row[b]) == checked[b] && value[b] == expected[8*checked[b]+:8])
                        else $fatal(1, "backend %0d case %0d row %0d expected %h actual %h",
                            b, input_count, row[b], expected[8*checked[b]+:8], value[b]);
                    if (output_ready) checked[b] = checked[b] + 1;
                end
                @(negedge clk);
            end
            for (int b=0; b<3; b=b+1)
                assert (checked[b] == 16) else $fatal(1, "missing rows");
            input_count = input_count + 1;
        end
        $fclose(file_handle);
        assert (input_count > 0 && reads - baseline_reads == 32 * input_count)
            else $fatal(1, "external word count");
        $display("Verified %0d vectors across three RTL micro-kernel backends", input_count);
        $finish;
    end
    initial begin #1000000; $fatal(1, "primitive timeout"); end
endmodule
