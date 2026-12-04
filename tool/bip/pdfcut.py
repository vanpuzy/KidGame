"""Helpers to render worksheet pages and cut them into pieces.

Used by tool/bip/extract.py. Needs: pymupdf, numpy, opencv-python-headless,
pillow (see tool/bip/README.md).
"""
from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path

import cv2
import numpy as np
import pymupdf
from PIL import Image

DPI = 110
_docs: dict[str, pymupdf.Document] = {}


def long_path(p: Path) -> str:
    r"""Windows paths over 260 characters need the \\?\ prefix."""
    prefix = '\\\\?\\'
    s = str(Path(p).resolve())
    return prefix + s if len(s) > 240 and not s.startswith(prefix) else s


def open_pdf(pdf: Path) -> pymupdf.Document:
    key = str(pdf)
    if key not in _docs:
        with open(long_path(pdf), 'rb') as f:
            _docs[key] = pymupdf.open(stream=f.read(), filetype='pdf')
    return _docs[key]


def render(pdf: Path, page: int, dpi: int = DPI) -> np.ndarray:
    """Page as an RGB array (page numbers start at 1)."""
    doc = open_pdf(pdf)
    pix = doc[page - 1].get_pixmap(dpi=dpi)
    img = np.frombuffer(pix.samples, dtype=np.uint8).reshape(pix.height, pix.width, pix.n)
    return img[:, :, :3].copy()


def load_image(path: Path) -> np.ndarray:
    with open(long_path(path), 'rb') as f:
        return np.array(Image.open(f).convert('RGB'))


def page_count(pdf: Path) -> int:
    return open_pdf(pdf).page_count


@dataclass
class Box:
    x0: int
    y0: int
    x1: int
    y1: int

    @property
    def w(self) -> int:
        return self.x1 - self.x0

    @property
    def h(self) -> int:
        return self.y1 - self.y0

    @property
    def cx(self) -> float:
        return (self.x0 + self.x1) / 2

    @property
    def cy(self) -> float:
        return (self.y0 + self.y1) / 2

    def inset(self, k: int) -> 'Box':
        return Box(self.x0 + k, self.y0 + k, self.x1 - k, self.y1 - k)


def _runs(flags: np.ndarray) -> list[tuple[int, int]]:
    out, start = [], None
    for i, f in enumerate(flags):
        if f and start is None:
            start = i
        elif not f and start is not None:
            out.append((start, i))
            start = None
    if start is not None:
        out.append((start, len(flags)))
    return out


