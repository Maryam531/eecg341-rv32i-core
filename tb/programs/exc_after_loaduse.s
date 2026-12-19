# EXPECT exceptions=1
# TESTS : illegal instruction directly after a load-use stall; the stalled instruction must retire BEFORE the trap.
# RESULT: x3=10 (retired), x4=0 (younger, squashed), x10=2 (handler). One trap: (pc 0x10, cause 2).
    addi x1, x0, 5           # x1 = 5
    sw   x1, 0(x0)           # memory[0] = 5
    lw   x2, 0(x0)           # x2 = 5
    add  x3, x2, x2          # load-use stall, x3 = 10, must retire before the trap
    .word 0xffffffff         # illegal instruction at 0x10: trap here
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
handler:
    addi x10, x0, 2          # marker that the handler ran
    ebreak                   # end of test
