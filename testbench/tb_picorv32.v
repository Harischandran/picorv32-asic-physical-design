
`timescale 1ns/1ps

module tb_picorv32;

    reg clk = 0;
    reg resetn = 0;

    always #20 clk = ~clk;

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

    picorv32 dut (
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

        // RV32I test program
        memory[0] = 32'h00A00093; // addi x1,x0,10
        memory[1] = 32'h01400113; // addi x2,x0,20
        memory[2] = 32'h002081B3; // add x3,x1,x2
        memory[3] = 32'h40110233; // sub x4,x2,x1
        memory[4] = 32'h10302023; // sw x3,256(x0)
        memory[5] = 32'h10002283; // lw x5,256(x0)
        memory[6] = 32'h10502223; // sw x5,260(x0)
        memory[7] = 32'h10402423; // sw x4,264(x0)
        memory[8] = 32'h00100073; // ebreak

        $dumpfile("results/picorv32_baseline.vcd");
        $dumpvars(0, tb_picorv32);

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

            $display("Execution cycles: %0d", cycles);
            $display("ADD result: %0d", memory[64]);
            $display("LOAD result: %0d", memory[65]);
            $display("SUB result: %0d", memory[66]);

            if (memory[64] === 32'd30 &&
                memory[65] === 32'd30 &&
                memory[66] === 32'd10)
                $display("PASS: RV32I functional test");
            else
                $fatal(1, "FAIL: Incorrect results");

            $finish;

        end

        if (cycles > 1000)
            $fatal(1, "FAIL: Simulation timeout");

    end

endmodule
