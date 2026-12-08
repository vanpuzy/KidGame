"""Original background music and jingles for the app, synthesised in code
(no samples, no third-party tunes): every melody below was written for this
app.

    .venv-tools/Scripts/python tool/gen_music.py

Writes assets/music/*.wav (looping background tunes) and assets/sfx/*.wav
(short jingles and effects).
"""
from __future__ import annotations

import wave
from pathlib import Path

import numpy as np

RATE = 22050
ROOT = Path(__file__).resolve().parent.parent
MUSIC = ROOT / 'assets' / 'music'
SFX = ROOT / 'assets' / 'sfx'
rng = np.random.default_rng(7)

NAMES = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}


def midi(n: str) -> int:
    """'C4', 'F#5', 'Bb3' -> MIDI number."""
    step = NAMES[n[0]]
    rest = n[1:]
    if rest[0] == '#':
        step += 1
        rest = rest[1:]
    elif rest[0] == 'b':
        step -= 1
        rest = rest[1:]
    return 12 * (int(rest) + 1) + step


def hz(n) -> float:
    m = midi(n) if isinstance(n, str) else n
    return 440.0 * 2 ** ((m - 69) / 12)


# ---------------------------------------------------------------- voices

def env(n: int, a=0.005, d=0.0, s=1.0, r=0.05, decay=0.0) -> np.ndarray:
    t = np.arange(n) / RATE
    e = np.minimum(1, t / max(a, 1e-4))
    if decay:
        e = e * np.exp(-decay * t)
    rel = int(r * RATE)
    if rel and n > rel:
        e[-rel:] *= np.linspace(1, 0, rel)
    return e


def marimba(f: float, dur: float) -> np.ndarray:
    n = int(dur * RATE)
    t = np.arange(n) / RATE
    v = np.sin(2 * np.pi * f * t) + 0.25 * np.sin(2 * np.pi * f * 4 * t) * np.exp(-30 * t)
    return v * env(n, a=0.002, decay=5.5, r=0.02)


def pluck(f: float, dur: float) -> np.ndarray:
    """A soft ukulele-like pluck (a few decaying harmonics)."""
    n = int(dur * RATE)
    t = np.arange(n) / RATE
    v = sum(np.sin(2 * np.pi * f * k * t) * np.exp(-(3 + 2.5 * k) * t) / k for k in range(1, 6))
    return v * env(n, a=0.003, r=0.03) * 0.8


def whistle(f: float, dur: float) -> np.ndarray:
    """A round flute-ish lead with a little vibrato."""
    n = int(dur * RATE)
    t = np.arange(n) / RATE
    vib = 1 + 0.006 * np.sin(2 * np.pi * 5.5 * t) * np.minimum(1, t / 0.15)
    ph = 2 * np.pi * f * np.cumsum(vib) / RATE
    v = np.sin(ph) + 0.18 * np.sin(2 * ph) + 0.06 * np.sin(3 * ph)
    return v * env(n, a=0.03, r=min(0.08, dur / 3)) * 0.7


def bell(f: float, dur: float) -> np.ndarray:
    n = int(dur * RATE)
    t = np.arange(n) / RATE
    v = np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-8 * t)
    return v * env(n, a=0.001, decay=4.0, r=0.02) * 0.6


def bass(f: float, dur: float) -> np.ndarray:
    n = int(dur * RATE)
    t = np.arange(n) / RATE
    tri = 2 / np.pi * np.arcsin(np.sin(2 * np.pi * f * t))
    return (tri + 0.4 * np.sin(2 * np.pi * f * t)) * env(n, a=0.006, decay=1.8, r=0.04) * 0.8


def kick(dur=0.25) -> np.ndarray:
    n = int(dur * RATE)
    t = np.arange(n) / RATE
    f = 120 * np.exp(-18 * t) + 45
    return np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-14 * t)


def shaker(dur=0.06) -> np.ndarray:
    n = int(dur * RATE)
    noise = rng.uniform(-1, 1, n)
    hp = np.diff(noise, prepend=0)  # brighter
    return hp * env(n, a=0.004, decay=60) * 0.5


