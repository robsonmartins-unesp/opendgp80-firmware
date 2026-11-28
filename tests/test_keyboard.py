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
# test_keyboard.py

"""Tests for keyboard input and command dispatch in the Monitor Program.

Tests drive the monitor by setting RAM variables (LVL, CMD, KEY, FLAG, CNT,
ADDR, DATA, PORT, REG) to the state expected *after* a key has been read from
the keyboard, then jumping to the corresponding level entry point (LVL0-LVL5).
This exercises the command dispatch logic deterministically.  The KEY0-KEY8
tests additionally use real port-0x20 input sequences to verify keyboard
sampling, conversion, confirmation, and release handling.

INKEY and GETKEY keyboard reading routines are also tested here.
"""

from __future__ import annotations

import pytest
from odgp80_emu import (
    ADDR_GETKEY,
    ADDR_INKEY,
    ADDR_KEY0,
    ADDR_LVL0,
    ADDR_LVL1,
    ADDR_LVL2,
    ADDR_LVL3,
    ADDR_LVL4,
    ADDR_LVL5,
    ADDR_LVL37,
    ADDR_STACK_INIT,
    ADDR_TEST_SENTINEL,
    BIN_PATH,
    CMD_DEC,
    CMD_DSP,
    CMD_EXEC,
    CMD_IN,
    CMD_INC,
    CMD_INS,
    CMD_OUT,
    CMD_SUB,
    CMD_XRG,
    CMD_XRGL,
    DEFAULT_MAX_STEPS,
    HALT_OPCODE,
    RAM_ADDR0,
    RAM_ADDR1,
    RAM_ADDR2,
    RAM_ADDR_BASE,
    RAM_BUFKEY,
    RAM_BYTE1,
    RAM_BYTE2,
    RAM_CMD,
    RAM_CNT,
    RAM_CNTAD,
    RAM_DATA_BASE,
    RAM_FLAG,
    RAM_KEY,
    RAM_LVL,
    RAM_PORT,
    RAM_REG,
    OpenDGP80Emulator,
)


@pytest.fixture
def emulator() -> OpenDGP80Emulator:
    return OpenDGP80Emulator(max_steps=DEFAULT_MAX_STEPS)


def _load_monitor(emulator: OpenDGP80Emulator) -> None:
    binary = BIN_PATH.read_bytes()
    emulator.load_binary(binary, base_address=0x0000)


def _set_monitor_vars(
    emulator: OpenDGP80Emulator,
    *,
    lvl: int | None = None,
    cmd: int | None = None,
    key: int | None = None,
    flag: int | None = None,
    cnt: int | None = None,
    cntad: int | None = None,
    addr: list[int] | None = None,
    data: list[int] | None = None,
    port: int | None = None,
    reg: int | None = None,
) -> None:
    if lvl is not None:
        emulator.write_memory(RAM_LVL, lvl)
    if cmd is not None:
        emulator.write_memory(RAM_CMD, cmd)
    if key is not None:
        emulator.write_memory(RAM_KEY, key)
    if flag is not None:
        emulator.write_memory(RAM_FLAG, flag)
    if cnt is not None:
        emulator.write_memory(RAM_CNT, cnt)
    if cntad is not None:
        emulator.write_memory(RAM_CNTAD, cntad)
    if addr is not None:
        for i, digit in enumerate(addr):
            emulator.write_memory(RAM_ADDR_BASE + i, digit & 0xFF)
    if data is not None:
        for i, digit in enumerate(data):
            emulator.write_memory(RAM_DATA_BASE + i, digit & 0xFF)
    if port is not None:
        emulator.write_memory(RAM_PORT, port)
    if reg is not None:
        emulator.write_memory(RAM_REG, reg)


def _run_to_sentinel(
    emulator: OpenDGP80Emulator,
    pc_entry: int,
    halt_after_addr: int,
) -> None:
    emulator.machine.sp = ADDR_STACK_INIT
    emulator.machine.pc = pc_entry
    emulator.write_memory(ADDR_TEST_SENTINEL, HALT_OPCODE)
    emulator._push_address(ADDR_TEST_SENTINEL)
    emulator.write_memory(halt_after_addr, HALT_OPCODE)
    emulator.run(max_steps=500_000)


def _read_word(emulator: OpenDGP80Emulator, address: int) -> int:
    """Read a little-endian monitor RAM word."""
    return emulator.read_memory(address) | (emulator.read_memory(address + 1) << 8)


def _write_word(emulator: OpenDGP80Emulator, address: int, value: int) -> None:
    """Write a little-endian monitor RAM word."""
    emulator.write_memory(address, value & 0xFF)
    emulator.write_memory(address + 1, (value >> 8) & 0xFF)


# ---------------------------------------------------------------------------
# KEY0-KEY8: keyboard sampling, conversion, and confirmation
# ---------------------------------------------------------------------------


def test_key0_accepts_valid_first_key_sample(
    emulator: OpenDGP80Emulator, accumulated_executed: set
) -> None:
    """A mapped sample must become the pending key when FLAG is clear."""
    _load_monitor(emulator)
    emulator.machine.sp = ADDR_STACK_INIT
    emulator.machine.pc = ADDR_KEY0
    emulator.write_memory(RAM_BUFKEY, 0xFF)
    _set_monitor_vars(emulator, lvl=0, cmd=0, key=0xFF, flag=0, cnt=0)
    emulator.set_keyboard_sequence([0xFE])
    emulator.write_memory(0x00B6, HALT_OPCODE)  # SCAN4
    emulator.run(max_steps=500_000)

    assert emulator.halted
    assert emulator.read_memory(RAM_BUFKEY + 1) == 0xFE
    assert emulator.read_memory(RAM_KEY) == CMD_INS
    assert emulator.read_memory(RAM_FLAG) == 0x0F
    assert emulator.read_memory(RAM_CMD) == 0
    assert emulator.read_memory(RAM_LVL) == 0
    assert emulator.read_memory(RAM_CNT) == 0


