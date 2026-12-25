# UVM overlay

`base/uvm_lru_cache.svh` is a copy of the file of the same name from
`uvm-verilator` (commit pinned in `tools.conf`) with one added line,
`typedef int unsigned size_t;`, which Verilator 5.052 needs to resolve `size_t`
in `uvm_lru_cache`.

The file lists put `verification/uvm/overlay` before `$UVM_HOME` in the include
path, so Verilator picks this copy and the downloaded UVM checkout stays
pristine. Re-running `scripts/setup_uvm.sh` never modifies it.

If you change `UVM_REF` in `tools.conf`, regenerate this file from the new
version (the check in `scripts/setup_uvm.sh` tells you if it has drifted).
