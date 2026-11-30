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

# Path to the compiled OpenDGP-80 binary.
BIN_PATH = Path(__file__).resolve().parent.parent / "build" / "odgp80.bin"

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

# Z80 opcodes used by test sentinels and timing-routine patches.
HALT_OPCODE: int = 0x76
RET_OPCODE: int = 0xC9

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
ADDR_START_ROUTINE: int = 0x0069
ADDR_RST6: int = 0x00CA
ADDR_KEY0: int = 0x015B
ADDR_LVL0: int = 0x01E2
ADDR_LVL1: int = 0x0247
ADDR_LVL2: int = 0x02DE
ADDR_LVL3: int = 0x0369
ADDR_LVL37: int = 0x0430
ADDR_LVL4: int = 0x04F0
ADDR_LVL5: int = 0x0548
ADDR_MNAD: int = 0x05B6
ADDR_MNDT: int = 0x05D3
ADDR_CNVDS: int = 0x0616
ADDR_CNVAD: int = 0x0622
ADDR_CNVDT: int = 0x0639
ADDR_CNV: int = 0x0650
ADDR_DELAY: int = 0x0661
ADDR_ATDSP: int = 0x066B
ADDR_DSPHL: int = 0x068E
ADDR_DSPAC: int = 0x0698
ADDR_INKEY: int = 0x06A2
ADDR_GETKEY: int = 0x070A
ADDR_TIME: int = 0x071F
ADDR_WRIT: int = 0x0800
ADDR_DELAYE: int = 0x0860
ADDR_READ: int = 0x086D
ADDR_DELAY2: int = 0x08B0
ADDR_WRITEE: int = 0x092F
ADDR_WEREJ: int = 0x0964
ADDR_WEREJ_RET: int = 0x0969
ADDR_WREER: int = 0x9F00
ADDR_WREER_AFTER_WRITE: int = 0x9F01
ADDR_WREER_RET: int = 0x9F06

# USB load routine addresses (src/odgp80.asm).
ADDR_CHK_LOAD: int = 0x08B6
ADDR_LOAD_USB: int = 0x08C3
ADDR_USART_INIT: int = 0x091D
ADDR_USART_RECV: int = 0x0926

# Monitor command equates (src/odgp80.asm).
CMD_IN: int = 0x06
CMD_OUT: int = 0x07
CMD_XRGL: int = 0x08
CMD_SUB: int = 0x09
CMD_XRG: int = 0x0A
CMD_INS: int = 0x0B
CMD_DSP: int = 0x0C
CMD_INC: int = 0x0D
CMD_DEC: int = 0x0E
CMD_EXEC: int = 0x0F

# Monitor RAM variables (src/odgp80.asm).
RAM_ADDR0: int = 0x27C8
RAM_ADDR1: int = 0x27CA
RAM_ADDR2: int = 0x27CC
RAM_BYTE1: int = 0x27CE
RAM_BYTE2: int = 0x27CF
RAM_BUFKEY: int = 0x27D6
RAM_CNT: int = 0x27D8
RAM_LVL: int = 0x27D9
RAM_CMD: int = 0x27DA
RAM_REG: int = 0x27DB
RAM_FLAG: int = 0x27DC
RAM_KEY: int = 0x27DD
RAM_CNTAD: int = 0x27DE
RAM_ADDR_BASE: int = 0x27E0
RAM_DATA_BASE: int = 0x27E4
RAM_PORT: int = 0x27E6

# Session-level assembly coverage configuration. It is enabled by the pytest
# configuration only; production emulator use remains unaffected.
_coverage_candidate_addresses: set[int] | None = None
_coverage_accumulated: set[int] | None = None


