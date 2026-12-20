//      // verilator_coverage annotation
        // ============================================================
        // tb_core.sv — Verilator 5+ self-checking testbench harness.
        //
        // Loads a .hex program into instruction memory, dumps waveforms
        // to dump.vcd, writes retirement traces to retire_log.txt, and
        // halts cleanly when EBREAK retires (or after MAX_CYCLES).
        //
        // Log format (matches sw/golden_model.py):
        //   <pc_hex> R <rd_dec> <wdata_hex>          (reg writes, rd != 0)
        //   <pc_hex> M <addr_hex> <data_hex> <size>  (stores)
        // ============================================================
        `timescale 1ns/1ps
        
        module tb_core;
        
 042066   logic clk   = 1'b0;
 000324   logic rst_n = 1'b0;
~000324   logic [31:0] trap_vector = 32'h0000_0100;
        
          core_top dut (
              .clk        (clk),
              .rst_n      (rst_n),
              .trap_vector(trap_vector)
          );
        
 042066   always #5 clk <= ~clk;
        
          integer trace_fd;
          integer trap_fd;
          string  program_hex;
          int     max_cycles;
 000324   int     cycle_count = 0;
        
%000000   initial begin
~000324     if (!$value$plusargs("PROGRAM=%s", program_hex))
%000000       program_hex = "tb/programs/sample_hazards.hex";
~000324     if (!$value$plusargs("MAX_CYCLES=%d", max_cycles))
%000000       max_cycles = 1000;
~000324     if (!$value$plusargs("TRAP_VECTOR=%h", trap_vector))
%000000       trap_vector = 32'h0000_0100;
        
%000000     $dumpfile("dump.vcd");
%000000     $dumpvars(0, tb_core);
        
%000000     $readmemh(program_hex, dut.if_stage_inst.imem_inst.mem);
        
%000000     trace_fd = $fopen("retire_log.txt", "w");
 000324     if (trace_fd == 0) begin
              $fatal(1, "ERROR: could not open retire_log.txt for writing");
            end
        
%000000     trap_fd = $fopen("trap_log.txt", "w");
 000324     if (trap_fd == 0) begin
              $fatal(1, "ERROR: could not open trap_log.txt for writing");
            end
        
%000000     rst_n = 1'b0;
~000648     repeat (2) @(posedge clk);
%000000     rst_n = 1'b1;
        
 020547     while (cycle_count < max_cycles) begin
 020547       @(posedge clk);
 020547       cycle_count++;
            end
        
%000000     $fclose(trace_fd);
%000000     $fclose(trap_fd);
%000000     $display("tb_core: reached MAX_CYCLES (%0d) on %s", max_cycles, program_hex);
%000000     $finish;
          end
        
~012279   logic [31:0] retire_pc;
          assign retire_pc = dut.memwb_pc4_q - 32'd4;
        
 021195   always_ff @(posedge clk or negedge rst_n) begin
 020871     if (!rst_n) begin
              // Held in reset: no trace logging
 020871     end else begin
              // Trap log: "<faulting pc> <cause>", compared with the golden model.
 020616       if (dut.trap_taken && !(dut.memwb_valid_q && dut.memwb_ctrl_q.is_ebreak))
 000255         $fdisplay(trap_fd, "%08h %0d", dut.trap_report_pc, dut.trap_report_cause);
 011801       if (dut.memwb_valid_q) begin
 000324       if (dut.memwb_ctrl_q.is_ebreak) begin
 000324         $fclose(trace_fd);
 000324         $fclose(trap_fd);
 000324         $display("tb_core: EBREAK retired at PC=0x%08h after %0d cycles (%s)",
 000324                  retire_pc, cycle_count, program_hex);
 000324         $finish;
 009188       end else if (dut.memwb_ctrl_q.reg_write && (dut.memwb_rd_addr_q != 5'd0)) begin
 009188         $fdisplay(trace_fd, "%08h R %0d %08h",
 009188                   retire_pc, dut.memwb_rd_addr_q, dut.memwb_wb_data_q);
 001698       end else if (dut.memwb_ctrl_q.mem_write) begin
 000591         $fdisplay(trace_fd, "%08h M %08h %08h %0d",
 000591                   retire_pc, dut.memwb_store_addr_q, dut.memwb_store_data_q,
 000591                   dut.memwb_ctrl_q.mem_size);
              end
              end
            end
          end
        
          // Coverage database (build flag --coverage): older 5.0x --binary mains never write it,
          // so write it here. The file is always "coverage.dat" in the working directory (newer
          // versions write the same file themselves, which is harmless). sw/run_test.py moves it
          // to logs/cov/<config>_<program>.dat and sw/cov_report.py merges the runs.
 000324   final begin
 000324     $c("Verilated::threadContextp()->coveragep()->write(\"coverage.dat\");");
          end
        
        endmodule : tb_core
        
