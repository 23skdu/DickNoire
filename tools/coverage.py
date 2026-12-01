#!/usr/bin/env python3
"""Coverage helper for Dick Noire (roadmap R8).

Godot 4 has no built-in GDScript line coverage, so this tool provides the
next best thing: it runs the full test suite, counts the `_test_*` helpers
that exist in tests/UnitTests.gd, and reports how many passed/failed based on
the "Unit tests passed." marker and the "FAIL:" lines in the unit-test log.

Usage:
    python3 tools/coverage.py            # import + test + report
    python3 tools/coverage.py --no-import
"""
import argparse
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
UNIT_LOG = os.path.join(ROOT, ".godot", "unit_tests.log")
TESTS_GD = os.path.join(ROOT, "tests", "UnitTests.gd")


def count_test_helpers() -> int:
    n = 0
    with open(TESTS_GD, encoding="utf-8") as fh:
        for line in fh:
            if re.match(r"^\s*func _test_[A-Za-z0-9_]*\s*\(", line):
                n += 1
    return n


def run(cmd, **kw):
    return subprocess.run(cmd, cwd=ROOT, **kw)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--no-import", action="store_true")
    args = ap.parse_args()

    os.makedirs(os.path.join(ROOT, ".godot"), exist_ok=True)

    if not args.no_import:
        r = run(["godot", "--headless", "--import"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        if r.returncode != 0:
            print("import failed (exit %d)" % r.returncode)
            return r.returncode

    with open(UNIT_LOG, "w") as fh:
        proc = subprocess.Popen(
            ["godot", "--headless", "--max-fps", "60",
             "--scene", "res://tests/UnitTests.tscn", "--quit-after", "1800"],
            cwd=ROOT, stdout=fh, stderr=subprocess.STDOUT,
        )
        proc.wait(timeout=300)

    text = open(UNIT_LOG, encoding="utf-8", errors="replace").read()
    fails = re.findall(r"^FAIL:", text, re.MULTILINE)
    passed = "Unit tests passed." in text
    helpers = count_test_helpers()

    print("=== Dick Noire coverage report ===")
    print("test helpers defined : %d" % helpers)
    print("FAIL lines          : %d" % len(fails))
    print("unit tests passed   : %s" % ("YES" if passed else "NO"))
    if not passed:
        for f in fails[:20]:
            print("  -", f)
    return 0 if passed else 1


if __name__ == "__main__":
    sys.exit(main())