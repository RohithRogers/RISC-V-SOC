# RV32I SoC

The repository keeps the single-cycle baseline and the future pipelined core in
separate workspaces. `pipelined/` starts as a copy of the current
single-cycle implementation; develop the pipeline there without changing the
baseline.

## Layout

- `single_cycle/rtl/` — baseline processor RTL
- `single_cycle/tb/` — baseline and RARS demo testbenches
- `single_cycle/mem/` — default instruction and data memory images
- `single_cycle/docs/` — baseline implementation notes
- `pipelined/rtl/`, `pipelined/tb/`, `pipelined/mem/` — independent pipeline
  starting point, tests, and memory images
- `examples/` — shared RARS assembly source and generated demo image
- `tools/` — shared RARS assembler and simulator launcher for both cores

## Simulate

Icarus Verilog (`iverilog` and `vvp`) must be available on `PATH`. From the
repository root, run either core's testbench with the shared launcher:

```powershell
.\tools\simulate.ps1 -Core single_cycle -Testbench testbench
.\tools\simulate.ps1 -Core single_cycle -Testbench rars_demo_tb
.\tools\simulate.ps1 -Core pipelined -Testbench testbench
```

The simulator output is written under that core's `build/` directory. Run the
RARS demo testbench with `rars_demo_tb` for either core. The machine trap
regression is `machine_trap_tb`.

## Machine-mode traps

Both core folders include synchronous machine-mode trap entry and return.
`ECALL`, `EBREAK`, illegal instructions/CSR accesses, instruction fetch faults,
misaligned or out-of-range data accesses, and misaligned control-flow targets
record `mepc`, `mcause`, and `mtval`, then redirect to direct-mode `mtvec`.
`MRET` restores the machine interrupt-enable state and resumes at `mepc`.
The implemented machine CSRs are `mstatus`, `mtvec`, `mscratch`, `mepc`,
`mcause`, and `mtval`; the supported CSR read/modify/write instructions are
CSRRW/CSRRS/CSRRC and their immediate forms.

This is machine-mode synchronous exception support, not the complete RISC-V
privileged architecture. Interrupt inputs, user/supervisor modes, delegation,
and virtual memory are not implemented. RV32I does not itself specify those
privileged features.

## Assemble the demo

Java 8 or later is required. From the repository root:

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\rars\assemble.ps1 `
    -Source .\examples\rars_demo.asm `
    -Output .\examples\rars_demo.hex
```

The tools remain in one shared `tools/` directory, rather than being copied
into either core.
