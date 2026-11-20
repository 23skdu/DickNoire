#!/usr/bin/env python3
import os, sys, glob

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
scripts = glob.glob(os.path.join(ROOT, "scripts", "*.gd"))
# collect all text content
corpus = ""
for root, _, files in os.walk(ROOT):
    for f in files:
        if f.endswith((".gd", ".tscn", ".godot", ".cfg")):
            p = os.path.join(root, f)
            try:
                with open(p, "r", encoding="utf-8", errors="ignore") as fh:
                    corpus += fh.read() + "\n"
            except Exception:
                pass

unused = []
for s in scripts:
    name = os.path.basename(s)
    if name not in corpus.replace(s, ""):
        # ensure not only self-reference
        # count occurrences excluding the file's own path
        content_without_self = corpus.replace(os.path.relpath(s, ROOT), "")
        if name not in content_without_self:
            unused.append(name)

if unused:
    print("Dead/unused scripts detected:")
    for u in unused:
        print(" -", u)
    sys.exit(1)
print("No dead scripts detected.")
