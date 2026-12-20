//      // verilator_coverage annotation
        // ============================================================
        // id_stage.sv — Decode + immediate generation + regfile read.
        //
        // Phase 1 subset: R-type, I-type ALU ops, loads, stores, LUI,
        // AUIPC, JAL, JALR, and EBREAK (clean testbench halt).
        // Phase 2 adds: Branches (opcode 7'b1100011), ECALL, and
        // precise exception handling for illegal/misaligned accesses.
        // ============================================================
        module id_stage import rv32i_pkg::*; (
 042066     input  logic        clk,
 007808     input  logic [31:0] instr,
 007259     input  logic [4:0]  wb_rd_addr,
 004738     input  logic [31:0] wb_rd_data,
 006154     input  logic        wb_rd_we,
 005120     output logic [4:0]  rs1_addr,
 005911     output logic [4:0]  rs2_addr,
 007394     output logic [4:0]  rd_addr,
 002738     output logic [31:0] rs1_data,
 002908     output logic [31:0] rs2_data,
 005175     output logic [31:0] imm,
 005362     output ctrl_t       ctrl
        );
        
 007808   logic [6:0] opcode;
 004674   logic [2:0] funct3;
 004552   logic [6:0] funct7;
        
          assign opcode   = instr[6:0];
          assign funct3   = instr[14:12];
          assign funct7   = instr[31:25];
          assign rs1_addr = instr[19:15];
          assign rs2_addr = instr[24:20];
          assign rd_addr  = instr[11:7];
        
          regfile regfile_inst (
              .clk     (clk),
              .rs1_addr(rs1_addr),
              .rs2_addr(rs2_addr),
              .rs1_data(rs1_data),
              .rs2_data(rs2_data),
              .rd_addr (wb_rd_addr),
              .rd_data (wb_rd_data),
              .rd_we   (wb_rd_we)
          );
        
