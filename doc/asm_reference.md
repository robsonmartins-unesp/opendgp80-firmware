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
| 0x2800-0x9FFF | SRAM            | User RAM                            |
| 0xA000-0xFFFF | Expansion       | Expansion                           |

Monitor bootstrap values:
- Stack Pointer initial value: `0x27B0`.
- Monitor variables reside in `0x27C8`-`0x27E6` (see equates below).
- Entry point: `START` at `0x0069`.
- Write EEPROM Routine: `0x9F00`-`0x9F0E`.

## Monitor RAM variables / equates

| Label   | Address | Meaning                              |
|---------|---------|--------------------------------------|
| ADDR0   | 0x27C8  | Execution address (breakpoint vector)|
| ADDR1   | 0x27CA  | Breakpoint 1 address                 |
| ADDR2   | 0x27CC  | Breakpoint 2 address                 |
| BYTE1   | 0x27CE  | Breakpoint 1 saved byte              |
| BYTE2   | 0x27CF  | Breakpoint 2 saved byte              |
| BUFDI   | 0x27D0  | Display buffer (6 bytes)             |
| BUFKEY  | 0x27D6  | Keyboard buffer                      |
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
| WREER   | 0x9F00  | EEPROM Write routine                 |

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
| 0x60-0x6F     | USART 82C51             | used by the monitor for USB auto-load (CHKLD/LDUSB) |
| 0x70-0x7F     | PPI 82C55               | used by the EPROM writer (GEP32)                          |

## Subroutine catalog

The table uses the callable entry label as the routine name. “Preserved” means
the routine saves and restores the register before returning; flags are only
listed when a caller can observe a meaningful result from the routine itself.

