//      // verilator_coverage annotation
        // ============================================================
        // tlb.sv — Small fully-associative data TLB with FIFO replacement.
        // Default: 8 entries, 4 KiB pages, 20-bit VPN/PPN.
        // Permission bits are stored with each translation.
        // ============================================================
        module tlb #(
            parameter int ENTRIES   = 8,
            parameter int PAGE_BITS = 12
        ) (
 027680     input  logic                    clk,
 000212     input  logic                    rst_n,
        
 001886     input  logic                    lookup_valid,
 003218     input  logic [31:0]             vaddr,
 000700     input  logic                    lookup_write,
 000964     output logic                    tlb_hit,
 003218     output logic [31:0]             paddr,
%000008     output logic                    permission_fault,
        
 000872     input  logic                    refill_en,
~000364     input  logic [31-PAGE_BITS:0]   refill_vpn,
~000358     input  logic [31-PAGE_BITS:0]   refill_ppn,
 000232     input  logic                    refill_read,
 000344     input  logic                    refill_write,
        
~000566     output logic [31:0]             hit_count,
~000464     output logic [31:0]             miss_count
        );
        
          localparam int VPN_W = 32 - PAGE_BITS;
          localparam int PTR_W = (ENTRIES <= 1) ? 1 : $clog2(ENTRIES);
        
~000170   logic                    valid_array [0:ENTRIES-1];
~000060   logic [VPN_W-1:0]        vpn_array   [0:ENTRIES-1];
~000072   logic [VPN_W-1:0]        ppn_array   [0:ENTRIES-1];
~000170   logic                    read_array  [0:ENTRIES-1];
~000168   logic                    write_array [0:ENTRIES-1];
        
 000436   logic [PTR_W-1:0] fifo_ptr;
          integer hit_index;
        
 014158   always_comb begin
 014158     tlb_hit          = 1'b0;
 014158     permission_fault = 1'b0;
 014158     paddr            = vaddr;
 014158     hit_index        = -1;
        
 056712     for (int i = 0; i < ENTRIES; i++) begin
 056423       if (lookup_valid && valid_array[i] &&
 000566           (vpn_array[i] == vaddr[31:PAGE_BITS])) begin
 000566         tlb_hit   = 1'b1;
 000566         hit_index = i;
              end
            end
        
 013592     if (tlb_hit) begin
 000566       paddr = {ppn_array[hit_index], vaddr[PAGE_BITS-1:0]};
 000566       permission_fault = lookup_write ? !write_array[hit_index]
 000566                                       : !read_array[hit_index];
            end
          end
        
 013946   always_ff @(posedge clk or negedge rst_n) begin
            integer target_index;
            logic found_match;
 013734     if (!rst_n) begin
 000212       fifo_ptr  <= '0;
 000212       hit_count <= 32'd0;
 000212       miss_count <= 32'd0;
 000848       for (int i = 0; i < ENTRIES; i++) begin
 000848         valid_array[i] <= 1'b0;
 000848         vpn_array[i]   <= '0;
 000848         ppn_array[i]   <= '0;
 000848         read_array[i]  <= 1'b0;
 000848         write_array[i] <= 1'b0;
              end
 013734     end else begin
 012704       if (lookup_valid) begin
 000566         if (tlb_hit) hit_count <= hit_count + 32'd1;
 000464         else         miss_count <= miss_count + 32'd1;
              end
        
 013298       if (refill_en) begin
 000436         target_index = -1;
 000436         found_match  = 1'b0;
        
 001744         for (int i = 0; i < ENTRIES; i++) begin
~001744           if (valid_array[i] && vpn_array[i] == refill_vpn) begin
%000000             target_index = i;
%000000             found_match  = 1'b1;
                  end
                end
        
~000436         if (!found_match) begin
 000436           target_index = int'(fifo_ptr);
