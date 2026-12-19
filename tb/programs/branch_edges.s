# TESTS : 20 branch decisions at the boundaries: equal operands, INT_MIN vs INT_MAX, 0 vs -1,
#         the same register on both sides, x0 as an operand, operands differing in one bit.
#         Every correct decision adds 1 to x10; a taken branch skips a +100 poison.
# RESULT: x10=20 and memory[8]=20. x10=-1 means a not-taken branch was wrongly taken.
#         x10 of 100 or more means a taken branch was missed. No traps.
    addi x1, x0, 5            # x1 = 5
    addi x2, x0, 5            # x2 = 5 (equal to x1)
    lui  x3, 524288           # x3 = 0x80000000 (INT_MIN signed, large unsigned)
    addi x4, x3, -1           # x4 = 0x7FFFFFFF (INT_MAX)
    addi x5, x0, 0            # x5 = 0
    addi x6, x0, -1           # x6 = 0xFFFFFFFF (-1 signed, max unsigned)
    addi x7, x0, 4            # x7 = 4 (differs from x1 only in bit 0)
    addi x10, x0, 0           # x10 = 0, score
    blt  x1, x2, bad          # 1: 5 < 5 false, NOT taken
    addi x10, x10, 1          # score +1
    bge  x1, x2, t2           # 2: 5 >= 5 true, TAKEN
    addi x10, x10, 100        # poison
t2: addi x10, x10, 1          # score +1
    bltu x1, x2, bad          # 3: false, NOT taken
    addi x10, x10, 1          # score +1
    bgeu x1, x2, t4           # 4: true, TAKEN
    addi x10, x10, 100        # poison
t4: addi x10, x10, 1          # score +1
    blt  x3, x4, t5           # 5: INT_MIN < INT_MAX signed, TAKEN
    addi x10, x10, 100        # poison
t5: addi x10, x10, 1          # score +1
    bltu x3, x4, bad          # 6: 0x80000000 < 0x7FFFFFFF unsigned is false, NOT taken
    addi x10, x10, 1          # score +1
    bge  x3, x4, bad          # 7: INT_MIN >= INT_MAX signed is false, NOT taken
    addi x10, x10, 1          # score +1
    bgeu x3, x4, t8           # 8: unsigned true, TAKEN
    addi x10, x10, 100        # poison
t8: addi x10, x10, 1          # score +1
    blt  x6, x5, t9           # 9: -1 < 0 signed, TAKEN
    addi x10, x10, 100        # poison
t9: addi x10, x10, 1          # score +1
    bltu x6, x5, bad          # 10: 0xFFFFFFFF < 0 unsigned is false, NOT taken
    addi x10, x10, 1          # score +1
    bge  x5, x6, t11          # 11: 0 >= -1 signed, TAKEN
    addi x10, x10, 100        # poison
t11: addi x10, x10, 1         # score +1
    bgeu x5, x6, bad          # 12: 0 >= 0xFFFFFFFF unsigned is false, NOT taken
    addi x10, x10, 1          # score +1
    bltu x5, x6, t13          # 13: 0 < 0xFFFFFFFF unsigned, TAKEN
    addi x10, x10, 100        # poison
t13: addi x10, x10, 1         # score +1
    bgeu x6, x5, t14          # 14: 0xFFFFFFFF >= 0 unsigned, TAKEN
    addi x10, x10, 100        # poison
t14: addi x10, x10, 1         # score +1
    beq  x3, x3, t15          # 15: same register both sides, TAKEN
    addi x10, x10, 100        # poison
t15: addi x10, x10, 1         # score +1
    bne  x3, x3, bad          # 16: same register, NOT taken
    addi x10, x10, 1          # score +1
    beq  x0, x5, t17          # 17: x0 (0) == x5 (0), TAKEN
    addi x10, x10, 100        # poison
t17: addi x10, x10, 1         # score +1
    bne  x0, x6, t18          # 18: 0 != -1, TAKEN
    addi x10, x10, 100        # poison
t18: addi x10, x10, 1         # score +1
    beq  x1, x7, bad          # 19: 5 vs 4 differ in one bit, NOT taken
    addi x10, x10, 1          # score +1
    bne  x1, x7, t20          # 20: 5 != 4, TAKEN
    addi x10, x10, 100        # poison
t20: addi x10, x10, 1         # score +1
    sw   x10, 8(x0)           # memory[8] = score
    ebreak                    # end of test
bad:
    addi x10, x0, -1          # only reached if a not-taken branch was wrongly taken
    ebreak                    # end of test
