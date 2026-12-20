//      // verilator_coverage annotation
        // ============================================================
        // dmem.sv — Byte-addressed, little-endian data memory.
        // size: 00 = byte, 01 = half, 10 = word.
        // Phase 3 places a data cache / TLB in front of this.
        // ============================================================
        module dmem #(
            parameter int BYTES = 16384
        ) (
 041540     input  logic        clk,
~004456     input  logic [31:0] addr,
~000438     input  logic [31:0] wdata,
 001126     input  logic        we,
~000934     input  logic [1:0]  size,
~000318     input  logic        is_unsigned,
~000081     output logic [31:0] rdata
        );
        
          localparam int ADDR_W = $clog2(BYTES);
        
          logic [7:0] mem [0:BYTES-1];
        
~000318   initial begin
~5210112     for (int i = 0; i < BYTES; i++) begin
 5210112       mem[i] = 8'd0;
            end
          end
        
          /* verilator lint_off UNUSEDSIGNAL */
~004456   logic [31:0] addr_unused;
          assign addr_unused = addr;
          /* verilator lint_on UNUSEDSIGNAL */
        
~004468   logic [ADDR_W-1:0] b0, b1, b2, b3;
          assign b0 = addr[ADDR_W-1:0];
          assign b1 = b0 + ADDR_W'(1);
          assign b2 = b0 + ADDR_W'(2);
          assign b3 = b0 + ADDR_W'(3);
        
~000081   logic [31:0] raw_word;
          assign raw_word = {mem[b3], mem[b2], mem[b1], mem[b0]};
        
 021247   always_comb begin
 021247     unique case (size)
 000210       2'b00:   rdata = is_unsigned ? {24'd0, raw_word[7:0]}
 000210                                    : {{24{raw_word[7]}},  raw_word[7:0]};
~000162       2'b01:   rdata = is_unsigned ? {16'd0, raw_word[15:0]}
~000162                                    : {{16{raw_word[15]}}, raw_word[15:0]};
 020938       default: rdata = raw_word;
            endcase
          end
        
 020929   always_ff @(posedge clk) begin
~020347     if (we) begin
~000582       unique case (size)
~000147         2'b00: begin
~000147           mem[b0] <= wdata[7:0];
                end
~000162         2'b01: begin
~000162           mem[b0] <= wdata[7:0];
~000162           mem[b1] <= wdata[15:8];
                end
~000273         default: begin
~000273           mem[b0] <= wdata[7:0];
~000273           mem[b1] <= wdata[15:8];
~000273           mem[b2] <= wdata[23:16];
~000273           mem[b3] <= wdata[31:24];
                end
              endcase
            end
          end
        
        endmodule : dmem
        
