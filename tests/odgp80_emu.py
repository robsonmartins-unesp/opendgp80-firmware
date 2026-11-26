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

from __future__ import annotations

import re
from pathlib import Path

from z80 import Z80Machine

# Execution bound (ticks). Prevents runaway emulation of a program that never
# reaches HALT.
DEFAULT_MAX_STEPS: int = 50_000

# ---------------------------------------------------------------------------
# Memory map (reference/README.md, Chapter 5; reference/COMPATIBILITY.md).
# ---------------------------------------------------------------------------
# ROM / EEPROM (Program Monitor): 0x0000 - 0x0FFF (monitor uses 0x0000-0x08B5)
ADDR_ROM_START: int = 0x0000
ADDR_ROM_END: int = 0x0FFF
# SRAM user area: 0x2000 - 0x277F
ADDR_SRAM_USER_START: int = 0x2000
ADDR_SRAM_USER_END: int = 0x277F
# Monitor variables and stack: 0x2780 - 0x27FF
ADDR_MONITOR_VARS_START: int = 0x2780
ADDR_MONITOR_VARS_END: int = 0x27FF
# Monitor initial stack pointer (see src/odgp80.asm).
ADDR_STACK_INIT: int = 0x27B0
# Scratch area used by tests to place a HALT sentinel after a routine under test.
ADDR_TEST_SENTINEL: int = 0x2800

# ---------------------------------------------------------------------------
# I/O port map (reference/README.md, Chapter 5.3).
# ---------------------------------------------------------------------------
PORT_DISPLAY_DATA: int = 0x00
PORT_DISPLAY_SCAN_KEYBOARD: int = 0x10
PORT_KEYBOARD_READ: int = 0x20
PORT_USART_DATA: int = 0x60
PORT_USART_CONTROL: int = 0x61
PORT_PPI_PORT_A: int = 0x70
PORT_PPI_PORT_B: int = 0x71
PORT_PPI_PORT_C: int = 0x72
PORT_PPI_CONTROL: int = 0x73

# Addresses of the monitor routines used by the tests (src/odgp80.asm).
ADDR_START: int = 0x0000
ADDR_INKEY: int = 0x06A2


class OpenDGP80Emulator:
    """Headless Z80 emulator for the OpenDGP-80.

    The emulator models the OpenDGP-80 memory and I/O maps. The keyboard is
    modeled as an open bus that returns :data:`keyboard_value` (default
    ``0xFF`` = no key pressed) when the keyboard read port (0x20) is read.
    Output writes to any port are recorded in :attr:`io_writes`.
    """

    def __init__(self, max_steps: int = DEFAULT_MAX_STEPS) -> None:
        self.machine = Z80Machine()
        self.max_steps = max_steps
        # Keyboard value returned by reads of PORT_KEYBOARD_READ (0xFF = none).
        self.keyboard_value: int = 0xFF
        self.io_reads: list[int] = []
        self.io_writes: list[tuple[int, int]] = []
        self._install_io_callbacks()

    def _install_io_callbacks(self) -> None:
        self.machine.set_input_callback(self._on_input)
        self.machine.set_output_callback(self._on_output)

    def set_keyboard(self, value: int) -> None:
        """Define the value returned by reads of the keyboard port (0x20)."""
        self.keyboard_value = value & 0xFF

    def _on_input(self, port: int) -> int:
        self.io_reads.append(port)
        if port == PORT_KEYBOARD_READ:
            return self.keyboard_value
        return 0xFF  # open bus for unmapped ports

    def _on_output(self, port: int, value: int) -> None:
        self.io_writes.append((port, value))

    def load_binary(self, data: bytes | bytearray, base_address: int = 0x0000) -> None:
        self.machine.set_memory_block(base_address, bytes(data))
        self.machine.pc = base_address

    def run(self) -> int:
        self.machine.ticks_to_stop = self.max_steps
        return self.machine.run()

    def run_until_halt_or_limit(self) -> int:
        """Run the machine and return the event mask from ``Z80Machine.run``."""
        return self.run()

    @property
    def halted(self) -> bool:
        return bool(self.machine.halted)

    @property
    def pc(self) -> int:
        return int(self.machine.pc)

    @property
    def sp(self) -> int:
        return int(self.machine.sp)

    @property
    def accumulator(self) -> int:
        """Current value of the accumulator register (A)."""
        return int(self.machine.a)

    def read_memory(self, address: int) -> int:
        return int(self.machine.memory[address])

    def write_memory(self, address: int, value: int) -> None:
        self.machine.memory[address] = value & 0xFF

    def _push_address(self, address: int) -> None:
        """Place a 16-bit address at the current stack pointer (little-endian)."""
        self.write_memory(self.sp, address & 0xFF)
        self.write_memory(self.sp + 1, (address >> 8) & 0xFF)


