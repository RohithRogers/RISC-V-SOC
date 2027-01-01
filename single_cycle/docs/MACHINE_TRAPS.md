# Machine-mode synchronous traps

The single-cycle and pipelined folders implement the same machine-mode
synchronous trap behavior. Trap entry has priority over register writes and
normal PC selection, so a faulting instruction cannot commit its destination
or continue down the normal control-flow path.

## Supported causes

| Cause | Event | `mtval` |
| ---: | --- | --- |
| 0 | Misaligned instruction target | Target address |
| 1 | Instruction access fault | Faulting PC |
| 2 | Illegal instruction or unsupported CSR | Instruction bits |
| 3 | `EBREAK` | 0 |
| 4 / 6 | Misaligned load / store | Effective address |
| 5 / 7 | Load / store access fault | Effective address |
| 11 | Machine-mode `ECALL` | 0 |

`mepc` records the faulting instruction address for synchronous exceptions.
`mtvec` is direct mode and its low two address bits are ignored. Trap entry
saves MIE into MPIE, clears MIE, and records machine mode in MPP. `MRET` restores
MIE from MPIE, sets MPIE, and resumes at the aligned `mepc`.

The implemented CSR set is `mstatus`, `mtvec`, `mscratch`, `mepc`, `mcause`,
and `mtval`, accessed with CSRRW/CSRRS/CSRRC and CSRRWI/CSRRSI/CSRRCI. `mstatus`
exposes MIE, MPIE, and a machine-only MPP value. Other privilege modes,
interrupt delivery, delegation, and virtual memory remain out of scope.

Run the directed trap and return tests for either core from the repository root:

```powershell
.\tools\simulate.ps1 -Core single_cycle -Testbench machine_trap_tb
.\tools\simulate.ps1 -Core pipelined -Testbench machine_trap_tb
```
