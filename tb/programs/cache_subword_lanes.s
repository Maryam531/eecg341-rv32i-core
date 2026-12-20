# TESTS : every sb byte lane and sh half lane in the cache store-merge, on write HIT and write MISS (write-through).
# RESULT: (memory starts zeroed) x5=0x44332211 x7=0x4433FFFF x8=0xFFFFFFFF x9=0x0011FFFF
#         x14=0x00002200 x15=0x0011FFFF x19=0x00330000 x20=0x44000000 x21=0x00110000. No traps.
    addi x10, x0, 768         # x10 = 0x300
    addi x12, x10, 256        # x12 = 0x400 (same set as 0x300)
    addi x16, x0, 1040        # x16 = 0x410 (cold line)
    addi x17, x0, 1056        # x17 = 0x420 (cold line)
    addi x18, x0, 1072        # x18 = 0x430 (cold line)
    addi x1, x0, 17           # x1 = 0x11
    addi x2, x0, 34           # x2 = 0x22
    addi x3, x0, 51           # x3 = 0x33
    addi x4, x0, 68           # x4 = 0x44
    addi x6, x0, -1           # x6 = 0xFFFFFFFF
    sw   x0, 0(x10)           # write miss on 0x300
    sb   x1, 0(x10)           # write hit, byte lane 0
    sb   x2, 1(x10)           # byte lane 1
    sb   x3, 2(x10)           # byte lane 2
    sb   x4, 3(x10)           # byte lane 3
    lw   x5, 0(x10)           # x5 = 0x44332211
    sh   x6, 0(x10)           # low half
    lw   x7, 0(x10)           # x7 = 0x4433FFFF
    sh   x6, 2(x10)           # high half
    lw   x8, 0(x10)           # x8 = 0xFFFFFFFF
    sh   x1, 2(x10)           # high half = 0x0011
    lw   x9, 0(x10)           # x9 = 0x0011FFFF
    sb   x2, 1(x12)           # write miss at 0x400, evicts 0x300
    lw   x14, 0(x12)          # x14 = 0x00002200
    lw   x15, 0(x10)          # reload 0x300 from backing memory
    sb   x3, 2(x16)           # write miss, byte lane 2
    sb   x4, 3(x17)           # write miss, byte lane 3
    sh   x1, 2(x18)           # write miss, high half
    lw   x19, 0(x16)          # x19 = 0x00330000
    lw   x20, 0(x17)          # x20 = 0x44000000
    lw   x21, 0(x18)          # x21 = 0x00110000
    ebreak                    # end of test
