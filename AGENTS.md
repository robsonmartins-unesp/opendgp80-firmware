# OpenDGP-80

Architectural context, canonical commands, and conventions for the OpenDGP-80
Monitor Program (firmware) bootstrap harness.

## System target

- **Platform:** OpenDGP-80 (modernization/recovery of the DGP-80 didactic kit).
- **CPU:** Z80 (Z84C00 CMOS), 3.58 MHz.
- **Memory:** 8 KiB EEPROM (ROM, monitor), 32 KiB SRAM (user + monitor vars/stack).
- **I/O:** PPI 82C55 (keyboard matrix + 7-segment displays), USART 82C51,
  three expansion connectors (main, parallel, serial).
- **Hardware docs:** `reference/README.md` and `reference/COMPATIBILITY.md`.
- **Firmware license:** `doc/LICENSE` (MIT).

## Build toolchain

- `z80asm` assembling `src/*.asm` into `build/*.bin`, orchestrated by `Makefile`.

## Canonical verification commands

```sh
make build    # assemble src/odgp80.asm -> build/odgp80.bin
make test     # run pytest headless emulator tests
make lint     # ruff check + ruff format --check
make clean    # remove build/ and caches
make setup    # install exact requirements (pip install -r requirements.txt)
```

Always run `make test` and `make lint` before closing a task; both must exit
with code 0 and no warnings/errors (see "Rule of Closure").

## Directory conventions

- `src/`: Monitor Program source code (Assembly Z80, `.asm`).
- `tests/`: Python scripts to test the Monitor Program (tester + fixtures).
- `build/`: Binaries generated from the Monitor Program source.
- `doc/`: Code documentation (Monitor Program and test scripts).
- `prompts/`: Prompts, specs and tasks for AI agents.
- `reference/`: Pre-existing project reference documentation.

## Mandatory rules

- Do not modify data in reference files.
- Do not add dependencies without justification and approval.
- Do not remove tests to make changes pass.
- Always present a plan before making significant changes.

## Protected files and directories

- `reference/`: reference material.
- `.env`: files containing local configurations.
- Files containing confidential data and passwords.

## Workflow

1. Identify the task objective.
2. Consult the relevant specifications.
3. Consult reference material.
4. Inspect existing code and tests.
5. Plan the necessary changes.
6. Modify only the necessary files and/or snippets.
7. Run the relevant tests.
8. Update the relevant documentation.
9. Report results and limitations.

## Code conventions

- All files whose extension matches those listed in "File headers" must keep
  the indicated headers, preserved across modifications.
- Languages: code, labels, variables, docstrings and code comments in English.
  Agent chats may be in Portuguese/Brazil.
- Use `snake_case` in Python. Adopt descriptive names.
- Keep functions and methods small and cohesive.
- Validate input data in Python.
- Check both valid and invalid cases in tests.
- Do not declare success without validation evidence.
- Maintain the existing assembly writing style, including subroutine and label names.

## File headers

Assembler (`.asm`, `.inc`):
```
; ---------------------------------------------------------------------------
; OpenDGP-80
;
; Author: Robson Martins (2026)
;
; This project uses multiple open-source licenses:
; Hardware under CERN-OHL-P v2.0.
; Firmware under MIT.
; Documentation under CC BY 4.0.
; ---------------------------------------------------------------------------
; <filename>
```

Python (`.py`), `Makefile`, (`.toml`), `.gitignore`, shell (`.sh`) and others
using `#` line comments (except Markdown `.md`, `.clinerules`):
```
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
# <filename>
```

## Rule of documentation

- Every new routine/module in `src/*.asm` must be documented in
  `doc/asm_reference.md` (and its translation `doc/asm_reference-pt_BR.md`).
- Every change in the tester or fixtures in `tests/*.py` must be reflected in
  `doc/python_tester.md` (and its translation
  `doc/python_tester-pt_BR.md`).
- Always keep documentation updated when changing code.
- Update specifications when requirements change.

## Dependency policy

- Justify new dependencies.
- Prefer already available libraries.
- Do not install packages without explicit authorization.

## Rule of closure

Never conclude a task without `make test` and `make lint` returning a clean
exit code (`0`) with no warnings or errors.

## Final response

- Always report:
  - Summary of changes.
  - Modified files.
  - Executed tests and results.
  - Risks, limitations, and assumptions.
  - Necessary next steps.
