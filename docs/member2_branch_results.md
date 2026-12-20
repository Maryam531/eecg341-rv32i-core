# Member 2 - Branch Prediction Results

## Static not-taken vs Dynamic (2-bit BHT + BTB), program: branch_perf.s

| Metric                  | Static not-taken | Dynamic BHT+BTB |
|-------------------------|------------------|-----------------|
| Total cycles            | 439              | 303             |
| Retired instructions    | 277              | 277             |
| CPI                     | 1.58             | 1.09            |
| Total branches          | 88               | 88              |
| Taken branches          | 79               | 79              |
| Mispredicted            | 79               | 11              |
| Misprediction rate (%)  | 89.8             | 12.5            |

Speedup: 439 / 303 = 1.45x

# Member 2 - Branch Prediction Results

## Static not-taken vs Dynamic (2-bit BHT + BTB), program: branch_perf.s

| Metric                  | Static not-taken | Dynamic BHT+BTB |
|-------------------------|------------------|-----------------|
| Total cycles            | 439              | 303             |
| Retired instructions    | 277              | 277             |
| CPI                     | 1.58             | 1.09            |
| Total branches          | 88               | 88              |
| Taken branches          | 79               | 79              |
| Mispredicted            | 79               | 11              |
| Misprediction rate (%)  | 89.8             | 12.5            |

Speedup: 439 / 303 = 1.45x

Note: retired = valid instructions reaching MEM/WB, including branches and ebreak.

## Assertions (core_top.sv)
- B1: BHT 2-bit saturating transitions
- B2: mispredict always redirects, correct prediction never does
- B3: redirect PC is correct after mispredict
- B4: no wrong-path instruction reaches EX after a redirect
- B5: branches never write a register
All pass on branch_all, branch_bht, branch_perf (no B1-B5 errors).

## Coverage
Six branch types taken/not-taken (branch_all), all four BHT states and
transitions (branch_bht), BTB hit/miss and correct/wrong prediction (branch_perf).