~007394   logic [31:0] imm_i, imm_s, imm_b, imm_u, imm_j;
          assign imm_i = {{20{instr[31]}}, instr[31:20]};
          assign imm_s = {{20{instr[31]}}, instr[31:25], instr[11:7]};
          assign imm_b = {{19{instr[31]}}, instr[31], instr[7], instr[30:25], instr[11:8], 1'b0};
          assign imm_u = {instr[31:12], 12'd0};
          assign imm_j = {{11{instr[31]}}, instr[31], instr[19:12], instr[20], instr[30:21], 1'b0};
        
          /* verilator lint_off UNUSEDSIGNAL */
~007394   logic [31:0] imm_b_phase2_unused;
          assign imm_b_phase2_unused = imm_b; // Used when Phase 2 branch decode is enabled
          /* verilator lint_on UNUSEDSIGNAL */
        
 021519   always_comb begin
 021519     ctrl = '0;
 021519     imm  = 32'd0;
        
 021519     unique case (opcode)
        
 002314       7'b0110011: begin // R-type
 002314         ctrl.reg_write = 1'b1;
 002314         ctrl.opa_sel   = OP_A_RS1;
 002314         ctrl.opb_sel   = OP_B_RS2;
 002314         ctrl.wb_sel    = WB_ALU;
 002314         unique case ({funct7, funct3})
 000400           {7'b0000000, 3'b000}: ctrl.alu_op = ALU_ADD;
 000266           {7'b0100000, 3'b000}: ctrl.alu_op = ALU_SUB;
 000208           {7'b0000000, 3'b111}: ctrl.alu_op = ALU_AND;
 000202           {7'b0000000, 3'b110}: ctrl.alu_op = ALU_OR;
 000267           {7'b0000000, 3'b100}: ctrl.alu_op = ALU_XOR;
 000180           {7'b0000000, 3'b001}: ctrl.alu_op = ALU_SLL;
 000171           {7'b0000000, 3'b101}: ctrl.alu_op = ALU_SRL;
 000216           {7'b0100000, 3'b101}: ctrl.alu_op = ALU_SRA;
 000192           {7'b0000000, 3'b010}: ctrl.alu_op = ALU_SLT;
 000176           {7'b0000000, 3'b011}: ctrl.alu_op = ALU_SLTU;
 000036           default: begin
 000036             ctrl.illegal   = 1'b1;
 000036             ctrl.reg_write = 1'b0;
                  end
                endcase
              end
        
 010365       7'b0010011: begin // I-type ALU
 010365         ctrl.reg_write = 1'b1;
 010365         ctrl.opa_sel   = OP_A_RS1;
 010365         ctrl.opb_sel   = OP_B_IMM;
 010365         ctrl.wb_sel    = WB_ALU;
 010365         imm = imm_i;
 010365         unique case (funct3)
 008842           3'b000:  ctrl.alu_op = ALU_ADD;
 000267           3'b111:  ctrl.alu_op = ALU_AND;
 000170           3'b110:  ctrl.alu_op = ALU_OR;
 000222           3'b100:  ctrl.alu_op = ALU_XOR;
 000180           3'b010:  ctrl.alu_op = ALU_SLT;
 000102           3'b011:  ctrl.alu_op = ALU_SLTU;
 000147           3'b001: begin
 000120             if (funct7 == 7'b0000000) ctrl.alu_op = ALU_SLL;
 000027             else begin ctrl.illegal = 1'b1; ctrl.reg_write = 1'b0; end
                  end
 000435           3'b101: begin
 000168             if (funct7 == 7'b0000000)      ctrl.alu_op = ALU_SRL;
~000258             else if (funct7 == 7'b0100000) ctrl.alu_op = ALU_SRA;
%000009             else begin ctrl.illegal = 1'b1; ctrl.reg_write = 1'b0; end
                  end
%000000           default: begin
%000000             ctrl.illegal   = 1'b1;
%000000             ctrl.reg_write = 1'b0;
                  end
                endcase
              end
        
 002184       7'b0000011: begin // Loads
~002175         if (funct3 == 3'b000 || funct3 == 3'b001 || funct3 == 3'b010 ||
 002175             funct3 == 3'b100 || funct3 == 3'b101) begin
 002175           ctrl.reg_write    = 1'b1;
 002175           ctrl.mem_read     = 1'b1;
 002175           ctrl.opa_sel      = OP_A_RS1;
 002175           ctrl.opb_sel      = OP_B_IMM;
 002175           ctrl.alu_op       = ALU_ADD;
 002175           ctrl.wb_sel       = WB_MEM;
 002175           ctrl.mem_size     = funct3[1:0];
 002175           ctrl.mem_unsigned = funct3[2];
 002175           imm = imm_i;
%000009         end else begin
%000009           ctrl.illegal = 1'b1;
                end
              end
        
 001502       7'b0100011: begin // Stores
~001493         if (funct3 == 3'b000 || funct3 == 3'b001 || funct3 == 3'b010) begin
 001493           ctrl.mem_write = 1'b1;
 001493           ctrl.opa_sel   = OP_A_RS1;
 001493           ctrl.opb_sel   = OP_B_IMM;
 001493           ctrl.alu_op    = ALU_ADD;
 001493           ctrl.mem_size  = funct3[1:0];
 001493           imm = imm_s;
%000009         end else begin
%000009           ctrl.illegal = 1'b1;
                end
              end
        
 001472       7'b0110111: begin // LUI
 001472         ctrl.reg_write = 1'b1;
 001472         ctrl.opb_sel   = OP_B_IMM;
 001472         ctrl.alu_op    = ALU_LUI;
 001472         ctrl.wb_sel    = WB_ALU;
 001472         imm = imm_u;
              end
        
 000224       7'b0010111: begin // AUIPC
 000224         ctrl.reg_write = 1'b1;
 000224         ctrl.opa_sel   = OP_A_PC;
 000224         ctrl.opb_sel   = OP_B_IMM;
 000224         ctrl.alu_op    = ALU_ADD;
 000224         ctrl.wb_sel    = WB_ALU;
 000224         imm = imm_u;
              end
        
 000126       7'b1101111: begin // JAL
 000126         ctrl.reg_write = 1'b1;
 000126         ctrl.is_jump   = 1'b1;
 000126         ctrl.opa_sel   = OP_A_PC;
 000126         ctrl.wb_sel    = WB_PC4;
 000126         imm = imm_j;
              end
        
 000033       7'b1100111: begin // JALR (funct3 must be zero in RV32I)
~000033         if (funct3 == 3'b000) begin
 000033           ctrl.reg_write = 1'b1;
 000033           ctrl.is_jump   = 1'b1;
 000033           ctrl.opa_sel   = OP_A_RS1;
 000033           ctrl.opb_sel   = OP_B_IMM;
 000033           ctrl.alu_op    = ALU_ADD;
 000033           ctrl.wb_sel    = WB_PC4;
 000033           imm = imm_i;
%000000         end else begin
%000000           ctrl.illegal = 1'b1;
                end
              end
        
 000623       7'b1110011: begin // SYSTEM (EBREAK = halt; ECALL arrives in Phase 2)
 000507         if (instr == 32'h0010_0073) begin
 000507           ctrl.is_ebreak = 1'b1;
~000116         end else if (instr == 32'h0000_0073) begin
                  // Phase 2: set ctrl.is_ecall = 1'b1 and wire exception redirect
 000116           ctrl.is_ecall  = 1'b1;
%000000         end else begin
%000000           ctrl.illegal   = 1'b1;
                end
              end
        
 002325       7'b1100011: begin // Branches: BEQ/BNE/BLT/BGE/BLTU/BGEU
~002325         if (funct3 == 3'b000 || funct3 == 3'b001 || funct3 == 3'b100 ||
 002325             funct3 == 3'b101 || funct3 == 3'b110 || funct3 == 3'b111) begin
 002325           ctrl.is_branch     = 1'b1;
 002325           ctrl.branch_funct3 = funct3;
 002325           ctrl.opa_sel       = OP_A_RS1;
 002325           ctrl.opb_sel       = OP_B_RS2;
 002325           imm = imm_b;
%000000         end else begin
%000000           ctrl.illegal = 1'b1;
                end
              end
        
 000351       default: begin
 000351         ctrl.illegal = 1'b1;
              end
            endcase
          end
        
        endmodule : id_stage
        
