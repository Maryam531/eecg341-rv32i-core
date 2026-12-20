//      // verilator_coverage annotation
        // ============================================================
        // mem_stage.sv — Data TLB, single-level page walker, D-cache,
        // and backing byte-addressed memory.
        //
        // Simulation page table (single level, direct-indexed by VPN):
        //   * 4 KiB pages (PAGE_BITS=12)
        //   * VPN 0..3 -> PPN 0..3, identity, read/write
        //   * VPN 4    -> PPN 1,    READ-ONLY alias of physical page 1
        //                (makes real translation and permission faults testable)
        //   * Every other VPN is invalid -> page fault.
        //   Fault causes: 13 = load page fault, 15 = store/AMO page fault
        //   (both invalid-mapping and permission violations, per RISC-V).
        //
        // Build option +define+NO_MEMHIER replaces TLB + page walker + cache by an
        // ideal single-cycle memory; it is the baseline for the CPI comparison.
        // ============================================================
        module mem_stage #(
            parameter int DMEM_BYTES = 16384,
            parameter int PAGE_BITS  = 12,
            parameter int PT_ENTRIES = DMEM_BYTES / (1 << PAGE_BITS) + 1, // + read-only alias page
            parameter int CACHE_SETS = 16,
            parameter int CACHE_BLOCK_BYTES = 16,
            parameter int CACHE_ASSOC = 1,
            parameter int TLB_ENTRIES = 8
        ) (
 014398     input  logic        clk,
 000112     input  logic        rst_n,
 000032     input  logic        abort,
 000754     input  logic        valid,
~001829     input  rv32i_pkg::ctrl_t ctrl,
 001701     input  logic [31:0] alu_result,   // Virtual byte address
 000979     input  logic [31:0] store_data,
~000076     output logic [31:0] mem_rdata,
 000896     output logic        mem_ready,
 000032     output logic        mem_fault_valid,
~000239     output logic [31:0] mem_fault_cause,
~000141     output logic [31:0] cache_hit_count,
~000366     output logic [31:0] cache_miss_count,
~000289     output logic [31:0] tlb_hit_count,
~000232     output logic [31:0] tlb_miss_count,
~000232     output logic [31:0] page_walk_count
        );
        
        `ifdef NO_MEMHIER
          // ---------------- Ideal memory baseline (no TLB / cache) ----------------
~000018   logic [31:0] ideal_rdata;
          dmem #(.BYTES(DMEM_BYTES)) ideal_dmem_inst (
              .clk         (clk),
              .addr        (alu_result),
              .wdata       (store_data),
              .we          (valid && ctrl.mem_write),
              .size        (ctrl.mem_size),
              .is_unsigned (ctrl.mem_unsigned),
              .rdata       (ideal_rdata)
          );
          assign mem_rdata        = ideal_rdata;
          assign mem_ready        = 1'b1;
          assign mem_fault_valid  = 1'b0;
          assign mem_fault_cause  = 32'd0;
          assign cache_hit_count  = 32'd0;
          assign cache_miss_count = 32'd0;
          assign tlb_hit_count    = 32'd0;
          assign tlb_miss_count   = 32'd0;
          assign page_walk_count  = 32'd0;
        `else
          localparam int VPN_W = 32 - PAGE_BITS;
          localparam int PHYS_PAGES = DMEM_BYTES / (1 << PAGE_BITS);
          localparam int PT_INDEX_W = (PT_ENTRIES <= 1) ? 1 : $clog2(PT_ENTRIES);
        
          typedef enum logic [1:0] {M_IDLE, M_WALK, M_CACHE, M_FAULT} mem_state_e;
 000764   mem_state_e state_q;
        
~000223   logic [31:0] req_vaddr_q, req_store_data_q;
 000276   logic [1:0]  req_size_q;
 000239   logic        req_write_q, req_unsigned_q;
~000218   logic [31:0] translated_addr_q;
        
          // Single-level page-table entries. This small table models the
          // page-table storage for the 16 KiB physical data-memory window.
 000106   logic                    pte_valid [0:PT_ENTRIES-1];
~000106   logic [VPN_W-1:0]         pte_vpn   [0:PT_ENTRIES-1];
~000106   logic [VPN_W-1:0]         pte_ppn   [0:PT_ENTRIES-1];
 000106   logic                    pte_read  [0:PT_ENTRIES-1];
~000106   logic                    pte_write [0:PT_ENTRIES-1];
        
~000950   logic tlb_lookup_valid, tlb_hit, tlb_perm_fault;
 001609   logic [31:0] tlb_paddr;
 000436   logic tlb_refill_en, tlb_refill_read, tlb_refill_write;