def test_key0_confirms_repeated_key_and_dispatches_command(
    emulator: OpenDGP80Emulator, accumulated_executed: set
) -> None:
    """A repeated mapped sample must confirm KEY and dispatch INS through LVL0."""
    _load_monitor(emulator)
    emulator.machine.sp = ADDR_STACK_INIT
    emulator.machine.pc = ADDR_KEY0
    emulator.write_memory(RAM_BUFKEY, 0xFF)
    _set_monitor_vars(emulator, lvl=0, cmd=0, key=CMD_INS, flag=0x0F, cnt=0)
    emulator.set_keyboard_sequence([0xFE])
    emulator.write_memory(0x0244, HALT_OPCODE)  # LVL0 returns through KEY21
    emulator.run(max_steps=500_000)

    assert emulator.halted
    assert emulator.read_memory(RAM_KEY) == CMD_INS
    assert emulator.read_memory(RAM_FLAG) == 0xFF
    assert emulator.read_memory(RAM_CMD) == CMD_INS
    assert emulator.read_memory(RAM_LVL) == 1
    assert emulator.read_memory(RAM_CNT) == 4


def test_key0_handles_released_key_sample(
    emulator: OpenDGP80Emulator, accumulated_executed: set
) -> None:
    """A released second sample must decode the saved first-column sample."""
    _load_monitor(emulator)
    emulator.machine.sp = ADDR_STACK_INIT
    emulator.machine.pc = ADDR_KEY0
    emulator.write_memory(RAM_BUFKEY, 0xFE)
    _set_monitor_vars(emulator, lvl=0, cmd=0, key=0xFF, flag=0, cnt=0)
    emulator.set_keyboard_sequence([0xFF])
    emulator.write_memory(0x00B6, HALT_OPCODE)
    emulator.run(max_steps=500_000)

    assert emulator.halted
    assert emulator.read_memory(RAM_BUFKEY + 1) == 0xFF
    assert emulator.read_memory(RAM_KEY) == 3
    assert emulator.read_memory(RAM_FLAG) == 0x0F
    assert emulator.read_memory(RAM_CMD) == 0
    assert emulator.read_memory(RAM_LVL) == 0
    assert emulator.read_memory(RAM_CNT) == 0


def test_key0_rejects_different_confirmation_sample(
    emulator: OpenDGP80Emulator, accumulated_executed: set
) -> None:
    """A sample different from the pending KEY must clear the key state."""
    _load_monitor(emulator)
    emulator.machine.sp = ADDR_STACK_INIT
    emulator.machine.pc = ADDR_KEY0
    emulator.write_memory(RAM_BUFKEY, 0xFF)
    _set_monitor_vars(emulator, lvl=3, cmd=CMD_EXEC, key=CMD_XRG, flag=0x0F, cnt=2)
    emulator.set_keyboard_sequence([0xFE])
    emulator.write_memory(0x00B6, HALT_OPCODE)
    emulator.run(max_steps=500_000)

    assert emulator.halted
    assert emulator.read_memory(RAM_KEY) == 0xFF
    assert emulator.read_memory(RAM_FLAG) == 0
    assert emulator.read_memory(RAM_CMD) == CMD_EXEC
    assert emulator.read_memory(RAM_LVL) == 3
    assert emulator.read_memory(RAM_CNT) == 2


def test_key0_rejects_unmapped_keyboard_row(
    emulator: OpenDGP80Emulator, accumulated_executed: set
) -> None:
    """An unmapped matrix value must clear KEY and FLAG without dispatching."""
    _load_monitor(emulator)
    emulator.machine.sp = ADDR_STACK_INIT
    emulator.machine.pc = ADDR_KEY0
    emulator.write_memory(RAM_BUFKEY, 0xFF)
    _set_monitor_vars(emulator, lvl=1, cmd=CMD_DSP, key=0, flag=0x0F, cnt=4)
    emulator.set_keyboard_sequence([0xF0])
    emulator.write_memory(0x00B6, HALT_OPCODE)
    emulator.run(max_steps=500_000)

    assert emulator.halted
    assert emulator.read_memory(RAM_KEY) == 0xFF
    assert emulator.read_memory(RAM_FLAG) == 0
    assert emulator.read_memory(RAM_CMD) == CMD_DSP
    assert emulator.read_memory(RAM_LVL) == 1
    assert emulator.read_memory(RAM_CNT) == 4


def test_key0_clears_state_when_both_samples_have_no_key(
    emulator: OpenDGP80Emulator, accumulated_executed: set
) -> None:
    """Two no-key samples must clear a pending key confirmation state."""
    _load_monitor(emulator)
    emulator.machine.sp = ADDR_STACK_INIT
    emulator.machine.pc = ADDR_KEY0
    emulator.write_memory(RAM_BUFKEY, 0xFF)
    _set_monitor_vars(emulator, lvl=5, cmd=CMD_OUT, key=CMD_OUT, flag=0x0F, cnt=1)
    emulator.set_keyboard_sequence([0xFF])
    emulator.write_memory(0x00B6, HALT_OPCODE)
    emulator.run(max_steps=500_000)

    assert emulator.halted
    assert emulator.read_memory(RAM_KEY) == 0xFF
    assert emulator.read_memory(RAM_FLAG) == 0
    assert emulator.read_memory(RAM_CMD) == CMD_OUT
    assert emulator.read_memory(RAM_LVL) == 5
    assert emulator.read_memory(RAM_CNT) == 1


