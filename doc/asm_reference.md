# OpenDGP-80 Monitor Program - Assembly Reference

This document describes the Assembly Z80 source files located in `src/`.
It is kept in sync with the source code: every new routine or module added to
`src/*.asm` must be documented here (and in `doc/asm_reference-pt_BR.md`).

## Architecture overview

The Monitor Program is the firmware stored in EEPROM (ROM) that takes control
of the OpenDGP-80 on power-on or RESET. After initializing the stack pointer
and the display/keyboard variables, it enters a perpetual display/keyboard
scan loop. Keys pressed on the 16-key hexadecimal keyboard are interpreted
according to the current software level (LVL) and dispatched to the
corresponding command (IN, OUT, XRG, XRG', INS, DSP, SUB, EXEC).

Source organization:
- `src/odgp80.asm`: Monitor Program entry point (`START` at `0x0069`; reset
  vector at `0x0000` jumps to `START`).

## Memory map

| Range         | Region          | Use                                 |
|---------------|-----------------|-------------------------------------|
| 0x0000-0x0FFF | EEPROM (ROM)    | Program Monitor (uses 0x0000-0x08B5)|
| 0x1000-0x1FFF | EEPROM (ROM)    | User (unused by the monitor)        |
| 0x2000-0x277F | SRAM            | User RAM                            |
| 0x2780-0x27FF | SRAM            | Monitor variables and stack         |
| 0x2800-0xFFFF | SRAM / expansion| User / expansion                    |

Monitor bootstrap values:
- Stack Pointer initial value: `0x27B0`.
- Monitor variables reside in `0x27C8`-`0x27E6` (see equates below).
- Entry point: `START` at `0x0069`.

## Monitor RAM variables / equates

| Label   | Address | Meaning                              |
|---------|---------|--------------------------------------|
| ADDR0   | 0x27C8  | Execution address (breakpoint vector)|
| ADDR1   | 0x27CA  | Breakpoint 1 address                 |
| ADDR2   | 0x27CC  | Breakpoint 2 address                 |
| BYTE1   | 0x27CE  | Breakpoint 1 saved byte              |
| BYTE2   | 0x27CF  | Breakpoint 2 saved byte              |
| BUFDI   | 0x27D0  | Display buffer (6 bytes)             |
| BUFKEY   | 0x27D6  | Keyboard buffer                      |
| CNT     | 0x27D8  | Digit counter                        |
| LVL     | 0x27D9  | Software level (command state)       |
| CMD     | 0x27DA  | Command in execution                 |
| REG     | 0x27DB  | Register value                       |
| FLAG    | 0x27DC  | Keyboard flag                        |
| KEY     | 0x27DD  | Key pressed                          |
| CNTAD   | 0x27DE  | Address counter                      |
| VSCAN   | 0x27DF  | Display scan value                   |
| ADDR    | 0x27E0  | Address digits (4 bytes)             |
| DATA    | 0x27E4  | Data digits (2 bytes)                |
| PORT    | 0x27E6  | I/O port address                     |

Command equates: `IN=6`, `OUT=7`, `XRGL=8`, `SUB=9`, `XRG=0x0A`, `INS=0x0B`,
`DSP=0x0C`, `INC=0x0D`, `DEC=0x0E`, `EXEC=0x0F`.

Table equates: `TBSEG=0x0010` (7-segment), `TBREG=0x0020` (register
displacement), `TBMSG=0x0040` (register messages), `TBKEY=0x004C`
(keyboard conversion).

## I/O port map

| Port(s)       | Device                  | Monitor use                         |
|---------------|-------------------------|-------------------------------------|
| 0x00-0x0F     | Display data            | Segment data to a digit             |
| 0x10-0x1F     | Display scan / keyboard | Digit/column select                 |
| 0x20-0x2F     | Keyboard read           | Matrix keyboard read                |
| 0x30-0x5F     | Free for expansion      | unused                              |
| 0x60-0x6F     | USART 82C51             | unused by the monitor               |
| 0x70-0x7F     | PPI 82C55               | used by the EPROM writer (GEP32)    |

## Subroutine catalog

| Name   | Label   | Address | Entry parameters                    | Return value               | Registers modified | Flags affected |
|--------|---------|---------|-------------------------------------|----------------------------|--------------------|----------------|
| START  | START   | 0x0069  | none                                | none (enters scan loop)    | AF, HL, SP         | all            |
| RST6   | RST6    | 0x00CA  | none                                | none (runs user program)   | all                | all            |
| INKEY  | INKEY   | 0x06A2  | none                                | A = key value or 0xFF      | AF, BC, DE, HL     | Z              |
| GETKEY  | GETKEY   | 0x70A   | none                                | A = key value              | AF, BC, DE, HL     | Z              |
| SETSG  | SETSG   | 0x6F1   | A = raw key, C = column             | A = converted key / 0xFF   | AF, HL             | Z              |
| ATDSP  | ATDSP   | 0x66B   | none                                | none (single display scan) | AF, BC, HL         | none           |
| DSPHL  | DSPHL   | 0x68E   | HL = address value                  | none                       | AF, BC, HL         | none           |
| DSPAC  | DSPAC   | 0x698   | A = data value                      | none                       | AF, BC, HL         | none           |
| DELAY  | DELAY   | 0x661   | none                                | none (short delay)         | AF                 | none           |
| RT1   | RT1    | 0x5A7   | none                                | ADDR/DATA shown            | AF, HL             | none           |
| MNAD  | MNAD   | 0x5B6   | none                                | HL = address from ADDR     | AF, DE, HL         | none           |
| MNDT  | MNDT   | 0x5D3   | none                                | A = byte from DATA         | AF, HL             | none           |
| DSAD  | DSAD   | 0x5E0   | HL = value                          | ADDR digits                | AF, DE             | none           |
| DSDT  | DSDT   | 0x603   | A = value                           | DATA digits                | AF                 | none           |
| CNVDS  | CNVDS   | 0x616   | none                                | BUFDI from ADDR+DATA       | AF, BC, DE, HL     | none           |
| CNVAD  | CNVAD   | 0x622   | none                                | BUFDI from ADDR            | AF, BC, DE, HL     | none           |
| CNVDT  | CNVDT   | 0x639   | none                                | BUFDI+4 from DATA          | AF, BC, DE, HL     | none           |
| CNV    | CNV     | 0x650   | DE = digit, BC = buffer dest        | buffer byte                | AF, BC, DE, HL     | none           |
| TIME  | TIME   | 0x71F   | none                                | none (~100 ms delay)       | BC                 | none           |
| WRIT   | WRIT    | 0x0800  | DE = EPROM start address            | none (jumps to monitor)    | all                | all            |
| READ   | READ    | 0x086D  | DE = EPROM start address            | none (jumps to monitor)    | all                | all            |
| DELAYE | DELAYE  | 0x0860  | none                                | none (EPROM write delay)   | BC                 | none           |
| DELAY2 | DELAY2  | 0x08B0  | none                                | none (EPROM read delay)    | AF                 | none           |

The command-level dispatch (`LVL0`-`LVL5`) lives at `0x01E2`-`0x05A4` and the
keyboard decode (`KEY0`-`KEY8`) at `0x015B`-`0x01C7`.
