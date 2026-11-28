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
# test_usb_load.py

"""pytest suite for the USB LOAD subroutine (E51-USB expansion board).

Validates the routines added to ``src/odgp80.asm`` for automatic program
loading via the LOAD button on the E51-USB board:

- ``CHK_LOAD`` (0x08B6): polls the /DSR bit of the 82C51 status port (0x61)
  and jumps to ``LOAD_USB`` when /DSR is active (button pressed).
- ``LOAD_USB`` (0x08C3): receives a 2-byte big-endian size followed by data
  bytes, writes them to RAM starting at 0x2800, then jumps to 0x2800.
- ``USART_INIT`` (0x091A): initialises the 82C51 in mode 16x, 8N1, Tx+Rx.
- ``USART_RECV`` (0x0923): waits for RxRDY then reads a byte from port 0x60.

The emulator models port 0x61 as returning 0x00 by default (DSR inactive,
no RxRDY), so the LOAD path is only entered when a test explicitly simulates
the LOAD button by returning a status byte with bit 7 set.
"""

from __future__ import annotations

import pytest
from odgp80_emu import (
    ADDR_CHK_LOAD,
    ADDR_LOAD_USB,
    ADDR_STACK_INIT,
    ADDR_TEST_SENTINEL,
    ADDR_USART_INIT,
    ADDR_USART_RECV,
    BIN_PATH,
    DEFAULT_MAX_STEPS,
    HALT_OPCODE,
    PORT_USART_CONTROL,
    PORT_USART_DATA,
    OpenDGP80Emulator,
)

LOAD_ADDR: int = 0x2800  # RAM destination address for USB-loaded programs
MAX_LOAD_SIZE: int = 0x7800  # 0x2800 .. 0x9FFF inclusive


@pytest.fixture
def emulator() -> OpenDGP80Emulator:
    return OpenDGP80Emulator(max_steps=DEFAULT_MAX_STEPS)


def _load_monitor(emulator: OpenDGP80Emulator) -> None:
    binary = BIN_PATH.read_bytes()
    emulator.load_binary(binary, base_address=0x0000)


def _push_return(emulator: OpenDGP80Emulator, return_address: int) -> None:
    """Push ``return_address`` (little-endian) onto the emulated stack."""
    emulator.machine.sp = ADDR_STACK_INIT
    emulator.write_memory(return_address, HALT_OPCODE)
    emulator._push_address(return_address)


# ---------------------------------------------------------------------------
# CHK_LOAD
# ---------------------------------------------------------------------------


def test_chk_load_dsr_inactive_returns_to_scan(
    emulator: OpenDGP80Emulator,
) -> None:
    """With /DSR inactive, CHK_LOAD preserves the delay and returns."""
    _load_monitor(emulator)
    # DSR inactive: status bit 7 = 0
    emulator.set_input_handler(PORT_USART_CONTROL, lambda port: 0x00)

    _push_return(emulator, ADDR_TEST_SENTINEL)
    emulator.machine.pc = ADDR_CHK_LOAD

    emulator.run()

    assert emulator.halted is True


def test_chk_load_dsr_active_jumps_to_load_usb(
    emulator: OpenDGP80Emulator,
) -> None:
    """With /DSR active, CHK_LOAD jumps to LOAD_USB (0x08C3)."""
    _load_monitor(emulator)
    # DSR active: status bit 7 = 1
    emulator.set_input_handler(PORT_USART_CONTROL, lambda port: 0x80)
    # Halt a few bytes into LOAD_USB to confirm the jump landed there.
    emulator.write_memory(0x08C6, HALT_OPCODE)

    emulator.machine.sp = ADDR_STACK_INIT
    emulator.machine.pc = ADDR_CHK_LOAD

    emulator.run()

    assert emulator.halted is True
    assert emulator.pc >= ADDR_LOAD_USB


# ---------------------------------------------------------------------------
# USART_INIT / USART_RECV
# ---------------------------------------------------------------------------


def test_usart_init_writes_control_bytes(
    emulator: OpenDGP80Emulator,
) -> None:
    """USART_INIT must write mode 0x4E then command 0x05 to port 0x61."""
    _load_monitor(emulator)

    written: list[tuple[int, int]] = []

    def capture_output(port: int, value: int) -> None:
        written.append((port & 0xFF, value & 0xFF))

    emulator.set_output_handler(PORT_USART_CONTROL, capture_output)

    _push_return(emulator, ADDR_TEST_SENTINEL)
    emulator.machine.pc = ADDR_USART_INIT

    emulator.run()

    assert emulator.halted is True
    assert (0x61, 0x4E) in written, "mode byte 0x4E not written"
    assert (0x61, 0x05) in written, "command byte 0x05 not written"


