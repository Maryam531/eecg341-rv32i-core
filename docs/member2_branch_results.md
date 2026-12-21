# Member 2 - Branch Prediction Results

## Static not-taken vs Dynamic (2-bit BHT + BTB), program: branch_perf.s
Measured on the integrated core (after merging Member 3's TLB/cache/exceptions).

| Metric                  | Static not-taken | Dynamic BHT+BTB |
|-------------------------|------------------|-----------------|
| Total cycles            | 445              | 309             |
| Retired instructions    | 277              | 277             |
| CPI                     | 1.61             | 1.12            |
| Total branches          | 88               | 88              |
| Taken branches          | 79               | 79              |
| Mispredicted            | 79               | 11              |
| Misprediction rate (%)  | 89.8             | 12.5            |

Speedup: 445 / 309 = 1.44x
Pre-merge numbers (for reference): static 439, dynamic 303, CPI 1.58 / 1.09, speedup 1.45x.
Retired = valid instructions reaching MEM/WB, including branches and ebreak.

## Assertions (core_top.sv)
- B1: BHT 2-bit saturating transitions
- B2: mispredict always redirects, correct prediction never does
- B3: redirect PC is correct after mispredict
- B4: no wrong-path instruction reaches EX after a redirect
- B5: branches never write a register
No B1-B5 failures on any test.

## Coverage
Six branch types taken/not-taken (branch_all), all four BHT states and
transitions (branch_bht), BTB hit/miss and correct/wrong prediction (branch_perf).
Details: docs/member2_coverage.txt (generated before the merge).
