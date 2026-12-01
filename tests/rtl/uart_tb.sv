module uart_tb;
    localparam integer TICKS = 32;
    logic clk = 0;
    always #5 clk = !clk;
    string wave_path;
    initial if ($value$plusargs("WAVE=%s", wave_path)) begin
        $dumpfile(wave_path);
        $dumpvars(2, uart_tb);
    end
    logic reset_button = 1, test_start = 0;
    wire wire_to_board, wire_from_board, ready, received, led;
    logic [7:0] input_byte;
    wire [7:0] echoed;
    uart_sanity #(.CLOCK_HZ(32*115200)) board (
        .clk(clk), .reset_button(reset_button), .uart_rx_pin(wire_to_board),
        .uart_tx_pin(wire_from_board), .led(led)
    );
    uart_tx #(.BIT_TICKS(TICKS)) tester (
        .clk(clk), .rst(reset_button), .valid(test_start), .ready(ready),
        .data(input_byte), .tx(wire_to_board)
    );
    uart_rx #(.BIT_TICKS(TICKS)) receiver (
        .clk(clk), .rst(reset_button), .rx(wire_from_board), .valid(received), .data(echoed)
    );
    initial begin
        repeat (5) @(negedge clk);
        reset_button = 0;
        repeat (5) @(negedge clk);
        for (int i=0; i<256; i=i+1) begin
            input_byte = 8'(i);
            if (!ready) $fatal(1, "host still busy");
            test_start = 1;
            @(negedge clk);
            test_start = 0;
            while (!received) @(negedge clk);
            if (echoed != input_byte || led != i[0]) $fatal(1, "echo/status mismatch %0d", i);
        end
        reset_button = 1;
        repeat (8) @(negedge clk);
        if (!wire_from_board || !led) $fatal(1, "reset outputs");
        $display("UART loopback verified every byte and reset");
        $finish;
    end
    initial begin #2000000; $fatal(1, "UART timeout"); end
endmodule
