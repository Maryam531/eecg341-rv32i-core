// ============================================================
// core_top.sv — 5-stage in-order RV32I pipeline top level.
//
// Retirement is observed by tb/tb_core.sv via hierarchical
// references into the MEM/WB registers (memwb_*_q). Do not
// rename those signals without updating tb/tb_core.sv.
// ============================================================
module core_top import rv32i_pkg::*; (
    input logic clk,
    input logic rst_n
);

  // ================= IF =================
  logic [31:0] if_pc, if_instr;
  logic        stall_if, stall_id, bubble_ex;
  logic        jump_taken_ex;
  logic [31:0] jump_target_ex;
  logic        branch_taken_ex;
  logic [31:0] branch_target_ex;
  logic        redirect_ex;
  logic [31:0] redirect_pc_ex;

  logic        pred_taken_if;
  logic [31:0] pred_target_if;
  logic        mispredict_ex;

  if_stage if_stage_inst (
      .clk           (clk),
      .rst_n         (rst_n),
      .stall         (stall_if),
      .pc_sel_jump   (redirect_ex),
      .pc_jump_target(redirect_pc_ex),
      .pred_taken    (pred_taken_if),
      .pred_target   (pred_target_if),
      .pc_out        (if_pc),
      .instr_out     (if_instr)
  );

  // ============== IF/ID register ==============
  logic        ifid_valid_q;
  logic [31:0] ifid_pc_q, ifid_instr_q;
  logic        ifid_pred_taken_q;
  logic [31:0] ifid_pred_target_q;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      ifid_valid_q <= 1'b0;
      ifid_pc_q    <= 32'd0;
      ifid_instr_q <= 32'h0000_0013; // NOP
      ifid_pred_taken_q  <= 1'b0;
      ifid_pred_target_q <= 32'd0;
    end else if (redirect_ex) begin
      ifid_valid_q <= 1'b0;
      ifid_pc_q    <= 32'd0;
      ifid_instr_q <= 32'h0000_0013;
    end else if (!stall_id) begin
      ifid_valid_q <= 1'b1;
      ifid_pc_q    <= if_pc;
      ifid_instr_q <= if_instr;
      ifid_pred_taken_q  <= pred_taken_if;
      ifid_pred_target_q <= pred_target_if;
    end
  end

  // ================= ID =================
  logic [4:0]  id_rs1_addr, id_rs2_addr, id_rd_addr;
  logic [31:0] id_rs1_data, id_rs2_data, id_imm;
  ctrl_t       id_ctrl;

  logic [4:0]  wb_rd_addr;
  logic [31:0] wb_rd_data;
  logic        wb_rd_we;

  id_stage id_stage_inst (
      .clk       (clk),
      .instr     (ifid_instr_q),
      .wb_rd_addr(wb_rd_addr),
      .wb_rd_data(wb_rd_data),
      .wb_rd_we  (wb_rd_we),
      .rs1_addr  (id_rs1_addr),
      .rs2_addr  (id_rs2_addr),
      .rd_addr   (id_rd_addr),
      .rs1_data  (id_rs1_data),
      .rs2_data  (id_rs2_data),
      .imm       (id_imm),
      .ctrl      (id_ctrl)
  );

  // ============== ID/EX register ==============
  logic        idex_valid_q;
  logic [31:0] idex_pc_q, idex_rs1_q, idex_rs2_q, idex_imm_q;
  logic [4:0]  idex_rs1_addr_q, idex_rs2_addr_q, idex_rd_addr_q;
  ctrl_t       idex_ctrl_q;
  logic        idex_pred_taken_q;
  logic [31:0] idex_pred_target_q;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      idex_valid_q    <= 1'b0;
      idex_ctrl_q     <= '0;
      idex_pc_q       <= 32'd0;
      idex_rs1_q      <= 32'd0;
      idex_rs2_q      <= 32'd0;
      idex_imm_q      <= 32'd0;
      idex_rs1_addr_q <= 5'd0;
      idex_rs2_addr_q <= 5'd0;
      idex_rd_addr_q  <= 5'd0;
    end else if (redirect_ex || bubble_ex) begin
      idex_valid_q    <= 1'b0;
      idex_ctrl_q     <= '0;
      idex_pc_q       <= 32'd0;
      idex_rs1_q      <= 32'd0;
      idex_rs2_q      <= 32'd0;
      idex_imm_q      <= 32'd0;
      idex_rs1_addr_q <= 5'd0;
      idex_rs2_addr_q <= 5'd0;
      idex_rd_addr_q  <= 5'd0;
    end else begin
      idex_valid_q    <= ifid_valid_q;
      idex_ctrl_q     <= ifid_valid_q ? id_ctrl : '0;
      idex_pc_q       <= ifid_pc_q;
      idex_pred_taken_q  <= ifid_pred_taken_q;
      idex_pred_target_q <= ifid_pred_target_q;
      idex_rs1_q      <= id_rs1_data;
      idex_rs2_q      <= id_rs2_data;
      idex_imm_q      <= id_imm;
      idex_rs1_addr_q <= id_rs1_addr;
      idex_rs2_addr_q <= id_rs2_addr;
      idex_rd_addr_q  <= id_rd_addr;
    end
  end

  // ================= EX =================
  logic [31:0] ex_alu_result, ex_store_data;
  logic [1:0]  fwd_a_sel, fwd_b_sel;
  logic [31:0] exmem_alu_result_q, exmem_pc4_q, exmem_fwd_data, memwb_wb_data_q;
  ctrl_t       exmem_ctrl_q;

  // Forward PC+4 for JAL/JALR, otherwise ALU result
  assign exmem_fwd_data = (exmem_ctrl_q.wb_sel == WB_PC4) ? exmem_pc4_q : exmem_alu_result_q;

  ex_stage ex_stage_inst (
      .ctrl          (idex_ctrl_q),
      .pc            (idex_pc_q),
      .rs1_data      (idex_rs1_q),
      .rs2_data      (idex_rs2_q),
      .imm           (idex_imm_q),
      .fwd_a_sel     (fwd_a_sel),
      .fwd_b_sel     (fwd_b_sel),
      .fwd_exmem_data(exmem_fwd_data),
      .fwd_memwb_data(memwb_wb_data_q),
      .alu_result    (ex_alu_result),
      .store_data    (ex_store_data),
      .jump_target   (jump_target_ex),
      .jump_taken    (jump_taken_ex),
      .branch_taken  (branch_taken_ex),
      .branch_target (branch_target_ex)
  );

