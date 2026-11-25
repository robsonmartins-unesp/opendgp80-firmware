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
# odgp80_emu.py

"""Headless Z80 emulator wrapper for the OpenDGP-80 Monitor Program.

Adapts the :mod:`z80`` package (``Z80Machine``) to the OpenDGP-80 hardware
model: loading a compiled ``.bin`` image into the emulated address space,
initializing PC/SP, bounded execution through ``ticks_to_stop`` (protection
against infinite loops), and I/O port capture through input/output callbacks.

The wrapped API matches the real :class:`z80.Z80Machine` discovered in the
environment (see :file:`doc/python_tester.md`).
"""

from z80 import Z80Machine

# Execution bound (ticks). Prevents runaway emulation of a program that never
# reaches HALT.
DEFAULT_MAX_STEPS: int = 50_000

# OpenDGP-80 I/O port map (reference/README.md, Chapter 5.3). Entries marked
# TBD are reserved for later monitor functionality.
PORT_DISPLAY_DATA: int = 0x00
PORT_DISPLAY_SCAN_KEYBOARD: int = 0x10
PORT_KEYBOARD_READ: int = 0x20
PORT_USART_DATA: int = 0x60
PORT_USART_CONTROL: int = 0x61
PORT_PPI_PORT_A: int = 0x70
PORT_PPI_PORT_B: int = 0x71
PORT_PPI_PORT_C: int = 0x72
PORT_PPI_CONTROL: int = 0x73


class OpenDGP80Emulator:
    """Headless Z80 emulator for the OpenDGP-80."""

    def __init__(self, max_steps: int = DEFAULT_MAX_STEPS) -> None:
        self.machine = Z80Machine()
        self.max_steps = max_steps
        self.io_reads: list[int] = []
        self.io_writes: list[tuple[int, int]] = []
        self._install_io_callbacks()

    def _install_io_callbacks(self) -> None:
        self.machine.set_input_callback(self._on_input)
        self.machine.set_output_callback(self._on_output)

    def _on_input(self, port: int) -> int:
        self.io_reads.append(port)
        return 0xFF

    def _on_output(self, port: int, value: int) -> None:
        self.io_writes.append((port, value))

    def load_binary(self, data: bytes | bytearray, base_address: int = 0x0000) -> None:
        self.machine.set_memory_block(base_address, bytes(data))
        self.machine.pc = base_address

    def run(self) -> int:
        self.machine.ticks_to_stop = self.max_steps
        return self.machine.run()

    @property
    def halted(self) -> bool:
        return bool(self.machine.halted)

    @property
    def pc(self) -> int:
        return int(self.machine.pc)

    @property
    def sp(self) -> int:
        return int(self.machine.sp)

    def read_memory(self, address: int) -> int:
        return int(self.machine.memory[address])

    def write_memory(self, address: int, value: int) -> None:
        self.machine.memory[address] = value & 0xFF
