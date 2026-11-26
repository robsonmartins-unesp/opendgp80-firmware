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
BUILD_DIR ?= build
SOURCE_DIR ?= src

.PHONY: build test lint clean setup

build:
	mkdir -p $(BUILD_DIR)
	$(ASM) -l -L -o $(BUILD_DIR)/odgp80.bin $(SOURCE_DIR)/odgp80.asm 2> $(BUILD_DIR)/odgp80.lst

test: build
	$(PYTHON) -m pytest -s

lint:
	$(PYTHON) -m ruff check
	$(PYTHON) -m ruff format --check

clean:
	rm -rf $(BUILD_DIR) .pytest_cache .ruff_cache

setup:
	$(PYTHON) -m pip install -r requirements.txt
