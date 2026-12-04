"""Pattern rows ("what comes next") from worksheet strips."""
from __future__ import annotations

import numpy as np
from PIL import Image

from pdfcut import items_in, labels_of, period_labels, rects, render, crop


def strips_of(img: np.ndarray) -> list[np.ndarray]:
    return [crop(img, s.inset(2)) for s in rects(img) if 3.5 < s.w / s.h < 14]


def rows(img: np.ndarray):
    """(items, labels, period) for each pattern strip found on a page."""
    out = []
    for s in strips_of(img):
        it = items_in(s)
        if len(it) < 4:
            continue
        lab = labels_of(it)
        p = period_labels(lab)
        if p and len(set(lab)) >= 2:
            out.append((it, lab, p))
    return out


def compose(items: list[np.ndarray], h: int = 90, gap: int = 10) -> Image.Image:
    """Row of pictures (same height) followed by a dashed ? box."""
    ims = []
    for it in items:
        im = Image.fromarray(it)
        ims.append(im.resize((max(1, round(im.width * h / im.height)), h), Image.LANCZOS))
    box = h
    w = sum(i.width for i in ims) + gap * (len(ims) + 2) + box
    sheet = Image.new('RGB', (w, h + 2 * gap), 'white')
    x = gap
    for im in ims:
        sheet.paste(im.convert('RGB'), (x, gap))
        x += im.width + gap
    from PIL import ImageDraw, ImageFont
    d = ImageDraw.Draw(sheet)
    for k in range(0, box, 12):  # dashed square
        d.line([(x + k, gap), (x + min(k + 6, box), gap)], fill=(28, 176, 246), width=3)
        d.line([(x + k, gap + box), (x + min(k + 6, box), gap + box)], fill=(28, 176, 246), width=3)
        d.line([(x, gap + k), (x, gap + min(k + 6, box))], fill=(28, 176, 246), width=3)
        d.line([(x + box, gap + k), (x + box, gap + min(k + 6, box))], fill=(28, 176, 246), width=3)
    try:
        f = ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf', int(h * 0.6))
    except OSError:
        f = ImageFont.load_default()
    d.text((x + box / 2, gap + box / 2), '?', fill=(28, 176, 246), font=f, anchor='mm')
    return sheet