~000182   logic [VPN_W-1:0] tlb_refill_vpn, tlb_refill_ppn;
          integer pte_index;
 000442   logic pte_match, pte_permission_ok;
~000182   logic [VPN_W-1:0] pte_lookup_vpn;
        
 000890   logic cache_req_valid, cache_resp_ready;
 000350   logic cache_req_we, cache_req_unsigned;
~000931   logic [31:0] cache_req_addr, cache_req_wdata;
 000380   logic [1:0]  cache_req_size;
 000880   logic fast_idle, fast_walk, use_live;
~000058   logic [31:0] cache_resp_rdata;
 000776   logic backing_req_valid, backing_req_we;
~001496   logic [31:0] backing_req_addr, backing_req_wdata, backing_resp_rdata;
 000312   logic [1:0] backing_req_size;
        
 000696   logic mem_operation;
          assign mem_operation = valid && (ctrl.mem_read || ctrl.mem_write);
        
          // A lookup is issued once, on the cycle that the MEM request is
          // first accepted into this stage.
          assign tlb_lookup_valid = (state_q == M_IDLE) && mem_operation;
        
          tlb #(.ENTRIES(TLB_ENTRIES), .PAGE_BITS(PAGE_BITS)) tlb_inst (
              .clk              (clk),
              .rst_n            (rst_n),
              .lookup_valid     (tlb_lookup_valid),
              .vaddr            (alu_result),
              .lookup_write     (ctrl.mem_write),
              .tlb_hit          (tlb_hit),
              .paddr            (tlb_paddr),
              .permission_fault (tlb_perm_fault),
              .refill_en        (tlb_refill_en),
              .refill_vpn       (tlb_refill_vpn),
              .refill_ppn       (tlb_refill_ppn),
              .refill_read      (tlb_refill_read),
              .refill_write     (tlb_refill_write),
              .hit_count        (tlb_hit_count),
              .miss_count       (tlb_miss_count)
          );
        
 007095   always_comb begin
 007095     pte_lookup_vpn = req_vaddr_q[31:PAGE_BITS];
 007095     pte_index = int'(pte_lookup_vpn[PT_INDEX_W-1:0]);
 007095     pte_match = 1'b0;
 007095     pte_permission_ok = 1'b0;
        
 006873     if ((state_q == M_WALK) && (pte_index < PT_ENTRIES)) begin
 000222       pte_match = pte_valid[pte_index] && (pte_vpn[pte_index] == pte_lookup_vpn);
 000124       if (req_write_q) pte_permission_ok = pte_write[pte_index];
 000124       else             pte_permission_ok = pte_read[pte_index];
            end
        
 007095     tlb_refill_en    = (state_q == M_WALK) && pte_match && pte_permission_ok;
 007095     tlb_refill_vpn   = pte_lookup_vpn;
 007095     tlb_refill_ppn   = (pte_index < PT_ENTRIES) ? pte_ppn[pte_index] : '0;
 007095     tlb_refill_read  = (pte_index < PT_ENTRIES) ? pte_read[pte_index] : 1'b0;
 007095     tlb_refill_write = (pte_index < PT_ENTRIES) ? pte_write[pte_index] : 1'b0;
          end
        
          cache #(
              .NUM_SETS   (CACHE_SETS),
              .BLOCK_SIZE (CACHE_BLOCK_BYTES),
              .ASSOC      (CACHE_ASSOC)
          ) dcache_inst (
              .clk             (clk),
              .rst_n           (rst_n),
              .req_valid       (cache_req_valid),
              .req_we          (cache_req_we),
              .req_addr        (cache_req_addr),
              .req_wdata       (cache_req_wdata),
              .req_size        (cache_req_size),
              .req_unsigned    (cache_req_unsigned),
              .resp_rdata      (cache_resp_rdata),
              .resp_ready      (cache_resp_ready),
              .mem_req_valid   (backing_req_valid),
              .mem_req_we      (backing_req_we),
              .mem_req_addr    (backing_req_addr),
              .mem_req_wdata   (backing_req_wdata),
              .mem_req_size    (backing_req_size),
              .mem_resp_rdata  (backing_resp_rdata),
              .mem_resp_ready  (1'b1),
              .hit_count       (cache_hit_count),
              .miss_count      (cache_miss_count)
          );
        
          dmem #(.BYTES(DMEM_BYTES)) backing_dmem_inst (
              .clk         (clk),
              .addr        (backing_req_addr),
              .wdata       (backing_req_wdata),
              .we          (backing_req_valid && backing_req_we),
              .size        (backing_req_size),
              .is_unsigned (1'b1),
              .rdata       (backing_resp_rdata)
          );
        
          // ---- Zero-bubble hit path -------------------------------------------
          // The cache is looked up in the SAME cycle that translation completes:
          //   * M_IDLE : TLB hit (no permission fault) -> physical address from the TLB
          //   * M_WALK : PTE valid and permitted       -> physical address from the PTE
          // If the cache also hits, the response comes back combinationally and the
          // instruction leaves MEM this cycle (no M_CACHE / M_RESP cycles).
          // Only a cache miss parks the request in M_CACHE until the line fill ends.
          assign fast_idle = (state_q == M_IDLE) && mem_operation && tlb_hit && !tlb_perm_fault;
          assign fast_walk = (state_q == M_WALK) && pte_match && pte_permission_ok;
          assign use_live  = (state_q == M_IDLE);   // request fields not yet registered
        
 007095   always_comb begin
 007095     cache_req_valid    = fast_idle || fast_walk || (state_q == M_CACHE);
 007095     cache_req_addr     = translated_addr_q;
 000287     if (fast_idle)      cache_req_addr = tlb_paddr;
 006596     else if (fast_walk) cache_req_addr = {tlb_refill_ppn, req_vaddr_q[PAGE_BITS-1:0]};
 007095     cache_req_we       = use_live ? ctrl.mem_write    : req_write_q;
 007095     cache_req_wdata    = use_live ? store_data        : req_store_data_q;
 007095     cache_req_size     = use_live ? ctrl.mem_size     : req_size_q;
 007095     cache_req_unsigned = use_live ? ctrl.mem_unsigned : req_unsigned_q;
          end
        
          // (separate block: keeps request -> response from looking like a loop)
 000106   always_comb begin
 000106     mem_ready       = cache_req_valid && cache_resp_ready;
 000106     mem_rdata       = cache_resp_rdata;
 000106     mem_fault_valid = (state_q == M_FAULT);
 000106     mem_fault_cause = req_write_q ? 32'd15 : 32'd13; // store/load page fault
          end
        
 006989   always_ff @(posedge clk or negedge rst_n) begin
 000106     if (!rst_n) begin
 000106       state_q            <= M_IDLE;
 000106       req_vaddr_q        <= 32'd0;
 000106       req_store_data_q   <= 32'd0;
 000106       req_size_q         <= 2'b10;
 000106       req_write_q        <= 1'b0;
 000106       req_unsigned_q     <= 1'b0;
 000106       translated_addr_q  <= 32'd0;
 000106       page_walk_count    <= 32'd0;
              // VPN 0..PHYS_PAGES-1: identity, RW. Remaining entries: read-only
              // alias of physical page 1 (VPN PHYS_PAGES -> PPN 1).
 000530       for (int i = 0; i < PT_ENTRIES; i++) begin
 000530         pte_valid[i] <= 1'b1;
 000530         pte_vpn[i]   <= VPN_W'(i);
 000530         pte_ppn[i]   <= (i < PHYS_PAGES) ? VPN_W'(i) : VPN_W'(1);
 000530         pte_read[i]  <= 1'b1;
 000530         pte_write[i] <= (i < PHYS_PAGES);
              end
 006867     end else if (abort) begin
 000016       state_q <= M_IDLE;
 006867     end else begin
 006867       unique case (state_q)
 005008         M_IDLE: begin
 004493           if (mem_operation) begin
 000515             req_vaddr_q      <= alu_result;
 000515             req_store_data_q <= store_data;
 000515             req_size_q       <= ctrl.mem_size;
 000515             req_write_q      <= ctrl.mem_write;
 000515             req_unsigned_q   <= ctrl.mem_unsigned;
 000287             if (tlb_hit && !tlb_perm_fault) begin
 000287               translated_addr_q <= tlb_paddr;
                      // cache hit -> done this cycle; cache miss -> wait for the fill
 000287               state_q <= cache_resp_ready ? M_IDLE : M_CACHE;
~000232             end else if (tlb_hit && tlb_perm_fault) begin
%000002               state_q <= M_FAULT;
 000232             end else begin
 000232               state_q <= M_WALK;
                    end
                  end
                end
        
 000232         M_WALK: begin
 000232           page_walk_count <= page_walk_count + 32'd1;
 000218           if (pte_match && pte_permission_ok) begin
 000218             translated_addr_q <= {pte_ppn[pte_index], req_vaddr_q[PAGE_BITS-1:0]};
 000218             state_q <= cache_resp_ready ? M_IDLE : M_CACHE;
 000014           end else begin
 000014             state_q <= M_FAULT;
                  end
                end
        
 001627         M_CACHE: begin
 001261           if (cache_resp_ready) state_q <= M_IDLE;
                end
        
%000000         M_FAULT: state_q <= M_IDLE;
%000000         default: state_q <= M_IDLE;
              endcase
            end
          end
        
 000106   initial begin
 000106     if (PT_ENTRIES < PHYS_PAGES)
              $fatal(1, "PT_ENTRIES must cover every physical page");
 000106     if (PHYS_PAGES < 2)
              $fatal(1, "Alias page needs at least two physical pages");
          end
        
        
          // ================= Member 3: assertions & coverage =================
        `ifndef SYNTHESIS
~000366   logic [31:0] prev_hit_q, prev_miss_q, prev_tlb_miss_q, prev_walk_q;
          integer      m_idx;
          int cov_walk_ok, cov_fault_invalid, cov_fault_perm_walk, cov_fault_perm_tlbhit;
          int cov_load_fault, cov_store_fault, cov_alias_access, cov_cache_wait_cycles;
        
 000106   always_comb m_idx = int'(req_vaddr_q[PAGE_BITS + PT_INDEX_W - 1:PAGE_BITS]);
        
 006989   always_ff @(posedge clk or negedge rst_n) begin
 000106     if (!rst_n) begin
 000106       prev_hit_q <= 32'd0; prev_miss_q <= 32'd0;
 000106       prev_tlb_miss_q <= 32'd0; prev_walk_q <= 32'd0;
 000106       cov_walk_ok <= 0; cov_fault_invalid <= 0; cov_fault_perm_walk <= 0;
 000106       cov_fault_perm_tlbhit <= 0; cov_load_fault <= 0; cov_store_fault <= 0;
 000106       cov_alias_access <= 0; cov_cache_wait_cycles <= 0;
            end else begin
              prev_hit_q <= cache_hit_count;   prev_miss_q <= cache_miss_count;
              prev_tlb_miss_q <= tlb_miss_count; prev_walk_q <= page_walk_count;
        
              // M1: only a translated, in-range physical address reaches the cache.
              assert (!cache_req_valid || cache_req_addr < 32'(DMEM_BYTES))
                else $error("M1: cache request with out-of-range physical address 0x%08h", cache_req_addr);
              // M2: every TLB miss causes exactly one page walk (walk is 1 cycle behind).
              assert ((tlb_miss_count - page_walk_count) == ((state_q == M_WALK) ? 32'd1 : 32'd0))
                else $error("M2: TLB-miss / page-walk accounting broken (miss=%0d walk=%0d)",
                            tlb_miss_count, page_walk_count);
              // M3: the TLB is refilled only while walking and only with a permitted PTE.
              assert (!tlb_refill_en || (state_q == M_WALK && pte_match && pte_permission_ok))
                else $error("M3: illegal TLB refill");
              // M4: a store can never reach the cache through a read-only PTE.
              assert (!(state_q == M_CACHE && req_write_q) || pte_write[m_idx])
                else $error("M4: store to read-only page reached the cache");
              assert (!(fast_idle && ctrl.mem_write) || !tlb_perm_fault)
                else $error("M4: store to read-only page reached the cache (TLB hit path)");
              assert (!(fast_walk && req_write_q) || pte_write[pte_index])
                else $error("M4: store to read-only page reached the cache (walk path)");
              // M5: a faulting access never issues a cache request, and ready/fault are exclusive.
              assert (!(mem_fault_valid && cache_req_valid))
                else $error("M5: cache request during fault");
              assert (!(mem_fault_valid && mem_ready))
                else $error("M5: ready and fault asserted together");
              // M6: backing memory is written only on behalf of a valid in-flight store.
              assert (!(backing_req_valid && backing_req_we) || (valid && ctrl.mem_write))
                else $error("M6: backing-memory write without a valid store in MEM");
              // M7: a fault is raised only for an invalid mapping or a permission violation.
              assert (state_q != M_FAULT ||
                      !(pte_valid[m_idx] && pte_vpn[m_idx] == req_vaddr_q[31:PAGE_BITS] &&
                        (req_write_q ? pte_write[m_idx] : pte_read[m_idx])) )
                else $error("M7: fault raised for a legal mapping");
              // M8: translated address keeps the page offset.
              assert (state_q != M_CACHE ||
                      translated_addr_q[PAGE_BITS-1:0] == req_vaddr_q[PAGE_BITS-1:0])
                else $error("M8: page offset changed by translation");
              assert (!fast_idle || cache_req_addr[PAGE_BITS-1:0] == alu_result[PAGE_BITS-1:0])
                else $error("M8: page offset changed by translation");
        
              // ---- coverage ----
              if (state_q == M_WALK && pte_match && pte_permission_ok) cov_walk_ok <= cov_walk_ok + 1;
              if (state_q == M_WALK && !pte_match) cov_fault_invalid <= cov_fault_invalid + 1;
              if (state_q == M_WALK && pte_match && !pte_permission_ok)
                cov_fault_perm_walk <= cov_fault_perm_walk + 1;
              if (state_q == M_IDLE && mem_operation && tlb_hit && tlb_perm_fault)
                cov_fault_perm_tlbhit <= cov_fault_perm_tlbhit + 1;
              if (state_q == M_FAULT && req_write_q)  cov_store_fault <= cov_store_fault + 1;
              if (state_q == M_FAULT && !req_write_q) cov_load_fault  <= cov_load_fault + 1;
              if (cache_req_valid && (use_live ? alu_result[31:PAGE_BITS] : req_vaddr_q[31:PAGE_BITS]) == VPN_W'(PHYS_PAGES))
                cov_alias_access <= cov_alias_access + 1;
              if (state_q == M_CACHE && !cache_resp_ready) cov_cache_wait_cycles <= cov_cache_wait_cycles + 1;
            end
          end
        
 000106   final begin
 000106     $display("COVERAGE_MMU walk_ok=%0d fault_invalid=%0d fault_perm_walk=%0d fault_perm_tlbhit=%0d load_faults=%0d store_faults=%0d alias_cache_reqs=%0d cache_wait_cycles=%0d",
 000106              cov_walk_ok, cov_fault_invalid, cov_fault_perm_walk, cov_fault_perm_tlbhit,
 000106              cov_load_fault, cov_store_fault, cov_alias_access, cov_cache_wait_cycles);
          end
        
 000890   logic prev_ready_q;
 006989   always_ff @(posedge clk or negedge rst_n)
 006883     if (!rst_n) prev_ready_q <= 1'b0; else prev_ready_q <= mem_ready;
        
          // ---- SystemVerilog cover points (counted by Verilator --coverage) ----
 000106   c_fast_load_hit:   cover property (@(posedge clk) disable iff (!rst_n)
 000106                        mem_ready && state_q == M_IDLE && !ctrl.mem_write);
 000031   c_fast_store_hit:  cover property (@(posedge clk) disable iff (!rst_n)
 000031                        mem_ready && state_q == M_IDLE && ctrl.mem_write);
 000155   c_tlbhit_cachemiss: cover property (@(posedge clk) disable iff (!rst_n)
 000155                        fast_idle && !cache_resp_ready);
%000005   c_walk_cache_hit:  cover property (@(posedge clk) disable iff (!rst_n)
%000005                        fast_walk && cache_resp_ready);
 000213   c_walk_cache_miss: cover property (@(posedge clk) disable iff (!rst_n)
 000213                        fast_walk && !cache_resp_ready);
 000366   c_miss_complete:   cover property (@(posedge clk) disable iff (!rst_n)
 000366                        state_q == M_CACHE && cache_resp_ready);
 000163   c_miss_complete_store: cover property (@(posedge clk) disable iff (!rst_n)
 000163                        state_q == M_CACHE && cache_resp_ready && req_write_q);
 000011   c_fault_invalid:   cover property (@(posedge clk) disable iff (!rst_n)
 000011                        state_q == M_WALK && !pte_match);
%000003   c_fault_perm_walk: cover property (@(posedge clk) disable iff (!rst_n)
%000003                        state_q == M_WALK && pte_match && !pte_permission_ok);
%000002   c_fault_perm_tlbhit: cover property (@(posedge clk) disable iff (!rst_n)
%000002                        state_q == M_IDLE && mem_operation && tlb_hit && tlb_perm_fault);
 000148   c_alias_access:    cover property (@(posedge clk) disable iff (!rst_n)
 000148                        cache_req_valid && (use_live ? alu_result[31:PAGE_BITS] : req_vaddr_q[31:PAGE_BITS]) == VPN_W'(PHYS_PAGES));
 000060   c_back2back_mem:   cover property (@(posedge clk) disable iff (!rst_n)
 000060                        mem_ready && prev_ready_q);
 000016   c_abort_in_flight: cover property (@(posedge clk) disable iff (!rst_n) abort);
        `endif
        `endif // NO_MEMHIER
        
        endmodule : mem_stage
        
