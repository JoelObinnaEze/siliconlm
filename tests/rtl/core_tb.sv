`include "model_params.svh"
`include "lane_params.svh"

module core_tb;
    localparam integer SIGN_BYTES = `MODEL_SIGN_BYTES;
    localparam integer AW = $clog2(SIGN_BYTES);
    logic clk = 0;
    always #5 clk = !clk;
    string wave_path;
    initial if ($value$plusargs("WAVE=%s", wave_path)) begin
        $dumpfile(wave_path);
        $dumpvars(2, core_tb);
    end
    logic rst = 1, request_valid = 0, prompt_valid = 0, output_ready = 0, result_ready = 0;
    logic [15:0] prompt_len, generate_len, request_id = 0;
    wire request_ready, prompt_ready, output_valid, result_valid;
    logic [7:0] prompt_data;
    wire [7:0] output_data, error_code;
    wire [15:0] output_index, generated_count, result_id;
    wire [767:0] counters;
    wire [639:0] activity_counters;
    wire external_request, external_accept, external_ready, external_cancel;
    wire [AW-1:0] external_address;
    wire external_valid, read_command, provision_finished;
    wire [`MODEL_SIGN_WIDTH-1:0] external_data;
    wire [3:0] bus_bytes;
    logic provision = 0;

    inference_core dut (.*,
        .external_read_command(read_command), .external_read_bytes(bus_bytes)
    );
    if (`MODEL_BACKEND == 0) begin : g_external_model
        external_fixture #(.WIDTH(`MODEL_SIGN_WIDTH)) store (.clk(clk), .rst(rst), .start_provision(provision),
            .provision_finished(provision_finished), .sign_request(external_request), .sign_ready(external_ready),
            .sign_address(external_address), .sign_valid(external_valid), .sign_accept(external_accept),
            .cancel_read(external_cancel), .sign_data(external_data), .read_command(read_command), .read_bytes(bus_bytes));
    end else begin : g_no_external
        assign external_ready = 0;
        assign external_valid = 0;
        assign external_data = 0;
        assign read_command = 0;
        assign bus_bytes = 0;
        assign provision_finished = 1;
    end

    task automatic provision_signs;
        if (`MODEL_BACKEND == 0) begin
            provision = 1;
            repeat (2) @(negedge clk);
            provision = 0;
            while (!provision_finished) @(negedge clk);
            @(negedge clk);
        end
    endtask

    task automatic begin_request(input integer p, input integer g);
        if (!request_ready) $fatal(1, "previous request never retired");
        request_id = request_id + 1'b1;
        prompt_len = 16'(p);
        generate_len = 16'(g);
        request_valid = 1;
        @(negedge clk);
        request_valid = 0;
    endtask

    task automatic finish_request;
        result_ready = 1;
        @(negedge clk);
        result_ready = 0;
    endtask

    integer stimulus, p, g, status, value, cases = 0;
    initial begin
        repeat (2) @(negedge clk);
        rst = 0;
        provision_signs();
        begin_request(65535, 65535);
        if (!result_valid || error_code != 7) $fatal(1, "malformed request accepted");
        finish_request();
        if (`MODEL_VOCAB < 256) begin
            begin_request(2, 1);
            prompt_valid = 1;
            prompt_data = 255;
            @(negedge clk);
            if (!prompt_ready) $fatal(1, "invalid prompt must drain its remaining bytes");
            prompt_data = 0;
            @(negedge clk);
            prompt_valid = 0;
            if (!result_valid || error_code != 7) $fatal(1, "invalid token accepted");
            finish_request();
        end
        begin_request(1, 1);
        prompt_valid = 1;
        prompt_data = 8'(`MODEL_VOCAB-1);
        @(negedge clk);
        prompt_valid = 0;
        repeat (170) @(negedge clk);
        rst = 1;
        @(negedge clk);
        rst = 0;
        provision_signs();
        stimulus = $fopen("core_vectors.txt", "r");
        if (stimulus == 0) $fatal(1, "missing stimuli");
        while ($fscanf(stimulus, "%d %d", p, g) == 2) begin
            begin_request(p, g);
            for (int i=0; i<p; i=i+1) begin
                if (!prompt_ready || $fscanf(stimulus, "%h", value) != 1)
                    $fatal(1, "prompt index %0d", i);
                prompt_valid = 1;
                prompt_data = 8'(value);
                @(negedge clk);
            end
            prompt_valid = 0;
            for (int i=0; i<g; i=i+1) begin
                status = $fscanf(stimulus, "%h", value);
                if (status != 1) $fatal(1, "expected byte missing");
                while (!output_valid && !result_valid) @(negedge clk);
                if (!output_valid || int'(output_index) != i || int'(output_data) != value)
                    $fatal(1, "case %0d output %0d expected %h got %h error %0d",
                        cases, i, value, output_data, error_code);
                if (!request_ready) begin
                    repeat (3) begin
                        @(negedge clk);
                        if (!output_valid || int'(output_index) != i || int'(output_data) != value)
                            $fatal(1, "output changed under backpressure");
                    end
                end else $fatal(1, "accepted concurrent request");
                output_ready = 1;
                @(negedge clk);
                output_ready = 0;
            end
            if (!result_valid || error_code != 0 || int'(generated_count) != g || result_id != request_id)
                $fatal(1, "completion error case %0d", cases);
            $display("COUNTERS %0d %0d %0d %0d %0d %0d %0d %0d %0d %0d %0d %0d %0d",
                cases, counters[0+:64], counters[64+:64], counters[128+:64], counters[192+:64],
                counters[256+:64], counters[320+:64], counters[384+:64], counters[448+:64],
                counters[512+:64], counters[576+:64], counters[640+:64], counters[704+:64]);
`ifdef MODEL_ACTIVITY
            $display("ACTIVITY %0d %0d %0d %0d %0d %0d %0d %0d %0d %0d",
                activity_counters[0+:64], activity_counters[64+:64], activity_counters[128+:64],
                activity_counters[192+:64], activity_counters[256+:64], activity_counters[320+:64],
                activity_counters[384+:64], activity_counters[448+:64], activity_counters[512+:64],
                activity_counters[576+:64]);
`endif
            finish_request();
            cases = cases + 1;
        end
        $fclose(stimulus);
        if (cases < 1) $fatal(1, "no cases ran");
        $display("Verified %0d transformer requests", cases);
        $finish;
    end
    initial begin #1000000000; $fatal(1, "core timeout"); end
endmodule
