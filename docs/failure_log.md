# Verification failure log (Member 4)

| Test | Symptom | Owner | Status |
|---|---|---|---|
| exc_jalr_illegal | RTL trapped (cause 2) on JALR with funct3 != 0; golden model executed it as a normal JALR and looped. | RTL / golden model | Per TA, RTL decode aligned with golden model (commit 98ea92e). Test withdrawn. Known deviation from strict RV32I. |
| exc_jalr_illegal (first attempt) | Assembler error: duplicate label 'handler' (exc_finish.sh run twice). | Test bug (Member 4) | Fixed. |
| jalr_valid (draft) | Assembler error: '.align' unsupported by sw/asm.py. | Test bug (Member 4) | File removed, covered by base_jal_jalr. |
| Regression after adding tests | 50/51 directed on all configs caused by the bad draft above. | Test bug (Member 4) | Fixed, 50/50 on default, 2way, tlb8. |
