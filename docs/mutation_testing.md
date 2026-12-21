# Mutation checks (Member 5)

Bugs were injected into a scratch copy of the RTL (the repository was not modified).
Each mutant was built and run with one test; the unmodified design passes the same tests.

| # | Subsystem | Injected bug | Detected by | Test |
|---|---|---|---|---|
| 1 | Cache (Member 3) | byte lane 1 of merge_store_word forced to 0 | golden-model mismatch: x14 expected 0x00002200, got 0x00000000 | cache_subword_lanes |
| 2 | Cache (Member 3) | high-halfword arm forced to 0 | golden-model mismatch: x21 expected 0x00110000, got 0x00000000 | cache_subword_lanes |
| A | Hazards (Member 1) | stall_if forced to 0 (stall_id/bubble_ex still follow load-use) | assertion A6, stall_if/stall_id/bubble_ex mismatch (core_top.sv:559) | hz_loaduse |
| B | Hazards (Member 1) | x0 no longer hardwired to zero | assertion A1, rs1 read of x0 is non-zero (core_top.sv:521) | hz_x0_dest |
| 3 | Branches (Member 2) | branch decode also sets reg_write | assertion B5, branch has reg_write set (core_top.sv:658) | branch_all |
| 4 | Cache (Member 3) | hit counted twice per hit | assertion C1, more than one hit/miss counted in a cycle (cache.sv:310) | mem_basic |

All mutants compiled (build exit code 0) and every one was detected.
Note: Verilator line coverage reports the lane arms of merge_store_word (cache.sv 84-93) as never executed,
although mutants 1 and 2 show they run and are checked; the line-coverage tool under-counts this function.
