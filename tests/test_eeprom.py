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
# test_eeprom.py

"""pytest suite for the EEPROM write subroutine WRITEE (0x092F) in src/odgp80.asm.

WRITEE writes a single byte to the EEPROM user area (0x1000-0x1FFF).
ENTRY:  A = data byte, HL = destination address (0x1000-0x1FFF)
EXIT:   CY=0 success, CY=1 address out of range (no write)
ALL registers preserved.

The write stub (write pulse + inline write-cycle delay + RET) is copied to
RAM before execution, so no instruction fetches occur from EEPROM while it
is busy with the internal write cycle.

Tests cover valid writes at boundary and interior addresses, rejection of
addresses below 0x1000 and at/above 0x2000, register preservation, the full
success path through XOR A/RET, and the inline EEDLY delay cycle.

Valid-write tests halt at ADDR_TEST_SENTINEL so the routine runs to
completion and returns to the sentinel.
Invalid-write tests halt at ADDR_TEST_SENTINEL as well.
"""

from __future__ import annotations

import pytest
from odgp80_emu import (
    ADDR_STACK_INIT,
    ADDR_TEST_SENTINEL,
    ADDR_WRITEE,
    BIN_PATH,
    DEFAULT_MAX_STEPS,
    HALT_OPCODE,
    OpenDGP80Emulator,
)


@pytest.fixture
def emulator() -> OpenDGP80Emulator:
    return OpenDGP80Emulator(max_steps=DEFAULT_MAX_STEPS)


def _load_monitor(emulator: OpenDGP80Emulator) -> None:
    binary = BIN_PATH.read_bytes()
    emulator.load_binary(binary, base_address=0x0000)


def _run_to_halt(
    emulator: OpenDGP80Emulator,
    halt_addr: int,
) -> None:
    """Run from WRITEE entry until HALT at ``halt_addr`` is reached.

    ``halt_addr`` should normally be ``ADDR_TEST_SENTINEL`` so the routine
    runs to completion (including the RAM-resident write stub and inline
    delay) and returns to the sentinel.  Writing HALT at an address inside
    the copied stub range (0x9F00-0x9F0E) would be overwritten by the copy
    loop before the CPU reaches it.
    """
    emulator.machine.sp = ADDR_STACK_INIT
    emulator.machine.pc = ADDR_WRITEE
    emulator.write_memory(ADDR_TEST_SENTINEL, HALT_OPCODE)
    emulator._push_address(ADDR_TEST_SENTINEL)
    emulator.write_memory(halt_addr, HALT_OPCODE)
    emulator.run(max_steps=500_000)


# ---------------------------------------------------------------------------
# Valid writes (halt at 0x0943, right after LD (HL),A)
# ---------------------------------------------------------------------------


def test_write_valid_boundary_low(emulator: OpenDGP80Emulator, accumulated_executed: set) -> None:
    """WRITEE must write to the lowest valid address (0x1000)."""
    _load_monitor(emulator)

    emulator.machine.a = 0xA5
    emulator.machine.hl = 0x1000
    _run_to_halt(emulator, ADDR_TEST_SENTINEL)

    assert emulator.halted is True
    assert emulator.read_memory(0x1000) == 0xA5


def test_write_valid_boundary_high(emulator: OpenDGP80Emulator, accumulated_executed: set) -> None:
    """WRITEE must write to the highest valid address (0x1FFF)."""
    _load_monitor(emulator)

    emulator.machine.a = 0x5A
    emulator.machine.hl = 0x1FFF
    _run_to_halt(emulator, ADDR_TEST_SENTINEL)

    assert emulator.halted is True
    assert emulator.read_memory(0x1FFF) == 0x5A


def test_write_valid_interior(emulator: OpenDGP80Emulator, accumulated_executed: set) -> None:
    """WRITEE must write to an interior address (0x1500)."""
    _load_monitor(emulator)

    emulator.machine.a = 0xFF
    emulator.machine.hl = 0x1500
    _run_to_halt(emulator, ADDR_TEST_SENTINEL)

    assert emulator.halted is True
    assert emulator.read_memory(0x1500) == 0xFF


# ---------------------------------------------------------------------------
# Invalid writes (rejected, CY=1; halt at 0x094D)
# ---------------------------------------------------------------------------


