# EXPECT exceptions=1
# TESTS : an illegal instruction reached ONLY through a taken branch must trap with the branch TARGET's pc.
# RESULT: x1=1 x10=6, x8=0 (squashed), x9=0 (wrong path). One trap: (pc 0x0C, cause 2).
#         If the logged pc is 0x08, the pipeline reported the fall-through pc instead of the branch target.
    addi x1, x0, 1            # x1 = 1
    beq  x1, x1, tgt          # always taken, target is the illegal instruction
    addi x9, x0, 99           # wrong path, must never retire
tgt:
    .word 0xffffffff          # illegal instruction at 0x0C: must trap here
    addi x8, x0, 88           # younger, must be squashed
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
    addi x10, x0, 6           # marker that the handler ran
    ebreak                    # end of test