def grid_lines(img: np.ndarray, min_frac: float = 0.45) -> tuple[list[int], list[int]]:
    """Positions of long straight dark lines (a printed table grid)."""
    gray = cv2.cvtColor(img, cv2.COLOR_RGB2GRAY)
    dark = gray < 200
    h, w = dark.shape
    # Keep only long thin strokes: opening with long 1-px kernels.
    horiz = cv2.morphologyEx(dark.astype(np.uint8), cv2.MORPH_OPEN, np.ones((1, w // 4), np.uint8))
    vert = cv2.morphologyEx(dark.astype(np.uint8), cv2.MORPH_OPEN, np.ones((h // 6, 1), np.uint8))
    rows = [(a + b) // 2 for a, b in _runs(horiz.sum(axis=1) > w * min_frac * 0.5)]
    cols = [(a + b) // 2 for a, b in _runs(vert.sum(axis=0) > h * min_frac * 0.5)]
    return rows, cols


def grid_cells(img: np.ndarray) -> list[Box]:
    """Cells of a table grid, row by row. Empty if the page has no grid."""
    rows, cols = grid_lines(img)
    if len(rows) < 3 or len(cols) < 3:
        return []
    cells = []
    for r in range(len(rows) - 1):
        for c in range(len(cols) - 1):
            b = Box(cols[c], rows[r], cols[c + 1], rows[r + 1])
            if b.w > 40 and b.h > 40:
                cells.append(b.inset(4))
    return cells


def objects(img: np.ndarray, min_area: float = 0.004, bg_tol: int = 28, close: int = 9) -> list[Box]:
    """Separate pictures on a plain page, row by row (top to bottom, left to right)."""
    h, w, _ = img.shape
    corners = np.concatenate([img[:8, :8].reshape(-1, 3), img[-8:, -8:].reshape(-1, 3)])
    bg = np.median(corners, axis=0)
    mask = (np.abs(img.astype(int) - bg).max(axis=2) > bg_tol).astype(np.uint8)
    mask = cv2.morphologyEx(mask, cv2.MORPH_CLOSE, np.ones((close, close), np.uint8))
    n, _, stats, _ = cv2.connectedComponentsWithStats(mask)
    boxes = []
    for i in range(1, n):
        x, y, bw, bh, area = stats[i]
        if area >= min_area * h * w and bw < w * 0.95 and bh < h * 0.95:
            boxes.append(Box(x, y, x + bw, y + bh))
    return sort_rows(boxes)


def sort_rows(boxes: list[Box]) -> list[Box]:
    """Reading order: group boxes into rows by their vertical centre."""
    if not boxes:
        return []
    boxes = sorted(boxes, key=lambda b: b.cy)
    rows, cur = [], [boxes[0]]
    for b in boxes[1:]:
        ref = sum(x.cy for x in cur) / len(cur)
        if abs(b.cy - ref) < min(x.h for x in cur + [b]) * 0.5:
            cur.append(b)
        else:
            rows.append(cur)
            cur = [b]
    rows.append(cur)
    return [b for r in rows for b in sorted(r, key=lambda b: b.cx)]


def crop(img: np.ndarray, b: Box, pad: int = 0) -> np.ndarray:
    h, w, _ = img.shape
    return img[max(0, b.y0 - pad):min(h, b.y1 + pad), max(0, b.x0 - pad):min(w, b.x1 + pad)]


def trim(img: np.ndarray, tol: int = 18, pad: int = 6) -> np.ndarray:
    """Cut away the plain border around a picture."""
    bg = np.median(np.concatenate([img[0], img[-1], img[:, 0], img[:, -1]]), axis=0)
    diff = np.abs(img.astype(int) - bg).max(axis=2) > tol
    ys, xs = np.where(diff)
    if len(ys) == 0:
        return img
    return crop(img, Box(xs.min(), ys.min(), xs.max() + 1, ys.max() + 1), pad)


def save(img: np.ndarray, path: Path, max_side: int = 240, transparent_white: bool = False) -> None:
    """Small WebP for the app (alpha when the white background is removed)."""
    path.parent.mkdir(parents=True, exist_ok=True)
    im = Image.fromarray(img)
    if transparent_white:
        a = np.array(im.convert('RGB')).astype(int)
        alpha = np.where((a > 235).all(axis=2), 0, 255).astype(np.uint8)
        im = im.convert('RGBA')
        im.putalpha(Image.fromarray(alpha))
    im.thumbnail((max_side, max_side), Image.LANCZOS)
    im.save(path, 'WEBP', quality=82, method=6)


def darkness(img: np.ndarray) -> float:
    """Share of dark grey pixels: high for silhouettes."""
    g = cv2.cvtColor(img, cv2.COLOR_RGB2GRAY)
    sat = cv2.cvtColor(img, cv2.COLOR_RGB2HSV)[:, :, 1]
    return float(((g < 120) & (sat < 40)).mean())


def similarity(a: np.ndarray, b: np.ndarray, size: int = 48) -> float:
    """0..1, how alike two crops look (colour thumbnails)."""
    ra = cv2.resize(a, (size, size), interpolation=cv2.INTER_AREA).astype(float)
    rb = cv2.resize(b, (size, size), interpolation=cv2.INTER_AREA).astype(float)
    return 1 - float(np.abs(ra - rb).mean()) / 255


def shape_mask(img: np.ndarray, size: int = 64) -> np.ndarray:
    """Outline of the main picture in a cell, trimmed and scaled to a square."""
    border = np.concatenate([img[:3].reshape(-1, 3), img[-3:].reshape(-1, 3),
                             img[:, :3].reshape(-1, 3), img[:, -3:].reshape(-1, 3)])
    bg = np.median(border, axis=0)
    m = (np.abs(img.astype(int) - bg).max(axis=2) > 30).astype(np.uint8)
    m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8))
    # Fill holes so a coloured picture has the same solid shape as its shadow.
    cnts, _ = cv2.findContours(m, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    solid = np.zeros_like(m)
    if cnts:
        big = [c for c in cnts if cv2.contourArea(c) > 0.01 * m.size]
        cv2.drawContours(solid, big or cnts, -1, 1, thickness=-1)
    ys, xs = np.where(solid)
    if len(ys) == 0:
        return np.zeros((size, size), np.uint8)
    solid = solid[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    return cv2.resize(solid * 255, (size, size), interpolation=cv2.INTER_AREA) > 127


def iou(a: np.ndarray, b: np.ndarray) -> float:
    u = (a | b).sum()
    return float((a & b).sum() / u) if u else 0.0


def best_pairs(left: list[np.ndarray], right: list[np.ndarray]) -> tuple[list[int], list[float]]:
    """Greedy one-to-one matching of shape masks; returns right index per left item and its score."""
    scores = np.array([[iou(a, b) for b in right] for a in left])
    match = [-1] * len(left)
    best = [0.0] * len(left)
    s = scores.copy()
    for _ in range(min(len(left), len(right))):
        i, j = np.unravel_index(np.argmax(s), s.shape)
        match[i], best[i] = int(j), float(scores[i, j])
        s[i, :] = -1
        s[:, j] = -1
    return match, best


def frames(img: np.ndarray, min_area: float = 0.08, tol: int = 12) -> list[Box]:
    """Big framed panels (rounded boxes drawn on the page), in reading order."""
    gray = cv2.cvtColor(img, cv2.COLOR_RGB2GRAY)
    bg = np.median(np.concatenate([gray[:8].ravel(), gray[-8:].ravel()]))
    mask = (np.abs(gray.astype(int) - bg) > tol).astype(np.uint8)
    mask = cv2.morphologyEx(mask, cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8))
    cnts, _ = cv2.findContours(mask, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    h, w = gray.shape
    out = []
    for c in cnts:
        x, y, bw, bh = cv2.boundingRect(c)
        if bw * bh >= min_area * h * w and bw < w * 0.98:
            out.append(Box(x, y, x + bw, y + bh))
    return sort_rows(out)


def mode_color(img: np.ndarray) -> np.ndarray:
    q = (img // 8).reshape(-1, 3)
    vals, counts = np.unique(q, axis=0, return_counts=True)
    return vals[counts.argmax()] * 8 + 4


def parts(img: np.ndarray, min_area: float = 0.01, tol: int = 22, close: int = 5) -> list[Box]:
    """Pictures inside a panel whose background is its most common colour."""
    bg = mode_color(img)
    mask = (np.abs(img.astype(int) - bg).max(axis=2) > tol).astype(np.uint8)
    mask = cv2.morphologyEx(mask, cv2.MORPH_CLOSE, np.ones((close, close), np.uint8))
    n, _, stats, _ = cv2.connectedComponentsWithStats(mask)
    h, w = mask.shape
    out = []
    for i in range(1, n):
        x, y, bw, bh, area = stats[i]
        if area >= min_area * h * w and bw < w * 0.9 and bh < h * 0.9:
            out.append(Box(x, y, x + bw, y + bh))
    return sort_rows(out)


def rects(img: np.ndarray, min_w: float = 0.3, min_aspect: float = 3.0, dark: int = 120) -> list[Box]:
    """Long bordered strips (a printed rectangle), top to bottom."""
    gray = cv2.cvtColor(img, cv2.COLOR_RGB2GRAY)
    edges = (gray < dark).astype(np.uint8)
    cnts, _ = cv2.findContours(edges, cv2.RETR_LIST, cv2.CHAIN_APPROX_SIMPLE)
    h, w = gray.shape
    out = []
    for c in cnts:
        x, y, bw, bh = cv2.boundingRect(c)
        if bw >= w * min_w and bw / max(bh, 1) >= min_aspect and bh > 20:
            b = Box(x, y, x + bw, y + bh)
            if not any(abs(b.y0 - o.y0) < 10 and abs(b.x0 - o.x0) < 10 for o in out):
                out.append(b)
    return sorted(out, key=lambda b: b.y0)


def split_cells(strip: np.ndarray, n: int) -> list[np.ndarray]:
    w = strip.shape[1]
    return [strip[:, int(i * w / n):int((i + 1) * w / n)] for i in range(n)]


def period_of(cells: list[np.ndarray], same: float = 0.93) -> int | None:
    """Smallest repeat length p (1..4) such that cell i looks like cell i+p
    for every i, and the pattern is not trivially constant."""
    tr = [trim(c, pad=2) for c in cells]
    for p in (2, 3, 4):
        if len(tr) < p + 2:
            break
        if all(similarity(tr[i], tr[i + p]) >= same for i in range(len(tr) - p)):
            # the items inside one period must not all be the same
            if any(similarity(tr[0], tr[k]) < same for k in range(1, p)):
                return p
    return None


def items_in(strip: np.ndarray, expect: int | None = None) -> list[np.ndarray]:
    """Pictures in a strip, left to right (merging pieces of one picture)."""
    bg = mode_color(strip)
    mask = (np.abs(strip.astype(int) - bg).max(axis=2) > 30).astype(np.uint8)
    # Ignore the strip's own border.
    mask[:4, :] = mask[-4:, :] = 0
    mask[:, :4] = mask[:, -4:] = 0
    cols = mask.sum(axis=0) > 0
    runs = _runs(cols)
    h = strip.shape[0]
    # Merge runs separated by small gaps (parts of one picture).
    merged = []
    for a, b in runs:
        if merged and a - merged[-1][1] < h * 0.08:
            merged[-1] = (merged[-1][0], b)
        else:
            merged.append((a, b))
    merged = [(a, b) for a, b in merged if b - a > h * 0.15]
    out = [trim(strip[:, a:b], pad=2) for a, b in merged]
    if expect is not None and len(out) != expect:
        return []
    return out


def fg_similarity(a: np.ndarray, b: np.ndarray, size: int = 40) -> float:
    """0..1 like [similarity], but measured only where either picture has ink,
    so small pictures on white still differ by colour."""
    ra = cv2.resize(a, (size, size), interpolation=cv2.INTER_AREA).astype(float)
    rb = cv2.resize(b, (size, size), interpolation=cv2.INTER_AREA).astype(float)
    ink = (ra.min(axis=2) < 225) | (rb.min(axis=2) < 225)
    if ink.sum() < 10:
        return 1.0
    return 1 - float(np.abs(ra - rb).max(axis=2)[ink].mean()) / 255


def labels_of(items: list[np.ndarray], same: float = 0.8) -> list[int]:
    reps: list[np.ndarray] = []
    labels = []
    for it in items:
        scores = [fg_similarity(it, r) for r in reps]
        if scores and max(scores) >= same:
            labels.append(int(np.argmax(scores)))
        else:
            reps.append(it)
            labels.append(len(reps) - 1)
    return labels


def period_labels(labels: list[int]) -> int | None:
    for p in (2, 3, 4):
        if len(labels) >= p + 1 and all(labels[i] == labels[i + p] for i in range(len(labels) - p)) \
                and len(set(labels[:p])) > 1:
            return p
    return None
