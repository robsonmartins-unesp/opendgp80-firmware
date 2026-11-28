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
# conftest.py

"""pytest configuration and shared fixtures for the OpenDGP-80 test suite.

Provides a session-scoped accumulator of executed ROM instruction addresses
so that the assembly coverage report printed at the end of ``make test``
reflects the *total* coverage of all tests run, instead of the coverage of an
isolated test scenario.
"""

from __future__ import annotations

from collections.abc import Generator
from pathlib import Path

import pytest
from odgp80_emu import configure_coverage, generate_coverage_report, parse_lst

# Accumulated set of ROM instruction addresses executed across all tests in
# the session. Populated by instrumented emulator runs and reported by the
# ``pytest_sessionfinish`` hook.
_accumulated_executed: set[int] = set()


@pytest.fixture(scope="session")
def accumulated_executed() -> set[int]:
    """Return the shared set of executed instruction addresses (session scope)."""
    return _accumulated_executed


@pytest.fixture(scope="session", autouse=True)
def assembly_coverage_session() -> Generator[None, None, None]:
    """Collect coverage while each test scenario is actually executing."""
    lst_path = Path("build/odgp80.lst")
    if not lst_path.is_file():
        yield
        return

    _accumulated_executed.clear()
    configure_coverage(set(parse_lst(lst_path)), _accumulated_executed)
    yield
    configure_coverage(None, None)


def pytest_sessionfinish(session: pytest.Session, exitstatus: int) -> None:
    """Print the accumulated assembly coverage report at the end of the session.

    Invoked by pytest after all tests have run.  Loads the list file, parses
    executable instruction addresses, and reports how many were executed by at
    least one test in the session.
    """
    lst_path = Path("build/odgp80.lst")
    if not lst_path.is_file():
        print(f"\nMissing list file: {lst_path} (run 'make build')")
        return

    entries = parse_lst(lst_path)
    report = generate_coverage_report(lst_path, _accumulated_executed, total_addresses=len(entries))
    print("\n" + report)
