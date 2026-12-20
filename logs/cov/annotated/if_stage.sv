//      // verilator_coverage annotation
        // ============================================================
        // if_stage.sv — Program counter + instruction fetch + prediction.
        // ============================================================
        module if_stage (
 042066     input  logic        clk,
 000324     input  logic        rst_n,
 002348     input  logic        stall,          // Hold PC (from hazard_unit)
 001754     input  logic        pc_sel_jump,    // 1 = redirect PC (from EX)
~012413     input  logic [31:0] pc_jump_target,
 001532     input  logic        pred_taken,     // Prediction for pc_q (from predictor)
~014359     input  logic [31:0] pred_target,
~014059     output logic [31:0] pc_out,
 008083     output logic [31:0] instr_out
        );
        
~014527   logic [31:0] pc_q, pc_d;
 008083   logic [31:0] instr;
        
          imem #(.DEPTH(4096)) imem_inst (
              .addr (pc_q),
              .rdata(instr)
          );
        
 042714   always_comb begin
 001754     if (pc_sel_jump)     pc_d = pc_jump_target;
 039476     else if (pred_taken) pc_d = pred_target;
 039476     else                 pc_d = pc_q + 32'd4;
          end
        
 021195   always_ff @(posedge clk or negedge rst_n) begin
 000324     if (!rst_n)           pc_q <= 32'd0;
 000877     else if (pc_sel_jump) pc_q <= pc_jump_target; // Redirect overrides stall
 014268     else if (!stall)      pc_q <= pc_d;
          end
        
          assign pc_out    = pc_q;
          assign instr_out = instr;
        
        endmodule : if_stage
        
