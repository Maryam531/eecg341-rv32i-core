//      // verilator_coverage annotation
        // ============================================================
        // wb_stage.sv — Writeback data mux.
        // ============================================================
        module wb_stage import rv32i_pkg::*; (
~006772     input  ctrl_t       ctrl,
 005216     input  logic [31:0] alu_result,
 000192     input  logic [31:0] mem_rdata,
~011955     input  logic [31:0] pc_plus4,
 004738     output logic [31:0] wb_data
        );
        
 021519   always_comb begin
 021519     unique case (ctrl.wb_sel)
 000970       WB_MEM:  wb_data = mem_rdata;
 000060       WB_PC4:  wb_data = pc_plus4;
 020489       default: wb_data = alu_result;
            endcase
          end
        
        endmodule : wb_stage
        
