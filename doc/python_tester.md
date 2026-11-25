# OpenDGP-80 Monitor Program - Python Tester Reference

This document describes the Python test files located in `tests/`. It is kept
in sync with the test code: every change in the tester or fixtures in
`tests/*.py` must be reflected here (and in `doc/python_tester-pt_BR.md`).

## Headless emulation architecture

The test suite uses the `z80` Python package (Z80/i8080 emulator) to run the
compiled Monitor Program binary (`build/odgp80.bin`) on a headless Z80
machine, without requiring real hardware.

Flow:
1. `make build` assembles `src/odgp80.asm` with `z80asm` into
   `build/odgp80.bin`.
2. `OpenDGP80Emulator.load_binary()` loads the binary image into the emulated
   address space via `Z80Machine.set_memory_block()` and sets `pc` to the
   entry address (`0x0000`).
3. `OpenDGP80Emulator.run()` bounds execution with `ticks_to_stop`
   (protection against infinite loops) and calls `Z80Machine.run()`.
4. The pytest suite in `tests/test_monitor.py` asserts that the CPU reaches
   `HALT`, that the stack pointer is initialized, and that the signature byte
   was written to SRAM.

## Binary loading

`load_binary(data, base_address=0x0000)` stores the raw bytes of the `.bin`
image at `base_address` in the emulated 64 KiB memory and points the program
counter there, so execution starts at the monitor entry point.

## Public API reference

Class `OpenDGP80Emulator` (in `tests/odgp80_emu.py`):

- `__init__(max_steps=DEFAULT_MAX_STEPS)`: creates a `Z80Machine`, installs
  input/output I/O callbacks, and resets I/O capture lists.
- `load_binary(data, base_address=0x0000)`: loads a binary image into memory
  and sets `pc`.
- `run() -> int`: sets `ticks_to_stop` to `max_steps` and runs
  `Z80Machine.run()`, returning the event mask.
- `halted (property)`: whether the CPU is in the HALT state.
- `pc (property)`: current program counter value.
- `sp (property)`: current stack pointer value.
- `read_memory(address) -> int`: reads one byte from emulated memory.
- `write_memory(address, value)`: writes one byte to emulated memory.
- `io_reads`: list of input ports read (captured by the input callback).
- `io_writes`: list of `(port, value)` output pairs (captured by the output callback).

I/O hooks:
- `_on_input(port) -> int`: records the port and returns `0xFF` (open bus).
- `_on_output(port, value)`: records the `(port, value)` pair.

Cycle / step limits:
- `max_steps` maps to `Z80Machine.ticks_to_stop` (a tick limit, 0 = no
  limit). When the limit is reached, `run()` returns with the
  `_TICKS_LIMIT_HIT` event set, preventing runaway execution.

## How to write new test cases

1. Add a new file `tests/test_*.py`.
2. Import `OpenDGP80Emulator` (and `DEFAULT_MAX_STEPS`) from `odgp80_emu`.
3. Optionally use a `pytest.fixture` to build the emulator.
4. Load the compiled binary (`build/odgp80.bin`) or inject raw instructions
   with `machine.set_memory_block()`.
5. Call `emulator.run()` and assert on `halted`, `pc`, `sp`, memory, and
   captured I/O.
6. Run the suite with `make test` (or `python -m pytest`).

Documentation rule: every change in `tests/*.py` must be reflected here and in
`doc/python_tester-pt_BR.md`.