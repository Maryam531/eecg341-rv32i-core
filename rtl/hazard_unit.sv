module hazard_unit import rv32i_pkg::*; (
    input  logic [4:0] id_rs1_addr,
    input  logic [4:0] id_rs2_addr,

    input  logic [4:0] idex_rs1_addr,
    input  logic [4:0] idex_rs2_addr,
    input  logic [4:0] idex_rd_addr,
    input  logic       idex_mem_read,
    input  opa_sel_e   idex_opa_sel,
    input  opb_sel_e   idex_opb_sel,
    input  logic       idex_mem_write,

    input  logic [4:0] exmem_rd_addr,
    input  logic       exmem_reg_write,

    input  logic [4:0] memwb_rd_addr,
    input  logic       memwb_reg_write,

    output logic [1:0] fwd_a_sel,
    output logic [1:0] fwd_b_sel,
    output logic       stall_if,
    output logic       stall_id,
    output logic       bubble_ex
);

  // uses_rs1: true for every opcode except LUI/AUIPC (opa_sel = PC), since
  // opa_sel defaults to OP_A_RS1 for R-type/I-type/loads/stores/JALR/branches.
  // uses_rs2: true for R-type and branches (opb_sel = RS2), and for stores,
  // which read rs2 as store data even though opb_sel = IMM for the address.
  logic uses_rs1, uses_rs2;
  assign uses_rs1 = (idex_opa_sel == OP_A_RS1);
  assign uses_rs2 = (idex_opb_sel == OP_B_RS2) || idex_mem_write;

  // Forwarding A: EX/MEM (01) has priority over MEM/WB (10)
  always_comb begin
    if (uses_rs1 && exmem_reg_write && (exmem_rd_addr != 5'd0) && (exmem_rd_addr == idex_rs1_addr))
      fwd_a_sel = 2'b01;
    else if (uses_rs1 && memwb_reg_write && (memwb_rd_addr != 5'd0) && (memwb_rd_addr == idex_rs1_addr))
      fwd_a_sel = 2'b10;
    else
      fwd_a_sel = 2'b00;
  end

  // Forwarding B
  always_comb begin
    if (uses_rs2 && exmem_reg_write && (exmem_rd_addr != 5'd0) && (exmem_rd_addr == idex_rs2_addr))
      fwd_b_sel = 2'b01;
    else if (uses_rs2 && memwb_reg_write && (memwb_rd_addr != 5'd0) && (memwb_rd_addr == idex_rs2_addr))
      fwd_b_sel = 2'b10;
    else
      fwd_b_sel = 2'b00;
  end

  // Load-use hazard
  logic load_use;
  assign load_use = idex_mem_read && (idex_rd_addr != 5'd0) &&
                    ((idex_rd_addr == id_rs1_addr) || (idex_rd_addr == id_rs2_addr));

  assign stall_if  = load_use;
  assign stall_id  = load_use;
  assign bubble_ex = load_use;

endmodule : hazard_unit
