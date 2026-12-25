Edge-MPSoC: Open-source SoC framework for edge AI, covering RTL design, simulation, UVM verification, firmware toolchains, register-map generation, and ASIC and FPGA reference flows.
---

![SoC block diagram](docs/soc_block_diagram_updated.png)

---

## Directory Overview

* **`app/`**: Contains application source files (`start.s`) and the linker script (`sections.lds`). These are compiled into executable binaries for SRAM.
* **`include/`**: Contains global SystemVerilog header files (e.g., `typedef.svh`).
* **`modules/`**: Contains RTL designs (CPU, interconnects, wrappers, generated registers) and memory models (SRAM).
* **`deps/`**: External dependencies as git submodules ([axi](https://github.com/pulp-platform/axi), [common_cells](https://github.com/pulp-platform/common_cells)), pinned to tested commits.
* **`verification/`**: UVM testbench, environment and agents ([UVM README](verification/uvm/)).
* **`fpga/`**: Vivado synthesis/implementation flow, filelists and timing constraints ([FPGA README](fpga/boards/test/)).
* **`asic/`**: Open-source ASIC flow for the IHP SG13G2 130 nm PDK (Yosys, OpenSTA, OpenROAD), filelists and SRAM blackboxes ([ASIC README](asic/ihp130/)).

---

## Prerequisites & Setup

Ensure the following tools and toolchains are installed on your system:

* [Verilator](https://www.veripool.org/verilator/) – Verilog/SystemVerilog simulator. The tested version is pinned in [`tools.conf`](tools.conf) (5.052); `scripts/setup_verilator.sh` installs it locally and `run_soc_tb.sh` uses it automatically. Version 5.032 (the Debian/Ubuntu package) mis-simulates the AXI crossbar and is rejected by the script.
* [Surfer](https://surfer-project.org/) – Waveform viewer
* [PeakRDL](https://github.com/SystemRDL/PeakRDL) – SystemRDL toolchain for register generation
* [RISC-V GCC Toolchain](https://github.com/riscv-collab/riscv-gnu-toolchain) – Cross-compiler toolchain for RISC-V target architectures
* [liblz4](https://packages.debian.org/sid/liblz4-dev) – Compression library, install with `sudo apt-get install liblz4-dev`

### Getting the Sources

The external dependencies (`axi`, `common_cells`) are included as git submodules in `deps/` and pinned to tested commits. Clone with:

```bash
git clone --recursive https://github.com/myay/Edge-MPSoC.git
```

If you already cloned without `--recursive`, initialize the submodules:

```bash
git submodule update --init
```

> **Note:** Empty `deps/` folders or "file not found" errors during simulation mean the submodules were not initialized.

### Memory Initialization

Update the location of data and exec SRAM init files (.Initfile) in `modules/soc_top/soc.sv` (firmware compilation steps are below) and for the data ram init file run `gen_mem.sh 1024` in `modules/sram_node`.

---

## Register Map Generation (PeakRDL)

Use PeakRDL to generate register documentation and AXI4-Lite regblock RTL from SystemRDL specifications:

```bash
# Generate HTML documentation
peakrdl html data_sampler_wrapper_regs.rdl -o ./docs/register_map/

# Generate AXI4-Lite register block RTL
peakrdl regblock data_sampler_wrapper_regs.rdl -o generated/ --cpuif axi4-lite-flat
```

---

## Firmware Compilation

### 1. Assemble & Link ELF

Compile `start.s` into a RISC-V ELF binary using `sections.lds`:

* **With Standard Libraries:**
  ```bash
  riscv64-unknown-elf-gcc -march=rv32i -mabi=ilp32 -ffreestanding -nostartfiles -T sections.lds start.s -o firmware.elf
  ```

* **Without Standard Libraries:**
  ```bash
  riscv64-unknown-elf-gcc -march=rv32i -mabi=ilp32 -ffreestanding -nostartfiles -nostdlib -T sections.lds start.s -o firmware.elf
  ```
  
* **Or compile C and assembly together:**
  ```bash
  riscv64-unknown-elf-gcc -march=rv32i -mabi=ilp32 -ffreestanding -nostdlib -Wl,-T,sections.lds start.s main.c -o firmware.elf
  ```

### 2. Convert to Verilog Hex

Convert the ELF binary into Verilog Hex format for `$readmemh` memory initialization:

```bash
riscv64-unknown-elf-objcopy -O verilog --verilog-data-width=8 firmware.elf firmware.hex
```

### 3. Disassemble & Inspect ELF

Inspect disassembly and machine code contents:

```bash
riscv64-unknown-elf-objdump -d firmware.elf
```

---

## Running Simulation

Execute the SoC testbench runner script:

```bash
# Run simulation (without waveform output)
./run_soc_tb.sh

# Run simulation with waveforms (launches Surfer viewer)
./run_soc_tb.sh wf

# Run the UVM testbench instead (see "UVM Verification")
./run_soc_tb.sh soc_uvm_tb
```

The script stops with an error on a Verilator version known to be bad (5.032) and warns on untested ones. All tool versions live in [`tools.conf`](tools.conf).

### Installing the pinned Verilator

```bash
scripts/setup_verilator.sh     # builds the version in tools.conf into ~/.local/verilator-<version>; safe to re-run
```

`run_soc_tb.sh` finds that install automatically, so no `PATH` changes are needed. (Build dependencies on Debian/Ubuntu: `autoconf flex bison help2man g++ perl`.) To install elsewhere, set `VERILATOR_PREFIX` before running the setup script and the run script.

---

## UVM Verification

One-time setup: clone `uvm-verilator` at the commit pinned in `tools.conf` (the checkout is left unmodified; the Verilator 5.052 `size_t` workaround lives in [`verification/uvm/overlay`](verification/uvm/overlay) and is picked up through the include path):

```bash
scripts/setup_uvm.sh          # clones ../uvm-verilator at the pinned commit
./run_soc_tb.sh soc_uvm_tb    # UVM_HOME defaults to ../uvm-verilator/src
```

Select a test with `UVM_TESTNAME`, or run all of them with the regression script (builds once, prints PASS/FAIL per test, non-zero exit on any failure):

```bash
UVM_TESTNAME=soc_random_rw_test ./run_soc_tb.sh soc_uvm_tb
scripts/run_uvm_tests.sh
```

| Test | What it checks |
|---|---|
| `soc_sram_read_write_test` | single 64-bit write and read-back in the data SRAM |
| `soc_multi_addr_test` | 16 consecutive words plus the last word of the data SRAM |
| `soc_overwrite_test` | repeated writes to one address always read back the newest value |
| `soc_exec_sram_test` | write/read-back against the executable SRAM |
| `soc_random_rw_test` | 64 pseudo-random writes across the data SRAM, then read-back of every address |

The scoreboard compares each read with the last value written to that address; the run fails on any UVM error.

---

## FPGA Synthesis (Vivado)

See the [FPGA README](fpga/boards/test/) for running synthesis/implementation and the generated reports.

---

## ASIC Flow (IHP SG13G2, open-source)

See the [ASIC README](asic/ihp130/) for installing the tools and the PDK, running the flow and the generated reports.

---

TODOs:
- picorv32 integration test
- axi_spi_slave integration test
- improve UVM flow
- cpu (picorv32) bootup test with sanity checks
- improve c-to-hex flow
- set up nightly regression
- FPGA prototyping on a board
- UART integration and printing output of UART pin in Verilator simulation to a terminal in real time
