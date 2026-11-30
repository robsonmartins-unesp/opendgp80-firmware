# OpenDGP-80 Monitor Program - Python Tester Reference

This document describes the Python test files located in `tests/`. It is kept
in sync with the test code: every change in the tester or fixtures in
`tests/*.py` must be reflected here (and in `doc/python_tester-pt_BR.md`).

## Headless emulation architecture

The test suite uses the `z80` Python package (Z80/i8080 emulator) to run the
compiled Monitor Program binary (`build/odgp80.bin`) on a headless Z80
machine, without requiring real hardware. The emulator models the OpenDGP-80
memory map and I/O map per `reference/README.md` Chapter 5 and
`reference/COMPATIBILITY.md`.

Flow:
1. `make build` assembles `src/odgp80.asm` with `z80asm` into
   `build/odgp80.bin`.
2. `OpenDGP80Emulator.load_binary()` loads the binary image into the emulated
   address space via `Z80Machine.set_memory_block()` and sets `pc` to the
   entry address (`0x0000`).
3. `OpenDGP80Emulator.run()` bounds execution with `ticks_to_stop`
   (protection against infinite loops, since the monitor runs a perpetual
   scan loop) and calls `Z80Machine.run()`.
4. The pytest suite is organized by monitor function: monitor/startup and
   utilities, keyboard command dispatch, display conversion/output, and the
   GEP32A EPROM programmer.

## Memory map (modeled in `tests/odgp80_emu.py`)

| Range         | Region          | Use                                 |
|---------------|-----------------|-------------------------------------|
| 0x0000-0x0FFF | EEPROM (ROM)    | Program Monitor                     |
| 0x2000-0x277F | SRAM            | User RAM                            |
| 0x2780-0x27FF | SRAM            | Monitor variables and stack         |

Key constants: `ADDR_ROM_START/END`, `ADDR_SRAM_USER_START/END`,
`ADDR_MONITOR_VARS_START/END`, `ADDR_STACK_INIT` (0x27B0),
`ADDR_TEST_SENTINEL` (0x2800), `ADDR_START` (0x0000), `ADDR_INKEY` (0x06A2),
and `ADDR_GETKEY` (0x070A).

## I/O port map

| Port(s)       | Device                  | Emulator behavior                   |
|---------------|-------------------------|-------------------------------------|
| 0x00-0x0F     | Display data            | output writes recorded              |
| 0x10-0x1F     | Display scan / keyboard | output writes recorded              |
| 0x20-0x2F     | Keyboard read           | returns `keyboard_value` (default 0xFF) |
| 0x60-0x6F     | USART 82C51             | open bus (0xFF)                     |
| 0x70-0x7F     | PPI 82C55               | output writes recorded              |

Note: on the Z80, `OUT (n),A` places the accumulator on the upper address bus,
so the captured 16-bit port is `(A << 8) | n`; the actual port is the low byte
(`port & 0xFF`).

Key constants: `PORT_DISPLAY_DATA` (0x00), `PORT_DISPLAY_SCAN_KEYBOARD` (0x10),
`PORT_KEYBOARD_READ` (0x20), `PORT_USART_DATA` (0x60),
`PORT_USART_CONTROL` (0x61), `PORT_PPI_PORT_A` (0x70),
`PORT_PPI_PORT_B` (0x71), `PORT_PPI_PORT_C` (0x72), `PORT_PPI_CONTROL` (0x73).

## Public API reference

Class `OpenDGP80Emulator` (in `tests/odgp80_emu.py`):

- `__init__(max_steps=DEFAULT_MAX_STEPS)`: creates a `Z80Machine`, installs
  input/output I/O callbacks, and resets I/O capture lists.
- `set_keyboard(value)`: defines the value returned by reads of the keyboard
  port (0xFF = no key pressed).
- `set_keyboard_sequence(values)`: defines a queue of values returned by
  successive reads of the keyboard port (0x20).  When the queue is exhausted,
  reads return `keyboard_value` (default 0xFF = no key).  Use this to model
  pressing and releasing keys while the monitor scan loop runs.
- `set_input_handler(port, handler)`: installs a custom input handler for a
  given port.  The handler is called with ``(port)`` and must return the byte
  read.  It takes precedence over the default open-bus / keyboard behaviour.