# ---------------------------------------------------------------------------
# Assembly coverage helpers (prompts/specs/coverage_asm.md).
# ---------------------------------------------------------------------------

# Z80 directives that are not executable instructions (excluded from coverage).
_LST_DIRECTIVES: frozenset[str] = frozenset(
    {"EQU", "ORG", "END", "DEFB", "DEFW", "DEFM", "DS", "DEFS", "DEFL", "MACRO", "ENDM", "INCLUDE"}
)

# Matches a .lst line that contains executable opcode bytes:
#   <address> <hex bytes> <mnemonic or label:mnemonic> ...
_LST_INSTRUCTION_RE = re.compile(
    r"^\s*([0-9A-Fa-f]{4})\s+([0-9A-Fa-f]{2}(?:\s+[0-9A-Fa-f]{2})*)\s+(.*)$"
)


def parse_lst(lst_path: str | Path) -> dict[int, tuple[int, str]]:
    """Parse a ``z80asm`` ``.lst`` file.

    Returns a mapping of executable instruction address to
    ``(line_number, source_snippet)``.  Data-only lines (``DEFB``, ``EQU``,
    ``ORG`` …) are excluded.
    """
    entries: dict[int, tuple[int, str]] = {}
    with open(lst_path) as f:
        for line_no, line in enumerate(f, 1):
            line = line.rstrip("\n")
            match = _LST_INSTRUCTION_RE.match(line)
            if not match:
                continue
            address = int(match.group(1), 16)
            rest = match.group(3).strip()
            # Drop any label prefix (text before the last ':').
            after_label = rest.split(":")[-1].strip()
            if not after_label:
                continue
            first_word = after_label.split()[0].upper()
            if first_word in _LST_DIRECTIVES:
                continue
            if not first_word or first_word[0].isdigit():
                continue
            entries[address] = (line_no, rest)
    return entries


def collect_executed_addresses(
    machine: Z80Machine,
    addresses: set[int],
    max_steps: int = DEFAULT_MAX_STEPS,
) -> set[int]:
    """Execute the machine with breakpoints on every candidate address and
    return the set of addresses that were reached (PC fetch points).

    Breakpoints are set on all candidate addresses at once.  Each time
    ``run()`` stops on a breakpoint, that address is recorded, its breakpoint
    is cleared, and execution continues from the current PC.  The loop ends
    when no remaining breakpoint is reached (ticks limit or HALT).
    """
    remaining: set[int] = set(addresses)
    executed: set[int] = set()

    for addr in remaining:
        machine.set_breakpoint(addr)

    try:
        while remaining:
            machine.ticks_to_stop = max_steps
            events = machine.run()

            if events & machine._BREAKPOINT_HIT:
                pc = int(machine.pc)
                executed.add(pc)
                remaining.discard(pc)
                machine.clear_breakpoint(pc)
            else:
                break
    finally:
        for addr in remaining:
            machine.clear_breakpoint(addr)

    return executed


def generate_coverage_report(
    lst_path: str | Path,
    executed: set[int],
    total_addresses: int | None = None,
) -> str:
    """Build a human-readable coverage report string."""
    entries = parse_lst(lst_path)
    total = total_addresses if total_addresses is not None else len(entries)
    executed_addresses = executed & set(entries.keys())
    covered_count = len(executed_addresses)
    uncovered = sorted(set(entries.keys()) - executed_addresses)
    uncovered_count = len(uncovered)
    percent = (100.0 * covered_count / total) if total else 0.0

    lines: list[str] = []
    lines.append("=== Assembly Coverage Report ===")
    lines.append(f"List: {lst_path}")
    lines.append(f"Total instruction addresses: {total}")
    lines.append(f"Executed: {covered_count} ({percent:.1f}%)")
    lines.append(f"Uncovered: {uncovered_count} ({100.0 - percent:.1f}%)")
    lines.append("")

    if uncovered:
        lines.append("Uncovered addresses:")
        n = len(str(max(entries[addr][0] for addr in uncovered)))
        print(n)
        for addr in uncovered:
            line_no, rest = entries[addr]
            # Strip the trailing comment first so any ':' inside it cannot be
            # mistaken for the label separator; then drop the label (text
            # before the first ':') to keep only the mnemonic.
            code = rest.split(";")[0].strip()
            if ":" in code:
                code = code.split(":", 1)[-1].strip()
            snippet = code
            lines.append(f"  0x{addr:04X} (lst line {line_no:{n}d}): {snippet}")
    else:
        lines.append("All instruction addresses covered.")

    lines.append("")
    return "\n".join(lines)
