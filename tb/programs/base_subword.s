# TESTS : lh (untested so far), lb/lbu/lh/lhu sign vs zero extension, sb/sh writing only their own byte lanes,
#         little-endian layout, across a cache-line boundary (16-byte lines).
# RESULT: x3=120 x4=86 x5=18 x6=22136 x7=4660 x9=0xFFFFFFFF x10=255 x11=0xFFFFFFFF x12=65535
#         x14=0xFFFFFF80 x15=128 x16=0x80 x20=0x33221180 x23=0x0234FFFE x24=0xFFFFFFFE x25=65534 x26=0xFE.
    addi x1, x0, 256          # x1 = 0x100, base address (same valid page mem_basic uses)
    lui  x2, 74565            # x2 = 0x12345000
    addi x2, x2, 1656         # x2 = 0x12345678 (1656 = 0x678)
    sw   x2, 0(x1)            # bytes at 0x100..0x103 = 78 56 34 12 (little-endian)
    lb   x3, 0(x1)            # x3 = 0x78 = 120
    lb   x4, 1(x1)            # x4 = 0x56 = 86
    lb   x5, 3(x1)            # x5 = 0x12 = 18
    lh   x6, 0(x1)            # x6 = 0x5678 = 22136
    lh   x7, 2(x1)            # x7 = 0x1234 = 4660
    addi x8, x0, -1           # x8 = 0xFFFFFFFF
    sw   x8, 4(x1)            # word at 0x104 = 0xFFFFFFFF
    lb   x9, 4(x1)            # x9 = 0xFFFFFFFF (byte sign-extended)
    lbu  x10, 4(x1)           # x10 = 255 (byte zero-extended)
    lh   x11, 4(x1)           # x11 = 0xFFFFFFFF (half sign-extended)
    lhu  x12, 4(x1)           # x12 = 65535 (half zero-extended)
    addi x13, x0, 128         # x13 = 0x80
    sw   x0, 8(x1)            # clear the word at 0x108
    sb   x13, 8(x1)           # byte 0 of the word = 0x80
    lb   x14, 8(x1)           # x14 = 0xFFFFFF80 (-128)
    lbu  x15, 8(x1)           # x15 = 128
    lw   x16, 8(x1)           # x16 = 0x00000080 (sb touched only one byte)
    addi x17, x0, 17          # x17 = 0x11
    sb   x17, 9(x1)           # byte 1 = 0x11
    addi x18, x0, 34          # x18 = 0x22
    sb   x18, 10(x1)          # byte 2 = 0x22
    addi x19, x0, 51          # x19 = 0x33
    sb   x19, 11(x1)          # byte 3 = 0x33
    lw   x20, 8(x1)           # x20 = 0x33221180 (all four lanes landed correctly)
    sw   x0, 12(x1)           # clear the word at 0x10C
    addi x21, x0, -2          # x21 = 0xFFFFFFFE
    sh   x21, 12(x1)          # low half of the word = 0xFFFE (upper bits of x21 ignored)
    addi x22, x0, 564         # x22 = 0x234
    sh   x22, 14(x1)          # high half of the word = 0x0234
    lw   x23, 12(x1)          # x23 = 0x0234FFFE
    lh   x24, 12(x1)          # x24 = 0xFFFFFFFE (sign-extended)
    lhu  x25, 12(x1)          # x25 = 65534
    sw   x0, 16(x1)           # clear a word on a NEW cache line (0x110)
    sb   x21, 16(x1)          # byte store of 0xFFFFFFFE writes only 0xFE
    lw   x26, 16(x1)          # x26 = 0x000000FE
    ebreak                    # end of test