- `set_output_handler(port, handler)`: installs a custom output handler for a
  given port.  The handler is called with ``(port, value)`` on every write,
  in addition to recording the write in ``io_writes``.  Useful to model
  external devices (e.g. a 2732A EPROM on the PPI connector B).
- `load_binary(data, base_address=0x0000)`: loads a binary image into memory
  and sets `pc`.
- `run(max_steps=None) -> int`: sets `ticks_to_stop` to ``max_steps`` (or to
  the emulator's `max_steps` if not given) and runs `Z80Machine.run()`,
  returning the event mask.
- `run_until_halt_or_limit()`: alias for `run()`.
- `halted (property)`: whether the CPU is in the HALT state.
- `pc (property)`: current program counter value.
- `sp (property)`: current stack pointer value.
- `accumulator (property)`: current accumulator (A) register value.
- `read_memory(address) -> int`: reads one byte from emulated memory.
- `write_memory(address, value)`: writes one byte to emulated memory.
- `_push_address(address)`: places a 16-bit address (little-endian) at the
  current stack pointer, used to build a return-address sentinel.
- `io_reads`: list of input ports read (captured by the input callback).
- `io_writes`: list of `(port, value)` output pairs (captured by the output
  callback).  `port` is the full 16-bit Z80 port address; the actual port
  number is ``port & 0xFF`` (the Z80 places the accumulator on the upper
  address bus for `OUT (C),A`).

I/O hooks:
- `_on_input(port) -> int`: records the port; if a keyboard sequence is
  active, consumes and returns the next value; otherwise returns
  `keyboard_value` for port 0x20, else `0xFF` (open bus).  Custom handlers
  installed via `set_input_handler` take precedence.
- `_on_output(port, value)`: records the `(port, value)` pair and invokes any
  custom handler installed via `set_output_handler`.

Cycle / step limits:
- `max_steps` maps to `Z80Machine.ticks_to_stop` (a tick limit). When the
  limit is reached, `run()` returns with the `_TICKS_LIMIT_HIT` event set,
  preventing runaway execution of the monitor's perpetual scan loop.

## Assembly coverage reporting

The test suite measures which ROM instruction addresses are executed during
the test run. **The report is printed once at the end of every `make test`**
execution (via the `pytest_sessionfinish` hook in `tests/conftest.py`), so
developers can see which monitor addresses are (not) exercised by the *entire*
test suite.

Coverage is **accumulated across all tests in the session**. At session start,
the autouse fixture parses executable addresses from `build/odgp80.lst` and
configures the emulator instrumentation. Each ordinary
`OpenDGP80Emulator.run()` call places breakpoints only on addresses not already
covered, records each reached PC fetch point, clears that breakpoint, and then
continues the same scenario until it halts or reaches its tick limit. This
ensures coverage reflects the scenario actually asserted by the test, rather
than a second execution from its terminal CPU state.

Coverage flow:

1. `tests/conftest.py` defines the session-scoped
   `accumulated_executed` (`set[int]`) and enables instrumentation with
   `configure_coverage()`.
2. Every normal `OpenDGP80Emulator.run()` call contributes its reached ROM
   instruction addresses automatically.
3. At the end of the session, `pytest_sessionfinish` parses the `.lst` file
   and prints a single report showing the total percentage of instruction
   addresses executed by at least one test.

Functions in `tests/odgp80_emu.py`:

- `parse_lst(lst_path)`: parses the `z80asm` `.lst` file into
  `{address: (line_number, snippet)}` for executable instructions (data-only
  lines such as `DEFB`, `EQU`, `ORG` are excluded).
- `configure_coverage(candidate_addresses, accumulated)`: enables or disables
  session-level collection used by `OpenDGP80Emulator.run()`.
- `record_coverage(machine, candidate_addresses, accumulated, max_steps)`:
  lower-level helper for standalone collection scenarios; normal pytest tests
  rely on the session instrumentation instead.
- `generate_coverage_report(lst_path, executed, total_addresses)`: builds a
  human-readable report string with the coverage percentage and a list of
  uncovered addresses (with list file line number and assembly snippet).

## Test file organization

| File | Purpose |
|------|---------|
| `tests/conftest.py` | Required pytest configuration filename. Defines the session-wide `accumulated_executed` fixture, enables coverage instrumentation, and prints the final ROM coverage report. It must remain named `conftest.py` for pytest auto-discovery. |
| `tests/odgp80_emu.py` | Headless Z80 wrapper; shared hardware map, Z80 opcodes, Monitor Program command/routine/RAM equates, keyboard/PPI hooks, sentinels, and ROM coverage helpers. |
| `tests/test_monitor.py` | Reset/startup, scan loop, RST6 breakpoint restoration, timing, monitor utilities, and execution-limit behavior. |
| `tests/test_keyboard.py` | KEY0-KEY8 matrix confirmation, LVL0-LVL5 command paths, EXEC/breakpoint state, navigation, XRG/XRG', IN/OUT, `INKEY`, and `GETKEY`. |
| `tests/test_display.py` | `CNV`, `CNVDS`, `CNVAD`, `CNVDT`, and display-output helpers (`ATDSP`, `DSPHL`, `DSPAC`). |
| `tests/test_usb_load.py` | USB LOAD subroutine: CHKLD /DSR polling, SERINI, SERRX, LDUSB integration (size + data → RAM → JP 0x2800), abort on invalid size. |
| `tests/test_gep32a.py` | GEP32A/2732A `WRIT` and `READ` PPI bus cycles and SRAM/EPROM transfer behavior. |
| `tests/test_eeprom.py` | EEPROM write subroutine `WRITEE` (0x092F) and delay `EEDLY`: valid writes, address rejection, register preservation (including BC and DE), full success path, delay cycle. The write stub is copied to RAM before execution so no instruction fetches occur from EEPROM during the internal write cycle. |

## Test catalog

Parameterized tests appear once below; each parameter set is an independently
executed pytest case.

### `tests/test_monitor.py`

| Test | Related routines | Expected behavior |
|------|------------------|-------------------|
| `test_binary_exists` | build artifact | `build/odgp80.bin` exists after build. |
| `test_entry_point_initializes_sp` | `START` | Initializes SP to `0x27B0`. |
| `test_monitor_scan_loop_performs_display_io` | `SCAN1`-`SCAN4` | Continuously writes display-data and scan/keyboard ports. |
| `test_rst6_saves_and_restores_registers` | `RST6` | Reaches the monitor return path after saving state. |
| `test_rst30_vector_enters_rst6_from_user_program` | `RST 30H`, `RST6` | A user-SRAM `RST 30H` enters the ROM vector and saves the interrupted user PC. |
| `test_rst6_restores_two_breakpoint_bytes` | `RST6`, `WAIT` | Restores both saved breakpoint bytes and clears `CNTAD`. |
| `test_time_provides_delay` | `TIME` | Enters the display-preserving delay routine. |
| `test_mnad_builds_address_from_digits` | `MNAD` | Builds an address from four `ADDR` digits. |
| `test_mndt_builds_data_byte_from_digits` | `MNDT` | Builds byte `0xA5` from data digits A and 5. |
| `test_cnv_converts_digit_to_7seg` | `CNV` | Converts one hexadecimal digit to a segment byte. |
| `test_delay_provides_short_delay` | `DELAY` | Reaches the short-delay completion path. |
| `test_max_steps_prevents_runaway` | emulator `run` | Tick limit stops a non-halting synthetic program. |

### `tests/test_keyboard.py`

| Test | Related routines | Expected behavior |
|------|------------------|-------------------|
| `test_key0_accepts_valid_first_key_sample` | `KEY0`-`KEY6`, `TBKEY` | A mapped sample becomes pending `KEY`; `FLAG=0x0F`. |
| `test_key0_confirms_repeated_key_and_dispatches_command` | `KEY0`-`KEY8`, `LVL0` | Repeated INS sample confirms key and sets `CMD=INS`, `LVL=1`, `CNT=4`. |
| `test_key0_handles_released_key_sample` | `KEY0`-`KEY6` | A release after a first-column sample still decodes the saved sample. |
| `test_key0_rejects_different_confirmation_sample` | `KEY7`, `KEY2` | A different sample clears `KEY` and `FLAG` without changing command state. |
| `test_key0_rejects_unmapped_keyboard_row` | `KEY3`-`KEY4`, `KEY2` | An unknown matrix value clears key state without dispatch. |
| `test_key0_clears_state_when_both_samples_have_no_key` | `KEY0`-`KEY2` | Two no-key samples clear a pending confirmation. |
| `test_lvL0_dispatch_ins`, `test_lvL0_dispatch_dsp`, `test_lvL0_dispatch_sub`, `test_lvL0_dispatch_exec` | `LVL0` | Command keys set the expected command and address-entry state. |
| `test_lvL0_dispatch_xrg` | `LVL0` | XRG enters level 3. |
| `test_lvl0_dispatches_io_commands_to_port_entry` | `LVL0` | IN/OUT enter `LVL5` and initialize the two-digit port-entry state. |
| `test_lvL0_handles_xrgl_and_navigation_keys` | `LVL0` | XRG' enters level 4; INC/DEC are ignored as level-0 commands. |
| `test_lvl1_xrg_first_digit_clears_remaining_address_digits` | `LVL1`, `RT1` | First XRG/XRG' digit clears the remaining address display digits. |
| `test_lvl1_keeps_partial_address_for_non_register_command` | `LVL1` | Partial INS address input retains later digits and decrements `CNT`. |
| `test_lvL1_ins_transition`, `test_lvL1_dsp_transition`, `test_lvL1_sub_transition`, `test_lvL1_exec_transition`, `test_lvL1_xrg_transition` | `LVL1`, `RT1`, `MNAD` | Final address digit selects the correct next command stage or writes XRG data. |
| `test_lvl2_first_ins_data_digit_refreshes_partial_display` | `LVL2` | First INS data digit clears the pending second data digit and remains in data-entry mode. |
| `test_lvL2_ins_write_memory`, `test_lvL2_sub_write_memory` | `LVL2`, `MNDT`, `MNAD` | INS/SUB write the composed data byte to the selected SRAM address. |
| `test_lvl2_writes_data_to_selected_register` | `LVL2`, `XRG`, `XRG'` | Completed data input updates the selected primary or alternate register byte. |
| `test_lvl37_saves_first_two_breakpoint_addresses` | `LVL37`, `LVL38` | `CNTAD=0` saves execution address in `ADDR0`; `CNTAD=1` saves breakpoint 1 in `ADDR1`. |
| `test_lvl37_ignores_third_breakpoint_entry` | `LVL37` | Additional non-EXEC input is ignored when `CNTAD=2`. |
| `test_lvl39_exec_installs_requested_breakpoints` | `LVL39`-`LVL3C` | EXEC installs zero, one, or two `RST 30H` bytes and preserves originals in `BYTE1`/`BYTE2`. |
| `test_lvL3_xrg_register_16bit`, `test_lvL3_xrg_selects_16bit_register` | `LVL3`-`LVL36` | Selects and displays XRG register state. |
| `test_lvl3_dsp_command_restarts_command_dispatch`, `test_lvl3_xrg_rejects_non_register_key`, `test_lvl3_xrg_sp_or_pc_returns_to_command_level` | `LVL3` | Covers DSP fallback, invalid XRG keys, and SP/PC return behavior. |
| `test_lvL3_dsp_navigation_updates_address` | `LVL3`, `MNAD`, `DSAD`, `RT1` | INC/DEC updates the displayed address. |
| `test_lvL4_xrgl_selects_alternate_register` | `LVL4` | Selects an alternate-register byte and enters data mode. |
| `test_lvl4_xrgl_zero_displays_alternate_hl`, `test_lvl4_xrgl_rejects_invalid_key` | `LVL4` | Covers alternate HL display and rejection of unsupported XRG' keys. |
| `test_lvl5_collects_first_port_digit`, `test_lvl5_out_transitions_to_data_entry` | `LVL5` | Covers first and final port-digit paths for IN/OUT commands. |
| `test_lvL5_in_reads_port`, `test_lvL2_out_writes_port` | `LVL5`, `LVL2` | IN reads an I/O byte; OUT writes the composed data byte. |
| `test_inkey_returns_ff_when_no_key` | `INKEY` | No key returns `0xFF`. |
| `test_inkey_reads_stable_key_from_both_columns`, `test_inkey_rejects_unstable_sample`, `test_inkey_unmapped_value_returns_ff` | `INKEY` | Accepts stable keys from both matrix columns and rejects unstable or unmapped values. |
| `test_getkey_returns_confirmed_keyboard_value` | `GETKEY`, `INKEY` | Waits for release and returns a stable converted keyboard value. |

### `tests/test_display.py`

| Test | Related routines | Expected behavior |
|------|------------------|-------------------|
| `test_cnvds_converts_addr_and_data_to_7seg` | `CNVDS` | Converts all six address/data digits into `BUFDI`. |
| `test_cnvad_converts_addr_digits_to_7seg` | `CNVAD` | Converts the address display portion. |
| `test_cnvdt_converts_data_digits_to_7seg` | `CNVDT` | Converts the data display portion. |
| `test_cnv_converts_single_digit_to_7seg` | `CNV` | Converts one source digit at a supplied destination. |
| `test_atdsp_performs_single_display_scan` | `ATDSP` | Performs one complete six-digit output scan. |
| `test_dsphl_shows_16bit_address_on_display` | `DSPHL`, `DSAD`, `CNVAD`, `ATDSP` | Displays a 16-bit HL value. |
| `test_dspac_shows_data_value_on_display` | `DSPAC`, `DSDT`, `CNVDT`, `ATDSP` | Displays accumulator data. |

### `tests/test_gep32a.py`

| Test | Related routines | Expected behavior |
|------|------------------|-------------------|
| `test_writ_first_write_cycle` | `WRIT`, `DELAYE` | First PPI write cycle places the SRAM byte on Port A. |
| `test_writ_writes_full_eprom` | `WRIT`, `DELAYE` | PPI model receives bytes from the SRAM transfer buffer. |
| `test_read_first_read_cycle` | `READ`, `DELAY2` | First PPI read cycle drives the requested EPROM address. |
| `test_read_full_eprom` | `READ`, `DELAY2` | Modelled EPROM contents are copied into SRAM. |

### `tests/test_eeprom.py`

| Test | Related routines | Expected behavior |
|------|------------------|-------------------|
| `test_write_valid_boundary_low` | `WRITEE` | Writes byte to the lowest valid address (0x1000). |
| `test_write_valid_boundary_high` | `WRITEE` | Writes byte to the highest valid address (0x1FFF). |
| `test_write_valid_interior` | `WRITEE` | Writes byte to an interior address (0x1500). |
| `test_write_reject_below_range` | `WRITEE` | Rejects address below 0x1000 (CY=1, no write). |
| `test_write_reject_at_zero` | `WRITEE` | Rejects address 0x0000 (CY=1, no write). |
| `test_write_reject_at_or_above_2000` | `WRITEE` | Rejects address at/above 0x2000 (CY=1, no write). |
| `test_registers_preserved_on_success` | `WRITEE` | All registers preserved on successful write. |
| `test_registers_preserved_on_reject` | `WRITEE` | All registers preserved when address is rejected. |
| `test_write_success_full_path` | `WRITEE` | Full success path: inline delay, `XOR A` (CY=0) then `RET`. |

### `tests/test_usb_load.py`

| Test | Related routines | Expected behavior |
|------|------------------|-------------------|
| `test_chk_load_dsr_inactive_returns_to_scan` | `CHKLD`, `DELAY` | /DSR inactive → executes DELAYs and returns to caller. |
| `test_chk_load_dsr_active_jumps_to_load_usb` | `CHKLD`, `LDUSB` | /DSR active → jumps to LOAD_USB (0x08C3). |
| `test_usart_init_writes_control_bytes` | `SERINI` | Writes 0x4E then 0x05 to port 0x61. |
| `test_usart_recv_waits_for_rxrdy_then_reads` | `SERRX` | Waits for RxRDY then reads data byte from port 0x60. |
| `test_load_usb_receives_count_and_data_jumps` | `LDUSB`, `SERRX`, `ATDSP`, `CNVDS` | Receives size + data, writes to RAM from 0x2800, jumps to 0x2800. |
| `test_load_usb_size_zero_aborts_to_scan1` | `LDUSB` | Size == 0 → aborts and returns to SCAN1. |
| `test_load_usb_size_exceeds_ram_aborts_to_scan1` | `LDUSB` | Size > 0x7800 → aborts and returns to SCAN1. |

## How to write new test cases

1. Add a new file `tests/test_*.py`.
2. Import `OpenDGP80Emulator` (and `DEFAULT_MAX_STEPS` plus the address/port
   constants) from `odgp80_emu`.
3. Optionally use a `pytest.fixture` to build the emulator.
4. Load the compiled binary (`build/odgp80.bin`) or inject raw instructions
   with `machine.set_memory_block()`.
5. For routines under test, set `pc` to the routine entry, set `sp` to
   `ADDR_STACK_INIT`, place a `HALT` sentinel at `ADDR_TEST_SENTINEL` and a
   return address pointing to it via `_push_address()`, then `run()` and assert
   on `halted`, `accumulator`, `pc`, `sp`, memory, and captured I/O.
6. Run one file with `python -m pytest tests/test_keyboard.py`, the complete
   suite with `make test`, and style validation with `make lint`.

Known coverage limitation: the report counts executable addresses reached by
the headless scenarios. Hardware interrupt/NMI vectors and interaction paths
that require external asynchronous events may remain uncovered until dedicated
hardware-model tests are added.

### Keyboard command tests

To test command levels directly, set the monitor RAM variables (LVL, CMD, KEY,
FLAG, CNT, ADDR, DATA) to the state expected after a key has been read, then
jump to `LVL0`-`LVL5`. To validate debounce behavior, start at `KEY0` (`0x015B`)
and feed one input value per port-`0x20` read through `set_keyboard_sequence()`.

`EXEC` uses a three-word sequence: `CNTAD=0` stores the execution address in
`ADDR0`; `CNTAD=1` stores breakpoint 1 in `ADDR1`; `CNTAD=2` stores breakpoint
2 in `ADDR2`. On EXEC, `LVL39` replaces active `ADDR1`/`ADDR2` bytes with
`RST 30H` (`0xF7`) and saves their former contents in `BYTE1`/`BYTE2`.

Example (keyboard INS command):

    emulator.set_keyboard_sequence([0xFE])
    emulator.write_memory(RAM_BUFKEY, 0xFF)
    emulator.write_memory(RAM_FLAG, 0x0F)
    emulator.write_memory(RAM_KEY, CMD_INS)
    emulator.write_memory(RAM_LVL, 0)
    emulator.machine.pc = 0x015B  # KEY0 confirmation sample
    emulator.write_memory(0x0244, HALT_OPCODE)  # after LVL0 sets CNT
    emulator.run()
    assert emulator.read_memory(RAM_LVL) == 1
    assert emulator.read_memory(RAM_CNT) == 4

### EPROM (GEP32A) tests

To test WRIT (0x0800) or READ (0x086D), install custom PPI port handlers on
ports 0x70/0x71/0x72 to model the external 2732A EPROM.  Accelerate the timing
loops by replacing `DELAYE` (0x0860) or `DELAY2` (0x08B0) with `RET` (0xC9) in
the emulated memory only.  Set `DE` to the EPROM start address and run the
routine.

Example (WRIT first write cycle):

    emulator.write_memory(ADDR_SRAM_USER_START, 0xA5)
    emulator.set_output_handler(PORT_PPI_PORT_A, capture_output)
    emulator.set_output_handler(PORT_PPI_PORT_B, capture_output)
    emulator.set_output_handler(PORT_PPI_PORT_C, capture_output)
    emulator.write_memory(ADDR_DELAYE, RET_OPCODE)
    emulator.machine.pc = ADDR_WRIT
    emulator.machine.de = 0x0000
    emulator.write_memory(ADDR_TEST_SENTINEL, HALT_OPCODE)
    emulator._push_address(ADDR_TEST_SENTINEL)
    emulator.write_memory(0x082A, HALT_OPCODE)
    emulator.run()
    # assert data 0xA5 appeared on Port A

Documentation rule: every change in `tests/*.py` must be reflected here and in
`doc/python_tester-pt_BR.md`.