`ifdef STATIC_PRED
  localparam bit STATIC_PRED_P = 1'b1;
`else
  localparam bit STATIC_PRED_P = 1'b0;
`endif

  logic br_valid_ex;
  assign br_valid_ex = idex_valid_q && idex_ctrl_q.is_branch;

  branch_predictor #(.ENTRIES(64), .STATIC(STATIC_PRED_P)) bp_inst (
      .clk          (clk),
      .rst_n        (rst_n),
      .fetch_pc     (if_pc),
      .pred_taken   (pred_taken_if),
      .pred_target  (pred_target_if),
      .update_en    (br_valid_ex),
      .update_pc    (idex_pc_q),
      .update_taken (branch_taken_ex),
      .update_target(branch_target_ex)
  );

  // Wrong if direction differs, or taken with a wrong target
  assign mispredict_ex = br_valid_ex &&
                         ((branch_taken_ex != idex_pred_taken_q) ||
                          (branch_taken_ex && (idex_pred_target_q != branch_target_ex)));

  assign redirect_ex    = jump_taken_ex | mispredict_ex;
  assign redirect_pc_ex = jump_taken_ex   ? jump_target_ex :
                          branch_taken_ex ? branch_target_ex :
                                            (idex_pc_q + 32'd4);

`ifndef SYNTHESIS
  int perf_cycles, perf_retired, perf_branches, perf_taken, perf_mispred;
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      perf_cycles <= 0; perf_retired <= 0;
      perf_branches <= 0; perf_taken <= 0; perf_mispred <= 0;
    end else begin
      perf_cycles <= perf_cycles + 1;
      if (memwb_valid_q) perf_retired <= perf_retired + 1;
      if (br_valid_ex) begin
        perf_branches <= perf_branches + 1;
        if (branch_taken_ex) perf_taken <= perf_taken + 1;
        if (mispredict_ex)   perf_mispred <= perf_mispred + 1;
      end
    end
  end
  final begin
    $display("PERF cycles=%0d retired=%0d branches=%0d taken=%0d mispredicts=%0d",
             perf_cycles, perf_retired, perf_branches, perf_taken, perf_mispred);
  end
