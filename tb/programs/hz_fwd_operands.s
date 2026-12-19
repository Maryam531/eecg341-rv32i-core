# TESTS : forwarding into rs1 only, rs2 only, both operands, mixed sources (EX/MEM + MEM/WB),
#         write-then-read in the same cycle (regfile bypass), a gap of 3 (plain read), and a 4-long dependency chain.
# RESULT: x3=30 x4=20 x5=-10 x6=-20 x9=7 x12=16 x14=12 x15=4, memory[0]=4. No traps.
    addi x1, x0, 10          # x1 = 10
    addi x2, x0, 20          # x2 = 20
    add  x3, x1, x2          # x3 = 30; x1 from MEM/WB (2 back), x2 from EX/MEM (1 back) RAW
    sub  x4, x3, x1          # x4 = 20; x3 forwarded into rs1 ONLY
    sub  x5, x1, x4          # x5 = -10; x4 forwarded into rs2 ONLY
    add  x6, x5, x5          # x6 = -20; one producer feeds BOTH operands
    addi x7, x0, 3           # x7 = 3
    addi x8, x0, 4           # x8 = 4
    add  x9, x8, x7          # x9 = 7; rs1 from EX/MEM (x8), rs2 from MEM/WB (x7)
    addi x11, x0, 8          # x11 = 8
    nop                      # gap 1
    nop                      # gap 2
    add  x12, x11, x11       # x12 = 16; producer is in WB now, regfile must bypass write-to-read
    addi x13, x0, 6          # x13 = 6
    nop                      # gap 1
    nop                      # gap 2
    nop                      # gap 3, producer has fully written the register file
    add  x14, x13, x13       # x14 = 12; plain register-file read
    addi x15, x0, 0          # x15 = 0, start of a chain
    addi x15, x15, 1         # x15 = 1
    addi x15, x15, 1         # x15 = 2
    addi x15, x15, 1         # x15 = 3
    addi x15, x15, 1         # x15 = 4
    sw   x15, 0(x0)          # memory[0] = 4, store data forwarded from the chain
    ebreak                   # end of test