# ---------------------------------------------------------------------------
# LVL0: command dispatch
# ---------------------------------------------------------------------------


def test_lvL0_dispatch_ins(emulator: OpenDGP80Emulator, accumulated_executed: set) -> None:
    """LVL0 with KEY=INS must set LVL=1 and CNT=4."""
    _load_monitor(emulator)
    _set_monitor_vars(emulator, lvl=0, cmd=0, key=CMD_INS, flag=0xFF)
    _run_to_sentinel(emulator, ADDR_LVL0, halt_after_addr=0x0244)

    assert emulator.read_memory(RAM_LVL) == 1
    assert emulator.read_memory(RAM_CNT) == 4
    assert emulator.read_memory(RAM_CMD) == CMD_INS


def test_lvL0_dispatch_dsp(emulator: OpenDGP80Emulator, accumulated_executed: set) -> None:
    """LVL0 with KEY=DSP must set LVL=1 and CNT=4."""
    _load_monitor(emulator)
    _set_monitor_vars(emulator, lvl=0, cmd=0, key=CMD_DSP, flag=0xFF)
    _run_to_sentinel(emulator, ADDR_LVL0, halt_after_addr=0x0244)

    assert emulator.read_memory(RAM_LVL) == 1
    assert emulator.read_memory(RAM_CNT) == 4
    assert emulator.read_memory(RAM_CMD) == CMD_DSP


def test_lvL0_dispatch_sub(emulator: OpenDGP80Emulator, accumulated_executed: set) -> None:
    """LVL0 with KEY=SUB must set LVL=1 and CNT=4."""
    _load_monitor(emulator)
    _set_monitor_vars(emulator, lvl=0, cmd=0, key=CMD_SUB, flag=0xFF)
    _run_to_sentinel(emulator, ADDR_LVL0, halt_after_addr=0x0244)

    assert emulator.read_memory(RAM_LVL) == 1
    assert emulator.read_memory(RAM_CNT) == 4
    assert emulator.read_memory(RAM_CMD) == CMD_SUB


def test_lvL0_dispatch_exec(emulator: OpenDGP80Emulator, accumulated_executed: set) -> None:
    """LVL0 with KEY=EXEC must set LVL=1 and CNT=4 (EXEC handled in LVL3)."""
    _load_monitor(emulator)
    _set_monitor_vars(emulator, lvl=0, cmd=0, key=CMD_EXEC, flag=0xFF)
    _run_to_sentinel(emulator, ADDR_LVL0, halt_after_addr=0x0244)

    assert emulator.read_memory(RAM_LVL) == 1
    assert emulator.read_memory(RAM_CNT) == 4


def test_lvL0_dispatch_xrg(emulator: OpenDGP80Emulator, accumulated_executed: set) -> None:
    """LVL0 with KEY=XRG must set LVL=3."""
    _load_monitor(emulator)
    _set_monitor_vars(emulator, lvl=0, cmd=0, key=CMD_XRG, flag=0xFF)
    _run_to_sentinel(emulator, ADDR_LVL0, halt_after_addr=0x0211)
    assert emulator.read_memory(RAM_LVL) == 3


@pytest.mark.parametrize("command", [CMD_IN, CMD_OUT])
def test_lvl0_dispatches_io_commands_to_port_entry(
    emulator: OpenDGP80Emulator, accumulated_executed: set, command: int
) -> None:
    """LVL0 must send IN and OUT commands to LVL5 with a two-digit port entry."""
    _load_monitor(emulator)
    _set_monitor_vars(emulator, lvl=0, cmd=0, key=command, flag=0xFF)
    _run_to_sentinel(emulator, ADDR_LVL0, halt_after_addr=0x0233)

    assert emulator.read_memory(RAM_CMD) == command
    assert emulator.read_memory(RAM_LVL) == 5
    assert emulator.read_memory(RAM_CNT) == 2
    assert emulator.read_memory(0x27D0) == 0x8C


@pytest.mark.parametrize(
    ("command", "halt_after_addr", "expected_level"),
    [
        (CMD_XRGL, 0x021D, 4),
        (CMD_INC, 0x02EC, 0),
        (CMD_DEC, 0x02F1, 0),
    ],
)
def test_lvL0_handles_xrgl_and_navigation_keys(
    emulator: OpenDGP80Emulator,
    accumulated_executed: set,
    command: int,
    halt_after_addr: int,
    expected_level: int,
) -> None:
    """LVL0 must dispatch XRG' and ignore INC/DEC as monitor commands."""
    _load_monitor(emulator)
    _set_monitor_vars(emulator, lvl=0, cmd=0, key=command, flag=0xFF)
    _run_to_sentinel(emulator, ADDR_LVL0, halt_after_addr)

    assert emulator.read_memory(RAM_LVL) == expected_level


# ---------------------------------------------------------------------------
# LVL1: address digit entry and command transitions
# ---------------------------------------------------------------------------


@pytest.mark.parametrize("command", [CMD_XRG, CMD_XRGL])
def test_lvl1_xrg_first_digit_clears_remaining_address_digits(
    emulator: OpenDGP80Emulator, accumulated_executed: set, command: int
) -> None:
    """The first XRG/XRG' address digit must clear the remaining address digits."""
    _load_monitor(emulator)
    _set_monitor_vars(
        emulator,
        lvl=1,
        cmd=command,
        cnt=4,
        key=0x03,
        addr=[0x00, 0x01, 0x02, 0x03],
    )
    _run_to_sentinel(emulator, ADDR_LVL1, halt_after_addr=0x0280)

    assert [emulator.read_memory(RAM_ADDR_BASE + i) for i in range(4)] == [3, 0xFF, 0xFF, 0xFF]
    assert emulator.read_memory(RAM_CNT) == 3


