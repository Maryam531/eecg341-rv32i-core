# Bonus: assertions and coverage

## How to run
```bash
make regress          # every test x 3 builds + random tests; builds use Verilator --coverage;
                      # ends with the merged cover-point table and line/toggle summary
make coverage         # re-print the merged report from logs/cov/*.dat
make coverage STRICT=1   # exit 1 if any SystemVerilog cover point was never hit
```
Each `sw/run_test.py` run moves `coverage.dat` to `logs/cov/<config>_<program>.dat`;
`sw/cov_report.py` sums them into `logs/cov/merged.dat`, lists every `cover property`
(hits summed over the default / 2-way / 8-entry-TLB builds) and runs
`verilator_coverage --annotate logs/cov/annotated` (lines marked `%00` never executed).
`tb/tb_core.sv` writes `coverage.dat` in a `final` block because Verilator 5.0x `--binary`
mains do not.

## Assertions added (core_top.sv, "retirement, squash and bounded-redirect checks")
A debug-only shadow *instruction ID* travels with every instruction (ID/EX -> EX/MEM -> MEM/WB,
same hold/flush conditions as the real registers; 0 = bubble).

| ID | Property |
|---|---|
| R0 | Shadow ID != 0 exactly when the stage's valid bit is set |
| **R1** | **No double retirement**: each retiring ID is strictly greater than the previous one (once, in order); a stalled MEM instruction is never also copied to MEM/WB |
| R2 | A trapped instruction never retires |
| **F1** | **No forwarding from invalid / squashed slots**: an EX/MEM or MEM/WB forward (A and B) needs a live producer (ID != 0) that is strictly older than the consumer |
| F2 | No forward from a faulting MEM instruction unless the consumer is squashed |
| **X1** | **Bounded redirect**: one cycle after a trap, fetch PC == trap_vector |
| X2 | The first instruction entering IF/ID after a trap is the handler entry |
| X3 | A trap is the only redirect source in its cycle |
| X4 | No trap in the cycle right after a trap |
| X5 | `trap_valid_q` (mepc/mcause valid) set after a trap |
| X6 | MEM wait is bounded (<= 16 cycles): no hang in MEM |

Sanity check (mutation): letting a stalled MEM instruction flow into MEM/WB trips R0; sending the
trap redirect to `trap_vector+4` trips X1 even with the older E1 disabled.

## SystemVerilog `cover property` points (78)
`cover property (@(posedge clk) disable iff (!rst_n) ...)` in core_top (forwarding paths and
priority, load-use stall, x0, memory-stall overlap, every branch type taken/not-taken, mispredict,
BHT saturation, BTB hit, every exception cause, trap with older/younger instructions in flight,
retirement patterns), mem_stage (fast hit paths, TLB-hit/cache-miss, walk paths, faults, alias page),
cache (read/write hit/miss, replacement, fill-complete, write-through, miss-then-hit, way-1, sub-word)
and tlb (hit, miss, refill, replacement, FIFO wrap, permission fault, write hit).
Multi-cycle conditions use small history registers because Verilator 5.0x has no `##` sequences.
