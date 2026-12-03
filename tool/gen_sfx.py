"""Generates the small sound effects in assets/sfx (no third-party files).

Run:  python tool/gen_sfx.py
"""
import math
import struct
import wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parent.parent / "assets" / "sfx"


def tone(freq, dur, vol=0.5, shape="sine", decay=6.0):
    n = int(RATE * dur)
    out = []
    for i in range(n):
        t = i / RATE
        env = math.exp(-decay * t) * min(1.0, i / (RATE * 0.005))
        if shape == "square":
            v = 1.0 if math.sin(2 * math.pi * freq * t) > 0 else -1.0
            v *= 0.4
        elif shape == "bell":
            v = math.sin(2 * math.pi * freq * t) + 0.4 * math.sin(2 * math.pi * freq * 2.01 * t)
            v *= 0.7
        else:
            v = math.sin(2 * math.pi * freq * t)
        out.append(v * env * vol)
    return out


def silence(dur):
    return [0.0] * int(RATE * dur)


def write(name, samples):
    OUT.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUT / f"{name}.wav"), "w") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 32000)) for s in samples))


# Bright two-note chime for a right answer.
write("correct", tone(880, 0.12, shape="bell") + tone(1318.5, 0.35, shape="bell", decay=5))
# Soft low "bonk" for a wrong answer.
write("wrong", tone(220, 0.18, vol=0.45, shape="square", decay=12) + tone(185, 0.25, vol=0.4, shape="square", decay=10))
# Sparkle for each star.
write("star", tone(1568, 0.08, vol=0.35, shape="bell", decay=14) + tone(2093, 0.2, vol=0.35, shape="bell", decay=10))
# Tiny click.
write("tap", tone(1200, 0.04, vol=0.25, decay=40))
# Fanfare for finishing a game.
notes = [(523.25, 0.13), (659.25, 0.13), (783.99, 0.13), (1046.5, 0.5)]
fan = []
for f, d in notes:
    fan += tone(f, d, vol=0.45, shape="bell", decay=4)
write("complete", fan)
print("wrote", sorted(p.name for p in OUT.glob("*.wav")))