def test_lvl1_keeps_partial_address_for_non_register_command(
    emulator: OpenDGP80Emulator, accumulated_executed: set
) -> None:
    """A partial INS address must return to scanning without clearing later digits."""
    _load_monitor(emulator)
    _set_monitor_vars(
        emulator,
        lvl=1,
        cmd=CMD_INS,
        cnt=3,
        key=0x04,
        addr=[0x01, 0x02, 0x03, 0x04],
    )
    _run_to_sentinel(emulator, ADDR_LVL1, halt_after_addr=0x0176)

    assert [emulator.read_memory(RAM_ADDR_BASE + i) for i in range(4)] == [1, 4, 3, 4]
    assert emulator.read_memory(RAM_CNT) == 2


def test_lvL1_ins_transition(emulator: OpenDGP80Emulator, accumulated_executed: set) -> None:
    """LVL1 with CNT=1 and CMD=INS must transition to LVL=2, CNT=2."""
    _load_monitor(emulator)
    _set_monitor_vars(
        emulator,
        lvl=1,
        cmd=CMD_INS,
        cnt=1,
        key=0x00,
        addr=[0x00, 0x00, 0x00, 0x00],
        data=[0x00, 0x00],
    )
    _run_to_sentinel(emulator, ADDR_LVL1, halt_after_addr=0x02A1)

    assert emulator.read_memory(RAM_LVL) == 2
    assert emulator.read_memory(RAM_CNT) == 2


def test_lvL1_dsp_transition(emulator: OpenDGP80Emulator, accumulated_executed: set) -> None:
    """LVL1 with CNT=1 and CMD=DSP must read ADDR and put it in DATA, LVL=3."""
    _load_monitor(emulator)
    _set_monitor_vars(
        emulator,
        lvl=1,
        cmd=CMD_DSP,
        cnt=1,
        key=0x00,
        addr=[0x20, 0x00, 0x00, 0x00],
        data=[0x00, 0x00],
    )
    emulator.write_memory(0x2000, 0xA5)
    _run_to_sentinel(emulator, ADDR_LVL1, halt_after_addr=0x0292)

    assert emulator.read_memory(RAM_LVL) == 3


def test_lvL1_sub_transition(emulator: OpenDGP80Emulator, accumulated_executed: set) -> None:
    """LVL1 with CNT=1 and CMD=SUB must read ADDR and transition to LVL=2."""
    _load_monitor(emulator)
    _set_monitor_vars(
        emulator,
        lvl=1,
        cmd=CMD_SUB,
        cnt=1,
        key=0x00,
        addr=[0x20, 0x00, 0x00, 0x00],
        data=[0x00, 0x00],
    )
    _run_to_sentinel(emulator, ADDR_LVL1, halt_after_addr=0x02A1)

    assert emulator.read_memory(RAM_LVL) == 2
    assert emulator.read_memory(RAM_CNT) == 2


def test_lvL1_exec_transition(emulator: OpenDGP80Emulator, accumulated_executed: set) -> None:
    """LVL1 with CNT=1 and CMD=EXEC must set LVL=3."""
    _load_monitor(emulator)
    _set_monitor_vars(emulator, lvl=1, cmd=CMD_EXEC, cnt=1, key=0x00)
    _run_to_sentinel(emulator, ADDR_LVL1, halt_after_addr=0x02B6)
    assert emulator.read_memory(RAM_LVL) == 3


def test_lvL1_xrg_transition(emulator: OpenDGP80Emulator, accumulated_executed: set) -> None:
    """LVL1 with CNT=1 and CMD=XRG must place ADDR into the selected register."""
    _load_monitor(emulator)
    _set_monitor_vars(
        emulator,
        lvl=1,
        cmd=CMD_XRG,
        cnt=1,
        key=0x04,
        reg=0x00,
        addr=[0x01, 0x02, 0x03, 0x04],
    )
    _run_to_sentinel(emulator, ADDR_LVL1, halt_after_addr=0x02D3)

    reg_addr = 0x27EE
    low = emulator.read_memory(reg_addr)
    high = emulator.read_memory(reg_addr + 1)
    assert (high << 8) | low == 0x1234


def test_lvl2_first_ins_data_digit_refreshes_partial_display(
    emulator: OpenDGP80Emulator, accumulated_executed: set
) -> None:
    """The first INS data digit must clear DATA+1 and keep data-entry mode active."""
    _load_monitor(emulator)
    _set_monitor_vars(
        emulator,
        lvl=2,
        cmd=CMD_INS,
        cnt=2,
        key=0x0A,
        addr=[0x02, 0x00, 0x00, 0x00],
        data=[0x00, 0x05],
    )
    _run_to_sentinel(emulator, ADDR_LVL2, halt_after_addr=0x0308)

    assert emulator.read_memory(RAM_DATA_BASE) == 0x0A
    assert emulator.read_memory(RAM_DATA_BASE + 1) == 0xFF
    assert emulator.read_memory(RAM_CNT) == 1


