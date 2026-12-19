# TESTS : every RV32I ALU instruction, shift-amount masking, wraparound.
# RESULT: x3=13 x4=7 x5=2 x6=11 x7=9 x8=80 x9=1 x10=0xFFFFFFF0 x11=0xFFFFFFFE x12=0x1FFFFFFE
#         x13=1 x14=0 x15=1 x16=0 x17=245 x18=58 x19=2 x20=48 x21=0x0FFFFFFF x22=0xFFFFFFFF
#         x23=0x12345000 x24=0x0000105C x26=80 x28=0 x29=0x80000000 x30=0 x31=0xFFFFFFF6. No traps.
    addi  x1, x0, 10          # x1 = 10
    addi  x2, x0, 3           # x2 = 3
    add   x3, x1, x2          # x3 = 13
    sub   x4, x1, x2          # x4 = 7
    and   x5, x1, x2          # x5 = 1010 & 0011 = 2
    or    x6, x1, x2          # x6 = 1010 | 0011 = 11
    xor   x7, x1, x2          # x7 = 1010 ^ 0011 = 9
    sll   x8, x1, x2          # x8 = 10 << 3 = 80
    srl   x9, x1, x2          # x9 = 10 >> 3 = 1
    addi  x10, x0, -16        # x10 = 0xFFFFFFF0 (a negative number)
    sra   x11, x10, x2        # x11 = arithmetic shift keeps the sign = 0xFFFFFFFE
    srl   x12, x10, x2        # x12 = logical shift brings in zeros = 0x1FFFFFFE
    slt   x13, x10, x1        # x13 = 1 (-16 < 10 signed)
    sltu  x14, x10, x1        # x14 = 0 (0xFFFFFFF0 is huge unsigned)
    slti  x15, x2, 5          # x15 = 1 (3 < 5)
    sltiu x16, x2, 2          # x16 = 0 (3 is not < 2)
    xori  x17, x1, 255        # x17 = 0x0A ^ 0xFF = 245
    ori   x18, x1, 48         # x18 = 0x0A | 0x30 = 58
    andi  x19, x1, 6          # x19 = 1010 & 0110 = 2
    slli  x20, x2, 4          # x20 = 3 << 4 = 48
    srli  x21, x10, 4         # x21 = 0x0FFFFFFF (logical)
    srai  x22, x10, 4         # x22 = 0xFFFFFFFF (arithmetic)
    lui   x23, 74565          # x23 = 0x12345000 (74565 = 0x12345)
    auipc x24, 1              # x24 = PC 0x5C + 0x1000 = 0x0000105C
    addi  x25, x0, 35         # x25 = 35 (a shift amount above 31)
    sll   x26, x1, x25        # x26 = 80, only the low 5 bits of 35 (= 3) are used
    addi  x27, x0, -1         # x27 = 0xFFFFFFFF
    addi  x28, x27, 1         # x28 = 0 (wraps, no trap)
    lui   x29, 524288         # x29 = 0x80000000 (524288 = 0x80000)
    add   x30, x29, x29       # x30 = 0 (overflow wraps)
    sub   x31, x0, x1         # x31 = 0xFFFFFFF6 (-10)
    ebreak                    # end of test
