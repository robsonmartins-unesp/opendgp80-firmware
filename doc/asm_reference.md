# OpenDGP-80 Monitor Program - Assembly Reference

This document describes the Assembly Z80 source files located in `src/`.
It is kept in sync with the source code: every new routine or module added to
`src/*.asm` must be documented here (and in `doc/asm_reference-pt_BR.md`).

## Architecture overview

The Monitor Program is the firmware stored in EEPROM (ROM) that takes control
of the OpenDGP-80 on power-on or RESET. This bootstrap release contains a
single minimal source file, `src/odgp80.asm`, implementing a smoke test:

1. Initialize the Stack Pointer.
2. Write a signature byte to SRAM.
3. Halt the CPU.

Source organization:
- `src/odgp80.asm`: bootstrap entry point (`START` at `0x0000`).

## Memory map

| Range         | Region          | Use                                 |
|---------------|-----------------|-------------------------------------|
| 0x0000-0x0FFF | EEPROM (ROM)    | Program Monitor                     |
| 0x1000-0x1FFF | EEPROM (ROM)    | User (bootstrap: unused)            |
| 0x2000-0x277F | SRAM            | User RAM                            |
| 0x2780-0x27FF | SRAM            | Monitor variables and stack (TBD)   |
| 0x2800-0xFFFF | SRAM / expansion| User / expansion (bootstrap: unused)|

Bootstrap values:
- Stack Pointer initial value: `0x27B0` (monitor stack area).
- Signature byte address: `0x2000` (SRAM user area).
- Signature byte value: `0xA5`.

## I/O port map

| Port(s)       | Device                  | Bootstrap use            |
|---------------|-------------------------|--------------------------|
| 0x00-0x0F     | Display data            | TBD                      |
| 0x10-0x1F     | Display scan / keyboard | TBD                      |
| 0x20-0x2F     | Keyboard read           | TBD                      |
| 0x30-0x5F     | Free for expansion      | TBD                      |
| 0x60-0x6F     | USART 82C51             | TBD                      |
| 0x70-0x7F     | PPI 82C55               | TBD                      |

## Subroutine catalog

| Name  | Label  | Entry parameters | Return value | Registers modified | Flags affected |
|-------|--------|------------------|--------------|--------------------|----------------|
| START | 0x0000 | none             | none (HALT)  | AF, HL, SP         | none           |