def test_lvL2_ins_write_memory(emulator: OpenDGP80Emulator, accumulated_executed: set) -> None:
    """LVL2 with CNT=0 and CMD=INS must write DATA to ADDR and increment ADDR."""
    _load_monitor(emulator)
    target_addr = 0x2010
    _set_monitor_vars(
        emulator,
        lvl=2,
        cmd=CMD_INS,
        cnt=1,
        key=0x05,
        addr=[
            (target_addr >> 12) & 0xF,
            (target_addr >> 8) & 0xF,
            (target_addr >> 4) & 0xF,
            target_addr & 0xF,
        ],
        data=[0x0A, 0x05],
    )
    _run_to_sentinel(emulator, ADDR_LVL2, halt_after_addr=0x031E)

    assert emulator.read_memory(target_addr) == 0xA5


def test_lvL2_sub_write_memory(emulator: OpenDGP80Emulator, accumulated_executed: set) -> None:
    """LVL2 with CNT=0 and CMD=SUB must write DATA to ADDR and return LVL=0."""
    _load_monitor(emulator)
    target_addr = 0x2020
    _set_monitor_vars(
        emulator,
        lvl=2,
        cmd=CMD_SUB,
        cnt=1,
        key=0x04,
        addr=[
            (target_addr >> 12) & 0xF,
            (target_addr >> 8) & 0xF,
            (target_addr >> 4) & 0xF,
            target_addr & 0xF,
        ],
        data=[0x0B, 0x04],
    )
    _run_to_sentinel(emulator, ADDR_LVL2, halt_after_addr=0x0334)

    assert emulator.read_memory(target_addr) == 0xB4
    assert emulator.read_memory(RAM_LVL) == 0


@pytest.mark.parametrize(
    ("command", "register_offset", "initial_value"),
    [(CMD_XRG, 0x0D, 0x00), (CMD_XRGL, 0x0A, 0x00)],
)
def test_lvl2_writes_data_to_selected_register(
    emulator: OpenDGP80Emulator,
    accumulated_executed: set,
    command: int,
    register_offset: int,
    initial_value: int,
) -> None:
    """LVL2 must write completed data to the selected primary or alternate register."""
    _load_monitor(emulator)
    _set_monitor_vars(
        emulator,
        lvl=2,
        cmd=command,
        cnt=1,
        key=0x0B,
        reg=register_offset,
        data=[0x0A, 0x00],
    )
    emulator.write_memory(0x27B0 + register_offset, initial_value)
    _run_to_sentinel(emulator, ADDR_LVL2, halt_after_addr=0x034D)

    register_base = 0x27EE if command == CMD_XRG else 0x27B0
    assert emulator.read_memory(register_base + register_offset) == 0xAB
    assert emulator.read_memory(RAM_LVL) == 0


# ---------------------------------------------------------------------------
# LVL3: EXEC and XRG
# ---------------------------------------------------------------------------


@pytest.mark.parametrize(
    ("cntad", "breakpoint_address", "slot_address"),
    [
        (0, 0x2100, RAM_ADDR0),
        (1, 0x2200, RAM_ADDR1),
    ],
)
def test_lvl37_saves_first_two_breakpoint_addresses(
    emulator: OpenDGP80Emulator,
    accumulated_executed: set,
    cntad: int,
    breakpoint_address: int,
    slot_address: int,
) -> None:
    """LVL37 must save an entered breakpoint in the slot selected by CNTAD."""
    _load_monitor(emulator)
    _set_monitor_vars(
        emulator,
        lvl=3,
        cmd=CMD_EXEC,
        key=0x01,
        cnt=0,
        cntad=cntad,
        addr=[
            (breakpoint_address >> 12) & 0x0F,
            (breakpoint_address >> 8) & 0x0F,
            (breakpoint_address >> 4) & 0x0F,
            breakpoint_address & 0x0F,
        ],
    )
    _write_word(emulator, RAM_ADDR0, 0x2000)
    _write_word(emulator, RAM_ADDR1, 0xAAAA)
    _write_word(emulator, RAM_ADDR2, 0xBBBB)

    emulator.machine.sp = ADDR_STACK_INIT
    emulator.machine.pc = ADDR_LVL37
    emulator.write_memory(ADDR_TEST_SENTINEL, HALT_OPCODE)
    emulator._push_address(ADDR_TEST_SENTINEL)
    emulator.write_memory(0x0247, HALT_OPCODE)  # LVL1 entry after state reset
    emulator.run(max_steps=500_000)

    assert emulator.halted
    assert _read_word(emulator, slot_address) == breakpoint_address
    assert emulator.read_memory(RAM_CNTAD) == cntad + 1
    assert emulator.read_memory(RAM_LVL) == 1
    assert emulator.read_memory(RAM_CNT) == 4


def test_lvl37_ignores_third_breakpoint_entry(
    emulator: OpenDGP80Emulator, accumulated_executed: set
) -> None:
    """LVL37 must ignore a non-EXEC key when both breakpoint slots are full."""
    _load_monitor(emulator)
    _set_monitor_vars(
        emulator,
        lvl=3,
        cmd=CMD_EXEC,
        key=0x02,
        cnt=4,
        cntad=2,
        addr=[0x2, 0x3, 0x4, 0x5],
    )
    _write_word(emulator, RAM_ADDR0, 0x2000)
    _write_word(emulator, RAM_ADDR1, 0x2100)
    _write_word(emulator, RAM_ADDR2, 0x2200)

    _run_to_sentinel(emulator, ADDR_LVL37, halt_after_addr=0x00B6)

    assert _read_word(emulator, RAM_ADDR0) == 0x2000
    assert _read_word(emulator, RAM_ADDR1) == 0x2100
    assert _read_word(emulator, RAM_ADDR2) == 0x2200
    assert emulator.read_memory(RAM_CNTAD) == 2
    assert emulator.read_memory(RAM_LVL) == 3
    assert emulator.read_memory(RAM_CNT) == 4