def configure_coverage(
    candidate_addresses: set[int] | None,
    accumulated: set[int] | None,
) -> None:
    """Configure optional instruction coverage collection for emulator runs.

    When configured, every :meth:`OpenDGP80Emulator.run` call records the ROM
    instruction fetch addresses it reaches into ``accumulated``. Passing
    ``None`` for both arguments disables the session instrumentation.
    """
    global _coverage_accumulated, _coverage_candidate_addresses

    if (candidate_addresses is None) != (accumulated is None):
        raise ValueError("candidate_addresses and accumulated must both be set or both be None")

    _coverage_candidate_addresses = candidate_addresses
    _coverage_accumulated = accumulated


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
        self._keyboard_sequence: list[int] = []
        self._input_handlers: dict = {}
        self._output_handlers: dict = {}
        self.io_reads: list[int] = []
        self.io_writes: list[tuple[int, int]] = []
        self._install_io_callbacks()

    def _install_io_callbacks(self) -> None:
        self.machine.set_input_callback(self._on_input)
        self.machine.set_output_callback(self._on_output)

    def set_keyboard(self, value: int) -> None:
        """Define the value returned by reads of the keyboard port (0x20)."""
        self.keyboard_value = value & 0xFF
        self._keyboard_sequence = []

    def set_keyboard_sequence(self, values: list[int]) -> None:
        """Queue of values returned by successive reads of port 0x20.

        Each read of the keyboard port consumes the next value from the queue.
        When the queue is exhausted, reads return keyboard_value
        (default 0xFF = no key).  This models pressing and releasing keys
        through the keyboard matrix while the monitor scan loop runs.
        """
        self.keyboard_value = 0xFF
        self._keyboard_sequence = [v & 0xFF for v in values]

    def set_input_handler(self, port: int, handler) -> None:
        """Install a custom input handler for a given port.

        The handler is called with (port) and must return the byte read.
        It takes precedence over the default open-bus / keyboard behaviour.
        """
        self._input_handlers[port] = handler

    def set_output_handler(self, port: int, handler) -> None:
        """Install a custom output handler for a given port.

        The handler is called with (port, value) on every write.  It runs
        in addition to recording the write in io_writes.
        """
        self._output_handlers[port] = handler

    def _on_input(self, port: int) -> int:
        self.io_reads.append(port)
        # If a keyboard sequence is active, consume from it for any input read.
        # The Z80 captures IN port addresses with A on the upper bus, so the
        # exact 16-bit port value varies; we model the keyboard as the only
        # meaningful input source.
        if self._keyboard_sequence:
            return self._keyboard_sequence.pop(0)
        # Handlers are keyed by the low byte of the port (see output note
        # below).
        port_low = port & 0xFF
        if port_low in self._input_handlers:
            return self._input_handlers[port_low](port_low) & 0xFF
        if port_low == PORT_KEYBOARD_READ:
            return self.keyboard_value
        if port_low == PORT_USART_CONTROL:
            return 0x00  # DSR inactive, no RxRDY (default state of 82C51 status)
        return 0xFF  # open bus for unmapped ports

    def _on_output(self, port: int, value: int) -> None:
        self.io_writes.append((port, value))
        port_low = port & 0xFF
        if port_low in self._output_handlers:
            self._output_handlers[port_low](port_low, value & 0xFF)

    def load_binary(self, data: bytes | bytearray, base_address: int = 0x0000) -> None:
        self.machine.set_memory_block(base_address, bytes(data))
        self.machine.pc = base_address

    def run(self, max_steps: int | None = None) -> int:
        ticks = max_steps if max_steps is not None else self.max_steps
        if _coverage_candidate_addresses is not None and _coverage_accumulated is not None:
            return _run_with_coverage(
                self.machine,
                _coverage_candidate_addresses,
                _coverage_accumulated,
                ticks,
            )

        self.machine.ticks_to_stop = ticks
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


def _run_with_coverage(
    machine: Z80Machine,
    addresses: set[int],
    accumulated: set[int],
    max_steps: int = DEFAULT_MAX_STEPS,
) -> int:
    """Execute a machine while recording instruction fetch breakpoints.

    Breakpoints are installed only for as-yet-uncovered instruction addresses.
    Each hit is accumulated and cleared, then execution resumes from the same
    PC. The final event mask is returned when the CPU halts or reaches its tick
    limit without reaching another candidate address.
    """
    remaining = set(addresses) - accumulated
    events = 0

    for addr in remaining:
        machine.set_breakpoint(addr)

    try:
        while remaining:
            machine.ticks_to_stop = max_steps
            events = machine.run()

            if events & machine._BREAKPOINT_HIT:
                pc = int(machine.pc)
                accumulated.add(pc)
                remaining.discard(pc)
                machine.clear_breakpoint(pc)
            else:
                break
    finally:
        for addr in remaining:
            machine.clear_breakpoint(addr)

    return events


def collect_executed_addresses(
    machine: Z80Machine,
    addresses: set[int],
    max_steps: int = DEFAULT_MAX_STEPS,
) -> set[int]:
    """Execute ``machine`` and return the candidate instruction addresses hit."""
    executed: set[int] = set()
    _run_with_coverage(machine, addresses, executed, max_steps)
    return executed


def record_coverage(
    machine: Z80Machine,
    candidate_addresses: set[int],
    accumulated: set[int],
    max_steps: int = DEFAULT_MAX_STEPS,
) -> None:
    """Run a standalone coverage scenario and update ``accumulated`` in place.

    Normal pytest tests do not call this helper: session instrumentation in
    ``conftest.py`` records addresses during :meth:`OpenDGP80Emulator.run`.
    """
    _run_with_coverage(machine, candidate_addresses, accumulated, max_steps)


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
