#!/bin/bash
# Build the UVM testbench once and run every UVM test, then print a summary.
# Exit code is non-zero if any test fails.
# Usage: scripts/run_uvm_tests.sh     (needs Verilator 5.052 on PATH, see README)
cd "$(dirname "$0")/.." || exit 1

tests="soc_sram_read_write_test soc_multi_addr_test soc_overwrite_test soc_exec_sram_test soc_random_rw_test"
logdir=${LOGDIR:-uvm_logs}
mkdir -p "$logdir"

first=${tests%% *}
UVM_TESTNAME=$first bash run_soc_tb.sh soc_uvm_tb > "$logdir/$first.log" 2>&1
rc_first=$?
if [ ! -x obj_dir/Vsoc_uvm_tb ]; then
    echo "BUILD FAILED, see $logdir/$first.log"; exit 1
fi

fail=0
printf "%-28s %s\n" TEST RESULT
for t in $tests; do
    if [ "$t" = "$first" ]; then rc=$rc_first
    else (cd obj_dir && ./Vsoc_uvm_tb +UVM_TESTNAME=$t) > "$logdir/$t.log" 2>&1; rc=$?; fi
    if [ $rc -eq 0 ] && grep -q "UVM TEST PASSED" "$logdir/$t.log"; then r=PASS; else r=FAIL; fail=1; fi
    printf "%-28s %s\n" "$t" "$r"
done
exit $fail