@pytest.mark.parametrize(
    ("cntad", "entered_address", "expected_addr0", "expected_addr1", "expected_addr2"),
    [
        (0, 0x2300, 0x2300, 0x2400, 0x2500),
        (1, 0x2400, 0x2300, 0x2400, 0x2500),
        (2, 0x2500, 0x2300, 0x2400, 0x2500),
    ],
)
def test_lvl39_exec_installs_requested_breakpoints(
    emulator: OpenDGP80Emulator,
    accumulated_executed: set,
    cntad: int,
    entered_address: int,
    expected_addr0: int,
    expected_addr1: int,
    expected_addr2: int,
) -> None:
    """EXEC must save ADDR0 and install zero, one, or two RST 30H breakpoints."""
    _load_monitor(emulator)
    exec_address = 0x2300
    first_breakpoint = 0x2400
    second_breakpoint = 0x2500
    _set_monitor_vars(
        emulator,
        lvl=3,
        cmd=CMD_EXEC,
        key=CMD_EXEC,
        cnt=0,
        cntad=cntad,
        addr=[
            (entered_address >> 12) & 0x0F,
            (entered_address >> 8) & 0x0F,
            (entered_address >> 4) & 0x0F,
            entered_address & 0x0F,
        ],
    )
    _write_word(emulator, RAM_ADDR0, exec_address)
    _write_word(emulator, RAM_ADDR1, first_breakpoint)
    _write_word(emulator, RAM_ADDR2, second_breakpoint)
    emulator.write_memory(first_breakpoint, 0xA5)
    emulator.write_memory(second_breakpoint, 0x5A)

    emulator.machine.sp = ADDR_STACK_INIT
    emulator.machine.pc = ADDR_LVL37
    emulator.write_memory(ADDR_TEST_SENTINEL, HALT_OPCODE)
    emulator._push_address(ADDR_TEST_SENTINEL)
    emulator.write_memory(0x04EF, HALT_OPCODE)  # before RET to user code
    emulator.run(max_steps=500_000)

    assert emulator.halted
    assert _read_word(emulator, RAM_ADDR0) == expected_addr0
    assert _read_word(emulator, RAM_ADDR1) == expected_addr1
    assert _read_word(emulator, RAM_ADDR2) == expected_addr2
    assert emulator.read_memory(RAM_BYTE1) == (0xA5 if cntad >= 1 else 0)
    assert emulator.read_memory(RAM_BYTE2) == (0x5A if cntad >= 2 else 0)
    assert emulator.read_memory(first_breakpoint) == (0xF7 if cntad >= 1 else 0xA5)
    assert emulator.read_memory(second_breakpoint) == (0xF7 if cntad >= 2 else 0x5A)


def test_lvL3_xrg_register_16bit(emulator: OpenDGP80Emulator, accumulated_executed: set) -> None:
    """LVL3 with CMD=XRG and key >= 0x0A must select an 8-bit register ('r')."""
    _load_monitor(emulator)
    _set_monitor_vars(
        emulator,
        lvl=3,
        cmd=CMD_XRG,
        key=0x0A,
        flag=0,
    )
    _run_to_sentinel(emulator, ADDR_LVL3, halt_after_addr=0x03E0)

    reg_val = emulator.read_memory(RAM_REG)
    assert reg_val in (0x0D, 0x0F, 0x0E, 0x11, 0x10, 0x0C)


def test_lvl3_dsp_command_restarts_command_dispatch(
    emulator: OpenDGP80Emulator, accumulated_executed: set
) -> None:
    """A non-navigation DSP key must return to LVL0 command dispatch."""
    _load_monitor(emulator)
    _set_monitor_vars(emulator, lvl=3, cmd=CMD_DSP, key=CMD_INS, flag=0xFF)
    _run_to_sentinel(emulator, ADDR_LVL3, halt_after_addr=0x0244)

    assert emulator.read_memory(RAM_CMD) == CMD_INS
    assert emulator.read_memory(RAM_LVL) == 1
    assert emulator.read_memory(RAM_CNT) == 4


def test_lvl3_xrg_rejects_non_register_key(
    emulator: OpenDGP80Emulator, accumulated_executed: set
) -> None:
    """XRG keys 6-9 must be ignored without changing the selected register."""
    _load_monitor(emulator)
    _set_monitor_vars(emulator, lvl=3, cmd=CMD_XRG, key=6, reg=0x55)
    _run_to_sentinel(emulator, ADDR_LVL3, halt_after_addr=0x0176)

    assert emulator.read_memory(RAM_REG) == 0x55
    assert emulator.read_memory(RAM_LVL) == 3


def test_lvl3_xrg_sp_or_pc_returns_to_command_level(
    emulator: OpenDGP80Emulator, accumulated_executed: set
) -> None:
    """Selecting XRG SP/PC must display it and return to LVL0."""
    _load_monitor(emulator)
    _set_monitor_vars(emulator, lvl=3, cmd=CMD_XRG, key=4)
    _write_word(emulator, 0x27F2, 0x3456)
    _run_to_sentinel(emulator, ADDR_LVL3, halt_after_addr=0x0420)

    assert emulator.read_memory(RAM_LVL) == 0


