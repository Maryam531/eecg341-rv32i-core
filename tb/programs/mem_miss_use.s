# TESTS : dependent instructions right behind cache misses: store miss, load hit then load-use, load miss then use,
#         store whose data comes from a miss, store-to-cold-line then read back.
# RESULT (memory starts zeroed): x2=55 x3=110 x4=0 x5=1 x6=1 x7=56. No traps.
#         If memory starts non-zero, the rule is: x6 == x5 and x7 == x5 + 55.
    addi x1, x0, 55           # x1 = 55
    sw   x1, 768(x0)          # store to a cold line (store miss), memory[0x300] = 55
    lw   x2, 768(x0)          # load hit on that line, x2 = 55
    add  x3, x2, x2           # load-use on a HIT: x3 = 110
    lw   x4, 832(x0)          # cold load MISS (0x340), x4 = initial memory (0)
    addi x5, x4, 1            # dependent right behind a miss, x5 = x4 + 1
    sw   x5, 848(x0)          # store data depends on the miss result, cold line 0x350
    lw   x6, 848(x0)          # x6 = x5 (stored value read back)
    add  x7, x6, x1           # x7 = x6 + 55
    ebreak                    # end of test
