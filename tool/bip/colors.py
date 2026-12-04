"""Colour names of pictures cut from the colour books (Màu sắc - Hình khối,
Sắp xếp theo mẫu): each picture gets the colour most of its ink has, or
None when it is not clear enough to ask a child about.
"""
from __future__ import annotations

import cv2
import numpy as np

# Vietnamese name, and a swatch colour (RGB) to draw it.
COLORS = {
    'đỏ': (230, 40, 40),
    'cam': (255, 140, 20),
    'vàng': (255, 215, 0),
    'xanh lá': (60, 180, 60),
    'xanh dương': (30, 120, 230),
    'tím': (140, 60, 190),
    'hồng': (255, 120, 190),
    'nâu': (130, 80, 40),
    'đen': (30, 30, 30),
}


def _name(h: float, s: float, v: float) -> str | None:
    """OpenCV HSV (h 0-180, s/v 0-255) of one pixel group -> colour name."""
    if v < 60:
        return 'đen'
    if s < 70:
        return None  # white, grey, pale: not a colour to name
    deg = h * 2
    if (deg < 14 or deg >= 335):
        return 'hồng' if s < 150 and v > 200 else 'đỏ'
    if deg < 42:
        return 'nâu' if v < 150 else 'cam'
    if deg < 68:
        return 'nâu' if v < 120 else 'vàng'
    if deg < 165:
        return 'xanh lá'
    if deg < 255:
        return 'xanh dương'
    if deg < 290:
        return 'tím'
    return 'hồng'


def color_of(rgb: np.ndarray, min_share: float = 0.62) -> str | None:
    """The colour of a picture on white, when one colour covers most of it."""
    hsv = cv2.cvtColor(rgb.astype(np.uint8), cv2.COLOR_RGB2HSV).reshape(-1, 3).astype(float)
    ink = (rgb.reshape(-1, 3).astype(int).min(axis=1) < 225)  # not the white paper
    hsv = hsv[ink]
    if len(hsv) < 200:
        return None
    # Outlines are thin dark lines: ignore the darkest pixels unless most are dark.
    dark = hsv[:, 2] < 60
    if dark.mean() > 0.55:
        return 'đen'
    hsv = hsv[~dark]
    names = [_name(h, s, v) for h, s, v in hsv[:: max(1, len(hsv) // 4000)]]
    named = [n for n in names if n]
    if len(named) < 0.5 * len(names):
        return None
    vals, counts = np.unique(named, return_counts=True)
    best = counts.argmax()
    return str(vals[best]) if counts[best] >= min_share * len(named) else None