~000380           if (int'(fifo_ptr) == (ENTRIES-1)) fifo_ptr <= '0;
 000380           else                               fifo_ptr <= fifo_ptr + 1'b1;
                end
        
 000436         valid_array[target_index] <= 1'b1;
 000436         vpn_array[target_index]   <= refill_vpn;
 000436         ppn_array[target_index]   <= refill_ppn;
 000436         read_array[target_index]  <= refill_read;
 000436         write_array[target_index] <= refill_write;
              end
            end
          end
        
          // ================= Member 3: assertions & coverage =================
        `ifndef SYNTHESIS
~000566   logic [31:0] prev_hit_q, prev_miss_q;
~001886   logic        dup_vpn, prev_lookup_q;
          int cov_refill, cov_replacement, cov_update_existing, cov_perm_fault;
        
 014158   always_comb begin
 014158     dup_vpn = 1'b0;
 056712     for (int i = 0; i < ENTRIES; i++)
 198492       for (int j = i + 1; j < ENTRIES; j++)
~198492         if (valid_array[i] && valid_array[j] && vpn_array[i] == vpn_array[j])
%000000           dup_vpn = 1'b1;
          end
        
 013946   always_ff @(posedge clk or negedge rst_n) begin
 000212     if (!rst_n) begin
 000212       prev_hit_q <= 32'd0; prev_miss_q <= 32'd0; prev_lookup_q <= 1'b0;
 000212       cov_refill <= 0; cov_replacement <= 0; cov_update_existing <= 0; cov_perm_fault <= 0;
            end else begin
              prev_hit_q <= hit_count; prev_miss_q <= miss_count; prev_lookup_q <= lookup_valid;
        
              // T1: no two valid entries hold the same VPN (so a lookup has one match).
              assert (!dup_vpn) else $error("T1: duplicate VPN in TLB");
              // T2: counters advance only on a lookup, by exactly one hit or one miss.
              assert ((hit_count - prev_hit_q) + (miss_count - prev_miss_q) <= 32'd1)
                else $error("T2: multiple TLB counts in one cycle");
              assert (prev_lookup_q || (hit_count == prev_hit_q && miss_count == prev_miss_q))
                else $error("T2: counter moved without a lookup in the previous cycle");
              // T3: a permission fault is only reported for a hit.
              assert (!permission_fault || tlb_hit)
                else $error("T3: permission fault without a TLB hit");
              // T4: a hit translation preserves the page offset and uses the stored PPN.
              assert (!tlb_hit || (paddr[PAGE_BITS-1:0] == vaddr[PAGE_BITS-1:0] &&
                                   paddr[31:PAGE_BITS] == ppn_array[hit_index]))
                else $error("T4: wrong translation on TLB hit");
              // T5: FIFO pointer stays inside the array.
              assert (int'(fifo_ptr) < ENTRIES) else $error("T5: FIFO pointer out of range");
        
              // ---- coverage ----
              if (refill_en) begin
                cov_refill <= cov_refill + 1;
                begin
                  logic present;
                  present = 1'b0;
                  for (int i = 0; i < ENTRIES; i++)
                    if (valid_array[i] && vpn_array[i] == refill_vpn) present = 1'b1;
                  if (present) cov_update_existing <= cov_update_existing + 1;
                  else if (valid_array[fifo_ptr]) cov_replacement <= cov_replacement + 1;
                end
              end
              if (permission_fault) cov_perm_fault <= cov_perm_fault + 1;
            end
          end
        
 000212   final begin
 000212     $display("COVERAGE_TLB refills=%0d replacements=%0d perm_faults=%0d entries=%0d",
 000212              cov_refill, cov_replacement, cov_perm_fault, ENTRIES);
          end
        
          // ---- SystemVerilog cover points (counted by Verilator --coverage) ----
 000566   c_tlb_hit:         cover property (@(posedge clk) disable iff (!rst_n) lookup_valid && tlb_hit);
 000464   c_tlb_miss:        cover property (@(posedge clk) disable iff (!rst_n) lookup_valid && !tlb_hit);
 000436   c_tlb_refill:      cover property (@(posedge clk) disable iff (!rst_n) refill_en);
~000026   c_tlb_replace:     cover property (@(posedge clk) disable iff (!rst_n)
~000026                        refill_en && valid_array[fifo_ptr] && vpn_array[fifo_ptr] != refill_vpn);
~000056   c_tlb_fifo_wrap:   cover property (@(posedge clk) disable iff (!rst_n)
~000056                        refill_en && int'(fifo_ptr) == ENTRIES-1);
%000004   c_tlb_perm_fault:  cover property (@(posedge clk) disable iff (!rst_n) permission_fault);
 000202   c_tlb_write_hit:   cover property (@(posedge clk) disable iff (!rst_n) lookup_valid && tlb_hit && lookup_write);
        `endif
        
        endmodule : tlb
        