| Name | Address | Description | Input parameters | Return value | Registers modified | Flags affected |
|------|---------|-------------|------------------|--------------|--------------------|----------------|
| START | 0x0069 | Initializes the stack, display buffer, monitor variables, and enters scanning. | none | Does not return; enters `SCAN1`. | AF, BC, HL, SP | varies |
| SCAN1 | 0x0098 | Performs the continuous six-digit display and keyboard scan. | initialized monitor RAM | Does not return normally. | AF, HL | varies |
| RST6 | 0x00CA | `RST 30H` service: saves CPU state, restores installed breakpoint bytes, and returns to monitor scanning. | Stack contains interrupted PC; breakpoint RAM state. | Saved state at `0x27BA`-`0x27FF`. | all | all |
| KEY0 | 0x015B | Reads the confirmation sample and controls key release/debounce state. | `BUFKEY`, `FLAG`, `KEY`; port `0x20`. | Updates `KEY`, `FLAG`, and `BUFKEY+1`. | AF, B, HL | Z, C |
| KEY3 | 0x0183 | Looks up a raw matrix byte in `TBKEY`. | A = raw sample. | Continues with converted key or clears key state. | AF, B, HL | Z, C |
| KEY8 | 0x01C1 | Marks a key confirmed and dispatches it to `LVL0`-`LVL5`. | `LVL`, `KEY`, `FLAG`. | Command-level transition. | AF | Z |
| LVL0 | 0x01E2 | Accepts a monitor command and initializes its state. | `KEY`. | Updates `CMD`, `LVL`, `CNT`, display state. | AF, B, HL | Z, C |
| LVL1 | 0x0247 | Receives four address digits and transitions to the selected command stage. | `KEY`, `CNT`, `CMD`, `ADDR`. | Updated address/state; may call `RT1`. | AF, BC, DE, HL | varies |
| LVL2 | 0x02DE | Receives data digits and executes INS, SUB, OUT, or register writes. | `KEY`, `CNT`, `CMD`, `DATA`. | Updated memory, I/O, register, or state. | AF, BC, DE, HL | varies |
| LVL3 | 0x0369 | Handles DSP navigation, XRG selection, and EXEC breakpoint/execution entry. | `CMD`, `KEY`, monitor state. | Updated command state or transfer to `LVL37`. | AF, BC, DE, HL | varies |
| LVL37 | 0x0430 | Stores a non-EXEC entered address in the slot selected by `CNTAD`; ignores it when two breakpoint slots are already active. | `KEY`, `CNTAD`, `ADDR`. | Updates `ADDR0`/`ADDR1`/`ADDR2`, `CNTAD`, `LVL`, `CNT`. | AF, B, DE, HL | Z, C |
| LVL39 | 0x0471 | Saves the EXEC address, restores user registers, and installs `RST 30H` at active breakpoint addresses. | `ADDR`, `CNTAD`, `ADDR1`, `ADDR2`, saved register image. | Transfers execution to `ADDR0`; `BYTE1`/`BYTE2` preserve replaced bytes. | all | all |
| LVL4 | 0x04F0 | Handles XRG' alternate-register selection and display. | `KEY`, alternate register image. | Updated `REG`, `LVL`, `CNT`, display. | AF, BC, HL | varies |
| LVL5 | 0x0548 | Receives two hexadecimal I/O-port digits for IN and OUT. | `KEY`, `CNT`, `CMD`. | Updated `PORT`, state, and optionally `DATA`. | AF, BC, HL | varies |
| RT1 | 0x05A7 | Reads the byte at the address represented by `ADDR` and refreshes data display state. | `ADDR`. | `DATA` and `BUFDI` updated. | AF, HL | varies |
| MNAD | 0x05B6 | Converts four hexadecimal `ADDR` digits to a 16-bit address. | `ADDR[0:4]`. | HL = decoded address. | AF, HL (DE preserved) | varies |
| MNDT | 0x05D3 | Converts two hexadecimal `DATA` digits to one byte. | `DATA[0:2]`. | A = decoded byte. | AF (HL preserved) | varies |
| DSAD | 0x05E0 | Splits HL into four hexadecimal address digits. | HL = 16-bit value. | `ADDR[0:4]` updated. | AF (DE preserved) | varies |
| DSDT | 0x0603 | Splits A into two hexadecimal data digits. | A = byte value. | `DATA[0:2]` updated. | AF | varies |
| CNVDS | 0x0616 | Converts `ADDR` and `DATA` digits to six 7-segment bytes. | `ADDR`, `DATA`. | `BUFDI[0:6]` updated. | AF, BC, DE, HL (preserved on return) | varies |
| CNVAD | 0x0622 | Converts only `ADDR` digits to 7-segment bytes. | `ADDR`. | `BUFDI[0:4]` updated. | AF, BC, DE, HL (preserved on return) | varies |
| CNVDT | 0x0639 | Converts only `DATA` digits to 7-segment bytes. | `DATA`. | `BUFDI[4:6]` updated. | AF, BC, DE, HL (preserved on return) | varies |
| CNV | 0x0650 | Converts one hexadecimal digit to its 7-segment byte. | DE -> source digit; BC -> destination. | Converted byte written to `(BC)`. | AF, BC, DE, HL | Z |
| CHKLD | 0x08B6 | Polls /DSR bit of 82C51 status port (LOAD button on E51-USB). Jumps to LDUSB when /DSR active. | none | Does not return if /DSR active; returns via RET if inactive. | AF | C |
| LDUSB | 0x08C3 | Receives program via 82C51 and writes to RAM from 0x2800. Protocol: 2-byte big-endian size + data. Jumps to 0x2800 after completion. Aborts to SCAN1 if size is 0 or > 0x7800. | none | Does not return; jumps to 0x2800 on success or SCAN1 on abort. | all | varies |
| SERINI | 0x091D | Initializes 82C51 in mode 16x, 8N1, Tx+Rx enabled. | none | none. | AF | varies |
| SERRX | 0x0926 | Waits for RxRDY (bit 1 of status) then reads a byte from 82C51 data port. | none | A = received byte. | AF | Z |
| DELAY | 0x0661 | Provides the short scan delay. | none | none. | AF (preserved on return) | preserved |
| ATDSP | 0x066B | Outputs all six display-buffer bytes in one scan cycle. | `BUFDI`. | Display ports updated. | AF, BC, HL (preserved on return) | preserved |
| DSPHL | 0x068E | Displays HL as address digits and performs one scan. | HL = address. | `ADDR`, `BUFDI`, display ports updated. | AF, BC, DE, HL | varies |
| DSPAC | 0x0698 | Displays A as data digits and performs one scan. | A = byte. | `DATA`, `BUFDI`, display ports updated. | AF, BC, DE, HL | varies |
| INKEY | 0x06A2 | Samples keyboard columns with stability checks and converts a valid key. | port `0x20`; keyboard matrix. | A = converted key or `0xFF`. | AF (BC, DE, HL preserved) | Z, C |
| SETSG | 0x06F1 | Converts a raw matrix sample and column number using `TBKEY`. | A = raw sample; C = column 1 or 2. | A = key code or `0xFF`. | AF, HL | Z, C |
| GETKEY | 0x070A | Waits for a release, then waits for a valid pressed key while scanning displays. | keyboard matrix and `BUFDI`. | A = converted key. | AF, BC, DE, HL | varies |
| TIME | 0x071F | Provides an approximately 100 ms delay while keeping the display scanned. | `BUFDI`. | none. | BC (preserved on return) | preserved |
| WRIT | 0x0800 | Programs 1 KiB from SRAM `0x2000` to a 2732A through the GEP32A. | DE = EPROM base address; SRAM buffer. | Does not return; jumps to monitor. | all | all |
| DELAYE | 0x0860 | Provides the EPROM write-cycle delay. | none | none. | BC (preserved on return) | preserved |
| READ | 0x086D | Reads 1 KiB from a 2732A through the GEP32A into SRAM `0x2000`. | DE = EPROM base address. | Does not return; jumps to monitor. | all | all |
| DELAY2 | 0x08B0 | Provides the EPROM read-cycle delay. | none | none. | AF | Z |
| WRITEE | 0x092F | Writes a byte to EEPROM user area (`0x1000`-`0x1FFF`). Rejects addresses outside this range. The write routine stub is copied to RAM (`0x9F00`) before execution so no instruction fetches occur from EEPROM while it is busy with the internal write cycle. | A = data byte, HL = destination address (`0x1000`-`0x1FFF`) | CY=0 success, CY=1 rejected; memory written on success | AF, BC, DE, HL (preserved on return) | CY |
