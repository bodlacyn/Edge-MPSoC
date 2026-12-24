// Additional UVM tests. Each test runs one sequence; the scoreboard does the
// checking and tb_top fails the run if any UVM_ERROR/UVM_FATAL was reported.

class soc_seq_test_base extends base_test;
   `uvm_component_utils(soc_seq_test_base)

   function new(string name = "soc_seq_test_base", uvm_component parent = null);
      super.new(name, parent);
   endfunction

   // Start a sequence and let the last transfers drain. The calling run_phase
   // holds the objection for the whole test.
   task run_seq(uvm_sequence#(axi_transaction) seq);
      seq.start(env.axi_agent.sequencer);
      #2000;
   endtask
endclass

// 16 consecutive words, first and last word of the data SRAM
class soc_multi_addr_test extends soc_seq_test_base;
   `uvm_component_utils(soc_multi_addr_test)
   function new(string name = "soc_multi_addr_test", uvm_component parent = null);
      super.new(name, parent);
   endfunction
   virtual task run_phase(uvm_phase phase);
      soc_multi_addr_seq seq = soc_multi_addr_seq::type_id::create("seq");
      phase.raise_objection(this);
      seq.base = 32'h1000_0000; seq.count = 16;
      run_seq(seq);
      // last word of the 8 KB data SRAM
      seq = soc_multi_addr_seq::type_id::create("seq_top");
      seq.base = 32'h1000_1FF8; seq.count = 1;
      run_seq(seq);
      phase.drop_objection(this);
   endtask
endclass

// Overwrites return the newest value
class soc_overwrite_test extends soc_seq_test_base;
   `uvm_component_utils(soc_overwrite_test)
   function new(string name = "soc_overwrite_test", uvm_component parent = null);
      super.new(name, parent);
   endfunction
   virtual task run_phase(uvm_phase phase);
      soc_overwrite_seq seq = soc_overwrite_seq::type_id::create("seq");
      phase.raise_objection(this);
      run_seq(seq);
      phase.drop_objection(this);
   endtask
endclass

// Same traffic against the executable SRAM (target 0 of the crossbar)
class soc_exec_sram_test extends soc_seq_test_base;
   `uvm_component_utils(soc_exec_sram_test)
   function new(string name = "soc_exec_sram_test", uvm_component parent = null);
      super.new(name, parent);
   endfunction
   virtual task run_phase(uvm_phase phase);
      soc_multi_addr_seq seq = soc_multi_addr_seq::type_id::create("seq");
      phase.raise_objection(this);
      seq.base = 32'h0000_0100; seq.count = 8;
      run_seq(seq);
      phase.drop_objection(this);
   endtask
endclass

// 64 pseudo-random writes across the whole data SRAM, then read-back
class soc_random_rw_test extends soc_seq_test_base;
   `uvm_component_utils(soc_random_rw_test)
   function new(string name = "soc_random_rw_test", uvm_component parent = null);
      super.new(name, parent);
   endfunction
   virtual task run_phase(uvm_phase phase);
      soc_random_seq seq = soc_random_seq::type_id::create("seq");
      phase.raise_objection(this);
      run_seq(seq);
      phase.drop_objection(this);
   endtask
endclass
