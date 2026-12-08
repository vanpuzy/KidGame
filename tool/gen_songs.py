"""Songs for the stage: a sung melody plus a band, synthesised in code.

    .venv-tools/Scripts/python tool/gen_songs.py

Reads assets/songs/songs.json (lyrics, notes, tempo) and writes
assets/songs/<id>.mp3 (needs ffmpeg on PATH). The app reads the same JSON to
show the karaoke words in time, so the two always agree:
  - one bar of count-in (shaker + clicks) before the first word;
  - then every note in order, a 'beat' being a quarter note.

The "voice" is a soft child-like choir: for each syllable its main vowel
picks the formants (a, e, i, o, u, ơ, ư...), so the choir sings "la", "ô",
"i" in place of the words. Melodies are public-domain folk tunes or written
for the app; the Vietnamese words are the app's own.
"""
from __future__ import annotations

import json
import subprocess
import sys
import tempfile
import unicodedata
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from gen_music import (  # noqa: E402
    CHORDS, RATE, Track, bass, bell, clap, hz, kick, marimba, midi, pluck, shaker, up,
)

ROOT = Path(__file__).resolve().parent.parent
SONGS = ROOT / 'assets' / 'songs'
rng = np.random.default_rng(11)

# Vowel formants (Hz) for a child's voice: F1, F2, F3.
FORMANTS = {
    'a': (1000, 1700, 3300), 'ă': (950, 1700, 3300), 'â': (700, 1600, 3200),
    'e': (750, 2200, 3300), 'ê': (550, 2600, 3400), 'i': (380, 3000, 3700),
    'y': (380, 3000, 3700), 'o': (700, 1100, 3100), 'ô': (520, 1000, 3100),
    'ơ': (620, 1500, 3200), 'u': (420, 950, 3000), 'ư': (420, 1600, 3100),
}
TONES = {'̀', '́', '̃', '̉', '̣'}
OPEN = 'aăâơeêoô'


def vowel(syl: str) -> str:
    """Main vowel of a Vietnamese syllable: 'trời' -> 'ơ', 'hoa' -> 'a'."""
    s = unicodedata.normalize('NFD', syl.lower())
    s = unicodedata.normalize('NFC', ''.join(ch for ch in s if ch not in TONES))
    vs = [ch for ch in s if ch in FORMANTS]
    if not vs:
        return 'ơ'
    best = next((ch for ch in vs if ch in OPEN), vs[-1])
    # "hoa", "khoe": the o is a glide, the vowel is the last one.
    if len(vs) > 1 and vs[0] in 'ou' and vs[1] in 'aăâeê':
        best = vs[1]
    return best


