# ---------------------------------------------------------------------------
# OpenDGP-80
#
# Author: Robson Martins (2026)
#
# This project uses multiple open-source licenses:
# Hardware under CERN-OHL-P v2.0.
# Firmware under MIT.
# Documentation under CC BY 4.0.
# ---------------------------------------------------------------------------
# test_monitor.py

"""pytest suite for the OpenDGP-80 Monitor Program.

Validates that the compiled :file:`src/odgp80.asm` binary:
- assembles without errors (via ``make build``);
- loads into the headless Z80 emulator;
- starts at the entry point and initializes the stack pointer;
- runs the display/keyboard scan loop (the monitor never halts by design);
- the INKEY routine returns 0xFF when no key is pressed;
- the scan loop performs I/O on the display data and scan/keyboard ports.

The emulator models the OpenDGP-80 memory map (ROM 0x0000-0x0FFF, SRAM
0x2000-0x27FF, monitor variables/stack 0x2780-0x27FF) and I/O map (display
data 0x00, display scan/keyboard 0x10, keyboard read 0x20, USART 0x60-0x61,
PPI 0x70-0x73) per ``reference/README.md`` Chapter 5.
"""

from __future__ import annotations

from pathlib import Path

import pytest
from odgp80_emu import (
    ADDR_INKEY,
    ADDR_STACK_INIT,
    ADDR_START,
    ADDR_TEST_SENTINEL,
    DEFAULT_MAX_STEPS,
    PORT_DISPLAY_DATA,
    PORT_DISPLAY_SCAN_KEYBOARD,
    OpenDGP80Emulator,
    collect_executed_addresses,
    generate_coverage_report,
    parse_lst,
)

BIN_PATH = Path(__file__).resolve().parent.parent / "build" / "odgp80.bin"

# HALT opcode used as a sentinel after a routine under test.
HALT_OPCODE: int = 0x76


@pytest.fixture
def emulator() -> OpenDGP80Emulator:
    return OpenDGP80Emulator(max_steps=DEFAULT_MAX_STEPS)


def test_binary_exists() -> None:
    assert BIN_PATH.is_file(), f"Missing compiled binary: {BIN_PATH} (run 'make build')"


# Address of the START routine (LD SP,$27B0) within the monitor image.
ADDR_START_ROUTINE: int = 0x0069


def test_entry_point_initializes_sp(emulator: OpenDGP80Emulator) -> None:
    """The monitor entry point (START, 0x0069) must initialize SP to 0x27B0.

    The monitor then enters its perpetual display/keyboard scan loop, so SP is
    captured deterministically by placing a HALT sentinel right after the
    ``LD SP,$27B0`` instruction.
    """
    binary = BIN_PATH.read_bytes()
    emulator.load_binary(binary, base_address=ADDR_START)
    # LD SP,$27B0 is 3 bytes (0x0069-0x006B); the next byte (0x006C) becomes
    # a HALT sentinel so execution stops right after SP is initialized.
    emulator.write_memory(ADDR_START_ROUTINE + 3, HALT_OPCODE)
    emulator.machine.pc = ADDR_START_ROUTINE

    emulator.run()

    assert emulator.halted is True
    assert emulator.sp == ADDR_STACK_INIT, (
        f"Stack pointer was not initialized to 0x{ADDR_STACK_INIT:04X}"
    )


def test_monitor_scan_loop_performs_display_io(emulator: OpenDGP80Emulator) -> None:
    """The scan loop must write to the display data port (0x00) and the
    display scan/keyboard port (0x10).

    Note: on the Z80, ``OUT (n),A`` places the accumulator on the upper
    address bus, so the captured 16-bit port is ``(A << 8) | n``; the actual
    port is the low byte.
    """
    binary = BIN_PATH.read_bytes()
    emulator.load_binary(binary, base_address=ADDR_START)
    # No key pressed: keyboard reads return 0xFF (no key).
    emulator.set_keyboard(0xFF)

    emulator.run()

    assert emulator.halted is False
    written_ports = [port for port, _ in emulator.io_writes]
    assert any((port & 0xFF) == PORT_DISPLAY_DATA for port in written_ports), (
        "Monitor never wrote to the display data port (0x00)"
    )
    assert any((port & 0xFF) == PORT_DISPLAY_SCAN_KEYBOARD for port in written_ports), (
        "Monitor never wrote to the display scan/keyboard port (0x10)"
    )


def test_inkey_returns_ff_when_no_key(emulator: OpenDGP80Emulator) -> None:
    """INKEY (0x06A2) must return 0xFF in A when no key is pressed."""
    binary = BIN_PATH.read_bytes()
    emulator.load_binary(binary, base_address=ADDR_START)
    emulator.set_keyboard(0xFF)  # no key pressed

    # Place a HALT sentinel at the test sentinel address and arrange INKEY's
    # RET to return there, so execution stops cleanly after the routine.
    emulator.write_memory(ADDR_TEST_SENTINEL, HALT_OPCODE)
    emulator.machine.sp = ADDR_STACK_INIT
    emulator._push_address(ADDR_TEST_SENTINEL)
    emulator.machine.pc = ADDR_INKEY

    emulator.run()

    assert emulator.halted is True, "INKEY did not return to the HALT sentinel"
    assert emulator.accumulator == 0xFF, (
        f"INKEY returned 0x{emulator.accumulator:02X}, expected 0xFF (no key)"
    )


def test_max_steps_prevents_runaway(emulator: OpenDGP80Emulator) -> None:
    # A program with no HALT must not run forever; ticks_to_stop bounds it.
    emulator.machine.set_memory_block(ADDR_START, b"\x00")  # NOP only
    emulator.machine.pc = ADDR_START

    events = emulator.run()

    assert emulator.halted is False
    assert events & emulator.machine._TICKS_LIMIT_HIT


def test_coverage_report(emulator: OpenDGP80Emulator) -> None:
    """Collect ROM execution coverage and print a report to stdout.

    The report is printed on every ``make test`` run so developers can see
    which monitor addresses are (not) exercised by the test suite.
    """
    binary = BIN_PATH.read_bytes()
    emulator.load_binary(binary, base_address=ADDR_START)

    lst_path = BIN_PATH.with_suffix(".lst")
    assert lst_path.is_file(), f"Missing list file: {lst_path} (run 'make build')"

    entries = parse_lst(lst_path)
    addresses = set(entries.keys())

    executed = collect_executed_addresses(emulator.machine, addresses)

    report = generate_coverage_report(lst_path, executed)
    print(report)

    assert len(executed) > 0, "No instruction addresses were executed"
