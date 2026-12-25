#!/bin/bash
# Usage: ./run_soc_tb.sh [soc_tb|soc_uvm_tb] [wf]
#   soc_tb      (default) plain SystemVerilog SoC testbench
#   soc_uvm_tb  UVM testbench (needs uvm-verilator, see verification/uvm/README.md)
#   wf          open the waveform in surfer afterwards
# Environment:
#   UVM_HOME  path to uvm-verilator/src (default: ../uvm-verilator/src, see scripts/setup_uvm.sh)
#   UVM_TESTNAME  UVM test to run (default: soc_sram_read_write_test)
# Tool versions are pinned in tools.conf. If the pinned Verilator is installed in
# $VERILATOR_PREFIX (scripts/setup_verilator.sh) it is used automatically.

cd "$(dirname "$0")" || exit 1
source ./tools.conf

# Prefer the pinned local Verilator over whatever is on PATH
if [ -x "$VERILATOR_PREFIX/bin/verilator" ]; then
    export PATH="$VERILATOR_PREFIX/bin:$PATH"
    export VERILATOR_ROOT="$VERILATOR_PREFIX/share/verilator"
fi

vl_ver=$(verilator --version 2>/dev/null | awk '{print $2}')
if [ -z "$vl_ver" ]; then
    echo "ERROR: verilator not found. Run scripts/setup_verilator.sh (installs $VERILATOR_VERSION)."; exit 1
fi
case " $VERILATOR_BAD " in *" $vl_ver "*)
    echo "ERROR: Verilator $vl_ver mis-simulates the AXI crossbar (the testbench times out on the first write)."
    echo "       Run scripts/setup_verilator.sh to install the pinned $VERILATOR_VERSION."; exit 1 ;;
esac
case " $VERILATOR_TESTED " in *" $vl_ver "*) ;; *)
    echo "WARNING: Verilator $vl_ver is untested with this repo (tested: $VERILATOR_TESTED)." ;;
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
