"""Pictures for the Văn hóa Việt games that have no emoji, drawn here:
bánh chưng, đèn ông sao, mâm ngũ quả (fruits from the Noto library).

    .venv-tools/Scripts/python tool/own/van_hoa.py
writes data/content/images/own/van_hoa/*.webp
"""
from __future__ import annotations

import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).parent))
from library import CONTENT, code  # noqa: E402

OUT = CONTENT / 'images' / 'own' / 'van_hoa'
S = 4  # drawn 4x, scaled down for smooth edges


def canvas(w=240, h=240):
    im = Image.new('RGBA', (w * S, h * S), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def done(im: Image.Image, name: str, w=240, h=240) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    im = im.resize((w, h), Image.LANCZOS)
    im.save(OUT / f'{name}.webp', 'WEBP', quality=90, method=6)


def sc(pts):
    return [(x * S, y * S) for x, y in pts]


def banh_chung() -> None:
    im, d = canvas()
    # Leaf-green square cake with a lighter top and bamboo strings.
    d.rounded_rectangle(sc([(28, 40), (212, 224)]), 14 * S, fill=(46, 125, 50), outline=(27, 94, 32), width=5 * S)
    d.rounded_rectangle(sc([(38, 50), (202, 214)]), 10 * S, fill=(76, 160, 70))
    # Leaf veins.
    for k in range(5):
        y = 62 + k * 34
        d.line(sc([(46, y), (194, y + 6)]), fill=(56, 142, 60), width=3 * S)
    # Strings (lạt): two each way.
    for x in (95, 145):
        d.rectangle(sc([(x - 5, 36), (x + 5, 228)]), fill=(240, 222, 170), outline=(190, 160, 100), width=S)
    for y in (100, 158):
        d.rectangle(sc([(24, y - 5), (216, y + 5)]), fill=(240, 222, 170), outline=(190, 160, 100), width=S)
    # Bow on top.
    d.ellipse(sc([(102, 14), (128, 44)]), fill=(240, 222, 170), outline=(190, 160, 100), width=2 * S)
    d.ellipse(sc([(112, 14), (138, 44)]), fill=(240, 222, 170), outline=(190, 160, 100), width=2 * S)
    done(im, 'banh_chung')


def den_ong_sao() -> None:
    im, d = canvas()
    cx, cy, r = 120, 105, 92
    pts = []
    for i in range(10):
        rr = r if i % 2 == 0 else r * 0.45
        a = math.radians(-90 + 36 * i)
        pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
    # Stick.
    d.rounded_rectangle(sc([(114, 150), (126, 238)]), 5 * S, fill=(141, 98, 52), outline=(100, 66, 30), width=S)
    d.polygon(sc(pts), fill=(229, 57, 53), outline=(150, 20, 20), width=5 * S)
    inner = [(cx + (x - cx) * 0.55, cy + (y - cy) * 0.55) for x, y in pts]
    d.polygon(sc(inner), fill=(255, 202, 40))
    # Little tassels on the side points.
    for i in (2, 8):
        x, y = pts[i]
        d.line(sc([(x, y), (x, y + 26)]), fill=(255, 202, 40), width=4 * S)
        d.ellipse(sc([(x - 6, y + 24), (x + 6, y + 36)]), fill=(255, 202, 40))
    d.ellipse(sc([(cx - 10, cy - 10), (cx + 10, cy + 10)]), fill=(255, 245, 157))
    done(im, 'den_ong_sao')


def mam_ngu_qua() -> None:
    W, H = 320, 240
    im, d = canvas(W, H)
    # Tray (mâm) seen from the side.
    d.ellipse(sc([(20, 150), (300, 220)]), fill=(183, 28, 28), outline=(120, 10, 10), width=4 * S)
    d.ellipse(sc([(36, 150), (284, 200)]), fill=(211, 47, 47))
    d.rectangle(sc([(120, 205), (200, 232)]), fill=(150, 20, 20))
    # (emoji, centre x, bottom y, size): back row first.
    fruits = [('🍌', 115, 168, 105), ('🍍', 205, 162, 115),
              ('🍉', 78, 192, 88), ('🥭', 242, 190, 82), ('🍊', 160, 198, 84)]
    big = im
    for emoji, x, y, size in fruits:
        f = Image.open(CONTENT / 'images' / 'own' / 'hinh' / f'{code(emoji)}.webp').convert('RGBA')
        f.thumbnail((size * S, size * S), Image.LANCZOS)
        big.alpha_composite(f, (int(x * S - f.width / 2), int(y * S - f.height)))
    done(big, 'mam_ngu_qua', W, H)


if __name__ == '__main__':
    banh_chung()
    den_ong_sao()
    mam_ngu_qua()
    import build
    build.update_pubspec()
    print('->', OUT.relative_to(CONTENT.parents[1]))
