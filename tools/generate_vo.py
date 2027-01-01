#!/usr/bin/env python3
"""Generate Dick Noire's voice-over narration (roadmap S16, design §Audio).

Renders one intro narration per built-in case ("Chapter N. Title. Summary.")
plus the Chapter 11 ending line, using espeak-ng text-to-speech:

    python3 tools/generate_vo.py        # requires: espeak-ng

Outputs assets/audio/vo/case_<n>.wav (n=1..11) and ending.wav at 22.05 kHz
mono — Godot's WAV importer then compresses them like the other SFX.
The committed WAVs are canonical: espeak-ng voices vary between installs,
so re-running the tool may not reproduce them bit-for-bit.
"""
import os
import re
import shutil
import struct
import subprocess
import sys
import wave
import contextlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CASES = os.path.join(ROOT, "resources", "cases")
OUT = os.path.join(ROOT, "assets", "audio", "vo")
ENDING_TEXT = ("Every case was a thread. Tonight, Dick Noire pulls them all. "
               "Case closed.")


def case_text(path):
    text = open(path, encoding="utf-8").read()
    res = text.split("\n[resource]\n", 1)[1]
    title = re.search(r'^title = "([^"]*)"', res, re.MULTILINE).group(1)
    summary = re.search(r'^summary = "([^"]*)"', res, re.MULTILINE).group(1)
    return title, summary


def pad_wav(path, lead_s=0.15, tail_s=0.3):
    with contextlib.closing(wave.open(path, "rb")) as w:
        params = w.getparams()
        frames = w.readframes(w.getnframes())
    rate = params.framerate
    silence = b"\x00\x00" * int(rate * lead_s)
    tail = b"\x00\x00" * int(rate * tail_s)
    with contextlib.closing(wave.open(path, "wb")) as w:
        w.setparams(params)
        w.writeframes(silence + frames + tail)


def speak(espeak, text, out_path):
    subprocess.run([espeak, "-v", "en+m3", "-s", "135", "-w", out_path, text],
                   check=True)
    pad_wav(out_path)
    with contextlib.closing(wave.open(out_path, "rb")) as w:
        print("wrote %s (%.1fs)" % (os.path.relpath(out_path, ROOT),
                                    w.getnframes() / w.getframerate()))


def main():
    espeak = shutil.which("espeak-ng")
    if espeak is None:
        print("espeak-ng not found on PATH - cannot generate narration", file=sys.stderr)
        return 1
    os.makedirs(OUT, exist_ok=True)
    for n in range(1, 12):
        path = os.path.join(CASES, "case_%d.tres" % n)
        title, summary = case_text(path)
        speak(espeak, "Chapter %d. %s. %s" % (n, title, summary),
              os.path.join(OUT, "case_%d.wav" % n))
    speak(espeak, ENDING_TEXT, os.path.join(OUT, "ending.wav"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
