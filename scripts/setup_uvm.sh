#!/bin/bash
# Clone uvm-verilator (UVM 2020.3.2, Verilator branch) next to this repo and
# apply the size_t workaround needed by Verilator 5.052.
# Usage: scripts/setup_uvm.sh [target_dir]   (default: ../uvm-verilator)
set -euo pipefail

repo_root="$(cd "$(dirname "$0")/.." && pwd)"
target="${1:-$repo_root/../uvm-verilator}"
patch="$repo_root/verification/uvm/patches/uvm_lru_cache_size_t.patch"

if [ ! -d "$target/.git" ]; then
    git clone --depth 1 --branch uvm-2020-3.2-vlt \
        https://github.com/chipsalliance/uvm-verilator.git "$target"
fi

if git -C "$target" apply --check "$patch" 2>/dev/null; then
    git -C "$target" apply "$patch"
    echo "Applied $(basename "$patch")"
elif git -C "$target" apply --check --reverse "$patch" 2>/dev/null; then
    echo "Patch already applied"
else
    echo "ERROR: patch does not apply to $target"; exit 1
fi

echo "UVM ready. Run: UVM_HOME=$(cd "$target" && pwd)/src ./run_soc_tb.sh soc_uvm_tb"