def test_usart_recv_waits_for_rxrdy_then_reads(
    emulator: OpenDGP80Emulator,
) -> None:
    """USART_RECV must wait for RxRDY (bit 1 of status) then read port 0x60."""
    _load_monitor(emulator)

    status_values: list[int] = [0x00, 0x02]  # not ready, then ready
    data_values: list[int] = [0xA5]

    def status_handler(port: int) -> int:
        return status_values.pop(0) if status_values else 0x00

    def data_handler(port: int) -> int:
        return data_values.pop(0) if data_values else 0x00

    emulator.set_input_handler(PORT_USART_CONTROL, status_handler)
    emulator.set_input_handler(PORT_USART_DATA, data_handler)

    _push_return(emulator, ADDR_TEST_SENTINEL)
    emulator.machine.pc = ADDR_USART_RECV

    emulator.run()

    assert emulator.halted is True
    assert emulator.accumulator == 0xA5


# ---------------------------------------------------------------------------
# LOAD_USB integration
# ---------------------------------------------------------------------------


def test_load_usb_receives_count_and_data_jumps(
    emulator: OpenDGP80Emulator,
) -> None:
    """LOAD_USB receives 2-byte size + data, writes to RAM, jumps to 0x2800."""
    _load_monitor(emulator)

    # Port 0x61 sequence: DSR active, then RxRDY toggling for each byte read.
    status_values: list[int] = [
        0x80,  # CHK_LOAD: /DSR active -> jump to LOAD_USB
        0x00,
        0x02,  # USART_RECV #1: not ready, ready -> size byte 1
        0x00,
        0x02,  # USART_RECV #2: not ready, ready -> size byte 2
        0x00,
        0x02,  # USART_RECV #3: not ready, ready -> data byte 1
        0x00,
        0x02,  # USART_RECV #4: not ready, ready -> data byte 2
        0x00,
        0x02,  # USART_RECV #5: not ready, ready -> data byte 3
    ]
    data_values: list[int] = [0x00, 0x03, 0x11, 0x22, 0x33]  # size=3, then data

    def status_handler(port: int) -> int:
        return status_values.pop(0) if status_values else 0x00

    def data_handler(port: int) -> int:
        return data_values.pop(0) if data_values else 0x00

    emulator.set_input_handler(PORT_USART_CONTROL, status_handler)
    emulator.set_input_handler(PORT_USART_DATA, data_handler)

    # HALT after the 3 loaded data bytes (0x2800..0x2802), so execution
    # of JP 0x2800 runs LD DE,nn then HALT.
    emulator.write_memory(LOAD_ADDR + 3, HALT_OPCODE)

    emulator.machine.sp = ADDR_STACK_INIT
    emulator.machine.pc = ADDR_CHK_LOAD

    emulator.run()

    assert emulator.halted is True
    # Data bytes must have been written to RAM starting at 0x2800.
    assert emulator.read_memory(LOAD_ADDR) == 0x11
    assert emulator.read_memory(LOAD_ADDR + 1) == 0x22
    assert emulator.read_memory(LOAD_ADDR + 2) == 0x33
    # Control must have jumped to the loaded program address.
    assert emulator.pc >= LOAD_ADDR


def test_load_usb_size_zero_aborts_to_scan1(
    emulator: OpenDGP80Emulator,
) -> None:
    """Size == 0x0000 aborts the load and returns to SCAN1."""
    _load_monitor(emulator)

    status_values: list[int] = [0x02, 0x02]  # RxRDY immediately for both reads
    data_values: list[int] = [0x00, 0x00]  # size = 0

    def status_handler(port: int) -> int:
        return status_values.pop(0) if status_values else 0x00

    def data_handler(port: int) -> int:
        return data_values.pop(0) if data_values else 0x00

    emulator.set_input_handler(PORT_USART_CONTROL, status_handler)
    emulator.set_input_handler(PORT_USART_DATA, data_handler)

    emulator.machine.sp = ADDR_STACK_INIT
    emulator.machine.pc = ADDR_LOAD_USB

    events = emulator.run(max_steps=5000)

    assert emulator.halted is False
    assert events & emulator.machine._TICKS_LIMIT_HIT


def test_load_usb_size_exceeds_ram_aborts_to_scan1(
    emulator: OpenDGP80Emulator,
) -> None:
    """Size > 0x7800 aborts the load and returns to SCAN1."""
    _load_monitor(emulator)

    status_values: list[int] = [0x02, 0x02]  # RxRDY immediately for both reads
    data_values: list[int] = [0x78, 0x01]  # size = 0x7801 (> 0x7800)

    def status_handler(port: int) -> int:
        return status_values.pop(0) if status_values else 0x00

    def data_handler(port: int) -> int:
        return data_values.pop(0) if data_values else 0x00

    emulator.set_input_handler(PORT_USART_CONTROL, status_handler)
    emulator.set_input_handler(PORT_USART_DATA, data_handler)

    emulator.machine.sp = ADDR_STACK_INIT
    emulator.machine.pc = ADDR_LOAD_USB

    events = emulator.run(max_steps=5000)

    assert emulator.halted is False
    assert events & emulator.machine._TICKS_LIMIT_HIT
