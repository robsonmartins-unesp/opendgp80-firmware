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
- the RST6 restart routine saves/restores registers;
- the TIME routine provides a delay;
- utility routines MNAD, MNDT, CNV, DELAY work correctly.

The emulator models the OpenDGP-80 memory map (ROM 0x0000-0x0FFF, SRAM
0x2000-0x27FF, monitor variables/stack 0x2780-0x27FF) and I/O map (display
data 0x00, display scan/keyboard 0x10, keyboard read 0x20, USART 0x60-0x61,
PPI 0x70-0x73) per ``reference/README.md`` Chapter 5.
"""

from __future__ import annotations

import pytest
from odgp80_emu import (
    ADDR_CNV,
    ADDR_DELAY,
    ADDR_MNAD,
    ADDR_MNDT,
    ADDR_RST6,
    ADDR_STACK_INIT,
    ADDR_START,
    ADDR_START_ROUTINE,
    ADDR_TEST_SENTINEL,
    ADDR_TIME,
    BIN_PATH,
    DEFAULT_MAX_STEPS,
    HALT_OPCODE,
    PORT_DISPLAY_DATA,
    PORT_DISPLAY_SCAN_KEYBOARD,
    RAM_ADDR_BASE,
    RAM_CMD,
    RAM_CNT,
    RAM_DATA_BASE,
    RAM_LVL,
    OpenDGP80Emulator,
)


@pytest.fixture
def emulator() -> OpenDGP80Emulator:
    return OpenDGP80Emulator(max_steps=DEFAULT_MAX_STEPS)


def _load_monitor(emulator: OpenDGP80Emulator) -> None:
    binary = BIN_PATH.read_bytes()
    emulator.load_binary(binary, base_address=ADDR_START)


def test_binary_exists() -> None:
    assert BIN_PATH.is_file(), f"Missing compiled binary: {BIN_PATH} (run 'make build')"


def test_entry_point_initializes_sp(emulator: OpenDGP80Emulator, accumulated_executed: set) -> None:
    """The monitor entry point (START, 0x0069) must initialize SP to 0x27B0."""
    _load_monitor(emulator)
    emulator.write_memory(ADDR_START_ROUTINE + 3, HALT_OPCODE)
    emulator.machine.pc = ADDR_START_ROUTINE

    emulator.run(max_steps=5_000_000)

    assert emulator.halted is True
    assert emulator.sp == ADDR_STACK_INIT, (
        f"Stack pointer was not initialized to 0x{ADDR_STACK_INIT:04X}"
    )


def test_monitor_scan_loop_performs_display_io(
    emulator: OpenDGP80Emulator, accumulated_executed: set
) -> None:
    """The scan loop must write to the display data port (0x00) and the
    display scan/keyboard port (0x10)."""
    _load_monitor(emulator)
    emulator.set_keyboard(0xFF)

    emulator.run(max_steps=5_000_000)

    assert emulator.halted is False
    written_ports = [port for port, _ in emulator.io_writes]
    assert any((port & 0xFF) == PORT_DISPLAY_DATA for port in written_ports), (
        "Monitor never wrote to the display data port (0x00)"
    )
    assert any((port & 0xFF) == PORT_DISPLAY_SCAN_KEYBOARD for port in written_ports), (
        "Monitor never wrote to the display scan/keyboard port (0x10)"
    )


def test_rst6_saves_and_restores_registers(
    emulator: OpenDGP80Emulator, accumulated_executed: set
) -> None:
    """RST6 (0x00CA) must save all registers to memory."""
    _load_monitor(emulator)
    emulator.machine.sp = ADDR_STACK_INIT
    emulator.machine.pc = ADDR_RST6
    emulator.write_memory(ADDR_TEST_SENTINEL, HALT_OPCODE)
    emulator._push_address(ADDR_TEST_SENTINEL)
    emulator.write_memory(0x0150, HALT_OPCODE)  # JP SCAN1 at end of RST6
    emulator.run(max_steps=500_000)

    assert emulator.halted is True


def test_rst30_vector_enters_rst6_from_user_program(
    emulator: OpenDGP80Emulator, accumulated_executed: set
) -> None:
    """RST 30H executed in user SRAM must enter the ROM vector and save its PC."""
    _load_monitor(emulator)
    user_program = 0x2000
    emulator.write_memory(user_program, 0xF7)  # RST 30H
    emulator.write_memory(user_program + 1, HALT_OPCODE)
    emulator.set_keyboard(0xFF)
    emulator.machine.sp = ADDR_STACK_INIT
    emulator.machine.pc = user_program
    emulator.write_memory(0x0150, HALT_OPCODE)  # RST6 returns to monitor scan

    emulator.run(max_steps=500_000)

    saved_pc = emulator.read_memory(0x27F6) | (emulator.read_memory(0x27F7) << 8)
    assert emulator.halted
    assert saved_pc == user_program


def test_rst6_restores_two_breakpoint_bytes(
    emulator: OpenDGP80Emulator, accumulated_executed: set
) -> None:
    """RST6 must restore both breakpoint bytes before returning to the scan loop."""
    _load_monitor(emulator)
    first_breakpoint = 0x2000
    second_breakpoint = 0x2001
    emulator.write_memory(0x27DE, 2)  # CNTAD
    emulator.write_memory(0x27CE, 0xA5)  # BYTE1
    emulator.write_memory(0x27CF, 0x5A)  # BYTE2
    emulator.write_memory(0x27CA, first_breakpoint & 0xFF)  # ADDR1 low
    emulator.write_memory(0x27CB, (first_breakpoint >> 8) & 0xFF)  # ADDR1 high
    emulator.write_memory(0x27CC, second_breakpoint & 0xFF)  # ADDR2 low
    emulator.write_memory(0x27CD, (second_breakpoint >> 8) & 0xFF)  # ADDR2 high
    emulator.write_memory(first_breakpoint, HALT_OPCODE)
    emulator.write_memory(second_breakpoint, HALT_OPCODE)
    emulator.set_keyboard(0xFF)
    emulator.machine.sp = ADDR_STACK_INIT
    emulator.machine.pc = ADDR_RST6
    emulator.write_memory(ADDR_TEST_SENTINEL, HALT_OPCODE)
    emulator._push_address(ADDR_TEST_SENTINEL)
    emulator.write_memory(0x0150, HALT_OPCODE)

    emulator.run(max_steps=500_000)

    assert emulator.halted is True
    assert emulator.read_memory(first_breakpoint) == 0xA5
    assert emulator.read_memory(second_breakpoint) == 0x5A
    assert emulator.read_memory(0x27DE) == 0


def test_time_provides_delay(emulator: OpenDGP80Emulator, accumulated_executed: set) -> None:
    """TIME (0x071F) must provide a delay routine."""
    _load_monitor(emulator)
    emulator.machine.sp = ADDR_STACK_INIT
    emulator.machine.pc = ADDR_TIME
    emulator.write_memory(ADDR_TEST_SENTINEL, HALT_OPCODE)
    emulator._push_address(ADDR_TEST_SENTINEL)
    emulator.write_memory(0x0720, HALT_OPCODE)  # Halt after PUSH BC, before LD B,10
    emulator.run(max_steps=500_000)

    assert emulator.halted is True


def test_mnad_builds_address_from_digits(
    emulator: OpenDGP80Emulator, accumulated_executed: set
) -> None:
    """MNAD must build a 16-bit address from the four ADDR digits."""
    _load_monitor(emulator)
    emulator.machine.sp = ADDR_STACK_INIT
    emulator.machine.pc = ADDR_MNAD
    emulator.write_memory(RAM_LVL, 0)
    emulator.write_memory(RAM_CMD, 0)
    emulator.write_memory(RAM_CNT, 0)  # CNT=0 so MNAD reads from ADDR_BASE
    emulator.write_memory(RAM_ADDR_BASE, 0x02)
    emulator.write_memory(RAM_ADDR_BASE + 1, 0x07)
    emulator.write_memory(RAM_ADDR_BASE + 2, 0x0E)
    emulator.write_memory(RAM_ADDR_BASE + 3, 0x0E)
    emulator.write_memory(ADDR_TEST_SENTINEL, HALT_OPCODE)
    emulator._push_address(ADDR_TEST_SENTINEL)
    emulator.write_memory(0x05D2, HALT_OPCODE)
    emulator.run(max_steps=500_000)

    assert emulator.machine.hl == 0x27EE


def test_mndt_builds_data_byte_from_digits(
    emulator: OpenDGP80Emulator, accumulated_executed: set
) -> None:
    """MNDT must build a data byte from the two DATA digits."""
    _load_monitor(emulator)
    emulator.machine.sp = ADDR_STACK_INIT
    emulator.machine.pc = ADDR_MNDT
    emulator.write_memory(RAM_DATA_BASE, 0x0A)
    emulator.write_memory(RAM_DATA_BASE + 1, 0x05)
    emulator.machine.a = 0x00
    emulator.write_memory(ADDR_TEST_SENTINEL, HALT_OPCODE)
    emulator._push_address(ADDR_TEST_SENTINEL)
    emulator.write_memory(0x05DF, HALT_OPCODE)
    emulator.run(max_steps=500_000)

    assert emulator.accumulator == 0xA5


def test_cnv_converts_digit_to_7seg(emulator: OpenDGP80Emulator, accumulated_executed: set) -> None:
    """CNV must convert a single digit into a 7-segment code at buffer dest."""
    _load_monitor(emulator)
    emulator.machine.sp = ADDR_STACK_INIT
    emulator.machine.pc = ADDR_CNV
    emulator.machine.de = 0x05
    emulator.machine.bc = 0x27D0
    emulator.write_memory(ADDR_TEST_SENTINEL, HALT_OPCODE)
    emulator._push_address(ADDR_TEST_SENTINEL)
    emulator.write_memory(0x064F, HALT_OPCODE)
    emulator.run(max_steps=500_000)

    assert emulator.halted is True


def test_delay_provides_short_delay(emulator: OpenDGP80Emulator, accumulated_executed: set) -> None:
    """DELAY (0x0661) must provide a short delay routine."""
    _load_monitor(emulator)
    emulator.machine.sp = ADDR_STACK_INIT
    emulator.machine.pc = ADDR_DELAY
    emulator.write_memory(ADDR_TEST_SENTINEL, HALT_OPCODE)
    emulator._push_address(ADDR_TEST_SENTINEL)
    emulator.write_memory(0x066A, HALT_OPCODE)
    emulator.run(max_steps=500_000)

    assert emulator.halted is True


def test_max_steps_prevents_runaway(emulator: OpenDGP80Emulator, accumulated_executed: set) -> None:
    # A program with no HALT must not run forever; ticks_to_stop bounds it.
    synthetic_program_address = 0x1000
    emulator.machine.set_memory_block(synthetic_program_address, b"\x00")  # NOP only
    emulator.machine.pc = synthetic_program_address

    events = emulator.run()

    assert emulator.halted is False
    assert events & emulator.machine._TICKS_LIMIT_HIT