def sing(f: float, dur: float, v: str, hiss: bool) -> np.ndarray:
    """One sung syllable: harmonics shaped by the vowel's formants."""
    n = int(dur * RATE)
    t = np.arange(n) / RATE
    out = np.zeros(n)
    f1, f2, f3 = FORMANTS[v]
    for detune, delay, gain in ((0.0, 0, 1.0), (0.004, 0.012, 0.7), (-0.0045, 0.02, 0.6)):
        vib = 1 + 0.012 * np.sin(2 * np.pi * 5.2 * t + gain * 3) * np.minimum(1, t / 0.25)
        ph = 2 * np.pi * f * (1 + detune) * np.cumsum(vib) / RATE
        sig = np.zeros(n)
        k = 1
        while k * f < 5000:
            fk = k * f
            amp = (np.exp(-((fk - f1) / 160) ** 2) * 1.0 + np.exp(-((fk - f2) / 220) ** 2) * 0.55
                   + np.exp(-((fk - f3) / 300) ** 2) * 0.25 + 0.06 / k)
            sig += amp * np.sin(k * ph)
            k += 1
        d = int(delay * RATE)
        out[d:] += sig[: n - d] * gain
    e = np.minimum(1, t / 0.035) * np.exp(-0.5 * t)
    rel = min(int(0.07 * RATE), n // 3)
    if rel:
        e[-rel:] *= np.linspace(1, 0, rel)
    out *= e
    if hiss:  # s, x, ch, th, ph: a short breathy start
        m = min(n, int(0.05 * RATE))
        noise = np.diff(rng.uniform(-1, 1, m + 1)) * np.linspace(1, 0, m) * 0.6
        out[:m] += noise * np.abs(out).max()
    return out


def chord_for(weights: dict[int, float]) -> str:
    best, score = 'C', -1.0
    for name, notes in CHORDS.items():
        pcs = {midi(nn) % 12 for nn in notes}
        sc = sum(w for pc, w in weights.items() if pc in pcs) + (0.3 if name in ('C', 'F', 'G') else 0)
        if sc > score:
            best, score = name, sc
    return best


def render(song: dict) -> Path:
    b = 60 / song['bpm']
    bar = song['bar']
    notes = []  # (start beat, beats, syllable, note)
    pos = bar  # count-in bar
    for line in song['lines']:
        for tok in line.split():
            parts = tok.rsplit(':', 2) if tok.count(':') >= 2 else tok.split(':')
            if parts[0] == '~':
                pos += float(parts[-1])
                continue
            syl, note, beats = parts
            notes.append((pos, float(beats), syl, note))
            pos += float(beats)
    end = pos + bar  # an ending bar
    tr = Track(end * b + 3)

    # Count-in: shaker and two clicks.
    for k in range(bar * 2):
        tr.add(k * b / 2, shaker(), 0.1)
    for k in range(bar):
        tr.add(k * b, bell(hz('C6' if k == 0 else 'G5'), 0.15), 0.12)

    # Band, bar by bar, with a chord picked from the melody.
    nbars = int(np.ceil((pos - bar) / bar)) + 1
    for i in range(nbars):
        b0 = bar + i * bar
        w: dict[int, float] = {}
        for (s, d, _, nn) in notes:
            ov = min(s + d, b0 + bar) - max(s, b0)
            if ov > 0:
                w[midi(nn) % 12] = w.get(midi(nn) % 12, 0) + ov * (2 if abs(s - b0) < 0.01 else 1)
        ch = 'C' if i == nbars - 1 or not w else chord_for(w)
        cn = CHORDS[ch]
        t0 = b0 * b
        tr.add(t0, bass(hz(cn[0]), b * 1.6), 0.5)
        if bar >= 4:
            tr.add(t0 + 2 * b, bass(hz(cn[2]), b * 1.4), 0.4)
        else:
            tr.add(t0 + 1.5 * b, bass(hz(cn[2]), b * 1.2), 0.35)
        strum = [k + 0.5 for k in range(bar)] if bar >= 4 else [0.5, 1.5, 2.5]
        for k in strum:
            for j, nn in enumerate(cn):
                tr.add(t0 + k * b + j * 0.012, pluck(hz(up(nn)), b * 0.8), 0.12)
        tr.add(t0, kick(), 0.4)
        if bar >= 4:
            tr.add(t0 + 2 * b, kick(), 0.3)
            tr.add(t0 + b, clap(), 0.18)
            tr.add(t0 + 3 * b, clap(), 0.18)
        else:
            tr.add(t0 + 1.5 * b, clap(), 0.15)
        for k in range(bar * 2):
            tr.add(t0 + k * b / 2, shaker(), 0.08 if k % 2 else 0.05)

    # The choir, and a soft marimba under it to keep the tune clear.
    for (s, d, syl, nn) in notes:
        f = hz(nn)
        low = syl.lower()
        hiss = low.startswith(('s', 'x', 'ch', 'th', 'ph', 'kh'))
        tr.add(s * b, sing(f, d * b * 0.94, vowel(syl), hiss), 0.32)
        tr.add(s * b, marimba(f, min(d * b, 0.8)), 0.12)
    # Ending chord.
    for nn in CHORDS['C']:
        tr.add(pos * b, pluck(hz(up(nn)), 2.0), 0.18)
    tr.add(pos * b, bell(hz('C6'), 1.2), 0.15)

    SONGS.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        wav = Path(tmp) / f"{song['id']}.wav"
        global_save(wav, tr.buf)
        mp3 = SONGS / f"{song['id']}.mp3"
        subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', str(wav), '-ac', '1', '-b:a', '64k', str(mp3)], check=True)
    print(f"{mp3.relative_to(ROOT)}  {end * b:.1f}s  {mp3.stat().st_size // 1024} KB")
    return mp3


def global_save(path: Path, sig: np.ndarray):
    import wave
    nz = np.nonzero(np.abs(sig) > 1e-4)[0]
    sig = sig[: (nz[-1] + 1) if len(nz) else 1]
    sig = sig / max(1e-9, np.abs(sig).max()) * 0.85
    with wave.open(str(path), 'w') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((sig * 32767).astype('<i2').tobytes())


if __name__ == '__main__':
    data = json.loads((SONGS / 'songs.json').read_text(encoding='utf-8'))
    only = set(sys.argv[1:])
    for song in data['songs']:
        if not only or song['id'] in only:
            render(song)