def clap(dur=0.15) -> np.ndarray:
    n = int(dur * RATE)
    noise = rng.uniform(-1, 1, n)
    e = np.zeros(n)
    for off in (0, 0.01, 0.02):
        i = int(off * RATE)
        e[i:] += np.exp(-40 * np.arange(n - i) / RATE)
    return noise * e * 0.35


# ---------------------------------------------------------------- mixing

class Track:
    def __init__(self, seconds: float):
        self.buf = np.zeros(int(seconds * RATE) + RATE)

    def add(self, at: float, sig: np.ndarray, vol: float = 1.0):
        i = int(at * RATE)
        j = min(len(self.buf), i + len(sig))
        self.buf[i:j] += sig[: j - i] * vol

    def seq(self, start: float, beat: float, notes, voice, vol=1.0, legato=1.0):
        """notes: [(name or None, beats)]."""
        t = start
        for name, beats in notes:
            if name:
                self.add(t, voice(hz(name), beats * beat * legato), vol)
            t += beats * beat
        return t


def save(path: Path, sig: np.ndarray, peak=0.85, loop_len: float | None = None):
    if loop_len is not None:
        # Fold the tail that rings past the loop point back onto the start,
        # so the loop is seamless.
        n = int(loop_len * RATE)
        tail = sig[n:]
        sig = sig[:n].copy()
        sig[: len(tail)] += tail[: n]
    else:
        nz = np.nonzero(np.abs(sig) > 1e-4)[0]
        sig = sig[: (nz[-1] + 1) if len(nz) else 1]
    sig = sig / max(1e-9, np.abs(sig).max()) * peak
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), 'w') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((sig * 32767).astype('<i2').tobytes())
    print(f'{path.relative_to(ROOT)}  {len(sig) / RATE:.1f}s  {path.stat().st_size // 1024} KB')


CHORDS = {
    'C': ['C3', 'E3', 'G3'], 'G': ['G2', 'B2', 'D3'], 'Am': ['A2', 'C3', 'E3'],
    'F': ['F2', 'A2', 'C3'], 'Dm': ['D3', 'F3', 'A3'], 'Em': ['E3', 'G3', 'B3'],
}


def up(n: str, octaves=1) -> str:
    return n[:-1] + str(int(n[-1]) + octaves)


# ------------------------------------------------ "Bé vui đi học" (home)

def home_theme():
    bpm = 112
    b = 60 / bpm
    bars = ['C', 'G', 'Am', 'F', 'C', 'G', 'F', 'G']
    melody = [
        [('E4', .5), ('G4', .5), ('C5', 1), ('B4', .5), ('C5', .5), ('D5', 1)],
        [('B4', 1), ('G4', 1), ('D5', 1.5), (None, .5)],
        [('C5', .5), ('B4', .5), ('A4', 1), ('E5', 1), ('C5', 1)],
        [('A4', 1.5), ('G4', .5), ('F4', 1), ('A4', 1)],
        [('G4', .5), ('A4', .5), ('G4', .5), ('E4', .5), ('C5', 1), ('E5', 1)],
        [('D5', 1), ('B4', .5), ('D5', .5), ('G5', 1.5), (None, .5)],
        [('F5', .5), ('E5', .5), ('D5', .5), ('C5', .5), ('A4', 1), ('D5', 1)],
        [('D5', 1), ('B4', 1), ('G4', 2)],
    ]
    loop = 16 * 4 * b
    tr = Track(loop + 2)
    for rep in range(2):
        for i, ch in enumerate(bars):
            t0 = (rep * 8 + i) * 4 * b
            notes = CHORDS[ch]
            # Bass: root on 1 and 3, fifth on the "and" of 4.
            tr.add(t0, bass(hz(notes[0]), b * 1.8), 0.55)
            tr.add(t0 + 2 * b, bass(hz(notes[0]), b * 1.5), 0.45)
            tr.add(t0 + 3.5 * b, bass(hz(notes[2]), b * 0.5), 0.35)
            # Ukulele strum on the off-beats.
            for k in (0.5, 1.5, 2.5, 3.5):
                for j, n in enumerate(notes):
                    tr.add(t0 + k * b + j * 0.012, pluck(hz(up(n)), b * 0.9), 0.16)
            # Drums: soft kick, shaker eighths, clap on 2 and 4.
            tr.add(t0, kick(), 0.5)
            tr.add(t0 + 2 * b, kick(), 0.4)
            for k in range(8):
                tr.add(t0 + k * b / 2, shaker(), 0.12 if k % 2 else 0.07)
            tr.add(t0 + b, clap(), 0.25)
            tr.add(t0 + 3 * b, clap(), 0.25)
            # Melody: marimba the first time, whistle with marimba echo the second.
            if rep == 0:
                tr.seq(t0, b, melody[i], marimba, 0.42)
            else:
                tr.seq(t0, b, melody[i], whistle, 0.34, legato=0.92)
                tr.seq(t0, b, [(up(n, 1) if n else None, d) for n, d in melody[i]], bell, 0.07)
    save(MUSIC / 'home.wav', tr.buf, peak=0.8, loop_len=loop)


