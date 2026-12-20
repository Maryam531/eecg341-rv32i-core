# TESTS : load-use stall directly into JALR's base register; the wrong-path poison must not retire.
# RESULT: x1=28 x2=28 x3=0x10 x10=7 (any poison would add 100). No traps.
    addi x1, x0, 28          # 0x00: x1 = 0x1C, the jump target
    sw   x1, 0(x0)           # 0x04: memory[0] = 0x1C
    lw   x2, 0(x0)           # 0x08: x2 = 0x1C, arrives late from memory
    jalr x3, 0(x2)           # 0x0C: needs x2 -> stall, x3 = 0x10, jump to 0x1C
    addi x10, x10, 100       # 0x10: poison, must be skipped
    addi x10, x10, 100       # 0x14: poison, must be skipped
    addi x10, x10, 100       # 0x18: poison, must be skipped
tgt:
    addi x10, x0, 7          # 0x1C: x10 = 7
    ebreak                   # 0x20: end of test