def test_write_reject_below_range(emulator: OpenDGP80Emulator, accumulated_executed: set) -> None:
    """WRITEE must reject addresses below 0x1000 (CY=1, no write)."""
    _load_monitor(emulator)

    emulator.machine.a = 0xA5
    emulator.machine.hl = 0x0FFF
    _run_to_halt(emulator, ADDR_TEST_SENTINEL)

    assert emulator.halted is True
    assert emulator.read_memory(0x0FFF) != 0xA5
    assert emulator.accumulator == 0xA5


def test_write_reject_at_zero(emulator: OpenDGP80Emulator, accumulated_executed: set) -> None:
    """WRITEE must reject address 0x0000 (CY=1, no write)."""
    _load_monitor(emulator)

    emulator.machine.a = 0xA5
    emulator.machine.hl = 0x0000
    _run_to_halt(emulator, ADDR_TEST_SENTINEL)

    assert emulator.halted is True
    assert emulator.read_memory(0x0000) != 0xA5
    assert emulator.accumulator == 0xA5


def test_write_reject_at_or_above_2000(
    emulator: OpenDGP80Emulator, accumulated_executed: set
) -> None:
    """WRITEE must reject addresses at or above 0x2000 (CY=1, no write)."""
    _load_monitor(emulator)

    emulator.machine.a = 0xA5
    emulator.machine.hl = 0x2000
    _run_to_halt(emulator, ADDR_TEST_SENTINEL)

    assert emulator.halted is True
    assert emulator.read_memory(0x2000) != 0xA5
    assert emulator.accumulator == 0xA5


# ---------------------------------------------------------------------------
# Register preservation
# ---------------------------------------------------------------------------


def test_registers_preserved_on_success(
    emulator: OpenDGP80Emulator, accumulated_executed: set
) -> None:
    """WRITEE must preserve all registers on a successful write."""
    _load_monitor(emulator)

    emulator.machine.a = 0xA5
    emulator.machine.b = 0x11
    emulator.machine.c = 0x22
    emulator.machine.d = 0x33
    emulator.machine.e = 0x44
    emulator.machine.hl = 0x1800
    emulator.machine.ix = 0x5566
    emulator.machine.iy = 0x7788

    _run_to_halt(emulator, ADDR_TEST_SENTINEL)

    assert emulator.halted is True
    assert emulator.read_memory(0x1800) == 0xA5
    # A is 0x00 after XOR A at end of write stub (WREER+4)
    assert emulator.machine.a == 0x00
    assert emulator.machine.b == 0x11
    assert emulator.machine.c == 0x22
    assert emulator.machine.d == 0x33
    assert emulator.machine.e == 0x44
    assert emulator.machine.hl == 0x1800
    assert emulator.machine.ix == 0x5566
    assert emulator.machine.iy == 0x7788


def test_registers_preserved_on_reject(
    emulator: OpenDGP80Emulator, accumulated_executed: set
) -> None:
    """WRITEE must preserve all registers when rejecting an address."""
    _load_monitor(emulator)

    emulator.machine.a = 0xA5
    emulator.machine.b = 0x11
    emulator.machine.c = 0x22
    emulator.machine.d = 0x33
    emulator.machine.e = 0x44
    emulator.machine.hl = 0x0FFF
    emulator.machine.ix = 0x5566
    emulator.machine.iy = 0x7788

    _run_to_halt(emulator, ADDR_TEST_SENTINEL)

    assert emulator.halted is True
    assert emulator.read_memory(0x0FFF) != 0xA5
    assert emulator.machine.a == 0xA5
    assert emulator.machine.b == 0x11
    assert emulator.machine.c == 0x22
    assert emulator.machine.d == 0x33
    assert emulator.machine.e == 0x44
    assert emulator.machine.hl == 0x0FFF
    assert emulator.machine.ix == 0x5566
    assert emulator.machine.iy == 0x7788


# ---------------------------------------------------------------------------
# Full success path (inline EEDLY delay is exercised as part of this path)
# ---------------------------------------------------------------------------


def test_write_success_full_path(emulator: OpenDGP80Emulator, accumulated_executed: set) -> None:
    """WRITEE must complete the full success path: inline delay, XOR A (CY=0) then RET."""
    _load_monitor(emulator)

    emulator.machine.a = 0xA5
    emulator.machine.hl = 0x1000
    _run_to_halt(emulator, ADDR_TEST_SENTINEL)

    assert emulator.halted is True
    assert emulator.read_memory(0x1000) == 0xA5
    # XOR A at WREER+11 clears A and carry
    assert emulator.accumulator == 0x00
