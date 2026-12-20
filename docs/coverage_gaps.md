# Coverage gaps (Verilator line/toggle, merged: 1185/1306 = 90%)

| Location | Category | Justification |
|---|---|---|
| port and signal declarations (cache.sv 36-37, 58, 65, 287, 290; tlb.sv; mem_stage.sv; branch_predictor.sv) | Declaration / toggle bit | Some bits never toggle. Not a behaviour. |
| final blocks with $display (cache.sv, tlb.sv, mem_stage.sv) | Reporting | Run after simulation ends. |
| default branches (cache.sv 93, 280; ex_stage.sv 85; mem_stage.sv 271-272) | Unreachable default | Safe-FSM or fully decoded cases. |
| cache.sv 228, 231, 261 (ASSOC > 1) | Config dependent | Only elaborated in the 2way build. |
| cache.sv 84-93 (merge_store_word lanes) | Functionally verified | cache_subword_lanes checks every sb/sh lane on write hit and write miss (values confirmed in retire_log.txt). Coverage counts only offset 0 for this function. |
| cache.sv 226, 256, 271 (memory not ready) | To be confirmed | Reachable only if backing memory can stall. Check mem_resp_ready. |
| core_top.sv, tb_core.sv counters and reporting | Instrumentation | Not processor behaviour. |
