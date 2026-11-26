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
4. The pytest suite in `tests/test_monitor.py` asserts that the entry point
   initializes the stack pointer, that the monitor performs display I/O, and
   that the `INKEY` routine returns `0xFF` when no key is pressed.

## Memory map (modeled in `tests/odgp80_emu.py`)

| Range         | Region          | Use                                 |
|---------------|-----------------|-------------------------------------|
| 0x0000-0x0FFF | EEPROM (ROM)    | Program Monitor                     |
| 0x2000-0x277F | SRAM            | User RAM                            |
| 0x2780-0x27FF | SRAM            | Monitor variables and stack         |

Key constants: `ADDR_ROM_START/END`, `ADDR_SRAM_USER_START/END`,
`ADDR_MONITOR_VARS_START/END`, `ADDR_STACK_INIT` (0x27B0),
`ADDR_TEST_SENTINEL` (0x2800), `ADDR_START` (0x0000), `ADDR_INKEY` (0x06A2).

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
- `load_binary(data, base_address=0x0000)`: loads a binary image into memory
  and sets `pc`.
- `run() -> int`: sets `ticks_to_stop` to `max_steps` and runs
  `Z80Machine.run()`, returning the event mask.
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
  callback). `port` is the full 16-bit Z80 port address.

I/O hooks:
- `_on_input(port) -> int`: records the port; returns `keyboard_value` for
  port 0x20, otherwise `0xFF` (open bus).
- `_on_output(port, value)`: records the `(port, value)` pair.

Cycle / step limits:
- `max_steps` maps to `Z80Machine.ticks_to_stop` (a tick limit). When the
  limit is reached, `run()` returns with the `_TICKS_LIMIT_HIT` event set,
  preventing runaway execution of the monitor's perpetual scan loop.

## Assembly coverage reporting

The test suite measures which ROM instruction addresses are executed during
the test run. The report is printed to stdout on every `make test` execution,
so developers can see which monitor addresses are (not) exercised.

Coverage works by setting Z80 breakpoints on every executable instruction
address parsed from `build/odgp80.lst`, running the emulator, recording each
breakpoint hit (PC fetch point), clearing that breakpoint, and continuing
until no remaining breakpoint is reached (ticks limit or HALT).

Functions in `tests/odgp80_emu.py`:

- `parse_lst(lst_path)`: parses the `z80asm` `.lst` file into
  `{address: (line_number, snippet)}` for executable instructions (data-only
  lines such as `DEFB`, `EQU`, `ORG` are excluded).
- `collect_executed_addresses(machine, addresses, max_steps)`: runs the
  emulator with breakpoints on every candidate address and returns the set of
  executed PC addresses.
- `generate_coverage_report(lst_path, executed, total_addresses)`: builds a
  human-readable report string with the coverage percentage and a list of
  uncovered addresses (with list file line number and assembly snippet).

The pytest `test_coverage_report` in `tests/test_monitor.py` drives this flow
and prints the report via `print()`.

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
6. Run the suite with `make test` (or `python -m pytest`).

Documentation rule: every change in `tests/*.py` must be reflected here and in
`doc/python_tester-pt_BR.md`.
