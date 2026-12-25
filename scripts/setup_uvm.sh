#!/bin/bash
# Clone uvm-verilator at the commit pinned in tools.conf, next to this repo.
# The checkout is NOT modified: the Verilator 5.052 size_t workaround lives in
# verification/uvm/overlay and is put first in the include path by the file lists.
# Usage: scripts/setup_uvm.sh [target_dir]   (default: ../uvm-verilator)
set -euo pipefail
repo_root="$(cd "$(dirname "$0")/.." && pwd)"
source "$repo_root/tools.conf"
target="${1:-$repo_root/../uvm-verilator}"

if [ ! -d "$target/.git" ]; then
    git clone --branch "$UVM_BRANCH" "$UVM_URL" "$target"
fi
git -C "$target" fetch -q origin "$UVM_REF" 2>/dev/null || true
git -C "$target" checkout -q "$UVM_REF"

# The overlay replaces one library file; make sure it still matches the pinned version
# apart from the added workaround line.
if ! diff <(git -C "$target" show HEAD:src/base/uvm_lru_cache.svh) \
          "$repo_root/verification/uvm/overlay/base/uvm_lru_cache.svh" \
     | grep -v '^[<>] *\(//.*size_t\|typedef int unsigned size_t;\)' | grep -qE '^[<>]'; then
    :
else
    echo "WARNING: verification/uvm/overlay/base/uvm_lru_cache.svh differs from the pinned UVM beyond the size_t line"
fi

echo "UVM $(git -C "$target" rev-parse --short HEAD) ready (unmodified). Run: ./run_soc_tb.sh soc_uvm_tb"
