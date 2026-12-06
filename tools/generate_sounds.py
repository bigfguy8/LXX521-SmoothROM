#!/usr/bin/env python3
"""Generate original SmoothROM v2.4.0 notification/ringtone/alarm tones (WAV)."""
import math
import os
import struct
import wave

RATE = 44100
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BASE = os.path.join(ROOT, ".cache/sounds")
CATS = ("ringtones", "notifications", "alarms")
for c in CATS:
    os.makedirs(os.path.join(BASE, c), exist_ok=True)


def write(name, cat, seconds, fn):
    path = os.path.join(BASE, cat, name + ".wav")
    n = int(RATE * seconds)
    with wave.open(path, "w") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        frames = bytearray()
        for i in range(n):
            t = i / RATE
            v = max(-1.0, min(1.0, fn(t, seconds)))
            frames += struct.pack("<h", int(v * 32767))
        w.writeframes(frames)
    print("wrote", cat + "/" + name, os.path.getsize(path) // 1024, "KiB")


def env(t, dur, attack=0.01, release=0.25):
    if t < attack:
        return t / attack
    if t > dur - release:
        return max(0.0, (dur - t) / release)
    return 1.0


def bell(t, f, dur, decay=6.0):
    return (math.sin(2 * math.pi * f * t) * math.exp(-decay * t) +
            0.35 * math.sin(2 * math.pi * f * 2.01 * t) * math.exp(-decay * 1.6 * t) +
            0.15 * math.sin(2 * math.pi * f * 3.0 * t) * math.exp(-decay * 2.2 * t))


# Notification chime: two soft bell notes (C6 -> G6)
def chime(t, dur):
    v = bell(t, 1046.5, dur) * env(t, 0.45, 0.004, 0.2) * 0.5
    if t > 0.18:
        v += bell(t - 0.18, 1568.0, dur) * env(t - 0.18, 0.45, 0.004, 0.2) * 0.35
    return v


write("smoothrom_chime", "notifications", 0.9, chime)


# Notification pop: short filtered blip
def pop(t, dur):
    return math.sin(2 * math.pi * (880 - 260 * t) * t) * math.exp(-14 * t) * 0.55


write("smoothrom_pop", "notifications", 0.35, pop)


# Ringtone: gentle repeating arpeggio (A major pentatonic), 12 s
notes = [440.0, 554.37, 659.25, 880.0, 659.25, 554.37]


def wave_note(t, f, dur, decay=3.2):
    return (math.sin(2 * math.pi * f * t) * 0.55 +
            0.2 * math.sin(2 * math.pi * f * 2 * t) +
            0.08 * math.sin(2 * math.pi * f * 3 * t)) * math.exp(-decay * t)


def ring(t, dur):
    step = 0.5
    idx = int(t / step) % len(notes)
    lt = t % step
    v = wave_note(lt, notes[idx], step) * env(t, 12.0, 0.3, 1.0) * 0.45
    if int(t / step) % 2 == 1:
        v *= 0.65
    return v


write("smoothrom_wave", "ringtones", 12.0, ring)


# Alarm: slow rising pulse, 10 s
def sunrise(t, dur):
    cycle = t % 2.0
    f = 523.25 * (1.0 + 0.12 * (t / dur))
    v = (math.sin(2 * math.pi * f * t) * 0.5 +
         0.2 * math.sin(2 * math.pi * f * 1.5 * t)) * 0.5
    if cycle < 0.9:
        return v * env(cycle, 0.9, 0.12, 0.5) * env(t, dur, 0.5, 1.5)
    return 0.0


write("smoothrom_sunrise", "alarms", 10.0, sunrise)

# Soft UI tick (notification category; user can assign it)
def tick(t, dur):
    return math.sin(2 * math.pi * 2400 * t) * math.exp(-120 * t) * 0.35


write("smoothrom_tick", "notifications", 0.1, tick)
