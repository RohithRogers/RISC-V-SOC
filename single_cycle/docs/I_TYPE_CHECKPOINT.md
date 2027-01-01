# RV32I I-Type Implementation Checkpoint

Use this checklist to implement and verify one instruction at a time. Mark an instruction complete only after its directed simulation passes.

## Scope

This checkpoint covers the standard RV32I I-format instruction groups:

- Immediate ALU: `ADDI`, `SLTI`, `SLTIU`, `XORI`, `ORI`, `ANDI`, `SLLI`, `SRLI`, `SRAI`
- Loads: `LB`, `LH`, `LW`, `LBU`, `LHU`
- Control flow: `JALR`

`FENCE`, `ECALL`, and `EBREAK` are not included; handle them with the memory-ordering/system instruction work.

## Modules and files

### Build

- [ ] `immediate_generator.sv` — add a module that extracts and sign-extends the 12-bit I-immediate. For shift-immediate instructions, expose/check the shift amount and upper encoding bits as appropriate.

### Edit

- [ ] `decoder.sv` — decode by opcode as well as `funct3`/`funct7`; identify instruction class and generate the controls needed by the datapath.
- [ ] `alu_decoder.sv` — support immediate ALU encodings and validate legal `SLLI`/`SRLI`/`SRAI` upper bits. Do not treat every nonzero `funct7` as a valid alternate operation.
- [ ] `rv32i_top.sv` — connect the immediate generator, select the ALU's second operand between `rs2` and the immediate, and route load and JALR control/data.
- [ ] `writeback.sv` — select the register write value (ALU result for immediate ALU instructions, loaded data for loads). Keep write enable asserted only for valid instructions that write `rd`.
- [ ] `data_memory.sv` — implement byte/halfword/word load selection and sign/zero extension for `LB`/`LBU` and `LH`/`LHU`. Loads must use the correct byte offset; retain word alignment and existing memory bounds checks as appropriate.
- [ ] `program_counter.sv` — allow the next PC to select sequential `PC + 4` or the JALR target. Clear target bit 0 as required by RV32I.
- [ ] `rv32i_tb.sv` — provide reset, directed checks, and a way to observe register results and PC changes. Initialize test data memory deterministically.
- [ ] `instr_mem.hex` — add one instruction at a time with operands and destination registers chosen for observable results.
- [ ] `data_mem.hex` (or testbench initialization) — provide known load-test bytes/words; the current `data_memory.sv` references this file.

## Implementation and verification

### Immediate ALU instructions

- [ ] `ADDI` — sign-extended immediate; check positive and negative immediates.
- [ ] `SLTI` — signed comparison; include a negative operand case.
- [ ] `SLTIU` — unsigned comparison; include a case that distinguishes it from `SLTI`.
- [ ] `XORI` — verify immediate sign extension and bitwise result.
- [ ] `ORI` — verify immediate sign extension and bitwise result.
- [ ] `ANDI` — verify immediate sign extension and bitwise result.
- [ ] `SLLI` — verify shift amount and reject/flag illegal upper encoding.
- [ ] `SRLI` — verify logical right shift and legal encoding.
- [ ] `SRAI` — verify arithmetic right shift of a negative value and legal encoding.

### Load instructions

- [ ] `LB` — test positive and negative byte values; result must be sign-extended.
- [ ] `LH` — test positive and negative halfword values; result must be sign-extended.
- [ ] `LW` — verify a full 32-bit word.
- [ ] `LBU` — verify a byte with bit 7 set is zero-extended.
- [ ] `LHU` — verify a halfword with bit 15 set is zero-extended.
- [ ] For loads, verify base-plus-immediate address calculation, byte offsets, and that only `rd` is written.

### JALR

- [ ] `JALR` — verify `rd` receives the address of the following instruction (`PC + 4`).
- [ ] `JALR` — verify the target is `rs1 + sign-extended immediate` with bit 0 cleared.
- [ ] `JALR` — verify execution continues at the target, not at sequential `PC + 4`.

## Final checks

- [ ] Run a focused simulation for every checked instruction and compare expected register/memory/PC values.
- [ ] Confirm `x0` remains zero and invalid encodings do not cause unintended register writes or PC redirects.
- [ ] Compile the complete design in SystemVerilog mode and resolve all errors; distinguish simulator warnings from errors.
