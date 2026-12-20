//      // verilator_coverage annotation
        // ============================================================
        // cache.sv — Blocking, write-through, write-allocate data cache.
        // Supports direct-mapped (ASSOC=1) or 2-way set-associative mode.
        // A miss fills every 32-bit word in the selected cache line.
        // ============================================================
        module cache #(
            parameter int NUM_SETS   = 16,
            parameter int BLOCK_SIZE = 16, // bytes per cache line
            parameter int ASSOC      = 1   // 1 = direct-mapped, 2 = 2-way
        ) (
 027732     input  logic        clk,
 000212     input  logic        rst_n,
        
            // CPU-side request. Keep req_valid and all request fields stable
            // until resp_ready is asserted.
 001532     input  logic        req_valid,
 000700     input  logic        req_we,
~000436     input  logic [31:0] req_addr,
 001862     input  logic [31:0] req_wdata,
 000760     input  logic [1:0]  req_size,
 000340     input  logic        req_unsigned,
~000116     output logic [31:0] resp_rdata,
 001774     output logic        resp_ready,
        
            // Backing memory interface. One 32-bit beat is transferred per
            // cycle while mem_req_valid && mem_resp_ready.
 001550     output logic        mem_req_valid,
 000750     output logic        mem_req_we,
~002992     output logic [31:0] mem_req_addr,
 000292     output logic [31:0] mem_req_wdata,
 000622     output logic [1:0]  mem_req_size,
~000062     input  logic [31:0] mem_resp_rdata,
 000212     input  logic        mem_resp_ready,
        
~000266     output logic [31:0] hit_count,
~000732     output logic [31:0] miss_count
        );
        
          localparam int OFFSET_BITS   = $clog2(BLOCK_SIZE);
          localparam int SET_BITS      = $clog2(NUM_SETS);
          localparam int TAG_BITS      = 32 - OFFSET_BITS - SET_BITS;
          localparam int WORDS_PER_LINE = BLOCK_SIZE / 4;
        
          typedef enum logic [1:0] {C_IDLE, C_FILL, C_WRITE_THROUGH} cache_state_e;
 001464   cache_state_e state_q;
        
~000090   logic                    valid_array [0:NUM_SETS-1][0:ASSOC-1];
          logic [TAG_BITS-1:0]      tag_array   [0:NUM_SETS-1][0:ASSOC-1];
          logic [31:0]              data_array  [0:NUM_SETS-1][0:ASSOC-1][0:WORDS_PER_LINE-1];
          integer                   replacement_way [0:NUM_SETS-1];
        
~000344   logic [31:0] req_addr_q;
 000218   logic [31:0] req_wdata_q;
 000488   logic [1:0]  req_size_q;
 000354   logic        req_we_q;
 000328   logic [SET_BITS-1:0] req_set_q;
~000344   logic [TAG_BITS-1:0] req_tag_q;
~000344   logic [31:0] line_base_q;
          integer req_way_q;
          integer fill_word_q;
 000230   logic req_unsigned_q;
        
 000368   logic [SET_BITS-1:0] req_set_comb;
~000370   logic [TAG_BITS-1:0] req_tag_comb;
          integer req_word_comb;
          integer hit_way_comb;
          integer victim_way_comb;
 001176   logic hit_comb;
        
 000388   function automatic logic [31:0] merge_store_word(
              input logic [31:0] old_word,
              input logic [31:0] new_data,
              input logic [1:0]  size,
              input logic [1:0]  byte_offset
          );
            logic [31:0] result;
 000388     begin
 000388       result = old_word;
 000388       unique case (size)
 000098         2'b00: begin
 000098           unique case (byte_offset)
 000042             2'd0: result[7:0]   = new_data[7:0];
