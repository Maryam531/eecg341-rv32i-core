//      // verilator_coverage annotation
        // ============================================================
        // alu.sv — Combinational 32-bit RV32I ALU
        // ============================================================
        module alu import rv32i_pkg::*; (
 003498     input  alu_op_e     op,
 002978     input  logic [31:0] a,
 005236     input  logic [31:0] b,
 005000     output logic [31:0] result
        );
        
 021519   always_comb begin
 021519     unique case (op)
 017108       ALU_ADD:    result = a + b;
 000176       ALU_SUB:    result = a - b;
 000442       ALU_AND:    result = a & b;
 000349       ALU_OR:     result = a | b;
 000399       ALU_XOR:    result = a ^ b;
 000246       ALU_SLL:    result = a << b[4:0];
 000297       ALU_SRL:    result = a >> b[4:0];
 000279       ALU_SRA:    result = 32'($signed(a) >>> b[4:0]);
 000303       ALU_SLT:    result = {31'd0, ($signed(a) < $signed(b))};
 000297       ALU_SLTU:   result = {31'd0, (a < b)};
 001623       ALU_LUI:    result = b;
%000000       ALU_COPY_B: result = b;
%000000       default:    result = 32'd0;
            endcase
          end
        
        endmodule : alu
        
