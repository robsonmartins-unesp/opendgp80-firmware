# OpenDGP-80 - Skills for AI Agents

This file defines the main procedural skills (competencies) that AI agents
must follow when working on the OpenDGP-80 Monitor Program project.
Each skill follows the pattern:
  - When to use
  - Procedure
  - Decision recommendation
  - What NOT to do

Rule of Closure: never conclude a task without `make test` and `make lint`
returning exit code 0 with no warnings or errors (see `AGENTS.md`).

## Skill 1: Refactoring Z80 Assembly (src/*.asm)

### When to use:
Whenever it is necessary to modify, add, or reorganize Z80 Assembly
routines in the `src/` directory (e.g. `odgp80.asm` and future Monitor
Program routines), including style fixes, new routine inclusion, or
addressing adjustments.

### Procedure:
1. Obtain prior approval of the change before effecting any modification
   to the assembly code.
2. Consult `reference/dgp80/dgp80.asm` to ensure that NO opcode or memory
   address of the existing code is changed.
3. Keep ALL positional memory addresses of the existing code; no existing
   routine must be displaced.
4. Use short labels (up to 6 characters), all in ENGLISH.
5. Keep, at the END of each line, right-aligned, a comment with the line's
   relative hexadecimal address (as already present in
   `reference/dgp80/dgp80.asm`).
6. Keep the existing code style (instructions, equates, ORG directives,
   comments).
7. Include new routines ONLY in unused ROM addresses, without overlapping
   existing code.
8. After the change, generate corresponding tests in `tests/` (Python) and
   ensure they pass on execution (`make test`).
9. Reflect ALL changes in the corresponding documentation
   (`doc/asm_reference.md` and `doc/asm_reference-pt_BR.md`).

### Decision recommendation:
Prioritize byte-by-byte preservation of the binary generated from the
reference code; any deviation must be justified and approved.
When in doubt about addresses, use `doc/asm_reference.md` and Chapter 5 of
`reference/README.md` as the source of truth.

### What NOT to do:
- Do not displace existing routines nor alter opcodes/addresses of
  `reference/dgp80/dgp80.asm`.
- Do not use labels longer than 6 characters or names in Portuguese.
- Do not omit the hexadecimal relative-address comment at the end of lines.
- Do not include new routines at addresses that cause overlap with existing
  code.
- Do not effect changes without prior approval.
- Do not forget to update documentation and create/run tests.

## Skill 2: Refactoring Python (tests/*.py)

### When to use:
Whenever it is necessary to modify, add, or reorganize test scripts,
emulator wrappers, or fixtures in the `tests/` directory (e.g.
`odgp80_emu.py`, `test_monitor.py` and future `test_*.py`).

### Procedure:
1. Obtain prior approval of the change before effecting any modification
   to the Python code.
2. Obey the configured linter (`ruff check` + `ruff format --check`) - run
   `make lint` after the change.
3. Obey the acceptance criteria: `make test` and `make lint` must return exit
   code 0 with no warnings or errors.
4. Use descriptive snake_case names, docstrings and comments in English.
5. Validate input data and cover valid and invalid cases in tests.
6. Reflect ALL changes in the corresponding documentation
   (`doc/python_tester.md` and `doc/python_tester-pt_BR.md`).
7. Keep the adaptation to the real `z80` package API (discovered during
   environment validation): `Z80Machine`, `set_memory_block`,
   `set_input_callback`/`set_output_callback`, `run()`, `ticks_to_stop`, `halted`,
   `memory`, `pc`, `sp`.

### Decision recommendation:
Prefer libraries already available in the environment (`z80`, `pytest`, `ruff`);
do not add dependencies without justification and approval.
Keep functions and methods small and cohesive.

### What NOT to do:
- Do not change Python code without prior approval.
- Do not skip running make test and make lint after changes.
- Do not add unused imports nor leave import blocks unsorted (ruff I001).
- Do not forget to update the tester documentation when altering `tests/*.py`.

## Skill 3: Updating Technical Documentation (doc/*.md)

### When to use:
Whenever there is any change to routines/modules in `src/*.asm` or to
testers/fixtures in `tests/*.py`, or when it is necessary to create/update
reference guides, memory maps, subroutine catalogs, or emulation
architecture.

### Procedure:
1. Update `doc/asm_reference.md` (English) and `doc/asm_reference-pt_BR.md`
   (Brazilian Portuguese) for every new routine/module in `src/*.asm`:
   - Firmware architecture overview and source file organization.
   - Memory map table (EEPROM, SRAM, stack area) and I/O ports table
     (82C55, 82C51, keyboard, displays, expansions) - with bootstrap
     values and [TBD] placeholders for later filling.
   - Subroutine catalog (name, address/label, input parameters, return
     values, modified registers, affected flags).
