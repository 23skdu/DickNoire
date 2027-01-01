#!/usr/bin/env python3
"""Generate Dick Noire's procedural audio (roadmap S6, design §Audio).

Deterministic, stdlib-only synthesis so the score can be regenerated anywhere:

    python3 tools/generate_audio.py

Outputs (22.05 kHz mono 16-bit WAV, matching the existing SFX):
  assets/audio/rain.wav       6 s seamlessly-looping rain bed
  assets/audio/music.wav      4-bar jazz-noir loop (walking bass, piano
                              comping, brushed hits) in Am7-Dm7-E7-Am7
  assets/audio/typewriter.wav short decaying tick (pitch-varied at runtime)
  assets/audio/stinger.wav    confession/accusation chord sting

Rain is a sum of random-phase sinusoids at integer cycles per loop, which is
periodic by construction — no crossfade clicks at the loop point.
"""
import math
import os
import random
import struct
import wave

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "audio")
SR = 22050


def write_wav(name, samples, peak=0.85):
    m = max(1e-9, max(abs(s) for s in samples))
    gain = peak / m
    path = os.path.join(OUT, name)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        frames = b"".join(struct.pack("<h", int(max(-32767, min(32767, s * gain * 32767)))) for s in samples)
        w.writeframes(frames)
    print("wrote %s (%.2fs)" % (name, len(samples) / SR))


def rain(seconds=6.0):
    rng = random.Random(1947)
    n = int(seconds * SR)
    buf = [0.0] * n
    # partials at integer cycles per loop => perfectly periodic
    for _ in range(90):
        k = rng.randint(40, 4000)          # cycles per loop
        amp = 1.0 / (1.0 + k / 300.0)      # pink-ish rolloff
        phase = rng.uniform(0.0, 2.0 * math.pi)
        step = 2.0 * math.pi * k / n
        buf = [b + amp * math.sin(phase + step * i) for i, b in enumerate(buf)]
    # slow periodic swell (2 cycles per loop)
    return [b * (0.75 + 0.25 * math.sin(2.0 * math.pi * 2 * i / n)) for i, b in enumerate(buf)]


def midi_hz(m):
    return 440.0 * 2.0 ** ((m - 69) / 12.0)


def add_note(buf, start, dur_s, midi, gain, harmonics=(1.0, 0.4, 0.15), decay=3.0):
    f = midi_hz(midi)
    s0 = int(start * SR)
    s1 = min(len(buf), int((start + dur_s) * SR))
    for i in range(s0, s1):
        t = (i - s0) / SR
        env = math.exp(-decay * t / dur_s) * min(1.0, t * 40.0)
        v = 0.0
        for h, ha in enumerate(harmonics, start=1):
            v += ha * math.sin(2.0 * math.pi * f * h * t)
        buf[i] += gain * env * v


def add_brush(buf, start, gain=0.10, dur_s=0.09):
    rng = random.Random(int(start * 1000) + 7)
    s0 = int(start * SR)
    prev = 0.0
    for i in range(s0, min(len(buf), int((start + dur_s) * SR))):
        t = (i - s0) / SR
        white = rng.uniform(-1.0, 1.0)
        hp = white - prev          # crude high-pass sparkle
        prev = white
        buf[i] += gain * hp * math.exp(-t * 30.0)


def music(bpm=72.0, bars=4):
    beat = 60.0 / bpm
    total = bars * 4 * beat
    buf = [0.0] * int(total * SR)
    # walking-bass lines (midi) and piano voicings per bar
    bass = [
        [45, 52, 48, 49],   # Am7
        [50, 45, 53, 52],   # Dm7
        [52, 47, 56, 50],   # E7
        [45, 52, 48, 44],   # Am7, approach back to the loop head
    ]
    chords = [
        [57, 60, 64, 67],
        [53, 57, 60, 62],
        [52, 56, 59, 62],
        [57, 60, 64, 67],
    ]
    sparse_lead = {1: (2.5, 65), 3: (3.0, 64)}   # bar index -> (beat, midi)
    for bar in range(bars):
        b0 = bar * 4 * beat
        for b in range(4):
            add_note(buf, b0 + b * beat, beat * 0.95, bass[bar][b], 0.32,
                     harmonics=(1.0, 0.5, 0.2), decay=1.5)
        for stab_beat in (0.0, 2.0):
            for m in chords[bar]:
                add_note(buf, b0 + stab_beat * beat, beat * 1.6, m, 0.10,
                         harmonics=(1.0, 0.3, 0.08), decay=2.2)
        add_brush(buf, b0 + 1 * beat, 0.08)
        add_brush(buf, b0 + 3 * beat, 0.11)
        if bar in sparse_lead:
            lb, lm = sparse_lead[bar]
            add_note(buf, b0 + lb * beat, beat * 1.5, lm, 0.07,
                     harmonics=(1.0, 0.25), decay=1.8)
    # Fade the last 200 ms to silence: every note then ends at zero before the
    # loop point, and the bar-1 downbeat attacks from zero (25 ms ramp in
    # add_note), so the loop point itself cannot click.
    fade = int(0.2 * SR)
    for i in range(fade):
        buf[len(buf) - fade + i] *= 1.0 - i / fade
    return buf


def typewriter():
    rng = random.Random(5150)
    n = int(0.07 * SR)
    buf = [0.0] * n
    prev = 0.0
    for i in range(n):
        t = i / SR
        white = rng.uniform(-1.0, 1.0)
        hp = white - prev
        prev = white
        buf[i] = hp * math.exp(-t * 90.0) + 0.4 * math.sin(2.0 * math.pi * 1800.0 * t) * math.exp(-t * 120.0)
    return buf


def stinger():
    n = int(1.4 * SR)
    buf = [0.0] * n
    for m in (45, 52, 57, 60, 64):   # Am add9 stab
        add_note(buf, 0.0, 1.4, m, 0.16, harmonics=(1.0, 0.4, 0.12), decay=2.0)
    rng = random.Random(3)
    for i in range(min(n, int(0.15 * SR))):
        buf[i] += 0.25 * rng.uniform(-1.0, 1.0) * math.exp(-i / SR * 30.0)
    return buf


def main():
    os.makedirs(OUT, exist_ok=True)
    write_wav("rain.wav", rain(), peak=0.7)
    write_wav("music.wav", music())
    write_wav("typewriter.wav", typewriter(), peak=0.6)
    write_wav("stinger.wav", stinger(), peak=0.8)


if __name__ == "__main__":
    main()