@pytest.mark.parametrize(
    ("key", "initial_address", "expected_address"),
    [(CMD_INC, 0x2000, 0x2001), (CMD_DEC, 0x2000, 0x1FFF)],
)
def test_lvL3_dsp_navigation_updates_address(
    emulator: OpenDGP80Emulator,
    accumulated_executed: set,
    key: int,
    initial_address: int,
    expected_address: int,
) -> None:
    """LVL3 DSP mode must increment or decrement the displayed address."""
    _load_monitor(emulator)
    _set_monitor_vars(
        emulator,
        lvl=3,
        cmd=CMD_DSP,
        key=key,
        addr=[
            (initial_address >> 12) & 0x0F,
            (initial_address >> 8) & 0x0F,
            (initial_address >> 4) & 0x0F,
            initial_address & 0x0F,
        ],
    )
    emulator.write_memory(expected_address, 0x5A)
    _run_to_sentinel(emulator, ADDR_LVL3, halt_after_addr=0x0385)

    digits = [emulator.read_memory(RAM_ADDR_BASE + i) for i in range(4)]
    assert digits == [
        (expected_address >> 12) & 0x0F,
        (expected_address >> 8) & 0x0F,
        (expected_address >> 4) & 0x0F,
        expected_address & 0x0F,
    ]


def test_lvL3_xrg_selects_16bit_register(
    emulator: OpenDGP80Emulator, accumulated_executed: set
) -> None:
    """LVL3 XRG with a key below six must display a 16-bit register value."""
    _load_monitor(emulator)
    _set_monitor_vars(emulator, lvl=3, cmd=CMD_XRG, key=0x00, flag=0)
    emulator.write_memory(0x27EE, 0x34)
    emulator.write_memory(0x27EF, 0x12)
    _run_to_sentinel(emulator, ADDR_LVL3, halt_after_addr=0x042D)

    assert emulator.read_memory(RAM_REG) == 0
    assert [emulator.read_memory(RAM_ADDR_BASE + i) for i in range(4)] == [1, 2, 3, 4]
    assert emulator.read_memory(RAM_LVL) == 1


def test_lvL4_xrgl_selects_alternate_register(
    emulator: OpenDGP80Emulator, accumulated_executed: set
) -> None:
    """LVL4 XRG' must select an alternate 8-bit register and enter LVL2."""
    _load_monitor(emulator)
    _set_monitor_vars(emulator, lvl=4, cmd=CMD_XRGL, key=0x0A, flag=0)
    emulator.write_memory(0x27BA, 0xA5)
    _run_to_sentinel(emulator, ADDR_LVL4, halt_after_addr=0x0521)

    assert emulator.read_memory(RAM_REG) == 0x0A
    assert emulator.read_memory(RAM_LVL) == 2
    assert emulator.read_memory(RAM_CNT) == 2


def test_lvl4_xrgl_zero_displays_alternate_hl(
    emulator: OpenDGP80Emulator, accumulated_executed: set
) -> None:
    """XRG' key zero must show HL' and transition to address-entry mode."""
    _load_monitor(emulator)
    _set_monitor_vars(emulator, lvl=4, cmd=CMD_XRGL, key=0)
    _write_word(emulator, 0x27C0, 0x1234)
    _run_to_sentinel(emulator, ADDR_LVL4, halt_after_addr=0x0545)

    assert [emulator.read_memory(RAM_ADDR_BASE + i) for i in range(4)] == [1, 2, 3, 4]
    assert emulator.read_memory(RAM_LVL) == 1
    assert emulator.read_memory(RAM_CNT) == 4


def test_lvl4_xrgl_rejects_invalid_key(
    emulator: OpenDGP80Emulator, accumulated_executed: set
) -> None:
    """XRG' keys 1-9 must return without modifying the command state."""
    _load_monitor(emulator)
    _set_monitor_vars(emulator, lvl=4, cmd=CMD_XRGL, key=1, cnt=3)
    _run_to_sentinel(emulator, ADDR_LVL4, halt_after_addr=0x0176)

    assert emulator.read_memory(RAM_LVL) == 4
    assert emulator.read_memory(RAM_CNT) == 3


# ---------------------------------------------------------------------------
# LVL5: IN and OUT port commands
# ---------------------------------------------------------------------------


@pytest.mark.parametrize("command", [CMD_IN, CMD_OUT])
def test_lvl5_collects_first_port_digit(
    emulator: OpenDGP80Emulator, accumulated_executed: set, command: int
) -> None:
    """LVL5 must save the first port digit and wait for the second one."""
    _load_monitor(emulator)
    _set_monitor_vars(emulator, lvl=5, cmd=command, cnt=2, key=0x07)
    _run_to_sentinel(emulator, ADDR_LVL5, halt_after_addr=0x0562)

    assert emulator.read_memory(RAM_PORT) == 0x07
    assert emulator.read_memory(RAM_ADDR_BASE + 2) == 0x07
    assert emulator.read_memory(RAM_CNT) == 1
    assert emulator.read_memory(RAM_LVL) == 5


def test_lvl5_out_transitions_to_data_entry(
    emulator: OpenDGP80Emulator, accumulated_executed: set
) -> None:
    """Completing an OUT port must enter LVL2 with two data digits pending."""
    _load_monitor(emulator)
    _set_monitor_vars(emulator, lvl=5, cmd=CMD_OUT, cnt=1, port=0x07, key=0x01)
    _run_to_sentinel(emulator, 0x0565, halt_after_addr=0x05A4)

    assert emulator.read_memory(RAM_PORT) == 0x71
    assert emulator.read_memory(RAM_LVL) == 2
    assert emulator.read_memory(RAM_CNT) == 2


