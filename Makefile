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
# Makefile

PYTHON ?= .venv/bin/python
ASM ?= z80asm

.PHONY: setup build test lint clean

setup:
	$(PYTHON) -m pip install -r requirements.txt

build:
	mkdir -p build
	$(ASM) -o build/odgp80.bin src/odgp80.asm

test: build
	$(PYTHON) -m pytest

lint:
	$(PYTHON) -m ruff check
	$(PYTHON) -m ruff format --check

clean:
	rm -rf build/ .pytest_cache .ruff_cache