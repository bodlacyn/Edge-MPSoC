#!/bin/bash
# Build the pinned Verilator (tools.conf) into $VERILATOR_PREFIX. Safe to re-run.
set -euo pipefail
repo_root="$(cd "$(dirname "$0")/.." && pwd)"
source "$repo_root/tools.conf"

if [ -x "$VERILATOR_PREFIX/bin/verilator" ]; then
    echo "Already installed: $("$VERILATOR_PREFIX/bin/verilator" --version)"; exit 0
fi

src="$(mktemp -d)"; trap 'rm -rf "$src"' EXIT
git clone --depth 1 --branch "$VERILATOR_TAG" "$VERILATOR_URL" "$src/verilator"
cd "$src/verilator"
autoconf
./configure --prefix="$VERILATOR_PREFIX"
make -j"$(nproc)"
make install
echo "Installed $("$VERILATOR_PREFIX/bin/verilator" --version) into $VERILATOR_PREFIX"
echo "run_soc_tb.sh picks it up automatically."