`endif

  // ============== EX/MEM register ==============
  logic        exmem_valid_q;
  logic [31:0] exmem_store_data_q;
  logic [4:0]  exmem_rd_addr_q;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      exmem_valid_q      <= 1'b0;
      exmem_ctrl_q       <= '0;
      exmem_alu_result_q <= 32'd0;
      exmem_store_data_q <= 32'd0;
      exmem_pc4_q        <= 32'd0;
      exmem_rd_addr_q    <= 5'd0;
    end else begin
      exmem_valid_q      <= idex_valid_q;
      exmem_ctrl_q       <= idex_ctrl_q;
      exmem_alu_result_q <= ex_alu_result;
      exmem_store_data_q <= ex_store_data;
      exmem_pc4_q        <= idex_pc_q + 32'd4;
      exmem_rd_addr_q    <= idex_rd_addr_q;
    end
  end

  // ================= MEM =================
  logic [31:0] mem_rdata;

  mem_stage mem_stage_inst (
      .clk       (clk),
      .valid     (exmem_valid_q),
      .ctrl      (exmem_ctrl_q),
      .alu_result(exmem_alu_result_q),
      .store_data(exmem_store_data_q),
      .mem_rdata (mem_rdata)
  );

  // ============== MEM/WB register ==============
  logic        memwb_valid_q;
  ctrl_t       memwb_ctrl_q;
  logic [31:0] memwb_alu_result_q, memwb_mem_rdata_q, memwb_pc4_q;
  logic [31:0] memwb_store_addr_q, memwb_store_data_q;
  logic [4:0]  memwb_rd_addr_q;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      memwb_valid_q       <= 1'b0;
      memwb_ctrl_q        <= '0;
      memwb_alu_result_q  <= 32'd0;
      memwb_mem_rdata_q   <= 32'd0;
      memwb_pc4_q         <= 32'd0;
      memwb_rd_addr_q     <= 5'd0;
      memwb_store_addr_q  <= 32'd0;
      memwb_store_data_q  <= 32'd0;
    end else begin
      memwb_valid_q       <= exmem_valid_q;
      memwb_ctrl_q        <= exmem_ctrl_q;
      memwb_alu_result_q  <= exmem_alu_result_q;
      memwb_mem_rdata_q   <= mem_rdata;
      memwb_pc4_q         <= exmem_pc4_q;
      memwb_rd_addr_q     <= exmem_rd_addr_q;
      memwb_store_addr_q  <= exmem_alu_result_q;
      memwb_store_data_q  <= exmem_store_data_q;
    end
  end

  // ================= WB =================
  wb_stage wb_stage_inst (
      .ctrl      (memwb_ctrl_q),
      .alu_result(memwb_alu_result_q),
      .mem_rdata (memwb_mem_rdata_q),
      .pc_plus4  (memwb_pc4_q),
      .wb_data   (memwb_wb_data_q)
  );

  assign wb_rd_addr = memwb_rd_addr_q;
  assign wb_rd_data = memwb_wb_data_q;
  assign wb_rd_we   = memwb_valid_q && memwb_ctrl_q.reg_write;

  // ================= Hazard Unit =================
  hazard_unit hazard_unit_inst (
      .id_rs1_addr    (id_rs1_addr),
      .id_rs2_addr    (id_rs2_addr),
      .idex_rs1_addr  (idex_rs1_addr_q),
      .idex_rs2_addr  (idex_rs2_addr_q),
      .idex_rd_addr   (idex_rd_addr_q),
      .idex_mem_read  (idex_valid_q && idex_ctrl_q.mem_read),
      .exmem_rd_addr  (exmem_rd_addr_q),
      .exmem_reg_write(exmem_valid_q && exmem_ctrl_q.reg_write),
      .memwb_rd_addr  (memwb_rd_addr_q),
      .memwb_reg_write(memwb_valid_q && memwb_ctrl_q.reg_write),
      .fwd_a_sel      (fwd_a_sel),
      .fwd_b_sel      (fwd_b_sel),
      .stall_if       (stall_if),
      .stall_id       (stall_id),
      .bubble_ex      (bubble_ex)
  );

  // ================= Bonus: hazard assertions & coverage =================
`ifndef SYNTHESIS
  logic prev_stall_q;
  int   cov_fwd_a_exmem, cov_fwd_a_memwb, cov_fwd_b_exmem, cov_fwd_b_memwb;
  int   cov_loaduse_stall, cov_priority_both, cov_x0_src;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      prev_stall_q      <= 1'b0;
      cov_fwd_a_exmem   <= 0;
      cov_fwd_a_memwb   <= 0;
      cov_fwd_b_exmem   <= 0;
      cov_fwd_b_memwb   <= 0;
      cov_loaduse_stall <= 0;
      cov_priority_both <= 0;
      cov_x0_src        <= 0;
    end else begin
      prev_stall_q <= stall_if;

      // A1: x0 always reads as zero
      assert (id_rs1_addr != 5'd0 || id_rs1_data == 32'd0)
        else $error("A1: rs1 read of x0 is non-zero");
      assert (id_rs2_addr != 5'd0 || id_rs2_data == 32'd0)
        else $error("A1: rs2 read of x0 is non-zero");

      // A2: never forward for x0
      assert (fwd_a_sel == 2'b00 || idex_rs1_addr_q != 5'd0)
        else $error("A2: forwarding selected for x0 on A");
      assert (fwd_b_sel == 2'b00 || idex_rs2_addr_q != 5'd0)
        else $error("A2: forwarding selected for x0 on B");

      // A3: forward only from a valid, register-writing, matching producer
      assert (fwd_a_sel != 2'b01 || (exmem_valid_q && exmem_ctrl_q.reg_write &&
                                     exmem_rd_addr_q == idex_rs1_addr_q))
        else $error("A3: bad EX/MEM forward on A");
      assert (fwd_a_sel != 2'b10 || (memwb_valid_q && memwb_ctrl_q.reg_write &&
                                     memwb_rd_addr_q == idex_rs1_addr_q))
        else $error("A3: bad MEM/WB forward on A");
      assert (fwd_b_sel != 2'b01 || (exmem_valid_q && exmem_ctrl_q.reg_write &&
                                     exmem_rd_addr_q == idex_rs2_addr_q))
        else $error("A3: bad EX/MEM forward on B");
      assert (fwd_b_sel != 2'b10 || (memwb_valid_q && memwb_ctrl_q.reg_write &&
                                     memwb_rd_addr_q == idex_rs2_addr_q))
        else $error("A3: bad MEM/WB forward on B");

      // A4: EX/MEM has priority over MEM/WB
      assert (!(exmem_valid_q && exmem_ctrl_q.reg_write && exmem_rd_addr_q != 5'd0 &&
                exmem_rd_addr_q == idex_rs1_addr_q) || fwd_a_sel == 2'b01)
        else $error("A4: priority violated on A");
      assert (!(exmem_valid_q && exmem_ctrl_q.reg_write && exmem_rd_addr_q != 5'd0 &&
                exmem_rd_addr_q == idex_rs2_addr_q) || fwd_b_sel == 2'b01)
        else $error("A4: priority violated on B");

      // A5: load-use stall lasts exactly one cycle
      assert (!(prev_stall_q && stall_if))
        else $error("A5: stall lasted more than 1 cycle");

      // A6: stall, hold and bubble always move together
      assert (stall_if == stall_id && stall_id == bubble_ex)
        else $error("A6: stall_if/stall_id/bubble_ex mismatch");

      // Coverage counters
      if (fwd_a_sel == 2'b01) cov_fwd_a_exmem   <= cov_fwd_a_exmem + 1;
      if (fwd_a_sel == 2'b10) cov_fwd_a_memwb   <= cov_fwd_a_memwb + 1;
      if (fwd_b_sel == 2'b01) cov_fwd_b_exmem   <= cov_fwd_b_exmem + 1;
      if (fwd_b_sel == 2'b10) cov_fwd_b_memwb   <= cov_fwd_b_memwb + 1;
      if (stall_if)           cov_loaduse_stall <= cov_loaduse_stall + 1;
      if (exmem_valid_q && exmem_ctrl_q.reg_write && exmem_rd_addr_q != 5'd0 &&
          memwb_valid_q && memwb_ctrl_q.reg_write && memwb_rd_addr_q == exmem_rd_addr_q &&
          exmem_rd_addr_q == idex_rs1_addr_q)
        cov_priority_both <= cov_priority_both + 1;
      if (idex_rs1_addr_q == 5'd0 || idex_rs2_addr_q == 5'd0)
        cov_x0_src <= cov_x0_src + 1;
    end
  end

  final begin
    $display("COVERAGE fwd_a_exmem=%0d fwd_a_memwb=%0d fwd_b_exmem=%0d fwd_b_memwb=%0d",
             cov_fwd_a_exmem, cov_fwd_a_memwb, cov_fwd_b_exmem, cov_fwd_b_memwb);
    $display("COVERAGE loaduse_stall=%0d priority_both_match=%0d x0_as_source=%0d",
             cov_loaduse_stall, cov_priority_both, cov_x0_src);
  end
`endif


  // ================= Bonus: branch assertions & coverage =================
`ifndef SYNTHESIS
  // Snapshot of BHT counter for the branch being updated (previous-cycle view)
  logic [1:0] bht_before_q;
  logic       upd_en_q, upd_taken_q;
  logic [5:0] upd_idx_q;
  logic [1:0] bht_snap [64];
  logic       prev_redirect_q;
  logic       exmem_wrongpath_q;

  // coverage counters
  int cov_br_type_taken   [8];
  int cov_br_type_ntaken  [8];
  int cov_bht_state       [4];
  int cov_bht_trans       [4][4];
  int cov_btb_hit, cov_btb_miss;
  int cov_pred_correct, cov_pred_wrong;

  logic [5:0] cur_idx;
  assign cur_idx = idex_pc_q[7:2];

  logic btb_hit_ex;
  assign btb_hit_ex = bp_inst.btb_valid[cur_idx] &&
                      (bp_inst.btb_tag[cur_idx] == idex_pc_q[31:8]);

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      upd_en_q <= 1'b0; upd_taken_q <= 1'b0; upd_idx_q <= '0; bht_before_q <= 2'b01;
      prev_redirect_q <= 1'b0;
      cov_btb_hit <= 0; cov_btb_miss <= 0; cov_pred_correct <= 0; cov_pred_wrong <= 0;
      for (int i = 0; i < 8; i++) begin cov_br_type_taken[i] <= 0; cov_br_type_ntaken[i] <= 0; end
      for (int i = 0; i < 4; i++) begin
        cov_bht_state[i] <= 0;
        for (int j = 0; j < 4; j++) cov_bht_trans[i][j] <= 0;
      end
    end else begin
      prev_redirect_q <= redirect_ex;

      // Remember what the BHT looked like when the update is issued
      upd_en_q      <= br_valid_ex;
      upd_taken_q   <= branch_taken_ex;
      upd_idx_q     <= cur_idx;
      bht_before_q  <= bp_inst.bht[cur_idx];

      // B1: BHT is a 2-bit saturating counter (one step, saturating)
      if (upd_en_q) begin
        assert (bp_inst.bht[upd_idx_q] ==
                  (upd_taken_q ? ((bht_before_q == 2'b11) ? 2'b11 : bht_before_q + 2'd1)
                               : ((bht_before_q == 2'b00) ? 2'b00 : bht_before_q - 2'd1)))
          else $error("B1: BHT transition wrong (before=%0d taken=%0d after=%0d)",
                      bht_before_q, upd_taken_q, bp_inst.bht[upd_idx_q]);
      end

      // B2: a mispredict always redirects; a correct prediction never does (for branches)
      assert (!mispredict_ex || redirect_ex)
        else $error("B2: mispredict without redirect");
      assert (!(br_valid_ex && !mispredict_ex && !jump_taken_ex) || !redirect_ex)
        else $error("B2: redirect on correctly predicted branch");

      // B3: redirect target is the correct next PC
      assert (!mispredict_ex || jump_taken_ex ||
              redirect_pc_ex == (branch_taken_ex ? branch_target_ex : idex_pc_q + 32'd4))
        else $error("B3: wrong redirect PC after mispredict");

      // B4: the cycle after a redirect, the EX stage must hold a bubble (no wrong-path in EX)
      assert (!prev_redirect_q || !idex_valid_q)
        else $error("B4: wrong-path instruction reached EX after redirect");

      // B5: branches never write a register
      assert (!(idex_valid_q && idex_ctrl_q.is_branch) || !idex_ctrl_q.reg_write)
        else $error("B5: branch has reg_write set");

      // ---- coverage ----
      if (br_valid_ex) begin
        if (branch_taken_ex) cov_br_type_taken[idex_ctrl_q.branch_funct3]  <= cov_br_type_taken[idex_ctrl_q.branch_funct3] + 1;
        else                 cov_br_type_ntaken[idex_ctrl_q.branch_funct3] <= cov_br_type_ntaken[idex_ctrl_q.branch_funct3] + 1;
        cov_bht_state[bp_inst.bht[cur_idx]] <= cov_bht_state[bp_inst.bht[cur_idx]] + 1;
        if (btb_hit_ex) cov_btb_hit  <= cov_btb_hit + 1;
        else            cov_btb_miss <= cov_btb_miss + 1;
        if (mispredict_ex) cov_pred_wrong   <= cov_pred_wrong + 1;
        else               cov_pred_correct <= cov_pred_correct + 1;
      end
      if (upd_en_q)
        cov_bht_trans[bht_before_q][bp_inst.bht[upd_idx_q]] <=
          cov_bht_trans[bht_before_q][bp_inst.bht[upd_idx_q]] + 1;
    end
  end

  final begin
    $display("COVERAGE_BR taken:  beq=%0d bne=%0d blt=%0d bge=%0d bltu=%0d bgeu=%0d",
             cov_br_type_taken[0], cov_br_type_taken[1], cov_br_type_taken[4],
             cov_br_type_taken[5], cov_br_type_taken[6], cov_br_type_taken[7]);
    $display("COVERAGE_BR ntaken: beq=%0d bne=%0d blt=%0d bge=%0d bltu=%0d bgeu=%0d",
             cov_br_type_ntaken[0], cov_br_type_ntaken[1], cov_br_type_ntaken[4],
             cov_br_type_ntaken[5], cov_br_type_ntaken[6], cov_br_type_ntaken[7]);
    $display("COVERAGE_BHT states: SNT=%0d WNT=%0d WT=%0d ST=%0d",
             cov_bht_state[0], cov_bht_state[1], cov_bht_state[2], cov_bht_state[3]);
    $display("COVERAGE_BHT trans: 00>01=%0d 01>00=%0d 01>10=%0d 10>01=%0d 10>11=%0d 11>10=%0d 00>00=%0d 11>11=%0d",
             cov_bht_trans[0][1], cov_bht_trans[1][0], cov_bht_trans[1][2], cov_bht_trans[2][1],
             cov_bht_trans[2][3], cov_bht_trans[3][2], cov_bht_trans[0][0], cov_bht_trans[3][3]);
    $display("COVERAGE_BTB hit=%0d miss=%0d  PRED correct=%0d wrong=%0d",
             cov_btb_hit, cov_btb_miss, cov_pred_correct, cov_pred_wrong);
  end
`endif

endmodule : core_top
