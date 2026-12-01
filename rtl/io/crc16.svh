function automatic logic [15:0] crc16_byte(input logic [15:0] crc, input logic [7:0] data);
    logic [15:0] state;
    begin
        state = crc ^ {data, 8'd0};
        for (integer i = 0; i < 8; i = i+1)
            state = (state << 1) ^ (state[15] ? 16'h1021 : 16'h0000);
        return state;
    end
endfunction
