
`timescale 1ns/1ps

module tb_counters;

    parameter COUNTERS64 = 1;
    parameter [11:0] HIGH_CSR = 12'hC80;

    reg clk = 0;
    reg resetn = 0;

    always #8.333 clk = ~clk;

    wire trap;
    wire mem_valid;
    wire mem_instr;
    reg mem_ready = 0;

    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0] mem_wstrb;
    reg [31:0] mem_rdata = 0;

    reg [31:0] memory [0:1023];

    integer i;
    integer cycles = 0;

    `ifdef GATE_LEVEL
    picorv32 dut (
`else
    picorv32 #(
        .ENABLE_COUNTERS(1),
        .ENABLE_COUNTERS64(COUNTERS64)
    ) dut (
`endif
        .clk(clk),
        .resetn(resetn),
        .trap(trap),
        .mem_valid(mem_valid),
        .mem_instr(mem_instr),
        .mem_ready(mem_ready),
        .mem_addr(mem_addr),
        .mem_wdata(mem_wdata),
        .mem_wstrb(mem_wstrb),
        .mem_rdata(mem_rdata),
        .pcpi_wr(1'b0),
        .pcpi_rd(32'b0),
        .pcpi_wait(1'b0),
        .pcpi_ready(1'b0),
        .irq(32'b0)
    );

    initial begin

        for (i = 0; i < 1024; i = i + 1)
            memory[i] = 0;


        // Performance counter test program

        memory[0]  = 32'hC00020F3; // rdcycle x1
        memory[1]  = 32'h00000013; // nop
        memory[2]  = 32'hC0002173; // rdcycle x2

        memory[3]  = 32'hC02021F3; // rdinstret x3
        memory[4]  = 32'h00000013; // nop
        memory[5]  = 32'hC0202273; // rdinstret x4

        memory[6]  = 32'h10102023; // sw x1,256(x0)
        memory[7]  = 32'h10202223; // sw x2,260(x0)
        memory[8]  = 32'h10302423; // sw x3,264(x0)
        memory[9]  = 32'h10402623; // sw x4,268(x0)

        memory[10] = 32'h05A00313; // addi x6,x0,90
        memory[11] = 32'h10602823; // sw x6,272(x0)

        // rdcycleh or rdinstreth into x5
        memory[12] = {
            HIGH_CSR, 5'd0, 3'b010, 5'd5, 7'b1110011
        };

        memory[13] = 32'h10502A23; // sw x5,276(x0)
        memory[14] = 32'h10602C23; // sw x6,280(x0)
        memory[15] = 32'h00100073; // ebreak

        // Detect whether the high counter was stored
        memory[69] = 32'hDEADBEEF;

        repeat (5) @(negedge clk);
        resetn = 1;

    end

    // External memory model
    always @(posedge clk) begin

        mem_ready <= 0;

        if (resetn && mem_valid && !mem_ready) begin

            if (mem_addr >= 4096)
                $fatal(1, "Memory address out of range");

            mem_ready <= 1;
            mem_rdata <= memory[mem_addr >> 2];

            if (mem_wstrb[0])
                memory[mem_addr >> 2][7:0]
                    <= mem_wdata[7:0];

            if (mem_wstrb[1])
                memory[mem_addr >> 2][15:8]
                    <= mem_wdata[15:8];

            if (mem_wstrb[2])
                memory[mem_addr >> 2][23:16]
                    <= mem_wdata[23:16];

            if (mem_wstrb[3])
                memory[mem_addr >> 2][31:24]
                    <= mem_wdata[31:24];

        end
    end

    // Automatic result verification
    always @(posedge clk) begin

        if (resetn)
            cycles <= cycles + 1;

        if (resetn && trap) begin


            $display("COUNTERS64: %0d", COUNTERS64);
            $display("High CSR: 0x%03h", HIGH_CSR);
            $display("Execution cycles: %0d", cycles);

            $display("Cycle sample 1: %0d", memory[64]);
            $display("Cycle sample 2: %0d", memory[65]);
            $display("Instruction sample 1: %0d", memory[66]);
            $display("Instruction sample 2: %0d", memory[67]);

            $display("Cycle delta: %0d",
                memory[65] - memory[64]);

            $display("Instruction delta: %0d",
                memory[67] - memory[66]);

            $display("Before high CSR: %h", memory[68]);
            $display("High counter result: %h", memory[69]);
            $display("After high CSR: %h", memory[70]);

            if ((memory[65] > memory[64]) !== 1'b1)
                $fatal(1, "FAIL: Cycle counter");

            if ((memory[67] > memory[66]) !== 1'b1)
                $fatal(1, "FAIL: Instruction counter");

            if ((memory[64] > 0 &&
                 memory[64] <= cycles) !== 1'b1)
                $fatal(1, "FAIL: Initial cycle count");

            if (memory[68] !== 32'd90)
                $fatal(1, "FAIL: Premature trap");

            if (COUNTERS64) begin

                if (memory[69] !== 32'd0 ||
                    memory[70] !== 32'd90)
                    $fatal(1, "FAIL: High counter access");

                $display("PASS: 64-bit counter configuration");

            end else begin

                if (memory[69] !== 32'hDEADBEEF ||
                    memory[70] !== 32'd0)
                    $fatal(1, "FAIL: Expected high CSR trap");

                $display("PASS: 32-bit counter configuration");

            end

            $finish;

        end

        if (cycles > 1000)
            $fatal(1, "FAIL: Simulation timeout");

    end

endmodule