~000016             2'd1: result[15:8]  = new_data[7:0];
~000016             2'd2: result[23:16] = new_data[7:0];
 000024             default: result[31:24] = new_data[7:0];
                  endcase
                end
 000108         2'b01: begin
 000062           if (byte_offset[1]) result[31:16] = new_data[15:0];
 000046           else                result[15:0]  = new_data[15:0];
                end
 000182         default: result = new_data;
              endcase
 000388       merge_store_word = result;
            end
          endfunction
        
 000610   function automatic logic [31:0] extract_load_data(
              input logic [31:0] word,
              input logic [1:0]  size,
              input logic        is_unsigned,
              input logic [1:0]  byte_offset
          );
            logic [31:0] shifted;
 000610     begin
 000610       shifted = word >> (8 * byte_offset);
 000610       unique case (size)
 000192         2'b00: extract_load_data = is_unsigned ? {24'd0, shifted[7:0]}
 000192                                                 : {{24{shifted[7]}}, shifted[7:0]};
 000162         2'b01: extract_load_data = is_unsigned ? {16'd0, shifted[15:0]}
 000162                                                 : {{16{shifted[15]}}, shifted[15:0]};
 000256         default: extract_load_data = word;
              endcase
            end
          endfunction
        
          // The current ISA subset supports LB/LBU/LH/LHU/LW and SB/SH/SW.
        
 014184   always_comb begin
 014184     req_set_comb  = req_addr[OFFSET_BITS + SET_BITS - 1:OFFSET_BITS];
 014184     req_tag_comb  = req_addr[31:OFFSET_BITS + SET_BITS];
 014184     req_word_comb = int'((req_addr >> 2) & (WORDS_PER_LINE-1));
        
 014184     hit_comb      = 1'b0;
 014184     hit_way_comb  = -1;
 014184     for (int w = 0; w < ASSOC; w++) begin
 011959       if (valid_array[req_set_comb][w] &&
 004312           tag_array[req_set_comb][w] == req_tag_comb) begin
 004312         hit_comb     = 1'b1;
 004312         hit_way_comb = w;
              end
            end
        
 014184     victim_way_comb = replacement_way[req_set_comb];
 014184     for (int w = ASSOC-1; w >= 0; w--) begin
 011244       if (!valid_array[req_set_comb][w]) victim_way_comb = w;
            end
          end
        
 014184   always_comb begin
 014184     mem_req_valid = 1'b0;
 014184     mem_req_we    = 1'b0;
 014184     mem_req_addr  = 32'd0;
 014184     mem_req_wdata = 32'd0;
 014184     mem_req_size  = 2'b10;
        
 002928     if (state_q == C_FILL) begin
 002928       mem_req_valid = 1'b1;
 002928       mem_req_we    = 1'b0;
 002928       mem_req_addr  = line_base_q + (fill_word_q * 4);
 002928       mem_req_size  = 2'b10;
 000326     end else if (state_q == C_WRITE_THROUGH) begin
 000326       mem_req_valid = 1'b1;
 000326       mem_req_we    = 1'b1;
 000326       mem_req_addr  = req_addr_q;
 000326       mem_req_wdata = req_wdata_q;
 000326       mem_req_size  = req_size_q;
 010868     end else if ((state_q == C_IDLE) && req_valid && hit_comb && req_we) begin
 000062       mem_req_valid = 1'b1;
 000062       mem_req_we    = 1'b1;
 000062       mem_req_addr  = req_addr;
 000062       mem_req_wdata = req_wdata;
 000062       mem_req_size  = req_size;
            end
          end
        
 014184   always_comb begin
 014184     resp_ready = 1'b0;
 014184     resp_rdata = 32'd0;
        
 002928     if (state_q == C_FILL) begin
              // Answer a load on the LAST fill beat (no separate response cycle).
              // The requested word is either the beat arriving now or one already stored.
 002522       if (!req_we_q && fill_word_q == WORDS_PER_LINE-1 && mem_resp_ready) begin
 000406         resp_ready = 1'b1;
 000406         resp_rdata = extract_load_data(
 000406             (int'((req_addr_q >> 2) & (WORDS_PER_LINE-1)) == fill_word_q)
 000406               ? mem_resp_rdata
 000406               : data_array[req_set_q][req_way_q][int'((req_addr_q >> 2) & (WORDS_PER_LINE-1))],
 000406             req_size_q, req_unsigned_q, req_addr_q[1:0]);
              end
 000326     end else if (state_q == C_WRITE_THROUGH) begin
              // A store miss is complete as soon as the write-through beat is accepted.
 000326       resp_ready = mem_resp_ready;
 010664     end else if ((state_q == C_IDLE) && req_valid && hit_comb) begin
 000204       if (!req_we) begin
 000204         resp_rdata = extract_load_data(
 000204             data_array[req_set_comb][hit_way_comb][req_word_comb],
 000204             req_size, req_unsigned, req_addr[1:0]);
              end
 000266       resp_ready = !req_we || mem_resp_ready;
            end
          end
        
        
 013972   always_ff @(posedge clk or negedge rst_n) begin
 013760     if (!rst_n) begin
 000212       state_q       <= C_IDLE;
 000212       req_addr_q    <= 32'd0;
 000212       req_wdata_q   <= 32'd0;
 000212       req_size_q    <= 2'b10;
 000212       req_we_q      <= 1'b0;
 000212       req_unsigned_q <= 1'b0;
 000212       req_set_q     <= '0;
 000212       req_tag_q     <= '0;
 000212       line_base_q   <= 32'd0;
 000212       req_way_q     <= 0;
 000212       fill_word_q   <= 0;
 000212       hit_count     <= 32'd0;
 000212       miss_count    <= 32'd0;
 003392       for (int s = 0; s < NUM_SETS; s++) begin
 003392         replacement_way[s] <= 0;
 003392         for (int w = 0; w < ASSOC; w++) begin
 003392           valid_array[s][w] <= 1'b0;
 003392           tag_array[s][w]   <= '0;
 013568           for (int b = 0; b < WORDS_PER_LINE; b++)
 013568             data_array[s][w][b] <= 32'd0;
                end
              end
 013760     end else begin
 013760       unique case (state_q)
 010506         C_IDLE: begin
 009508           if (req_valid) begin
 000732             if (hit_comb) begin
~000266               if (!req_we || mem_resp_ready) begin
 000266                 hit_count <= hit_count + 32'd1;
~000266                 if (ASSOC > 1)
~000141                   replacement_way[req_set_comb] <= (hit_way_comb == 0) ? 1 : 0;
                        else
~000266                   replacement_way[req_set_comb] <= 0;
 000204                 if (req_we) begin
 000062                   data_array[req_set_comb][hit_way_comb][req_word_comb] <=
 000062                       merge_store_word(data_array[req_set_comb][hit_way_comb][req_word_comb],
 000062                                        req_wdata, req_size, req_addr[1:0]);
                        end
                      end
 000732             end else begin
 000732               miss_count  <= miss_count + 32'd1;
 000732               req_addr_q  <= req_addr;
 000732               req_wdata_q <= req_wdata;
 000732               req_size_q  <= req_size;
 000732               req_we_q    <= req_we;
 000732               req_unsigned_q <= req_unsigned;
 000732               req_set_q   <= req_set_comb;
 000732               req_tag_q   <= req_tag_comb;
 000732               req_way_q   <= victim_way_comb;
 000732               line_base_q <= {req_addr[31:OFFSET_BITS], {OFFSET_BITS{1'b0}}};
 000732               fill_word_q <= 0;
 000732               state_q     <= C_FILL;
                    end
                  end
                end
        
 002928         C_FILL: begin
~002928           if (mem_req_valid && mem_resp_ready) begin
 002928             data_array[req_set_q][req_way_q][fill_word_q] <= mem_resp_rdata;
 002196             if (fill_word_q == WORDS_PER_LINE-1) begin
 000732               valid_array[req_set_q][req_way_q] <= 1'b1;
 000732               tag_array[req_set_q][req_way_q]   <= req_tag_q;
~000732               if (ASSOC > 1) replacement_way[req_set_q] <= (req_way_q == 0) ? 1 : 0;
 000406               if (req_we_q) state_q <= C_WRITE_THROUGH;
 000406               else          state_q <= C_IDLE;   // load answered this cycle
 002196             end else begin
 002196               fill_word_q <= fill_word_q + 1;
                    end
                  end
                end
        
 000326         C_WRITE_THROUGH: begin
~000326           if (mem_req_valid && mem_resp_ready) begin
 000326             data_array[req_set_q][req_way_q][int'((req_addr_q >> 2) & (WORDS_PER_LINE-1))] <=
 000326                 merge_store_word(
 000326                     data_array[req_set_q][req_way_q][int'((req_addr_q >> 2) & (WORDS_PER_LINE-1))],
 000326                     req_wdata_q, req_size_q, req_addr_q[1:0]);
 000326             state_q <= C_IDLE;
                  end
                end
        
%000000         default: state_q <= C_IDLE;
              endcase
            end
          end
        
          // ================= Member 3: assertions & coverage =================
        `ifndef SYNTHESIS
~000732   logic [31:0] prev_hit_q, prev_miss_q;
          int cov_read_hit, cov_write_hit, cov_read_miss, cov_write_miss;
          int cov_replacement, cov_fill_lines, cov_way1_hit;
%000000   logic same_tag_dup;
        
 007063   always_comb begin
 007063     same_tag_dup = 1'b0;
 113008     for (int s = 0; s < NUM_SETS; s++)
 226016       for (int a = 0; a < ASSOC; a++)
~226016         for (int b = a + 1; b < ASSOC; b++)
~113008           if (valid_array[s][a] && valid_array[s][b] && tag_array[s][a] == tag_array[s][b])
%000000             same_tag_dup = 1'b1;
          end
        
 013972   always_ff @(posedge clk or negedge rst_n) begin
 000212     if (!rst_n) begin
 000212       prev_hit_q <= 32'd0; prev_miss_q <= 32'd0;
 000212       cov_read_hit <= 0; cov_write_hit <= 0; cov_read_miss <= 0; cov_write_miss <= 0;
 000212       cov_replacement <= 0; cov_fill_lines <= 0; cov_way1_hit <= 0;
            end else begin
              prev_hit_q <= hit_count; prev_miss_q <= miss_count;
        
              // C1: each request is counted exactly once, either as a hit or as a miss.
              assert ((hit_count - prev_hit_q) + (miss_count - prev_miss_q) <= 32'd1)
                else $error("C1: more than one hit/miss counted in a cycle");
              // C2: the response handshake only occurs for a live request.
              assert (!resp_ready || req_valid)
                else $error("C2: resp_ready without req_valid");
              // C3: the cache never answers a request in the same cycle it detects a miss.
              assert (!(state_q == C_IDLE && req_valid && !hit_comb) || !resp_ready)
                else $error("C3: response given on a miss");
              // C4: a fill beat stays inside the selected line and uses read accesses.
              assert (state_q != C_FILL ||
                      (fill_word_q < WORDS_PER_LINE && !mem_req_we &&
                       mem_req_addr[31:OFFSET_BITS] == line_base_q[31:OFFSET_BITS]))
                else $error("C4: fill beat outside the missing line");
              // C5: write-through - every store drives a backing write; loads never do.
              assert (!(mem_req_valid && mem_req_we) || req_we || req_we_q)
                else $error("C5: backing write issued for a load");
              assert (!(state_q == C_WRITE_THROUGH) || (mem_req_valid && mem_req_we))
                else $error("C5: write-through state without backing write");
              // C6: no duplicate tags in a set, and the hit way is valid and in range.
              assert (!same_tag_dup)
                else $error("C6: duplicate tag in a set");
              assert (!(state_q == C_IDLE && req_valid && hit_comb) ||
                      (hit_way_comb >= 0 && hit_way_comb < ASSOC))
                else $error("C6: hit way out of range");
        
              // ---- coverage ----
              if (state_q == C_IDLE && req_valid && hit_comb && (!req_we || mem_resp_ready)) begin
                if (req_we) cov_write_hit <= cov_write_hit + 1; else cov_read_hit <= cov_read_hit + 1;
                if (hit_way_comb == 1) cov_way1_hit <= cov_way1_hit + 1;
              end
              if (state_q == C_IDLE && req_valid && !hit_comb) begin
                if (req_we) cov_write_miss <= cov_write_miss + 1; else cov_read_miss <= cov_read_miss + 1;
                // replacement = the victim way currently holds a valid line
                if (valid_array[req_set_comb][victim_way_comb]) cov_replacement <= cov_replacement + 1;
              end
              if (state_q == C_FILL && mem_req_valid && mem_resp_ready &&
                  fill_word_q == WORDS_PER_LINE-1) cov_fill_lines <= cov_fill_lines + 1;
            end
          end
        
 000212   final begin
 000212     $display("COVERAGE_CACHE read_hit=%0d write_hit=%0d read_miss=%0d write_miss=%0d replacements=%0d line_fills=%0d way1_hits=%0d",
 000212              cov_read_hit, cov_write_hit, cov_read_miss, cov_write_miss,
 000212              cov_replacement, cov_fill_lines, cov_way1_hit);
          end
        
 001464   logic [3:0] fill_done_hist_q;   // a line fill finished 1..4 cycles ago
 013972   always_ff @(posedge clk or negedge rst_n)
 013760     if (!rst_n) fill_done_hist_q <= '0;
 013760     else fill_done_hist_q <= {fill_done_hist_q[2:0],
 013760                               state_q == C_FILL && fill_word_q == WORDS_PER_LINE-1};
        
          // ---- SystemVerilog cover points (counted by Verilator --coverage) ----
 000204   c_read_hit:        cover property (@(posedge clk) disable iff (!rst_n)
 000204                        state_q == C_IDLE && req_valid && hit_comb && !req_we && resp_ready);
 000062   c_write_hit:       cover property (@(posedge clk) disable iff (!rst_n)
 000062                        state_q == C_IDLE && req_valid && hit_comb && req_we && resp_ready);
 000406   c_read_miss:       cover property (@(posedge clk) disable iff (!rst_n)
 000406                        state_q == C_IDLE && req_valid && !hit_comb && !req_we);
 000326   c_write_miss:      cover property (@(posedge clk) disable iff (!rst_n)
 000326                        state_q == C_IDLE && req_valid && !hit_comb && req_we);
 000156   c_replacement:     cover property (@(posedge clk) disable iff (!rst_n)
 000156                        state_q == C_IDLE && req_valid && !hit_comb && valid_array[req_set_comb][victim_way_comb]);
 000406   c_fill_done_load:  cover property (@(posedge clk) disable iff (!rst_n)
 000406                        state_q == C_FILL && fill_word_q == WORDS_PER_LINE-1 && !req_we_q && resp_ready);
 000326   c_fill_done_store: cover property (@(posedge clk) disable iff (!rst_n)
 000326                        state_q == C_FILL && fill_word_q == WORDS_PER_LINE-1 && req_we_q);
 000326   c_write_through:   cover property (@(posedge clk) disable iff (!rst_n)
 000326                        state_q == C_WRITE_THROUGH && resp_ready);
 000080   c_miss_then_hit:   cover property (@(posedge clk) disable iff (!rst_n)
 000080                        (|fill_done_hist_q) && state_q == C_IDLE && req_valid && hit_comb && resp_ready);
%000005   c_way1_hit:        cover property (@(posedge clk) disable iff (!rst_n)
%000005                        ASSOC > 1 && state_q == C_IDLE && req_valid && hit_comb && hit_way_comb == 1);
 000058   c_subword_load:    cover property (@(posedge clk) disable iff (!rst_n)
 000058                        state_q == C_IDLE && req_valid && hit_comb && !req_we && req_size != 2'b10);
 000028   c_subword_store:   cover property (@(posedge clk) disable iff (!rst_n)
 000028                        state_q == C_IDLE && req_valid && hit_comb && req_we && req_size != 2'b10);
        `endif
        
 000212   initial begin
 000212     if ((NUM_SETS < 2) || ((NUM_SETS & (NUM_SETS-1)) != 0))
              $fatal(1, "NUM_SETS must be a power of two and at least two");
 000212     if ((BLOCK_SIZE < 4) || ((BLOCK_SIZE & (BLOCK_SIZE-1)) != 0) ||
                ((BLOCK_SIZE % 4) != 0))
              $fatal(1, "BLOCK_SIZE must be a power of two >= 4 and divisible by 4");
 000212     if ((ASSOC != 1) && (ASSOC != 2))
              $fatal(1, "ASSOC must be 1 or 2");
 000212     if ((OFFSET_BITS + SET_BITS) >= 32)
              $fatal(1, "Cache geometry leaves no tag bits");
          end
        
        endmodule : cache
        
