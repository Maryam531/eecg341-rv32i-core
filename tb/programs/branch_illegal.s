# ============================================================
# branch_illegal.s - branch opcode (0x63) with funct3 = 010 and 011
# These must decode as illegal (id_stage.sv else-branch).
# ============================================================
    addi x1, x0, 1
    .word 0x00002463      # funct3 = 010 (illegal branch)
    .word 0x00003463      # funct3 = 011 (illegal branch)
    addi x2, x0, 2
    ebreak
