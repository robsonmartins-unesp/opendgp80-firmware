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

"""pytest suite for the OpenDGP-80 Monitor Program smoke test.

Validates that the compiled :file:`src/odgp80.asm` binary:
- assembles without errors (via ``make build``);
- loads into the headless Z80 emulator;
- initializes the stack pointer;
- writes a signature byte to SRAM;
- reaches ``HALT`` instead of looping forever.
"""

from __future__ import annotations

from pathlib import Path

import pytest
from odgp80_emu import DEFAULT_MAX_STEPS, OpenDGP80Emulator

BIN_PATH = Path(__file__).resolve().parent.parent / "build" / "odgp80.bin"

# Signature byte written by the bootstrap monitor to SRAM.
SIGNATURE_BYTE: int = 0xA5
# SRAM address where the signature is stored (OpenDGP-80 user RAM).
SIGNATURE_ADDRESS: int = 0x2000
# Entry point of the monitor image (ROM starts at 0x0000).
ENTRY_ADDRESS: int = 0x0000


@pytest.fixture
def emulator() -> OpenDGP80Emulator:
    return OpenDGP80Emulator(max_steps=DEFAULT_MAX_STEPS)


def test_binary_exists() -> None:
    assert BIN_PATH.is_file(), f"Missing compiled binary: {BIN_PATH} (run 'make build')"


def test_monitor_initializes_sp_and_halts(emulator: OpenDGP80Emulator) -> None:
    binary = BIN_PATH.read_bytes()
    emulator.load_binary(binary, base_address=ENTRY_ADDRESS)

    emulator.run()

    assert emulator.halted is True, (
        "Monitor did not reach HALT within max_steps (possible infinite loop)"
    )
    assert emulator.sp == 0x27B0, "Stack pointer was not initialized"
    assert emulator.read_memory(SIGNATURE_ADDRESS) == SIGNATURE_BYTE, (
        f"Signature byte not written to SRAM at 0x{SIGNATURE_ADDRESS:04X}"
    )


def test_max_steps_prevents_runaway(emulator: OpenDGP80Emulator) -> None:
    # A program with no HALT must not run forever; ticks_to_stop bounds it.
    emulator.machine.set_memory_block(ENTRY_ADDRESS, b"\x00")  # NOP only
    emulator.machine.pc = ENTRY_ADDRESS

    events = emulator.run()

    assert emulator.halted is False
    assert events & emulator.machine._TICKS_LIMIT_HIT
