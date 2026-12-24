// Directed and pseudo-random AXI sequences for the SoC UVM tests.
// The scoreboard checks every read against the last value written to that
// address, so each sequence only has to issue writes followed by reads.

class soc_base_seq extends uvm_sequence#(axi_transaction);
   `uvm_object_utils(soc_base_seq)

   function new(string name = "soc_base_seq");
      super.new(name);
   endfunction

   task do_write(logic [31:0] a, logic [63:0] d);
      axi_transaction t = axi_transaction::type_id::create("t");
      start_item(t);
      t.cmd  = AXI_WRITE;
      t.addr = a;
      t.data = d;
      finish_item(t);
   endtask

   task do_read(logic [31:0] a);
      axi_transaction t = axi_transaction::type_id::create("t");
      start_item(t);
      t.cmd  = AXI_READ;
      t.addr = a;
      finish_item(t);
   endtask
endclass

// Writes `count` consecutive 64-bit words starting at `base`, then reads them
// back in reverse order.
class soc_multi_addr_seq extends soc_base_seq;
   `uvm_object_utils(soc_multi_addr_seq)

   logic [31:0] base  = 32'h1000_0000;
   int unsigned count = 16;

   function new(string name = "soc_multi_addr_seq");
      super.new(name);
   endfunction

   virtual task body();
      for (int unsigned i = 0; i < count; i++)
         do_write(base + 8*i, 64'hA5A5_0000_0000_0000 | (64'(i) << 32) | 64'(32'hC0DE_0000 + i));
      for (int i = int'(count) - 1; i >= 0; i--)
         do_read(base + 8*i);
   endtask
endclass

// Writes the same address three times and reads after each write: every read
// must return the most recent value, never a stale one.
class soc_overwrite_seq extends soc_base_seq;
   `uvm_object_utils(soc_overwrite_seq)

   logic [31:0] addr = 32'h1000_0040;

   function new(string name = "soc_overwrite_seq");
      super.new(name);
   endfunction

   virtual task body();
      do_write(addr, 64'h1111_1111_1111_1111);
      do_read(addr);
      do_write(addr, 64'h2222_2222_2222_2222);
      do_read(addr);
      do_write(addr, 64'hFFFF_FFFF_0000_0000);
      do_read(addr);
      do_read(addr);   // repeated read must be stable
   endtask
endclass

// Pseudo-random 8-byte-aligned writes inside [base, base + span), then reads
// every address that was written. Addresses may repeat (overwrites).
class soc_random_seq extends soc_base_seq;
   `uvm_object_utils(soc_random_seq)

   logic [31:0] base  = 32'h1000_0000;
   int unsigned span  = 32'h2000;   // 8 KB = 1024 x 64-bit words
   int unsigned count = 64;

   function new(string name = "soc_random_seq");
      super.new(name);
   endfunction

   virtual task body();
      logic [31:0] written[$];
      logic [31:0] a;
      logic [63:0] d;
      for (int unsigned i = 0; i < count; i++) begin
         a = base + 32'(($urandom_range(span/8 - 1, 0)) * 8);
         d = {$urandom(), $urandom()};
         do_write(a, d);
         written.push_back(a);
      end
      foreach (written[i]) do_read(written[i]);
   endtask
endclass