def test_lvL5_in_reads_port(emulator: OpenDGP80Emulator, accumulated_executed: set) -> None:
    """LVL5 SEC with CMD=IN must read a port and show it in DATA.

    SEC expects PORT=first digit and KEY=second digit of the port address.
    Port 0x70 -> PORT=0x07, KEY=0x00.
    """
    _load_monitor(emulator)
    port_addr = 0x70
    read_value = 0x3C
    _set_monitor_vars(
        emulator,
        lvl=5,
        cmd=CMD_IN,
        cnt=1,
        port=0x07,
        key=0x00,
        data=[0x00, 0x00],
    )
    emulator.set_input_handler(port_addr, lambda _p: read_value)
    _run_to_sentinel(emulator, 0x0565, halt_after_addr=0x0599)

    assert emulator.read_memory(RAM_DATA_BASE) == 0x03
    assert emulator.read_memory(RAM_DATA_BASE + 1) == 0x0C
    assert emulator.read_memory(RAM_LVL) == 0


def test_lvL2_out_writes_port(emulator: OpenDGP80Emulator, accumulated_executed: set) -> None:
    """LVL2 with CMD=OUT must write DATA to the port via OUT (C),A.

    The OUT port write happens in LVL2 (LVL24), not in LVL5.  LVL5 only
    collects the port address and advances to LVL=2.
    """
    _load_monitor(emulator)
    port_addr = 0x71
    write_value = 0x5A
    _set_monitor_vars(
        emulator,
        lvl=2,
        cmd=CMD_OUT,
        cnt=1,
        port=0x71,
        key=0x0A,
        data=[0x05, 0x0A],
    )
    written: list[int] = []
    emulator.set_output_handler(port_addr, lambda _p, v: written.append(v))
    _run_to_sentinel(emulator, ADDR_LVL2, halt_after_addr=0x035D)

    assert written == [write_value]


# ---------------------------------------------------------------------------
# INKEY and GETKEY keyboard reading routines
# ---------------------------------------------------------------------------


def test_inkey_returns_ff_when_no_key(
    emulator: OpenDGP80Emulator, accumulated_executed: set
) -> None:
    """INKEY (0x06A2) must return 0xFF in A when no key is pressed."""
    _load_monitor(emulator)
    emulator.set_keyboard(0xFF)

    emulator.write_memory(ADDR_TEST_SENTINEL, HALT_OPCODE)
    emulator.machine.sp = ADDR_STACK_INIT
    emulator._push_address(ADDR_TEST_SENTINEL)
    emulator.machine.pc = ADDR_INKEY

    emulator.run()

    assert emulator.halted is True, "INKEY did not return to the HALT sentinel"
    assert emulator.accumulator == 0xFF, (
        f"INKEY returned 0x{emulator.accumulator:02X}, expected 0xFF (no key)"
    )


@pytest.mark.parametrize(
    ("samples", "expected_key"),
    [([0xFE, 0xFE], 3), ([0xFF, 0xEF, 0xEF], CMD_EXEC)],
)
def test_inkey_reads_stable_key_from_both_columns(
    emulator: OpenDGP80Emulator,
    accumulated_executed: set,
    samples: list[int],
    expected_key: int,
) -> None:
    """INKEY must return stable keys from either keyboard matrix column."""
    _load_monitor(emulator)
    emulator.set_keyboard_sequence(samples)

    emulator.write_memory(ADDR_TEST_SENTINEL, HALT_OPCODE)
    emulator.machine.sp = ADDR_STACK_INIT
    emulator._push_address(ADDR_TEST_SENTINEL)
    emulator.machine.pc = ADDR_INKEY

    emulator.run(max_steps=500_000)

    assert emulator.halted
    assert emulator.accumulator == expected_key


def test_inkey_rejects_unstable_sample(
    emulator: OpenDGP80Emulator, accumulated_executed: set
) -> None:
    """INKEY must return 0xFF when two first-column samples do not match."""
    _load_monitor(emulator)
    emulator.set_keyboard_sequence([0xFE, 0xFD, 0xFF])

    emulator.write_memory(ADDR_TEST_SENTINEL, HALT_OPCODE)
    emulator.machine.sp = ADDR_STACK_INIT
    emulator._push_address(ADDR_TEST_SENTINEL)
    emulator.machine.pc = ADDR_INKEY

    emulator.run(max_steps=500_000)

    assert emulator.halted
    assert emulator.accumulator == 0xFF


def test_inkey_unmapped_value_returns_ff(
    emulator: OpenDGP80Emulator, accumulated_executed: set
) -> None:
    """INKEY must return 0xFF for a matrix value not present in TBKEY."""
    _load_monitor(emulator)
    emulator.set_keyboard_sequence([0xF0, 0xF0])

    emulator.write_memory(ADDR_TEST_SENTINEL, HALT_OPCODE)
    emulator.machine.sp = ADDR_STACK_INIT
    emulator._push_address(ADDR_TEST_SENTINEL)
    emulator.machine.pc = ADDR_INKEY

    emulator.run(max_steps=500_000)

    assert emulator.halted
    assert emulator.accumulator == 0xFF


def test_getkey_returns_confirmed_keyboard_value(
    emulator: OpenDGP80Emulator, accumulated_executed: set
) -> None:
    """GETKEY must wait for release then return a stable converted key."""
    _load_monitor(emulator)
    emulator.set_keyboard_sequence([0xFF, 0xFF, 0xFE, 0xFE])

    emulator.write_memory(ADDR_TEST_SENTINEL, HALT_OPCODE)
    emulator.machine.sp = ADDR_STACK_INIT
    emulator._push_address(ADDR_TEST_SENTINEL)
    emulator.machine.pc = ADDR_GETKEY

    emulator.run(max_steps=500_000)

    assert emulator.halted
    assert emulator.accumulator == 3
