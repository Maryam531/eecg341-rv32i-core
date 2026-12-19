# EXPECT exceptions=1
# TESTS : misaligned load whose ADDRESS register comes from a load just before it (stall + fault together).
# RESULT: x2=5, x3=0 (faulting load must not write), x4=0 (squashed), x10=4. One trap: (pc 0x0C, cause 4).
    addi x1, x0, 5           # x1 = 5, an odd address (misaligned for a word)
    sw   x1, 0(x0)           # memory[0] = 5
    lw   x2, 0(x0)           # x2 = 5
    lw   x3, 0(x2)           # address = x2 = 5 (needs a stall), misaligned: trap, x3 NOT written
    addi x4, x0, 99          # younger instruction, must be squashed
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
handler:
    addi x10, x0, 4          # marker that the handler ran
    ebreak                   # end of test
