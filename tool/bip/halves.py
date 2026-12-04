"""Halves: cards showing one half of a picture + a page of cut-out halves."""
from __future__ import annotations

import numpy as np

from pdfcut import crop, objects, render


def _ink(img: np.ndarray) -> np.ndarray:
    return img.astype(int).min(axis=2) < 225


def cards_and_halves(f, card_pages, half_page, dpi=100):
    cards, halves = [], []
    for p in card_pages:
        img = render(f, p, dpi=dpi)
        for b in objects(img, min_area=0.003):
            if 0.85 < b.w / b.h < 1.15:
                cards.append(crop(img, b.inset(4)))
    img = render(f, half_page, dpi=dpi)
    for b in objects(img, min_area=0.003):
        if 0.4 < b.w / b.h < 0.6:
            halves.append(crop(img, b.inset(4)))
    return cards, halves


def seam(img: np.ndarray, side: str, w: int = 5, skip: int = 4) -> np.ndarray:
    """Colours along the cut edge: rows x RGB (white where empty)."""
    ink = _ink(img)
    cols = np.where(ink.any(axis=0))[0]
    if len(cols) == 0:
        return np.full((img.shape[0], 3), 255.0)
    x = cols.max() - skip - w if side == 'right' else cols.min() + skip
    return img[:, x:x + w].astype(float).mean(axis=1)


def pair_up(cards, halves):
    """Card i (left half drawn) -> half j, by matching the colours along the cut."""
    lefts = []
    for c in cards:
        h, w, _ = c.shape
        left = c[:, : w // 2 - 3]
        lefts.append(left)
    def resize(s, n=200):
        idx = np.linspace(0, len(s) - 1, n).astype(int)
        return s[idx]
    A = [resize(seam(l, 'right')) for l in lefts]
    B = [resize(seam(h, 'left')) for h in halves]
    D = np.array([[np.abs(a - b).max(axis=1).mean() for b in B] for a in A])
    out, s = [], D.copy()
    for _ in range(min(len(A), len(B))):
        i, j = np.unravel_index(np.argmin(s), s.shape)
        row = np.sort(D[i])
        out.append((i, int(j), float(D[i, j]), float(row[1] - row[0])))
        s[i, :] = 1e9
        s[:, j] = 1e9
    return lefts, out
