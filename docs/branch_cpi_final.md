# Static vs dynamic branch prediction on the final design (branch_perf.s)

Measured by Member 5 on the merged main. All four runs PASS against the golden model.

| Metric | Static, ideal memory | Static, full design | Dynamic, ideal memory | Dynamic, full design |
|---|---|---|---|---|
| Cycles | 439 | 445 | 303 | 309 |
| Retired | 277 | 277 | 277 | 277 |
| CPI | 1.585 | 1.607 | 1.094 | 1.116 |
| Branches / taken | 88 / 79 | 88 / 79 | 88 / 79 | 88 / 79 |
| Mispredicted | 79 | 79 | 11 | 11 |
| Misprediction rate | 89.8% | 89.8% | 12.5% | 12.5% |

Speedup of dynamic over static: 1.45x (ideal memory), 1.44x (full design).
The memory hierarchy adds 6 cycles in both cases: the program's single store (sw x3, 0(x0)) misses the cold TLB (1 page-walk cycle), the cold cache (4-beat line fill) and issues 1 write-through beat.

Builds:
- static: make build BUILD_DIR=obj_static EXTRA_VFLAGS="+define+STATIC_PRED"
- static + ideal memory: EXTRA_VFLAGS="+define+STATIC_PRED+NO_MEMHIER"
- dynamic + ideal memory: make build-ideal
- dynamic, full design: make build
Run: python3 sw/run_test.py tb/programs/branch_perf.s --sim <builddir>/Vtb_core --config default