2. Update `doc/python_tester.md` (English) and `doc/python_tester-pt_BR.md`
   for every change in `tests/*.py`:
   - Headless emulation architecture and how the `.bin` is loaded.
   - Reference of classes, public methods, I/O hooks and `max_steps` cycle
     limit handling.
   - Guide on how to write new test cases in `tests/test_*.py` and run the
     suite via `pytest` / `make test`.
3. Keep file headers consistent (Markdown files have no # header per
   convention, but keep structure and language consistent).

### Decision recommendation:
Always keep the Portuguese/English translations synchronized with the
English version.
Use the same level of detail as existing sections to avoid inconsistencies
between versions.

### What NOT to do:
- Do not modify files in `reference/` (protected reference material).
- Do not let documentation become out of sync with the code

## Skill 4: Build and Verification (Makefile / pipeline)

### When to use:
Whenever it is necessary to compile the binary, run the test suite,
execute the linter, or clean build artifacts.

### Procedure:
1. `make setup` - install exact dependencies 
   (`pip install -r requirements.txt`) into `.venv`.
2. `make build` - compile `src/odgp80.asm` into `build/odgp80.bin` using
   `z80asm`.
3. `make test` - depends on build and runs `python -m pytest`
   (`testpaths = tests`).
4. `make lint` - run `python -m ruff check` and 
   `python -m ruff format --check`.
5. `make clean` - remove `build/` and cache directories (`.pytest_cache`,
   `.ruff_cache`).
6. Before concluding any task, ensure `make test` and `make lint` exit with
   code 0 and no warnings (Rule of Closure).

### Decision recommendation:
Always use the `.venv` interpreter (`PYTHON ?= .venv/bin/python` in the
   `Makefile`).
Keep requirements.txt with exact (`==`) versions generated via `pip freeze`
   for deterministic reproducibility.

### What NOT to do:
- Do not run make test without `make build` (the test target depends on
   build, but do not skip steps manually).
- Do not alter the `Makefile` without prior approval.
- Do not commit build artifacts (`build/*.bin`, `*.lst`, `*.sym`) nor caches -
   they are in `.gitignore`.

## Skill 5: Adding New Monitor Routines (Assembly + Tests + Docs)

### When to use:
When it is necessary to add a new functionality to the Monitor Program
(e.g. new keyboard, display, USART 82C51, PPI 82C55, or timing routine,
or another routine), not just refactoring existing code.

### Procedure:
1. Obtain prior approval of the new routine.
2. Choose an UNUSED ROM address for the new routine, without overlapping
   existing code.
3. Write the routine in Assembly following Skill 1 rules (short English
   labels up to 6 characters; hex relative-address comment at line end;
   style preserved).
4. Add the routine to the subroutine catalog in `doc/asm_reference.md` and
   `doc/asm_reference-pt_BR.md`.
5. Create corresponding tests in `tests/` (Python) validating the routine
   via `OpenDGP80Emulator`.
6. Run `make test` and `make lint` - both must exit with code 0.
7. Update `doc/python_tester.md` and `doc/python_tester-pt_BR.md` if new I/O
   hooks or test classes are introduced.
### Decision recommendation:
Prefer addresses in EEPROM free ranges per the memory map
(`doc/asm_reference.md`).

### What NOT to do:
- Do not place the new routine at an address that displaces or overlaps
  existing code.
- Do not skip creating tests for the new routine.
- Do not forget to document the routine in both languages.

## Skill 6: Memory and I/O Mapping (hardware model)

### When to use:
Whenever it is necessary to access I/O ports (82C55 0x70-0x73, USART
82C51 0x60-0x61, display 0x00-0x0F, keyboard 0x10-0x2F) or memory regions
(ROM 0x0000-0x0FFF, SRAM 0x2000-0x27FF, variables/stack 0x2780-0x27FF).

### Procedure:
1. Consult `reference/README.md` (Chapter 5) and `reference/COMPATIBILITY.md`
   to confirm I/O and memory addresses.
2. Use the constants defined in `tests/odgp80_emu.py` (`PORT_*`) instead of
   magic literals.
3. Mark not-yet-implemented entries as [TBD] in documentation
   (`doc/asm_reference.md`).
4. Capture port reads/writes via `_on_input`/`_on_output` callbacks in the
   emulator for tests.

### Decision recommendation:
Respect the I/O map identical to the original DGP-80 (compatibility
guarantee in `COMPATIBILITY.md`).

### What NOT to do:
- Do not invent I/O or memory addresses outside the documented map.
- Do not modify `reference/README.md` nor `reference/COMPATIBILITY.md`
  (protected files).


## Mandatory workflow closure (Rule of Closure)
For ANY of the skills above, before concluding the task:
  `make clean && make build && make test && make lint`
Both `make test` and `make lint` must return exit code 0, with no warnings or
errors. All code changes (Assembly or Python) must be APPROVED first,
reflected in the corresponding documentation (English + Portuguese), and,
for Assembly, accompanied by passing Python tests.
    (documentation rule).
  - Do not forget the Brazilian Portuguese translation (`*-pt_BR.md`).