# ------------------------------------- "Cùng suy nghĩ nào" (during a game)

def lesson_theme():
    """Calm and sparse, so it never covers the question being read."""
    bpm = 96
    b = 60 / bpm
    bars = ['C', 'Am', 'F', 'G', 'C', 'Em', 'F', 'G']
    loop = 8 * 4 * b
    tr = Track(loop + 2)
    hook = {0: [('G4', 1), ('E4', 1), (None, 2)], 2: [('A4', 1), ('C5', 1), (None, 2)],
            4: [('E5', 1), ('D5', .5), ('C5', .5), (None, 2)], 6: [('A4', 1), ('B4', 1), ('D5', 2)]}
    for i, ch in enumerate(bars):
        t0 = i * 4 * b
        notes = CHORDS[ch]
        tr.add(t0, bass(hz(notes[0]), b * 3.5), 0.45)
        arp = [notes[0], notes[1], notes[2], up(notes[1]), up(notes[0]), notes[2], notes[1], notes[2]]
        for k, n in enumerate(arp):
            tr.add(t0 + k * b / 2, marimba(hz(up(n)), b * 0.6), 0.22)
        for k in range(4):
            tr.add(t0 + k * b + b / 2, shaker(0.05), 0.05)
        if i in hook:
            tr.seq(t0, b, hook[i], bell, 0.18)
    save(MUSIC / 'lesson.wav', tr.buf, peak=0.75, loop_len=loop)


# ---------------------------------------------------------------- jingles

def intro():
    """'Tập mới bắt đầu!': drum roll, a run up and a ta-da chord."""
    b = 60 / 140
    tr = Track(4)
    for k in range(14):
        tr.add(k * 0.05, shaker(0.05), 0.15 + k * 0.02)
    t = tr.seq(0.35, b, [('C5', .5), ('D5', .5), ('E5', .5), ('G5', .5)], marimba, 0.5)
    for n in ['C4', 'E4', 'G4', 'C5', 'E5']:
        tr.add(t, whistle(hz(n), 1.2), 0.22)
    tr.add(t, bell(hz('C6'), 1.4), 0.25)
    tr.add(t, kick(), 0.6)
    tr.add(t, clap(), 0.4)
    tr.add(t, bass(hz('C2'), 1.3), 0.6)
    save(SFX / 'intro.wav', tr.buf)


def correct_variants():
    runs = {
        'correct': [('C6', .12), ('G6', .4)],
        'correct2': [('E5', .09), ('G5', .09), ('C6', .4)],
        'correct3': [('G5', .09), ('B5', .09), ('D6', .09), ('G6', .45)],
    }
    for name, notes in runs.items():
        tr = Track(1.5)
        t = 0.0
        for n, d in notes:
            tr.add(t, bell(hz(n), d + 0.4), 0.6)
            tr.add(t, marimba(hz(n) / 2, d + 0.2), 0.3)
            t += d
        save(SFX / f'{name}.wav', tr.buf, peak=0.7)


