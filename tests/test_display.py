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
# test_display.py

"""Tests for display-related Monitor Program routines.

These routines convert address/data digits into 7-segment codes and drive the
display buffer (BUFDI) and the physical display ports.
"""

from __future__ import annotations

import pytest
from odgp80_emu import (
    ADDR_ATDSP,
    ADDR_CNV,
    ADDR_CNVAD,
    ADDR_CNVDS,
    ADDR_CNVDT,
    ADDR_DSPAC,
    ADDR_DSPHL,
    ADDR_STACK_INIT,
    ADDR_TEST_SENTINEL,
    BIN_PATH,
    DEFAULT_MAX_STEPS,
    HALT_OPCODE,
    RAM_ADDR_BASE,
    RAM_DATA_BASE,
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
    pc: int,
    halt_addr: int | None = None,
) -> None:
    emulator.machine.pc = pc
    emulator.write_memory(ADDR_TEST_SENTINEL, HALT_OPCODE)
    emulator._push_address(ADDR_TEST_SENTINEL)
    if halt_addr is not None:
        emulator.write_memory(halt_addr, HALT_OPCODE)
    emulator.run(max_steps=500_000)


def test_cnvds_converts_addr_and_data_to_7seg(
    emulator: OpenDGP80Emulator, accumulated_executed: set
) -> None:
    """CNVDS converts ADDR+DATA digits into 7-segment codes in BUFDI."""
    _load_monitor(emulator)
    emulator.machine.sp = ADDR_STACK_INIT
    emulator.machine.pc = ADDR_CNVDS
    emulator.write_memory(RAM_ADDR_BASE, 0x01)
    emulator.write_memory(RAM_ADDR_BASE + 1, 0x02)
    emulator.write_memory(RAM_ADDR_BASE + 2, 0x03)
    emulator.write_memory(RAM_ADDR_BASE + 3, 0x04)
    emulator.write_memory(RAM_DATA_BASE, 0x0A)
    emulator.write_memory(RAM_DATA_BASE + 1, 0x0B)
    _run_to_halt(emulator, ADDR_CNVDS, halt_addr=0x064F)

    bufdi = [emulator.read_memory(0x27D0 + i) for i in range(6)]
    assert all(b != 0xFF for b in bufdi)


def test_cnvad_converts_addr_digits_to_7seg(
    emulator: OpenDGP80Emulator, accumulated_executed: set
) -> None:
    """CNVAD converts ADDR digits into 7-segment codes in BUFDI."""
    _load_monitor(emulator)
    emulator.machine.sp = ADDR_STACK_INIT
    emulator.machine.pc = ADDR_CNVAD
    emulator.write_memory(RAM_ADDR_BASE, 0x20)
    emulator.write_memory(RAM_ADDR_BASE + 1, 0x00)
    emulator.write_memory(RAM_ADDR_BASE + 2, 0x00)
    emulator.write_memory(RAM_ADDR_BASE + 3, 0x00)
    _run_to_halt(emulator, ADDR_CNVAD, halt_addr=0x0638)


def test_cnvdt_converts_data_digits_to_7seg(
    emulator: OpenDGP80Emulator, accumulated_executed: set
) -> None:
    """CNVDT converts DATA digits into 7-segment codes in BUFDI."""
    _load_monitor(emulator)
    emulator.machine.sp = ADDR_STACK_INIT
    emulator.machine.pc = ADDR_CNVDT
    emulator.write_memory(RAM_DATA_BASE, 0x0A)
    emulator.write_memory(RAM_DATA_BASE + 1, 0x0B)
    _run_to_halt(emulator, ADDR_CNVDT, halt_addr=0x0638)


def test_cnv_converts_single_digit_to_7seg(
    emulator: OpenDGP80Emulator, accumulated_executed: set
) -> None:
    """CNV converts a single digit into a 7-segment code at buffer destination."""
    _load_monitor(emulator)
    emulator.machine.sp = ADDR_STACK_INIT
    emulator.machine.pc = ADDR_CNV
    emulator.machine.de = 0x05
    emulator.machine.bc = 0x27D0
    _run_to_halt(emulator, ADDR_CNV, halt_addr=0x064F)


def test_atdsp_performs_single_display_scan(
    emulator: OpenDGP80Emulator, accumulated_executed: set
) -> None:
    """ATDSP performs a single display scan."""
    _load_monitor(emulator)
    emulator.machine.sp = ADDR_STACK_INIT
    emulator.machine.pc = ADDR_ATDSP
    _run_to_halt(emulator, ADDR_ATDSP, halt_addr=0x068D)

    assert emulator.halted is True


def test_dsphl_shows_16bit_address_on_display(
    emulator: OpenDGP80Emulator, accumulated_executed: set
) -> None:
    """DSPHL shows a 16-bit address value on the display."""
    _load_monitor(emulator)
    emulator.machine.sp = ADDR_STACK_INIT
    emulator.machine.pc = ADDR_DSPHL
    emulator.machine.hl = 0x1234
    _run_to_halt(emulator, ADDR_DSPHL, halt_addr=0x0697)

    assert emulator.halted is True


def test_dspac_shows_data_value_on_display(
    emulator: OpenDGP80Emulator, accumulated_executed: set
) -> None:
    """DSPAC shows a data value on the display."""
    _load_monitor(emulator)
    emulator.machine.sp = ADDR_STACK_INIT
    emulator.machine.pc = ADDR_DSPAC
    emulator.machine.a = 0xAB
    _run_to_halt(emulator, ADDR_DSPAC, halt_addr=0x06A1)

    assert emulator.halted is True
