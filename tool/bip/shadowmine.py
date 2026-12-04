"""Find (picture, shadow) pairs anywhere in a worksheet file."""
from __future__ import annotations

import numpy as np

from pdfcut import Box, crop, grid_cells, iou, objects, page_count, render, shape_mask, trim


def is_shadow(img: np.ndarray) -> bool:
    """Mostly one flat dark (or grey) colour."""
    a = img.reshape(-1, 3).astype(int)
    ink = a[a.min(axis=1) < 200]
    if len(ink) < 50:
        return False
    flat = np.abs(ink - np.median(ink, axis=0)).max(axis=1) < 40
    return flat.mean() > 0.8 and np.median(ink.max(axis=1)) < 140


def pieces(f, dpi: int = 100):
    """Every picture on every page, as (crop, page)."""
    out = []
    for p in range(1, page_count(f) + 1):
        img = render(f, p, dpi=dpi)
        h, w, _ = img.shape
        cells = grid_cells(img)
        boxes = cells if len(cells) >= 4 else objects(img, min_area=0.003)
        for b in boxes:
            if b.w < w * 0.05 or b.h < h * 0.04 or b.w > w * 0.6 or b.h > h * 0.5:
                continue
            c = trim(crop(img, b), pad=4)
            out.append((c, p))
    return out


def pairs(f, min_fit: float = 0.8):
    ps = pieces(f)
    shadows = [(c, p) for c, p in ps if is_shadow(c)]
    colours = [(c, p) for c, p in ps if not is_shadow(c)]
    if len(shadows) < 3 or len(colours) < 3:
        return []
    ms = [shape_mask(c) for c, _ in shadows]
    mc = [shape_mask(c) for c, _ in colours]
    asp = lambda c: c.shape[1] / c.shape[0]
    sc = np.array([[iou(a, b) if abs(np.log(asp(shadows[i][0]) / asp(colours[j][0]))) < 0.2 else 0
                    for j, b in enumerate(mc)] for i, a in enumerate(ms)])
    out = []
    s = sc.copy()
    while s.size and s.max() >= min_fit:
        i, j = np.unravel_index(np.argmax(s), s.shape)
        # Must be clearly better than the runner-up, so the pair is unambiguous.
        row = sorted(sc[i], reverse=True)
        if len(row) < 2 or row[0] - row[1] > 0.04:
            out.append((colours[j][0], shadows[i][0], ms[i], float(sc[i, j])))
        s[i, :] = -1
        s[:, j] = -1
    return out