def combo():
    tr = Track(2)
    notes = ['C5', 'E5', 'G5', 'C6', 'E6', 'G6', 'C7']
    for k, n in enumerate(notes):
        tr.add(k * 0.055, bell(hz(n), 0.5), 0.45)
    tr.add(len(notes) * 0.055, whistle(hz('C6'), 0.5), 0.3)
    save(SFX / 'combo.wav', tr.buf, peak=0.7)


def wrong():
    """Gentle 'uh-oh': two soft notes down, never scary."""
    tr = Track(1.2)
    tr.add(0, marimba(hz('E4'), 0.35), 0.6)
    tr.add(0.2, marimba(hz('C4'), 0.6), 0.6)
    tr.add(0, whistle(hz('E5'), 0.18), 0.12)
    tr.add(0.2, whistle(hz('C5'), 0.35), 0.12)
    save(SFX / 'wrong.wav', tr.buf, peak=0.6)


def complete():
    """End of a game: a short brass-band-ish fanfare with drums."""
    b = 60 / 150
    tr = Track(5)
    mel = [('G4', .5), ('C5', .5), ('E5', .5), ('G5', 1), ('E5', .5), ('G5', 2)]
    t = tr.seq(0, b, mel, whistle, 0.4)
    tr.seq(0, b, [(up(n) if n else None, d) for n, d in mel], bell, 0.12)
    for k in range(9):
        tr.add(k * b, kick() if k % 2 == 0 else clap(), 0.4)
        tr.add(k * b + b / 2, shaker(), 0.1)
    for n in ['C3', 'G3', 'C4', 'E4']:
        tr.add(t - 2 * b, pluck(hz(n), 2.0), 0.25)
    tr.add(t - 2 * b, bass(hz('C2'), 2.2), 0.6)
    for k, n in enumerate(['C6', 'E6', 'G6', 'C7']):
        tr.add(t - 1.5 * b + k * 0.08, bell(hz(n), 0.8), 0.2)
    save(SFX / 'complete.wav', tr.buf, peak=0.8)


def whoosh():
    """Scene change: a swish of filtered noise."""
    n = int(0.45 * RATE)
    t = np.arange(n) / RATE
    noise = rng.uniform(-1, 1, n)
    out = np.zeros(n)
    y = 0.0
    for i in range(n):
        a = 0.03 + 0.5 * np.sin(np.pi * i / n)  # sweeping low-pass
        y += a * (noise[i] - y)
        out[i] = y
    save(SFX / 'whoosh.wav', out * np.sin(np.pi * t / t[-1]) ** 2, peak=0.5)


def pop():
    n = int(0.12 * RATE)
    t = np.arange(n) / RATE
    f = 300 + 1400 * t / t[-1]
    save(SFX / 'pop.wav', np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-30 * t), peak=0.55)


def boing():
    """The buddy squashed by a tap."""
    n = int(0.45 * RATE)
    t = np.arange(n) / RATE
    f = 220 + 120 * np.sin(2 * np.pi * 9 * t) * np.exp(-5 * t) + 160 * t
    save(SFX / 'boing.wav', np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-6 * t), peak=0.5)


def chest():
    tr = Track(2.5)
    for k, n in enumerate(['G5', 'C6', 'E6', 'G6', 'C7', 'E7', 'G6', 'C7']):
        tr.add(k * 0.07, bell(hz(n), 0.7), 0.35)
    tr.add(0, kick(), 0.4)
    save(SFX / 'chest.wav', tr.buf, peak=0.7)


if __name__ == '__main__':
    home_theme()
    lesson_theme()
    intro()
    correct_variants()
    combo()
    wrong()
    complete()
    whoosh()
    pop()
    boing()
    chest()
