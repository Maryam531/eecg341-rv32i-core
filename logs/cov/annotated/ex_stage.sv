//      // verilator_coverage annotation
        // ============================================================
        // ex_stage.sv — ALU, forwarding muxes, JAL/JALR target
        // resolution, and conditional branch resolution.
        //
        // fwd_a_sel / fwd_b_sel encodings (from hazard_unit.sv):
        //   2'b00 = no forwarding (use ID/EX register value)
        //   2'b01 = forward from EX/MEM stage
        //   2'b10 = forward from MEM/WB stage
        // ============================================================
        module ex_stage import rv32i_pkg::*; (
 005363     input  ctrl_t       ctrl,
~012149     input  logic [31:0] pc,
 002498     input  logic [31:0] rs1_data,
 002716     input  logic [31:0] rs2_data,
 005022     input  logic [31:0] imm,
 003624     input  logic [1:0]  fwd_a_sel,
 001218     input  logic [1:0]  fwd_b_sel,
 004907     input  logic [31:0] fwd_exmem_data,
 004738     input  logic [31:0] fwd_memwb_data,
 005000     output logic [31:0] alu_result,
 002952     output logic [31:0] store_data,
~005306     output logic [31:0] jump_target,
 000174     output logic        jump_taken,
 001946     output logic        branch_taken,
 008793     output logic [31:0] branch_target
        );
        
 002990   logic [31:0] rs1_fwd, rs2_fwd;
 005236   logic [31:0] op_a, op_b;
        
 021519   always_comb begin
 021519     unique case (fwd_a_sel)
 001839       2'b01:   rs1_fwd = fwd_exmem_data;
 000473       2'b10:   rs1_fwd = fwd_memwb_data;
 019207       default: rs1_fwd = rs1_data;
            endcase
 021519     unique case (fwd_b_sel)
 000619       2'b01:   rs2_fwd = fwd_exmem_data;
 000379       2'b10:   rs2_fwd = fwd_memwb_data;
 020521       default: rs2_fwd = rs2_data;
            endcase
          end
        
          assign store_data = rs2_fwd;
        
 000324   always_comb begin
 000324     op_a = (ctrl.opa_sel == OP_A_PC)  ? pc  : rs1_fwd;
 000324     op_b = (ctrl.opb_sel == OP_B_IMM) ? imm : rs2_fwd;
          end
        
          alu alu_inst (
              .op    (ctrl.alu_op),
              .a     (op_a),
              .b     (op_b),
              .result(alu_result)
          );
        
          // JAL target  = PC + imm
          // JALR target = (rs1 + imm) & ~1
          // Branches have opa_sel == OP_A_RS1 too, so JALR must be
          // distinguished by is_jump (branches use branch_target below).
 021519   always_comb begin
 021519     jump_taken = ctrl.is_jump;
 021227     if (ctrl.opa_sel == OP_A_RS1) jump_target = (rs1_fwd + imm) & ~32'd1;
 000292     else                          jump_target = pc + imm;
          end
        
          // Conditional branch resolution
 006042   logic br_eq, br_lt, br_ltu;
          assign br_eq  = (rs1_fwd == rs2_fwd);
          assign br_lt  = ($signed(rs1_fwd) < $signed(rs2_fwd));
          assign br_ltu = (rs1_fwd < rs2_fwd);
        
 021519   always_comb begin
 021519     branch_taken = 1'b0;
 019461     if (ctrl.is_branch) begin
 002058       unique case (ctrl.branch_funct3)
 000531         3'b000:  branch_taken = br_eq;     // BEQ
 000855         3'b001:  branch_taken = ~br_eq;    // BNE
 000225         3'b100:  branch_taken = br_lt;     // BLT
 000177         3'b101:  branch_taken = ~br_lt;    // BGE
 000126         3'b110:  branch_taken = br_ltu;    // BLTU
 000144         3'b111:  branch_taken = ~br_ltu;   // BGEU
%000000         default: branch_taken = 1'b0;
              endcase
            end
          end
        
          assign branch_target = pc + imm;
        
        endmodule : ex_stage
        
