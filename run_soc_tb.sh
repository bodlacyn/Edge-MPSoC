#!/bin/bash
# Usage: ./run_soc_tb.sh [soc_tb|soc_uvm_tb] [wf]
#   soc_tb      (default) plain SystemVerilog SoC testbench
#   soc_uvm_tb  UVM testbench (needs uvm-verilator, see verification/uvm/README.md)
#   wf          open the waveform in surfer afterwards
# Environment:
#   UVM_HOME  path to uvm-verilator/src (default: ../uvm-verilator/src)
#   Verilator 5.052 must be first on PATH (older versions mis-simulate the AXI xbar)

vl_ver=$(verilator --version 2>/dev/null | awk '{print $2}')
case "$vl_ver" in
    5.032)
        echo "ERROR: Verilator $vl_ver mis-simulates the AXI crossbar (the testbench times out on the first write)."
        echo "       Use Verilator 5.052; see 'Building Verilator 5.052 from source' in README.md."
        exit 1 ;;
    5.020|5.026|5.052) ;;
    "") echo "ERROR: verilator not found on PATH"; exit 1 ;;
    *) echo "WARNING: Verilator $vl_ver is untested with this repo (tested: 5.020, 5.026, 5.052)." ;;
esac

rm -rf obj_dir

export UVM_HOME="${UVM_HOME:-$(cd .. && pwd)/uvm-verilator/src}"

tb_top_name=soc_tb
filelist=sources.f
wf=0
for arg in "$@"; do
    case "$arg" in
        soc_tb)     tb_top_name=soc_tb;     filelist=sources.f ;;
        soc_uvm_tb) tb_top_name=soc_uvm_tb; filelist=sources_uvm.f ;;
        wf)         wf=1 ;;
        *) echo "unknown argument: $arg"; exit 1 ;;
    esac
done

printf "\n\n"
printf "Top module: ${tb_top_name}\n"
printf "File list:  ${filelist}\n\n"
printf "UVM Home: ${UVM_HOME}\n"

verilator \
    --binary \
    --timing \
    --trace-fst \
    --timescale 1ns/1ps \
    --assert \
    -j 0 \
    -DUVM_NO_DPI \
    -DVM_TRACE_FST=1 \
    -Wno-fatal \
    -Wno-CASTCONST \
    -Wno-CONSTRAINTIGN \
    -Wno-DECLFILENAME \
    -Wno-REALCVT \
    -Wno-STMTDLY \
    -Wno-UNDRIVEN \
    -Wno-UNOPTFLAT \
    -Wno-VARHIDDEN \
    -Wno-WIDTH \
    config.vlt \
    --top-module ${tb_top_name} \
    -f ${filelist}

cd obj_dir || exit

./V${tb_top_name} ${UVM_TESTNAME:++UVM_TESTNAME=$UVM_TESTNAME}
sim_rc=$?

if [ "$wf" = 1 ]; then
    surfer dump.fst &
fi

exit $sim_rc
