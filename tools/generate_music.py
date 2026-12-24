"""Generates three original ambient synth loops for the TWIND WAVE music player.

Output: assets/audio/*.wav (22050 Hz, mono, 16-bit PCM). Everything is synthesized
from scratch with numpy; no third-party samples or copyrighted material.
"""
from __future__ import annotations

import os
import wave

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "audio")
SR = 22050


def note(freq: float, dur: float, amp: float = 0.2, wave_type: str = "saw", attack: float = 0.02, release: float = 0.08):
    n = int(SR * dur)
    t = np.arange(n) / SR
    if wave_type == "saw":
        sig = 2 * ((t * freq) % 1.0) - 1
        sig = 0.6 * sig + 0.4 * np.sin(2 * np.pi * freq * t)
    elif wave_type == "sine":
        sig = np.sin(2 * np.pi * freq * t)
    elif wave_type == "tri":
        sig = 2 * np.abs(2 * ((t * freq) % 1.0) - 1) - 1
    else:
        sig = np.sin(2 * np.pi * freq * t)
    env = np.ones(n)
    a = max(int(SR * attack), 1)
    r = max(int(SR * release), 1)
    env[:a] = np.linspace(0, 1, a)
    env[-r:] *= np.linspace(1, 0, r)
    return sig * env * amp


def lowpass(sig: np.ndarray, k: int = 24) -> np.ndarray:
    if k <= 1:
        return sig
    kernel = np.ones(k) / k
    return np.convolve(sig, kernel, mode="same")


def add(buf: np.ndarray, sig: np.ndarray, at: float):
    i = int(at * SR)
    if i >= len(buf):
        return
    end = min(len(buf), i + len(sig))
    buf[i:end] += sig[: end - i]


MIDI = lambda m: 440.0 * 2 ** ((m - 69) / 12)


def track(name: str, bpm: float, bars: int, chords: list[list[int]], melody: list[int], hats: bool, seed: int):
    rng = np.random.default_rng(seed)
    beat = 60.0 / bpm
    total = beat * 4 * bars + 2.0
    buf = np.zeros(int(SR * total))

    # pad chords
    for b, chord in enumerate(chords):
        t0 = b * 4 * beat
        for m in chord:
            pad = note(MIDI(m), 4 * beat + 0.5, amp=0.055, wave_type="tri", attack=0.35, release=0.5)
            add(buf, pad, t0)
        # bass pulse on each beat
        for k in range(4):
            bass = note(MIDI(chord[0] - 12), beat * 0.9, amp=0.22, wave_type="sine", attack=0.01, release=0.12)
            add(buf, bass, t0 + k * beat)
        # hat ticks
        if hats:
            for k in range(8):
                tick = rng.normal(0, 1, int(SR * 0.03)) * np.linspace(1, 0, int(SR * 0.03)) * 0.05
                add(buf, tick, t0 + k * beat * 0.5)

    # arpeggio / melody on 8th notes
    step = beat * 0.5
    for i in range(bars * 8):
        m = melody[i % len(melody)]
        arp = note(MIDI(m), step * 1.6, amp=0.085, wave_type="saw", attack=0.005, release=0.16)
        arp = lowpass(arp, 14)
        add(buf, arp, i * step)

    buf = lowpass(buf, 3)
    peak = np.max(np.abs(buf)) or 1.0
    buf = buf / peak * 0.82
    # fade in/out
    fade = int(SR * 0.4)
    buf[:fade] *= np.linspace(0, 1, fade)
    buf[-fade:] *= np.linspace(1, 0, fade)
    pcm = (np.clip(buf, -1, 1) * 32767).astype(np.int16)
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    print("wrote", path, round(os.path.getsize(path) / 1024), "KB", round(len(buf) / SR, 1), "s")


def main():
    # A minor: Am - F - C - G
    track("night_route.wav", 96, 16,
          [[57, 60, 64], [53, 57, 60], [48, 52, 55], [55, 59, 62]] * 4,
          [69, 72, 76, 72, 69, 67, 64, 67, 69, 72, 76, 79, 76, 72, 69, 67], True, 1)
    # D minor drive
    track("highway_lights.wav", 112, 24,
          [[50, 53, 57], [46, 50, 53], [41, 45, 48], [48, 52, 55]] * 6,
          [74, 77, 81, 77, 74, 72, 69, 72, 74, 77, 79, 81, 79, 77, 74, 72], True, 2)
    # C major morning: C - Am - F - G
    track("morning_pass.wav", 84, 14,
          [[48, 52, 55], [45, 48, 52], [41, 45, 48], [43, 47, 50]] * 4,
          [64, 67, 72, 67, 64, 62, 60, 62, 64, 67, 72, 76, 74, 72, 67, 64], False, 3)


if __name__ == "__main__":
    main()
