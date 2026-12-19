# TESTS : x0 is hardwired to zero everywhere: ALU writes, LOAD writes, forwarding paths (EX/MEM and MEM/WB),
#         x0 as store data, x0 as a branch operand right after a discarded write.
# RESULT: x2=5 x3=5 x4=5 x5=5 x6=0 x21=2, x20=0 (poison), x0 always 0, memory[0]=5 memory[4]=0. No traps.
    addi x1, x0, 5           # x1 = 5
    addi x0, x1, 100         # tries to write 105 into x0, must be discarded
    add  x2, x0, x1          # x2 = 5; a wrongly forwarded x0 would give 110
    addi x0, x1, 200         # another discarded write
    nop                      # one gap, so the next read is at MEM/WB distance
    add  x3, x1, x0          # x3 = 5; x0 as rs2 must read 0
    sw   x1, 0(x0)           # memory[0] = 5
    lw   x0, 0(x0)           # load INTO x0, the loaded 5 must be discarded
    add  x4, x0, x1          # x4 = 5; x0 right after a load must be 0 (and need no stall)
    lw   x0, 0(x0)           # second load into x0
    nop                      # gap 1
    add  x5, x0, x1          # x5 = 5; MEM/WB distance, still 0
    sw   x1, 4(x0)           # memory[4] = 5
    addi x0, x1, 300         # discarded write right before a store of x0
    sw   x0, 4(x0)           # stores x0 (must be 0), memory[4] = 0
    lw   x6, 4(x0)           # x6 = 0, proves the store wrote zero and not 300
    addi x0, x1, 7           # discarded write right before a branch on x0
    beq  x0, x9, ok_x0       # x9 never written so it is 0; x0 must also be 0, so TAKEN
    addi x20, x0, 1          # poison, runs only if x0 was wrongly forwarded as 7
ok_x0:
    addi x21, x0, 2          # marker that the test reached the end, x21 = 2
    ebreak                   # end of test
