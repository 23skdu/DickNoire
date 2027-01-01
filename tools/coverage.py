#!/usr/bin/env python3
"""Function-coverage proxy for Dick Noire (roadmap S10).

Godot 4 has no built-in GDScript line coverage, and this tool does NOT claim
any: earlier docs called it "100 % line coverage", which was false. What it
does measure, honestly, is function-level accountability for every function
defined under scripts/:

  tested    the function name appears in tests/*.gd (called/asserted there)
  engine    an engine lifecycle callback (_ready, _process, ...) — invoked by
            the engine while the integration scenes run, named or not
  indirect  referenced from another script/scene or from elsewhere in its own
            file, but not directly named in tests (exercised via its callers)
  unref     defined but referenced nowhere — dead code; FAILS the gate

It then runs the unit suite (unless already run via the log) and fails if the
suite fails or any function is unref. Being named in a test is a proxy for
exercise, not proof every line ran — branch-level coverage still does not
exist in this toolchain; the proxy's job is to stop new functions landing
with no test or caller at all.

Usage:
    python3 tools/coverage.py            # import + test + report
    python3 tools/coverage.py --no-import
"""
import argparse
import glob
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
UNIT_LOG = os.path.join(ROOT, ".godot", "unit_tests.log")
TESTS_GD = os.path.join(ROOT, "tests", "UnitTests.gd")
ENGINE_CALLBACKS = {"_ready", "_process", "_physics_process", "_unhandled_input",
                    "_init", "_exit_tree", "_notification", "_draw", "_input"}


def read(path):
    with open(path, encoding="utf-8", errors="replace") as fh:
        return fh.read()


def classify():
    scripts = sorted(glob.glob(os.path.join(ROOT, "scripts", "*.gd")))
    texts = {s: read(s) for s in scripts}
    test_text = "\n".join(read(p) for p in glob.glob(os.path.join(ROOT, "tests", "*.gd")))
    scene_text = "\n".join(read(p) for p in glob.glob(os.path.join(ROOT, "scenes", "**", "*.tscn"), recursive=True))
    counts = {"tested": 0, "engine": 0, "indirect": 0, "unref": 0}
    unref = []
    for path in scripts:
        src = texts[path]
        for m in re.finditer(r"^func\s+([A-Za-z_][A-Za-z0-9_]*)", src, re.MULTILINE):
            fn = m.group(1)
            pat = re.compile(r"\b" + re.escape(fn) + r"\b")
            if fn in ENGINE_CALLBACKS:
                counts["engine"] += 1
            elif pat.search(test_text):
                counts["tested"] += 1
            elif len(pat.findall(src)) > 1 or any(pat.search(texts[o]) for o in scripts if o != path) \
                    or pat.search(scene_text):
                counts["indirect"] += 1
            else:
                counts["unref"] += 1
                unref.append("%s::%s" % (os.path.relpath(path, ROOT), fn))
    return counts, unref


def count_test_helpers():
    return sum(1 for line in read(TESTS_GD).splitlines()
               if re.match(r"^\s*func _test_[A-Za-z0-9_]*\s*\(", line))


def run(cmd, **kw):
    return subprocess.run(cmd, cwd=ROOT, **kw)


def main():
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

    text = read(UNIT_LOG)
    fails = re.findall(r"^FAIL:", text, re.MULTILINE)
    passed = "Unit tests passed." in text
    counts, unref = classify()
    total = sum(counts.values())

    print("=== Dick Noire function-coverage proxy (S10; not line coverage) ===")
    print("test helpers defined : %d" % count_test_helpers())
    print("functions in scripts/: %d" % total)
    print("  tested (named in tests)    : %d" % counts["tested"])
    print("  engine lifecycle callbacks : %d" % counts["engine"])
    print("  indirect (called, unnamed) : %d" % counts["indirect"])
    print("  unreferenced (dead)        : %d" % counts["unref"])
    for u in unref:
        print("  UNREF:", u)
    print("FAIL lines          : %d" % len(fails))
    print("unit tests passed   : %s" % ("YES" if passed else "NO"))
    if not passed:
        for f in fails[:20]:
            print("  -", f)
    ok = passed and counts["unref"] == 0
    print("coverage proxy      : %s" % ("PASS" if ok else "FAIL"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
