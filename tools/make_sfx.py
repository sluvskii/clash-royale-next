#!/usr/bin/env python3
"""Генератор процедурных звуковых эффектов (без внешних сэмплов).

Запуск:  python3 tools/make_sfx.py
Результат: assets/sfx/*.wav  (44.1 kHz, mono, 16 bit)
"""

import math
import os
import random
import struct
import wave

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "sfx")


def write_wav(name, samples, peak=0.85):
    os.makedirs(OUT, exist_ok=True)
    top = max(1e-9, max(abs(s) for s in samples))
    scale = peak / top
    data = b"".join(struct.pack("<h", int(max(-1.0, min(1.0, s * scale)) * 32767)) for s in samples)
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data)
    print("%-10s %6.3f s  %7d байт" % (name, len(samples) / SR, os.path.getsize(path)))


def lowpass(samples, cutoff_hz):
    a = 1.0 - math.exp(-2.0 * math.pi * cutoff_hz / SR)
    y = 0.0
    out = []
    for s in samples:
        y += a * (s - y)
        out.append(y)
    return out


def highpass(samples, cutoff_hz):
    lp = lowpass(samples, cutoff_hz)
    return [s - l for s, l in zip(samples, lp)]


def env_exp(n, decay, attack=0.004):
    a = max(1, int(attack * SR))
    return [
        (min(1.0, i / a) * math.exp(-decay * (i / SR)))
        for i in range(n)
    ]


def noise_burst(dur, decay, cutoff, hp=0.0, seed=0):
    random.seed(seed)
    n = int(dur * SR)
    raw = [random.uniform(-1.0, 1.0) for _ in range(n)]
    if hp > 0:
        raw = highpass(raw, hp)
    raw = lowpass(raw, cutoff)
    e = env_exp(n, decay)
    return [r * e for r, e in zip(raw, e)]


def sdur(dur):
    return int(dur * SR)


def mix(*parts):
    n = max(len(p) for p in parts)
    out = [0.0] * n
    for p in parts:
        for i, v in enumerate(p):
            out[i] += v
    return out


def tone(freq_from, freq_to, dur, decay, kind="sine", drive=1.0):
    n = sdur(dur)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / n
        f = freq_from + (freq_to - freq_from) * t
        phase += 2.0 * math.pi * f / SR
        if kind == "sine":
            v = math.sin(phase)
        elif kind == "square":
            v = 1.0 if math.sin(phase) > 0 else -1.0
        else:
            v = math.sin(phase) + 0.3 * math.sin(phase * 2.0)
        out.append(v * math.exp(-decay * (i / SR)) * drive)
    return out


def hit():
    return mix(noise_burst(0.13, 42, 4200, hp=600, seed=1), tone(220, 120, 0.13, 34, drive=0.45))


def shoot():
    return mix(noise_burst(0.11, 55, 9000, hp=2500, seed=2), tone(900, 380, 0.09, 45, drive=0.25))


def boom():
    body = noise_burst(0.55, 8.5, 1400, seed=3)
    sub = tone(150, 38, 0.5, 7.0, drive=0.9)
    return mix(body, sub)


def poof():
    return mix(noise_burst(0.22, 20, 2600, hp=300, seed=4), tone(300, 140, 0.2, 26, drive=0.2))


def spawn():
    rise = tone(300, 760, 0.2, 12, drive=0.5)
    sparkle = noise_burst(0.18, 30, 8000, hp=3000, seed=5)
    return mix(rise, [s * 0.35 for s in sparkle])


def coin():
    a = tone(880, 880, 0.18, 14)
    b = [0.0] * sdur(0.1) + tone(1320, 1320, 0.3, 9)
    return mix(a, b)


def lose():
    a = tone(360, 300, 0.25, 7)
    b = [0.0] * sdur(0.22) + tone(240, 130, 0.45, 6)
    return mix(a, b)


def deploy():
    thud = tone(160, 90, 0.16, 22, drive=0.6)
    air = noise_burst(0.2, 26, 3000, hp=500, seed=6)
    return mix(thud, [s * 0.5 for s in air])


if __name__ == "__main__":
    write_wav("hit", hit())
    write_wav("shoot", shoot())
    write_wav("boom", boom())
    write_wav("poof", poof())
    write_wav("spawn", spawn())
    write_wav("deploy", deploy())
    write_wav("coin", coin())
    write_wav("lose", lose())
