//      // verilator_coverage annotation
        // ============================================================
        // branch_predictor.sv — 2-bit saturating BHT + direct-mapped BTB
        // Index = PC[IDX_W+1:2]. BTB stores tag + target + valid.
        // STATIC=1 forces always-not-taken (for CPI comparison).
        // ============================================================
        module branch_predictor #(
            parameter int ENTRIES = 64,
            parameter bit STATIC  = 1'b0
        ) (
 042066     input  logic        clk,
 000324     input  logic        rst_n,
        
            // Fetch-stage prediction query
~014059     input  logic [31:0] fetch_pc,
 001532     output logic        pred_taken,
~014359     output logic [31:0] pred_target,
        
            // Execute-stage resolution update
 003000     input  logic        update_en,
~012149     input  logic [31:0] update_pc,
 001946     input  logic        update_taken,
 008793     input  logic [31:0] update_target
        );
        
          localparam int IDX_W = $clog2(ENTRIES);
          localparam int TAG_W = 32 - IDX_W - 2;
        
~000414   logic [1:0]         bht [ENTRIES];
~000021   logic               btb_valid  [ENTRIES];
          logic [TAG_W-1:0]   btb_tag    [ENTRIES];
          logic [31:0]        btb_target [ENTRIES];
        
 014059   logic [IDX_W-1:0] f_idx, u_idx;
~000495   logic [TAG_W-1:0] f_tag, u_tag;
        
          assign f_idx = fetch_pc[IDX_W+1:2];
          assign f_tag = fetch_pc[31:IDX_W+2];
          assign u_idx = update_pc[IDX_W+1:2];
          assign u_tag = update_pc[31:IDX_W+2];
        
 001958   logic btb_hit;
          assign btb_hit = btb_valid[f_idx] && (btb_tag[f_idx] == f_tag);
        
          // Predict taken only on BTB hit and BHT says taken (MSB set)
          assign pred_taken  = !STATIC && btb_hit && bht[f_idx][1];
          assign pred_target = pred_taken ? btb_target[f_idx] : (fetch_pc + 32'd4);
        
 021195   always_ff @(posedge clk or negedge rst_n) begin
 000324     if (!rst_n) begin
 020736       for (int i = 0; i < ENTRIES; i++) begin
 020736         bht[i]        <= 2'b01;   // weakly not-taken
 020736         btb_valid[i]  <= 1'b0;
 020736         btb_tag[i]    <= '0;
 020736         btb_target[i] <= 32'd0;
              end
 019317     end else if (update_en) begin
              // 2-bit saturating counter
 000925       if (update_taken) begin
 000465         if (bht[u_idx] != 2'b11) bht[u_idx] <= bht[u_idx] + 2'd1;
 000629       end else begin
 000485         if (bht[u_idx] != 2'b00) bht[u_idx] <= bht[u_idx] - 2'd1;
              end
              // Allocate/refresh BTB entry on taken branches
 000925       if (update_taken) begin
 000925         btb_valid[u_idx]  <= 1'b1;
 000925         btb_tag[u_idx]    <= u_tag;
 000925         btb_target[u_idx] <= update_target;
              end
            end
          end
        
        endmodule : branch_predictor
        
