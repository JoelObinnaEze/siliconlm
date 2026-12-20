module projection_bench_tb #(parameter bit SYSTOLIC = 0, parameter integer RANK = 0);
    logic clk = 0;
    always #5 clk = ~clk;
    logic rst = 1;
    logic [4:0] tokens;
    logic signed [7:0] data;
    logic in_valid = 0, out_ready = 0;
    wire in_ready, out_valid;
    wire [3:0] token;
    wire [5:0] channel;
    wire signed [31:0] acc;
    wire signed [7:0] result;
    wire compute_cycle, clear_cycle, intermediate_cycle;
    int payload [0:1023], expected_acc [0:1023], expected_y [0:1023];
    bit seen [0:1023];
    int count, stall, cycles, clear, compute, writeback, input_ticks, intermediate, stalls, received, offset;
    int file;

    projection_compare #(.SYSTOLIC(SYSTOLIC), .RANK(RANK)) dut (
        .clk(clk), .rst(rst), .tokens(tokens), .in_data(data), .in_valid(in_valid), .in_ready(in_ready),
        .out_token(token), .out_channel(channel), .out_acc(acc), .out_data(result),
        .out_valid(out_valid), .out_ready(out_ready), .compute_cycle(compute_cycle),
        .clear_cycle(clear_cycle), .intermediate_cycle(intermediate_cycle), .first_valid(), .scaled_input()
    );
    initial begin
        repeat (2) @(negedge clk);
        rst = 0;
        tokens = 1;
        in_valid = 1;
        data = -128;
        repeat (64) @(negedge clk);
        in_valid = 0;
        repeat (7) @(negedge clk);
        rst = 1;
        @(negedge clk);
        rst = 0;
        file = $fopen("vectors.txt", "r");
        while ($fscanf(file, "%d %d", count, stall) == 2) begin
            tokens = 5'(count);
            cycles = 0;
            clear = 0;
            compute = 0;
            writeback = 0;
            input_ticks = 0;
            intermediate = 0;
            stalls = 0;
            received = 0;
            for (int i = 0; i < count*64; i++) begin
                if ($fscanf(file, "%d %d %d", payload[i], expected_acc[i], expected_y[i]) != 3)
                    $fatal(1, "bad input vector");
                seen[i] = 0;
            end
            for (int i = 0; i < count*64; i++) begin
                if (!in_ready) $fatal(1, "unexpected input backpressure");
                in_valid = 1;
                data = 8'(payload[i]);
                @(negedge clk);
                cycles++;
                input_ticks++;
            end
            in_valid = 0;
            while (received < count*64) begin
                out_ready = !(stall != 0 && cycles % 7 == 0);
                if (out_valid) begin
                    offset = int'(token)*64 + int'(channel);
                    if (offset >= count*64 || seen[offset] || int'(acc) != expected_acc[offset]
                        || int'(result) != expected_y[offset])
                        $fatal(1, "token %0d channel %0d: acc %0d/%0d, output %0d/%0d",
                               token, channel, acc, expected_acc[offset], result, expected_y[offset]);
                    if (out_ready) begin
                        seen[offset] = 1;
                        received++;
                        writeback++;
                    end else stalls++;
                end else if (compute_cycle) compute++;
                else if (clear_cycle) clear++;
                else if (intermediate_cycle) intermediate++;
                else $fatal(1, "premature completion");
                @(negedge clk);
                cycles++;
            end
            if (cycles != input_ticks + clear + compute + writeback + intermediate + stalls)
                $fatal(1, "projection counter partition");
            $display("PROJECTION %0d %0d %0d %0d %0d %0d %0d %0d %0d",
                count, stall, cycles, input_ticks, clear, compute, writeback, intermediate, stalls);
        end
        $finish;
    end
    initial begin #10000000; $fatal(1, "projection timeout"); end
endmodule
