#include "Vsim_protocol_top.h"
#include "verilated.h"

#include <cstdint>
#include <iostream>
#include <stdexcept>
#include <string>

int main(int argc, char **argv) {
    VerilatedContext context;
    context.commandArgs(argc, argv);
    Vsim_protocol_top dut(&context);
    const std::string hex = "0123456789abcdef";
    std::string response;
    std::uint64_t cycles = 0;
    auto tick = [&]() {
        dut.clk = 0;
        dut.tx_ready = cycles % 7 != 0;
        dut.eval();
        if (dut.tx_valid && dut.tx_ready) {
            response += hex[dut.tx_data >> 4];
            response += hex[dut.tx_data & 15];
        }
        dut.clk = 1;
        dut.eval();
        ++cycles;
    };
    dut.rst = 1;
    dut.rx_valid = 0;
    tick();
    tick();
    dut.rst = 0;
    for (std::string line; std::getline(std::cin, line);) {
        if (line.compare(0, 2, "w ") == 0) {
            for (std::size_t offset = 2; offset + 1 < line.size(); offset += 2) {
                dut.rx_data = std::stoul(line.substr(offset, 2), nullptr, 16);
                dut.rx_valid = 1;
                tick();
                dut.rx_valid = 0;
                for (int i = 0; i < 5; ++i) tick();
            }
        } else if (line.compare(0, 2, "r ") == 0) {
            const auto limit = std::stoull(line.substr(2));
            std::size_t last_size = response.size();
            int idle = 0;
            for (std::uint64_t i = 0; i < limit; ++i) {
                tick();
                if (response.size() != last_size) {
                    last_size = response.size();
                    idle = 0;
                } else if (last_size != 0 && ++idle == 20) {
                    break;
                }
            }
        } else if (line == "stats") {
            std::cout << dut.memory_reads << " " << dut.memory_read_beats << " "
                      << dut.memory_writes << " " << dut.memory_refreshes << std::endl;
            continue;
        } else if (line == "reset") {
            dut.rst = 1;
            tick();
            tick();
            dut.rst = 0;
        } else {
            throw std::runtime_error("unknown simulation transport command");
        }
        std::cout << response << std::endl;
        response.clear();
    }
    dut.final();
}
