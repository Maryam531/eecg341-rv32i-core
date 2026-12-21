# Member 5 sections: performance, assertions and coverage

Numbers measured on the merged main branch.

## 2.2 Static vs dynamic comparison (benchmark: tb/programs/branch_perf.s)

| Benchmark | Predictor Type | Total Cycles | Retired Instrs | CPI | Misprediction Rate (%) |
| :--- | :--- | :---: | :---: | :---: | :---: |
| branch_perf.s (full design) | Static Not-Taken | 445 | 277 | 1.607 | 89.8 |
| branch_perf.s (full design) | Dynamic 2-Bit + BTB | 309 | 277 | 1.116 | 12.5 |
| branch_perf.s (ideal memory) | Static Not-Taken | 439 | 277 | 1.585 | 89.8 |
| branch_perf.s (ideal memory) | Dynamic 2-Bit + BTB | 303 | 277 | 1.094 | 12.5 |

The program executes 88 branches, 79 of them taken. Static not-taken mispredicts every taken branch (79/88 = 89.8%); the 2-bit BHT + BTB mispredicts 11 (12.5%). The dynamic predictor speeds the program up by 1.45x with ideal memory and 1.44x on the full design.

The memory hierarchy adds exactly 6 cycles in both cases: the program's single store (sw x3, 0(x0)) misses the cold TLB (1 page-walk cycle) and the cold cache (4-beat line fill) and issues 1 write-through beat.

Retired = valid instructions reaching MEM/WB, including branches and the final ebreak. This benchmark is loop-heavy (90% of branches taken), close to the worst case for static not-taken, so the speed-up applies to this program only. All four runs PASS against sw/golden_model.py. Commands to reproduce: docs/branch_cpi_final.md.

## 3.2 Hit-rate measurements (4-entry FIFO TLB + 16-set direct-mapped write-through cache)

| Test File / Trace | Access Pattern | Cache Hit Rate (%) | TLB Hit Rate (%) | CPI Impact (ideal -> hierarchy) |
| :--- | :--- | :---: | :---: | :---: |
| phase0_basic.s | Baseline ALU/lui/sw/lw program: 1 write miss and line fill, then 2 read hits and 1 write hit on the same line | 75.0 | 75.0 | 1.167 -> 1.417 (1.21x) |
| sample_hazards.s | Phase 1 hazard sample (forwarding): 1 store (write miss), then 1 load (read hit) on the same line | 50.0 | 50.0 | 1.625 -> 2.375 (1.46x) |
| mem_basic.s | Page translation, line allocate, repeated hits and byte lanes (one page, two cache lines) | 77.8 | 88.9 | 1.308 -> 2.154 (1.65x) |
| mem_locality.s | Spatial and temporal locality: 4 passes over 32 bytes (two 16-byte lines) | 93.8 | 96.9 | 1.122 -> 1.184 (1.05x) |
| mem_conflict.s | Conflict: addresses 0x000 and 0x100 share a cache set, so the direct-mapped cache thrashes | 0.0 | 87.5 | 1.333 -> 4.250 (3.19x) |
| mem_tlb_replace.s | TLB capacity: five pages through a 4-entry TLB force FIFO replacement | 11.1 | 22.2 | 1.235 -> 3.529 (2.86x) |

Source: docs/cpi_results.md (python3 sw/cpi_compare.py). Ideal memory = +define+NO_MEMHIER. A TLB hit plus cache hit completes in 1 cycle; a TLB miss adds one page-walk cycle and a cache miss a 4-beat line fill (plus one write-through beat for a store). All 50 directed tests and the random programs also pass with a 2-way cache and an 8-entry TLB.

## 4.1 Pipeline invariants and assertions

The design contains 79 assertions: core_top.sv 53, mem_stage.sv 12, cache.sv 8, tlb.sv 6.

| Group | IDs | Invariants checked |
| :--- | :--- | :--- |
| Hazards (Member 1) | A1..A6 | x0 always reads 0; no forwarding to/from x0; forward select only from a valid, register-writing source stage; stall_if, stall_id and bubble_ex agree (A6); no stall in two consecutive cycles |
| Branches (Member 2) | B1..B5 | BHT 2-bit saturating transitions; a mispredict always redirects and a correct prediction never does; redirect PC is correct; no wrong-path instruction reaches EX after a redirect; a branch never writes a register |
| Exceptions (Member 3) | E-series | trap_ex and trap_mem never together (E1); redirect to the trap vector; legal memory-fault cause codes; mepc/mcause hold after a trap; pipeline stages younger than a trapping instruction are flushed; misaligned accesses trap |
| Cache and TLB (Member 3) | C1..C6 and TLB checks | one hit/miss counted per request; response only for a live request; no response on a miss; fill beats stay inside the line; write-through only for stores; no duplicate tags |

Mutation checks: bugs were injected into a scratch copy of the RTL (the repository was not modified), and the unmodified design passes the same tests. Full table: docs/mutation_testing.md.
- stall_if forced to 0 -> assertion A6 fails (core_top.sv:559, test hz_loaduse)
- x0 no longer hardwired to zero -> assertion A1 fails (core_top.sv:521, test hz_x0_dest)
- branch decode also sets reg_write -> assertion B5 fails (core_top.sv:658, test branch_all)
- cache hit counted twice -> assertion C1 fails (cache.sv:310, test mem_basic)
- cache byte-lane 1 / high-halfword arms forced to 0 -> golden-model mismatch (test cache_subword_lanes)

## 4.2 Functional coverage results

| Kind | Result |
| :--- | :--- |
| Functional counters (COVERAGE_* lines), union of 50 tests x 3 configs | 66/66 hit |
| SystemVerilog cover points (make regress) | 78/78 hit |
| Verilator line/toggle coverage (all merged runs) | 85.0% (1121/1306) |

Remaining uncovered lines, by cause:
- signal declarations: toggle coverage (some bit of a wide bus never flips);
- `final` blocks that print the statistics (they run, but Verilator counts them as 0);
- `if (ASSOC > 1)` and similar lines: only meaningful in the 2-way or 8-entry-TLB builds;
- `default:` arms and duplicate-tag / duplicate-VPN checks: defensive code that must never execute;
- cache `mem_resp_ready` waiting paths: the cache's memory-ready input is tied to 1 in mem_stage, so they cannot occur;
- cache.sv lines 84-93 (store-merge lanes): reported as never executed, but mutation checks show they run and are checked, so the line-coverage tool under-counts this function.
