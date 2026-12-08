"""Câu hỏi Lớp 1 (6-7 tuổi) for levels 13 and 14, after the kinds of
exercises in data/Tailieu/MIỄN PHÍ TẢI 200+ CUỐN WORKBOOK... (number lines,
measuring, scales, 3D shapes, calendars, tallies, clocks, plant parts,
living things, weather, rooms, punctuation, story order, word search...).

The workbooks are in English and made to be printed, cut and coloured, so
their pages are not cut out: each kind of exercise is rebuilt here in
Vietnamese, with pictures drawn here or taken from tool/own/library.py (Noto emoji).

    .venv-tools/Scripts/python tool/lop1.py
writes data/content/packs/lop1_<code>.json and data/content/images/lop1/.
"""
from __future__ import annotations

import json
import math
import random
import shutil
import sys
from collections import defaultdict
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tool' / 'own'))
from games import load, unique_names  # noqa: E402

CONTENT = ROOT / 'data' / 'content'
OUT = CONTENT / 'images' / 'lop1'
PACKS = CONTENT / 'packs'
FONT = str(ROOT / 'assets' / 'fonts' / 'Nunito-ExtraBold.ttf')
WORKBOOKS = 'data/Tailieu/MIỄN PHÍ TẢI 200+ CUỐN WORKBOOK CHO TRẺ MẪU GIÁO LỚN VÀ TIỂU HỌC'

rnd = random.Random(13)
out: dict[str, list] = defaultdict(list)


def font(size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(FONT, size)


def save(im: Image.Image, name: str) -> str:
    path = OUT / name
    path.parent.mkdir(parents=True, exist_ok=True)
    im.convert('RGB').save(path, 'WEBP', quality=86)
    return path.relative_to(CONTENT).as_posix()


def add(code: str, q: dict, d: int, loai: str) -> None:
    q['do_kho'] = d
    q['loai'] = loai
    out[code].append(q)


def near(n: int, k: int = 4, lo: int = 0) -> tuple[list[str], int]:
    """k number options around n (answer index)."""
    opts = {n}
    while len(opts) < k:
        opts.add(max(lo, n + rnd.choice([-3, -2, -1, 1, 2, 3])))
    o = sorted(opts)
    return [str(x) for x in o], o.index(n)


def center_text(d: ImageDraw.ImageDraw, xy, text: str, size: int, fill=(60, 60, 60)) -> None:
    f = font(size)
    w = d.textlength(text, font=f)
    d.text((xy[0] - w / 2, xy[1] - size * 0.6), text, font=f, fill=fill)


PICS = {p.name: p for p in unique_names(load())}


def pic(name: str) -> Image.Image:
    im = PICS[name].img
    bg = Image.new('RGB', im.size, 'white')
    bg.paste(im, mask=im.split()[3])
    return bg


# =================================================================== L13 TOÁN
def number_line(a: int, b: int, top: int, sub: bool, name: str) -> str:
    W, H = 980, 230
    im = Image.new('RGB', (W, H), 'white')
    d = ImageDraw.Draw(im)
    x0, x1, y = 40, W - 40, 160
    step = (x1 - x0) / top
    d.line([x0 - 20, y, x1 + 20, y], fill=(70, 70, 70), width=4)
    for i in range(top + 1):
        x = x0 + i * step
        d.line([x, y - 12, x, y + 12], fill=(70, 70, 70), width=3)
        center_text(d, (x, y + 38), str(i), 26 if top <= 10 else 22)
    for k in range(b):
        s = a - k if sub else a + k
        e = s - 1 if sub else s + 1
        xa, xb = x0 + s * step, x0 + e * step
        l, r = min(xa, xb), max(xa, xb)
        d.arc([l, y - 70, r, y + 10], 180, 360, fill=(255, 120, 0), width=5)
    d.ellipse([x0 + a * step - 13, y - 13, x0 + a * step + 13, y + 13], fill=(28, 176, 246))
    return save(im, name)


def ruler(lengths: list[tuple[int, tuple]], name: str) -> str:
    """Pencils of [length] squares over a squared strip."""
    cell = 70
    W = 12 * cell + 40
    H = 60 + len(lengths) * 80 + cell
    im = Image.new('RGB', (W, H), 'white')
    d = ImageDraw.Draw(im)
    for j, (n, col) in enumerate(lengths):
        y = 30 + j * 80
        x0, x1 = 20, 20 + n * cell
        d.rectangle([x0, y, x1 - 40, y + 44], fill=col, outline=(60, 60, 60), width=3)
        d.rectangle([x0, y, x0 + 26, y + 44], fill=(255, 170, 190), outline=(60, 60, 60), width=3)
        d.polygon([(x1 - 40, y), (x1, y + 22), (x1 - 40, y + 44)], fill=(245, 215, 160), outline=(60, 60, 60))
        d.polygon([(x1 - 12, y + 16), (x1, y + 22), (x1 - 12, y + 28)], fill=(60, 60, 60))
        d.line([x1, y + 44, x1, H - cell - 10], fill=(200, 200, 200), width=2)
    yb = H - cell - 10
    for i in range(12):
        d.rectangle([20 + i * cell, yb, 20 + (i + 1) * cell, yb + cell], outline=(28, 176, 246), width=3)
    return save(im, name)


def balance(left: Image.Image, right: Image.Image, tilt: int, name: str) -> str:
    """tilt -1: left side down (heavier), 1: right side down, 0: level."""
    W, H = 640, 400
    im = Image.new('RGB', (W, H), 'white')
    d = ImageDraw.Draw(im)
    cx, cy = W // 2, 150
    d.polygon([(cx, cy), (cx - 60, H - 30), (cx + 60, H - 30)], fill=(150, 110, 70))
    dy = 50 * tilt
    lx, ly, rx, ry = cx - 220, cy - dy, cx + 220, cy + dy
    d.line([lx, ly, rx, ry], fill=(90, 70, 50), width=10)
    for x, y, p in ((lx, ly, left), (rx, ry, right)):
        d.line([x, y, x - 70, y + 90], fill=(120, 120, 120), width=3)
        d.line([x, y, x + 70, y + 90], fill=(120, 120, 120), width=3)
        d.chord([x - 90, y + 60, x + 90, y + 120], 0, 180, fill=(200, 200, 210), outline=(110, 110, 120), width=3)
        q = p.copy()
        q.thumbnail((120, 120))
        im.paste(q, (int(x - q.width / 2), int(y + 88 - q.height)))
    d.ellipse([cx - 12, cy - 12, cx + 12, cy + 12], fill=(90, 70, 50))
    return save(im, name)


SOLIDS = ['khối lập phương', 'khối hộp chữ nhật', 'khối cầu', 'khối trụ', 'khối nón']


def solid(kind: str, col=(255, 180, 60)) -> Image.Image:
    im = Image.new('RGB', (240, 240), 'white')
    d = ImageDraw.Draw(im)
    dark = tuple(int(c * 0.75) for c in col)
    light = tuple(min(255, int(c * 1.15) + 20) for c in col)
    ol = {'outline': (50, 50, 50), 'width': 4}
    if kind in ('khối lập phương', 'khối hộp chữ nhật'):
        w, h, dep = (110, 110, 45) if kind == 'khối lập phương' else (150, 80, 45)
        x, y = 120 - (w + dep) / 2, 120 - (h - dep) / 2
        d.polygon([(x, y), (x + dep, y - dep), (x + w + dep, y - dep), (x + w, y)], fill=light, **ol)
        d.polygon([(x + w, y), (x + w + dep, y - dep), (x + w + dep, y + h - dep), (x + w, y + h)], fill=dark, **ol)
        d.rectangle([x, y, x + w, y + h], fill=col, **ol)
    elif kind == 'khối cầu':
        d.ellipse([30, 30, 210, 210], fill=col, **ol)
        d.ellipse([70, 60, 120, 100], fill=light)
        d.arc([30, 95, 210, 145], 0, 180, fill=dark, width=3)
    elif kind == 'khối trụ':
        d.rectangle([60, 60, 180, 190], fill=col)
        d.ellipse([60, 165, 180, 215], fill=col, **ol)
        d.rectangle([62, 62, 178, 190], fill=col)
        d.line([60, 60 + 25, 60, 190], fill=(50, 50, 50), width=4)
        d.line([180, 60 + 25, 180, 190], fill=(50, 50, 50), width=4)
        d.ellipse([60, 35, 180, 85], fill=light, **ol)
    elif kind == 'khối nón':
        d.polygon([(120, 25), (50, 185), (190, 185)], fill=col, **ol)
        d.ellipse([50, 160, 190, 210], fill=dark, **ol)
        d.polygon([(120, 25), (52, 183), (188, 183)], fill=col)
        d.line([120, 25, 50, 185], fill=(50, 50, 50), width=4)
        d.line([120, 25, 190, 185], fill=(50, 50, 50), width=4)
    return im


WEEK = ['Thứ Hai', 'Thứ Ba', 'Thứ Tư', 'Thứ Năm', 'Thứ Sáu', 'Thứ Bảy', 'Chủ nhật']


def calendar(month: int, first: int, days: int, name: str, mark: int | None = None) -> str:
    cell = 74
    W, H = cell * 7 + 20, cell * 8 + 10
    im = Image.new('RGB', (W, H), 'white')
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([4, 4, W - 4, H - 4], 14, outline=(255, 75, 75), width=4)
    d.rectangle([4, 4, W - 4, 70], fill=(255, 75, 75))
    center_text(d, (W / 2, 42), f'THÁNG {month}', 34, fill='white')
    heads = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN']
    for i, h in enumerate(heads):
        center_text(d, (10 + i * cell + cell / 2, 100), h, 24, fill=(255, 75, 75) if h == 'CN' else (28, 140, 220))
    for day in range(1, days + 1):
        k = first + day - 1
        r, c = k // 7, k % 7
        x, y = 10 + c * cell, 125 + r * cell
        if day == mark:
            d.ellipse([x + 8, y + 4, x + cell - 8, y + cell - 12], outline=(255, 150, 0), width=5)
        center_text(d, (x + cell / 2, y + cell / 2 - 2), str(day), 28, fill=(255, 75, 75) if c == 6 else (60, 60, 60))
    return save(im, name)


def tally_image(rows: list[tuple[str, int]], name: str) -> str:
    W, H = 640, 30 + 100 * len(rows)
    im = Image.new('RGB', (W, H), 'white')
    d = ImageDraw.Draw(im)
    for j, (p, n) in enumerate(rows):
        y = 15 + j * 100
        d.rounded_rectangle([10, y, W - 10, y + 90], 12, outline=(200, 200, 200), width=2)
        q = pic(p)
        q.thumbnail((80, 80))
        im.paste(q, (20 + (80 - q.width) // 2, y + 5 + (80 - q.height) // 2))
        d.line([115, y, 115, y + 90], fill=(200, 200, 200), width=2)
        x = 140
        for g in range(0, n, 5):
            k = min(5, n - g)
            for i in range(min(k, 4)):
                d.line([x + i * 16, y + 18, x + i * 16, y + 72], fill=(60, 60, 60), width=5)
            if k == 5:
                d.line([x - 8, y + 62, x + 56, y + 28], fill=(255, 75, 75), width=5)
            x += 95
    return save(im, name)


def clock(h: int, m: int, name: str) -> str:
    im = Image.new('RGB', (300, 300), 'white')
    d = ImageDraw.Draw(im)
    c = 150
    d.ellipse([15, 15, 285, 285], fill=(255, 250, 235), outline=(28, 140, 220), width=10)
    for i in range(1, 13):
        a = math.radians(i * 30 - 90)
        center_text(d, (c + 105 * math.cos(a), c + 105 * math.sin(a) + 4), str(i), 26)
    for i in range(60):
        a = math.radians(i * 6 - 90)
        r0 = 122 if i % 5 else 116
        d.line([c + r0 * math.cos(a), c + r0 * math.sin(a), c + 128 * math.cos(a), c + 128 * math.sin(a)], fill=(120, 120, 120), width=2)
    ah = math.radians((h % 12 + m / 60) * 30 - 90)
    am = math.radians(m * 6 - 90)
    d.line([c, c, c + 62 * math.cos(ah), c + 62 * math.sin(ah)], fill=(255, 75, 75), width=10)
    d.line([c, c, c + 95 * math.cos(am), c + 95 * math.sin(am)], fill=(40, 40, 40), width=6)
    d.ellipse([c - 9, c - 9, c + 9, c + 9], fill=(40, 40, 40))
    return save(im, name)


def time_text(h: int, m: int) -> str:
    return f'{h} giờ' + (' rưỡi' if m == 30 else '')


WORD_ADD = [
    ('Lan có {a} quả táo, mẹ cho thêm {b} quả. Lan có tất cả bao nhiêu quả táo?', '+'),
    ('Trên cây có {a} con chim, {b} con nữa bay đến. Trên cây có bao nhiêu con chim?', '+'),
    ('Tổ 1 trồng {a} cây, tổ 2 trồng {b} cây. Cả hai tổ trồng bao nhiêu cây?', '+'),
    ('Có {a} bạn trai và {b} bạn gái. Có tất cả bao nhiêu bạn?', '+'),
    ('Nam có {a} viên bi, Nam cho bạn {b} viên. Nam còn lại bao nhiêu viên bi?', '-'),
    ('Đĩa có {a} cái bánh, bé ăn {b} cái. Đĩa còn bao nhiêu cái bánh?', '-'),
    ('Ao có {a} con vịt, {b} con lên bờ. Dưới ao còn bao nhiêu con vịt?', '-'),
    ('Lớp có {a} quyển truyện, cô cho mượn {b} quyển. Lớp còn bao nhiêu quyển truyện?', '-'),
]
WORD_DIFF = [
    ('Hoa có {a} bông hoa, Mai có {b} bông hoa. Hoa có nhiều hơn Mai mấy bông hoa?', 'nhiều'),
    ('Rổ cam có {a} quả, rổ quýt có {b} quả. Rổ quýt ít hơn rổ cam mấy quả?', 'ít'),
    ('Anh cao {a} gang tay, em cao {b} gang tay. Anh cao hơn em mấy gang tay?', 'nhiều'),
    ('Tổ 1 có {a} bạn, tổ 2 có {b} bạn. Tổ 2 ít hơn tổ 1 mấy bạn?', 'ít'),
]


def level13() -> None:
    # G01/G02 tia số.
    for k in range(120):
        sub = k % 2 == 1
        top = 10 if k % 4 < 2 else 20
        b = rnd.randint(1, 5 if top == 10 else 8)
        a = rnd.randint(b, top) if sub else rnd.randint(0, top - b)
        res = a - b if sub else a + b
        src = number_line(a, b, top, sub, f'tia_so/{k:03d}.webp')
        o, i = near(res)
        verb = 'lùi' if sub else 'nhảy tới'
        add('L13_G01' if not sub else 'L13_G02', {
            'type': 'choice', 'image': src,
            'prompt': f'Bạn ếch đứng ở số {a}, {verb} {b} bước. {a} {"-" if sub else "+"} {b} = ?',
            'options': o, 'answer': i, 'shuffle': False,
            'explain': f'{a} {"-" if sub else "+"} {b} = {res}'}, 2 if top == 10 else 3, 'tinh_toan')

    # G03 số còn thiếu trong phép tính.
    for k in range(150):
        top = 10 if k % 2 == 0 else 20
        a, b = rnd.randint(0, top // 2), rnd.randint(1, top // 2)
        s = a + b
        form = k % 4
        if form == 0:
            text, ans = f'? + {b} = {s}', a
        elif form == 1:
            text, ans = f'{a} + ? = {s}', b
        elif form == 2:
            text, ans = f'{s} - ? = {a}', b
        else:
            text, ans = f'? - {b} = {a}', s
        o, i = near(ans)
        add('L13_G03', {'type': 'choice', 'prompt': f'Số nào điền vào dấu ?   {text}', 'options': o, 'answer': i,
                        'shuffle': False, 'explain': text.replace('?', str(ans))}, 2 if top == 10 else 3, 'tinh_toan')

    # G04 tính nhẩm trong phạm vi 100 (không nhớ).
    for k in range(150):
        form = k % 4
        if form == 0:
            a, b = rnd.randint(1, 8) * 10, rnd.randint(1, 9)
            text, ans = f'{a} + {b}', a + b
        elif form == 1:
            t1, t2 = rnd.randint(1, 8), rnd.randint(1, 9)
            o1, o2 = rnd.randint(0, 9), 0
            a = t1 * 10 + o1
            b = rnd.randint(1, 9 - o1) if o1 < 9 else 0
            text, ans = f'{a} + {b}', a + b
        elif form == 2:
            a = rnd.randint(2, 9) * 10 + rnd.randint(1, 9)
            b = rnd.randint(1, a % 10)
            text, ans = f'{a} - {b}', a - b
        else:
            a, b = rnd.randint(2, 9) * 10, 0
            b = rnd.randint(1, a // 10 - 1) * 10
            text, ans = f'{a} - {b}', a - b
        o, i = near(ans)
        add('L13_G04', {'type': 'choice', 'prompt': f'Tính nhẩm: {text} = ?', 'options': o, 'answer': i,
                        'shuffle': False, 'explain': f'{text} = {ans}'}, 2 if form in (0, 3) else 3, 'tinh_toan')

    # G05 đo độ dài bằng ô vuông.
    cols = [(255, 200, 0), (28, 176, 246), (88, 204, 2), (206, 130, 255), (255, 75, 75)]
    names = {cols[0]: 'vàng', cols[1]: 'xanh dương', cols[2]: 'xanh lá', cols[3]: 'tím', cols[4]: 'đỏ'}
    for k in range(120):
        if k % 2 == 0:
            n = rnd.randint(2, 11)
            c = rnd.choice(cols)
            src = ruler([(n, c)], f'do/{k:03d}.webp')
            o, i = near(n, lo=1)
            add('L13_G05', {'type': 'choice', 'image': src, 'prompt': 'Bút chì dài bằng mấy ô vuông?', 'options': o,
                            'answer': i, 'shuffle': False, 'explain': f'Bút chì dài {n} ô vuông.'}, 2, 'so_sanh')
        else:
            cs = rnd.sample(cols, 3 if k % 4 == 1 else 2)
            ns = rnd.sample(range(3, 12), len(cs))
            src = ruler(list(zip(ns, cs)), f'do/{k:03d}.webp')
            longest = k % 3 != 0
            best = ns.index(max(ns) if longest else min(ns))
            add('L13_G05', {'type': 'choice', 'image': src,
                            'prompt': f'Bút chì màu nào {"dài nhất" if longest else "ngắn nhất"}?',
                            'options': [f'Màu {names[c]}' for c in cs], 'answer': best, 'grid': False,
                            'explain': f'Bút màu {names[cs[best]]} dài {ns[best]} ô.'}, 2 if len(cs) == 2 else 3, 'so_sanh')

    # G06 cân: nặng hơn, nhẹ hơn.
    heavy = ['con voi', 'hà mã', 'tê giác', 'con bò', 'con ngựa', 'con gấu', 'dưa hấu', 'quả bí ngô', 'khỉ đột', 'gấu bắc cực']
    light = ['con kiến', 'bọ rùa', 'con ong', 'con bướm', 'ốc sên', 'quả anh đào', 'kẹo mút', 'quả dâu tây', 'chuồn chuồn', 'chiếc lá']
    heavy = [x for x in heavy if x in PICS]
    light = [x for x in light if x in PICS]
    for k in range(80):
        h, l = rnd.choice(heavy), rnd.choice(light)
        left_heavy = rnd.random() < 0.5
        a, b = (h, l) if left_heavy else (l, h)
        src = balance(pic(a), pic(b), -1 if left_heavy else 1, f'can/{k:03d}.webp')
        ask_heavy = k % 2 == 0
        ans = h if ask_heavy else l
        add('L13_G06', {'type': 'choice', 'image': src, 'prompt': f'Nhìn cân, vật nào {"nặng" if ask_heavy else "nhẹ"} hơn?',
                        'options': [PICS[a].token, PICS[b].token], 'answer': [a, b].index(ans), 'shuffle': False,
                        'grid': True, 'explain': 'Bên nặng hơn thì đĩa cân bị kéo xuống thấp.'}, 2, 'so_sanh')
    # Two scales: which is heaviest (the pictures do not tell, only the scales do).
    toys = [x for x in ['gấu bông', 'búp bê', 'con quay', 'ô tô', 'tàu hỏa', 'con tàu', 'ấm trà', 'chậu cây'] if x in PICS]
    for k in range(60):
        a, b, c = rnd.sample(toys, 3)  # a > b > c
        s1 = balance(pic(a), pic(b), -1, f'can2/{k:03d}_1.webp')
        s2 = balance(pic(c), pic(b), 1, f'can2/{k:03d}_2.webp')
        both = Image.new('RGB', (1280, 400), 'white')
        both.paste(Image.open(CONTENT / s1), (0, 0))
        both.paste(Image.open(CONTENT / s2), (640, 0))
        ImageDraw.Draw(both).line([640, 20, 640, 380], fill=(220, 220, 220), width=3)
        src = save(both, f'can2/{k:03d}.webp')
        (OUT / f'can2/{k:03d}_1.webp').unlink()
        (OUT / f'can2/{k:03d}_2.webp').unlink()
        ask = k % 2 == 0
        opts = [a, b, c]
        add('L13_G06', {'type': 'choice', 'image': src, 'prompt': f'Nhìn 2 cái cân. Vật nào {"nặng nhất" if ask else "nhẹ nhất"}?',
                        'options': [PICS[x].token for x in opts], 'answer': 0 if ask else 2, 'grid': True,
                        'explain': f'{a} nặng hơn {b}, {b} nặng hơn {c}.'.capitalize()}, 3, 'so_sanh')

    # G07 khối hình 3D.
    colors = [(255, 180, 60), (28, 176, 246), (88, 204, 2), (255, 120, 190), (206, 130, 255)]
    solid_tok = {}
    for s in SOLIDS:
        for j, c in enumerate(colors):
            solid_tok[(s, j)] = 'img:' + save(solid(s, c), f'khoi/{SOLIDS.index(s)}_{j}.webp')
    for k in range(60):
        s = rnd.choice(SOLIDS)
        others = rnd.sample([x for x in SOLIDS if x != s], 3)
        add('L13_G07', {'type': 'choice', 'prompt': f'Chạm vào {s}', 'speech': f'Bé hãy chạm vào {s}',
                        'options': [solid_tok[(x, rnd.randrange(5))] for x in [s] + others], 'answer': 0, 'grid': True}, 2, 'mau_hinh')
        add('L13_G07', {'type': 'choice', 'prompt': 'Đây là khối gì?', 'image': solid_tok[(s, rnd.randrange(5))][4:],
                        'options': [s] + others[:2], 'answer': 0}, 2, 'mau_hinh')
    objects = {'khối cầu': ['⚽', '🏀', '🌍', '🍊', '🎱', '🔮'], 'khối lập phương': ['🎲', '🧊'],
               'khối trụ': ['🥫', '🔋', '🥁', '🕯️'], 'khối hộp chữ nhật': ['📦', '🧱', '📚'], 'khối nón': ['🍦', '🎉']}
    for k in range(60):
        s = rnd.choice(list(objects))
        right = rnd.choice(objects[s])
        wrong = [rnd.choice(objects[x]) for x in rnd.sample([x for x in objects if x != s], 2)]
        add('L13_G07', {'type': 'choice', 'prompt': f'Đồ vật nào có dạng {s}?', 'options': [right] + wrong, 'answer': 0,
                        'image': solid_tok[(s, rnd.randrange(5))][4:]}, 3, 'mau_hinh')
    faces = {'khối lập phương': 'hình vuông', 'khối hộp chữ nhật': 'hình chữ nhật', 'khối trụ': 'hình tròn'}
    for s, f in faces.items():
        for j in range(5):
            add('L13_G07', {'type': 'choice', 'prompt': f'Mặt đáy của {s} là hình gì?', 'image': solid_tok[(s, j)][4:],
                            'options': [f] + [x for x in ['hình vuông', 'hình chữ nhật', 'hình tròn', 'hình tam giác'] if x != f][:2],
                            'answer': 0}, 3, 'mau_hinh')

    # G08 lịch & ngày trong tuần.
    for k in range(60):
        i, n = rnd.randrange(7), rnd.randint(1, 2)
        form = k % 4
        if form == 0:
            q, a = f'Hôm nay là {WEEK[i]}. Ngày mai là thứ mấy?', WEEK[(i + 1) % 7]
        elif form == 1:
            q, a = f'Hôm nay là {WEEK[i]}. Hôm qua là thứ mấy?', WEEK[(i - 1) % 7]
        elif form == 2:
            q, a = f'Hôm nay là {WEEK[i]}. {n + 1} ngày nữa là thứ mấy?', WEEK[(i + n + 1) % 7]
        else:
            q, a = f'Ngày kia là {WEEK[i]}. Hôm nay là thứ mấy?', WEEK[(i - 2) % 7]
        o = [a] + rnd.sample([w for w in WEEK if w != a], 3)
        add('L13_G08', {'type': 'choice', 'prompt': q, 'options': o, 'answer': 0, 'grid': True}, 2 if form < 2 else 3, 'thoi_gian')
    facts = [('Một tuần có mấy ngày?', '7', ['5', '6', '10']), ('Một năm có mấy tháng?', '12', ['10', '7', '30']),
             ('Ngày cuối tuần là những ngày nào?', 'Thứ Bảy, Chủ nhật', ['Thứ Hai, Thứ Ba', 'Thứ Tư, Thứ Năm']),
             ('Tháng nào đến ngay sau tháng 1?', 'Tháng 2', ['Tháng 3', 'Tháng 12']),
             ('Tháng cuối cùng của năm là tháng mấy?', 'Tháng 12', ['Tháng 10', 'Tháng 1']),
             ('Tết Nguyên đán thường vào mùa nào?', 'Mùa xuân', ['Mùa hè', 'Mùa thu']),
             ('Ngày Quốc tế Thiếu nhi là ngày nào?', '1 tháng 6', ['1 tháng 1', '20 tháng 11'])]
    for q, a, w in facts:
        add('L13_G08', {'type': 'choice', 'prompt': q, 'options': [a] + w, 'answer': 0}, 2, 'thoi_gian')
    for k in range(70):
        month = rnd.randint(1, 12)
        days = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][month - 1]
        first = rnd.randrange(7)
        form = k % 3
        if form == 0:
            day = rnd.randint(1, days)
            src = calendar(month, first, days, f'lich/{k:03d}.webp', mark=day)
            a = WEEK[(first + day - 1) % 7]
            q = f'Nhìn tờ lịch tháng {month}. Ngày {day} (được khoanh) là thứ mấy?'
            o = [a] + rnd.sample([w for w in WEEK if w != a], 3)
            add('L13_G08', {'type': 'choice', 'image': src, 'prompt': q, 'options': o, 'answer': 0, 'grid': True}, 3, 'thoi_gian')
        elif form == 1:
            src = calendar(month, first, days, f'lich/{k:03d}.webp')
            w = rnd.randrange(7)
            n = sum(1 for dd in range(1, days + 1) if (first + dd - 1) % 7 == w)
            o, i = near(n, 3, lo=3)
            add('L13_G08', {'type': 'choice', 'image': src, 'prompt': f'Tháng {month} này có mấy ngày {WEEK[w]}?',
                            'options': o, 'answer': i, 'shuffle': False}, 3, 'thoi_gian')
        else:
            src = calendar(month, first, days, f'lich/{k:03d}.webp')
            w = rnd.randrange(7)
            day = next(dd for dd in range(1, 8) if (first + dd - 1) % 7 == w)
            o, i = near(day, 4, lo=1)
            add('L13_G08', {'type': 'choice', 'image': src, 'prompt': f'{WEEK[w]} đầu tiên của tháng {month} là ngày mấy?',
                            'options': o, 'answer': i, 'shuffle': False}, 3, 'thoi_gian')

    # G09 kiểm đếm.
    fruits = [x for x in ['quả táo', 'quả chuối', 'quả cam', 'chùm nho', 'dưa hấu', 'quả dâu tây', 'quả lê', 'quả dứa'] if x in PICS]
    for k in range(100):
        kinds = rnd.sample(fruits, 3)
        ns = rnd.sample(range(2, 13), 3)
        src = tally_image(list(zip(kinds, ns)), f'kiem_dem/{k:03d}.webp')
        form = k % 3
        if form == 0:
            j = rnd.randrange(3)
            o, i = near(ns[j], lo=1)
            add('L13_G09', {'type': 'choice', 'image': src, 'prompt': f'Bảng kiểm đếm số bạn thích từng loại quả. Có mấy bạn thích {kinds[j]}?',
                            'options': o, 'answer': i, 'shuffle': False,
                            'explain': 'Mỗi bó 5 vạch (có vạch chéo) là 5 bạn.'}, 2, 'dem')
        elif form == 1:
            most = k % 2 == 0
            j = ns.index(max(ns) if most else min(ns))
            add('L13_G09', {'type': 'choice', 'image': src, 'prompt': f'Quả nào được {"nhiều" if most else "ít"} bạn thích nhất?',
                            'options': [PICS[x].token for x in kinds], 'answer': j, 'grid': True}, 2, 'dem')
        else:
            j1, j2 = sorted(range(3), key=lambda j: -ns[j])[:2]
            diff = ns[j1] - ns[j2]
            o, i = near(diff, lo=1)
            add('L13_G09', {'type': 'choice', 'image': src,
                            'prompt': f'Số bạn thích {kinds[j1]} nhiều hơn số bạn thích {kinds[j2]} là mấy bạn?',
                            'options': o, 'answer': i, 'shuffle': False, 'explain': f'{ns[j1]} - {ns[j2]} = {diff}'}, 3, 'dem')

    # G10 toán có lời văn.
    for k in range(160):
        if k % 2 == 0:
            t, op = rnd.choice(WORD_ADD)
            top = 10 if k % 4 == 0 else 20
            if op == '+':
                a, b = rnd.randint(1, top - 1), 0
                b = rnd.randint(1, top - a)
                ans = a + b
            else:
                a = rnd.randint(3, top)
                b = rnd.randint(1, a - 1)
                ans = a - b
            o, i = near(ans)
            add('L13_G10', {'type': 'choice', 'prompt': t.format(a=a, b=b), 'options': o, 'answer': i, 'shuffle': False,
                            'explain': f'{a} {op} {b} = {ans}'}, 2 if top == 10 else 3, 'tinh_toan')
        else:
            t, _ = rnd.choice(WORD_DIFF)
            a = rnd.randint(4, 19)
            b = rnd.randint(1, a - 1)
            o, i = near(a - b, lo=1)
            add('L13_G10', {'type': 'choice', 'prompt': t.format(a=a, b=b), 'options': o, 'answer': i, 'shuffle': False,
                            'explain': f'{a} - {b} = {a - b}'}, 3, 'tinh_toan')

    # G11 đồng hồ: giờ đúng, giờ rưỡi, sau mấy giờ.
    for k in range(120):
        h, m = rnd.randint(1, 12), rnd.choice([0, 30])
        src = clock(h, m, f'dong_ho/{k:03d}.webp')
        if k % 3 < 2:
            a = time_text(h, m)
            wrong = {time_text(h, 30 - m), time_text(h % 12 + 1, m), time_text((h + 2) % 12 + 1, m), time_text(h % 12 + 1, 30 - m)}
            wrong.discard(a)
            add('L13_G11', {'type': 'choice', 'image': src, 'prompt': 'Đồng hồ chỉ mấy giờ?',
                            'options': [a] + rnd.sample(sorted(wrong), 3), 'answer': 0,
                            'explain': 'Kim ngắn (đỏ) chỉ giờ, kim dài chỉ phút. Kim dài chỉ số 6 là rưỡi.'}, 2 if m == 0 else 3, 'thoi_gian')
        else:
            n = rnd.randint(1, 3)
            h2 = (h + n - 1) % 12 + 1
            a = time_text(h2, m)
            wrong = sorted({time_text((h2 + x - 1) % 12 + 1, m) for x in (-1, 1, 2)} - {a})
            add('L13_G11', {'type': 'choice', 'image': src, 'prompt': f'Bây giờ là {time_text(h, m)}. {n} giờ nữa là mấy giờ?',
                            'options': [a] + wrong[:3], 'answer': 0}, 3, 'thoi_gian')
    days = [('Bé thức dậy, đánh răng, rửa mặt', 'buổi sáng'), ('Cả nhà ăn cơm trưa', 'buổi trưa'),
            ('Bé đi ngủ', 'buổi tối'), ('Mặt trời mọc', 'buổi sáng'), ('Mặt trời lặn', 'buổi chiều'),
            ('Bé ngắm trăng sao', 'buổi tối'), ('Bố mẹ đón bé tan học về', 'buổi chiều'), ('Bé ăn sáng rồi đi học', 'buổi sáng')]
    for t, a in days:
        add('L13_G11', {'type': 'choice', 'prompt': f'{t} vào buổi nào?',
                        'options': [a] + rnd.sample([x for x in ['buổi sáng', 'buổi trưa', 'buổi chiều', 'buổi tối'] if x != a], 2),
                        'answer': 0}, 2, 'thoi_gian')


# =================================================================== L14 TIẾNG VIỆT, TỰ NHIÊN - XÃ HỘI
COVER = {
    'lông vũ': ['chim cánh cụt', 'chim công', 'chim hải âu', 'con chim', 'con cú', 'con gà', 'con vịt', 'cú tuyết', 'gà trống',
                'gà tây', 'kền kền', 'vẹt', 'đại bàng'],
    'lông mao': ['con cáo', 'con chuột', 'con cừu', 'con gấu', 'con hổ', 'con khỉ', 'con mèo', 'con ngựa', 'con sóc', 'con sói',
                 'con thỏ', 'gấu bắc cực', 'gấu koala', 'gấu trúc', 'sư tử', 'tuần lộc', 'sóc chuột', 'cáo tuyết', 'bò xạ hương'],
    'vảy': ['con cá', 'cá sấu', 'con rắn', 'kỳ nhông', 'tắc kè hoa'],
}
HOME = {
    'Vật nuôi': ['con bò', 'con gà', 'con lợn', 'con cừu', 'con dê', 'con ngựa', 'con vịt', 'con mèo', 'gà trống', 'gà tây', 'con thỏ'],
    'Động vật hoang dã': ['con hổ', 'sư tử', 'con voi', 'hươu cao cổ', 'tê giác', 'con sói', 'con cáo', 'gấu trúc', 'khỉ đột', 'đại bàng', 'cá sấu'],
    'Sống dưới nước': ['con cá', 'cá heo', 'cá voi', 'bạch tuộc', 'con cua', 'hải cẩu'],
}
LEGS = {2: COVER['lông vũ'], 4: ['con bò', 'con mèo', 'con ngựa', 'con hổ', 'sư tử', 'con voi', 'con lợn', 'con cừu', 'con dê', 'hươu cao cổ'],
        6: ['bọ cánh cứng', 'bọ rùa', 'chuồn chuồn', 'châu chấu', 'con bướm', 'con kiến', 'con ong'], 0: ['con cá', 'con rắn', 'cá heo', 'cá voi']}
LIVING = [n for n in PICS if PICS[n].group == 'dong_vat'] + ['bông hoa', 'cây', 'cây nấm', 'mầm cây']
NONLIVING = [n for n in PICS if PICS[n].group in ('do_vat', 'quan_ao') and n != 'chậu cây']
WEATHER = {
    'lạnh': ('❄️', 'Trời rét', ['áo khoác', 'áo len', 'áo phao', 'mũ len', 'mũ lông', 'găng tay', 'khăn quàng', 'chụp tai']),
    'nóng': ('☀️', 'Trời nắng nóng', ['áo phông', 'quần đùi', 'váy']),
    'mưa': ('🌧️', 'Trời mưa', ['áo mưa', 'đôi ủng', 'cái ô']),
}
SEASONS = [
    ('Mùa nào trời nóng nực, có nhiều ve kêu, học sinh được nghỉ hè?', 'Mùa hè'),
    ('Mùa nào trời lạnh, mọi người mặc áo ấm?', 'Mùa đông'),
    ('Mùa nào cây cối đâm chồi nảy lộc, có Tết Nguyên đán?', 'Mùa xuân'),
    ('Mùa nào lá vàng rơi, trời mát mẻ, có Tết Trung thu?', 'Mùa thu'),
    ('Mùa nào bé hay đi tắm biển?', 'Mùa hè'),
    ('Mùa nào hoa đào, hoa mai nở?', 'Mùa xuân'),
]
WEATHER_Q = [
    ('Trời có nhiều mây đen, sấm chớp. Sắp có gì?', 'Trời mưa', ['Trời nắng', 'Có tuyết']),
    ('Khi trời mưa, bé cần mang gì khi ra ngoài?', 'Áo mưa, ô', ['Kính râm', 'Quạt']),
    ('Khi trời nắng to, bé nên làm gì?', 'Đội mũ, uống nhiều nước', ['Mặc áo len', 'Đi chân đất ngoài nắng']),
    ('Cầu vồng thường xuất hiện khi nào?', 'Sau cơn mưa có nắng', ['Ban đêm', 'Khi trời có tuyết']),
    ('Khi có sấm sét, bé nên làm gì?', 'Vào trong nhà', ['Đứng dưới gốc cây to', 'Chơi ngoài sân']),
]
ROOMS = {
    'Phòng ngủ': ['🛏️', '🧸', '🛌', '⏰'],
    'Phòng tắm': ['🛁', '🚿', '🪥', '🧼', '🚽', '🧴'],
    'Nhà bếp': ['🍳', '🥄', '🔪', '🍽️', '🥣', '🫖'],
    'Phòng khách': ['🛋️', '📺', '🪴', '🖼️'],
}
PLANT_Q = [
    ('Bộ phận nào của cây hút nước và chất dinh dưỡng từ đất?', 'Rễ', ['Lá', 'Hoa']),
    ('Bộ phận nào giữ cho cây đứng thẳng và đưa nước lên lá?', 'Thân', ['Rễ', 'Quả']),
    ('Bộ phận nào của cây có hạt ở bên trong?', 'Quả', ['Thân', 'Rễ']),
    ('Bộ phận nào của cây thường có màu xanh, giúp cây hít thở và đón ánh nắng?', 'Lá', ['Rễ', 'Hạt']),
    ('Cây cần gì để sống và lớn lên?', 'Nước, ánh sáng, không khí, đất', ['Chỉ cần bóng tối', 'Kẹo và bánh']),
    ('Gieo hạt xuống đất, tưới nước. Hạt sẽ nảy mầm thành gì?', 'Cây con', ['Hòn đá', 'Con sâu']),
    ('Củ cà rốt mà ta ăn là bộ phận nào của cây?', 'Rễ', ['Lá', 'Hoa']),
    ('Rau cải mà ta ăn chủ yếu là bộ phận nào?', 'Lá', ['Rễ', 'Hạt']),
]
RHYME = [  # (emoji, word, onset, rest)
    ('🐟', 'cá', 'c', 'á'), ('🐄', 'bò', 'b', 'ò'), ('🍎', 'táo', 't', 'áo'), ('🏠', 'nhà', 'nh', 'à'), ('🐔', 'gà', 'g', 'à'),
    ('🌙', 'trăng', 'tr', 'ăng'), ('⭐', 'sao', 's', 'ao'), ('🐱', 'mèo', 'm', 'èo'), ('🐶', 'chó', 'ch', 'ó'),
    ('🐷', 'lợn', 'l', 'ợn'), ('🦆', 'vịt', 'v', 'ịt'), ('🍌', 'chuối', 'ch', 'uối'), ('🌸', 'hoa', 'h', 'oa'),
    ('🚗', 'xe', 'x', 'e'), ('🐝', 'ong', '', 'ong'), ('🐸', 'ếch', '', 'ếch'), ('🦀', 'cua', 'c', 'ua'),
    ('🐍', 'rắn', 'r', 'ắn'), ('🐘', 'voi', 'v', 'oi'), ('🐯', 'hổ', 'h', 'ổ'), ('🍉', 'dưa', 'd', 'ưa'),
    ('🌳', 'cây', 'c', 'ây'), ('☀️', 'nắng', 'n', 'ắng'), ('🌧️', 'mưa', 'm', 'ưa'), ('🥚', 'trứng', 'tr', 'ứng'),
    ('🍚', 'cơm', 'c', 'ơm'), ('🐭', 'chuột', 'ch', 'uột'), ('🎈', 'bóng', 'b', 'óng'), ('📖', 'sách', 's', 'ách'),
    ('✏️', 'bút', 'b', 'út'), ('👓', 'kính', 'k', 'ính'), ('🦋', 'bướm', 'b', 'ướm'), ('🌽', 'ngô', 'ng', 'ô'),
    ('🍇', 'nho', 'nh', 'o'), ('🧦', 'tất', 't', 'ất'), ('👕', 'áo', '', 'áo'), ('🐦', 'chim', 'ch', 'im'),
    ('🍵', 'trà', 'tr', 'à'), ('🚢', 'tàu', 't', 'àu'), ('🎂', 'bánh', 'b', 'ánh'), ('🌊', 'sóng', 's', 'óng'),
    ('🐢', 'rùa', 'r', 'ùa'), ('🍊', 'cam', 'c', 'am'), ('🥕', 'củ', 'c', 'ủ'), ('🔔', 'chuông', 'ch', 'uông'),
]
PUNCT = [
    ('Hôm nay trời rất đẹp', '.'), ('Bé đi học lúc bảy giờ', '.'), ('Mẹ em là cô giáo', '.'), ('Con mèo nằm ngủ trên ghế', '.'),
    ('Bố đọc báo trong phòng khách', '.'), ('Em thích ăn táo', '.'), ('Chú chim hót trên cành cây', '.'),
    ('Bạn tên là gì', '?'), ('Hôm nay là thứ mấy', '?'), ('Cái bút này của ai', '?'), ('Bạn có thích vẽ không', '?'),
    ('Nhà bạn ở đâu', '?'), ('Vì sao trời mưa', '?'), ('Bạn mấy tuổi rồi', '?'),
    ('Ôi, bông hoa đẹp quá', '!'), ('A, mẹ về rồi', '!'), ('Chúc mừng sinh nhật bạn', '!'), ('Cẩn thận, kẻo ngã', '!'),
    ('Hoan hô đội bạn', '!'), ('Chà, chiếc bánh ngon quá', '!'),
]
STORIES = [
    ['Bé gieo hạt xuống đất', 'Bé tưới nước cho hạt', 'Hạt nảy mầm thành cây con', 'Cây lớn lên và ra hoa'],
    ['Bé thức dậy', 'Bé đánh răng, rửa mặt', 'Bé ăn sáng', 'Bé đi học'],
    ['Mẹ mua bột và trứng', 'Mẹ trộn bột', 'Mẹ nướng bánh', 'Cả nhà cùng ăn bánh'],
    ['Con gà mái đẻ trứng', 'Gà mẹ ấp trứng', 'Trứng nở ra gà con', 'Gà con lớn lên'],
    ['Con sâu ăn lá', 'Sâu làm tổ kén', 'Kén nứt ra', 'Bướm bay ra khỏi kén'],
    ['Trời nhiều mây đen', 'Mưa rơi xuống', 'Mưa tạnh', 'Cầu vồng hiện ra'],
    ['Bé cởi quần áo bẩn', 'Bé tắm cho sạch', 'Bé lau khô người', 'Bé mặc quần áo sạch'],
    ['Thỏ và Rùa thi chạy', 'Thỏ chạy nhanh rồi nằm ngủ', 'Rùa cứ chậm rãi bò', 'Rùa về đích trước'],
    ['Bé rửa tay', 'Bé ngồi vào bàn ăn', 'Bé ăn cơm', 'Bé cất bát vào bồn rửa'],
    ['Bé lấy giấy và bút màu', 'Bé vẽ một ngôi nhà', 'Bé tô màu bức tranh', 'Bé tặng tranh cho mẹ'],
    ['Bé đánh răng', 'Mẹ đọc truyện cho bé', 'Bé tắt đèn', 'Bé ngủ ngon'],
    ['Quả bóng bay lên cây', 'Bé gọi bố', 'Bố bắc thang lấy bóng', 'Bé cảm ơn bố'],
]
WORDS = ['MÈO', 'CHÓ', 'GÀ', 'CÁ', 'BÒ', 'HOA', 'NHÀ', 'SAO', 'TÁO', 'CAM', 'XE', 'MƯA', 'NẮNG', 'CÂY', 'LÁ', 'ONG',
         'VOI', 'HỔ', 'THỎ', 'VỊT', 'MẸ', 'BỐ', 'BÉ', 'TRĂNG', 'BÚT', 'SÁCH', 'BÓNG', 'ÁO', 'NGÔ', 'CUA']
LETTERS = list('ABCDEGHIKLMNOPQRSTUVXYĂÂĐÊÔƠƯ')
FEEL = [
    ('Bé được tặng quà sinh nhật. Bé cảm thấy thế nào?', '😄', 'vui'),
    ('Bé làm vỡ món đồ chơi yêu thích. Bé cảm thấy thế nào?', '😢', 'buồn'),
    ('Bạn giật đồ chơi của bé. Bé cảm thấy thế nào?', '😠', 'tức giận'),
    ('Trời tối, có tiếng sấm to. Bé cảm thấy thế nào?', '😨', 'sợ hãi'),
    ('Bé mở hộp và thấy một chú mèo con. Bé cảm thấy thế nào?', '😲', 'ngạc nhiên'),
    ('Bé được cô khen trước lớp. Bé cảm thấy thế nào?', '😄', 'vui'),
    ('Bạn thân chuyển trường đi xa. Bé cảm thấy thế nào?', '😢', 'buồn'),
    ('Bé chơi cả ngày, đến tối mắt díp lại. Bé cảm thấy thế nào?', '😴', 'buồn ngủ'),
    ('Bé lạc mẹ trong siêu thị. Bé cảm thấy thế nào?', '😨', 'sợ hãi'),
    ('Em bé xé vở của bé. Bé cảm thấy thế nào?', '😠', 'tức giận'),
    ('Bố về nhà sớm và dẫn cả nhà đi chơi. Bé cảm thấy thế nào?', '😄', 'vui'),
    ('Bé thấy cầu vồng rất to trên trời. Bé cảm thấy thế nào?', '😲', 'ngạc nhiên'),
]
FEEL_KIND = [
    ('Bạn bị ngã và khóc. Bé nên làm gì?', 'Đỡ bạn dậy, hỏi han bạn', ['Cười bạn', 'Bỏ đi chỗ khác']),
    ('Bé lỡ va vào bạn. Bé nên nói gì?', 'Tớ xin lỗi bạn', ['Tại bạn đấy', 'Không nói gì']),
    ('Bạn cho bé mượn bút. Bé nên nói gì?', 'Tớ cảm ơn bạn', ['Đưa đây', 'Không nói gì']),
    ('Khi tức giận, bé nên làm gì?', 'Hít thở sâu và nói với người lớn', ['Ném đồ đạc', 'Đánh bạn']),
]


def plant(part: str) -> Image.Image:
    im = Image.new('RGB', (320, 380), (235, 248, 255))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 260, 320, 380], fill=(150, 105, 65))
    for dx in (-50, -25, 0, 25, 50):
        d.line([160, 262, 160 + dx * 1.4, 345 + abs(dx) * 0.3], fill=(240, 225, 190), width=5)
    d.line([160, 262, 160, 95], fill=(70, 150, 50), width=14)
    for y, s in ((130, -1), (190, 1)):
        d.ellipse([160 + (10 if s > 0 else -80), y - 18, 160 + (80 if s > 0 else -10), y + 18], fill=(80, 190, 60), outline=(40, 120, 30), width=3)
    for i in range(6):
        a = math.radians(i * 60)
        d.ellipse([160 + 30 * math.cos(a) - 22, 70 + 30 * math.sin(a) - 22, 160 + 30 * math.cos(a) + 22, 70 + 30 * math.sin(a) + 22],
                  fill=(255, 130, 190), outline=(200, 70, 140), width=2)
    d.ellipse([145, 55, 175, 85], fill=(255, 210, 0))
    d.line([160, 205, 124, 210], fill=(70, 150, 50), width=5)
    d.ellipse([92, 198, 128, 234], fill=(240, 60, 60), outline=(150, 30, 30), width=2)
    spots = {'Rễ': (160, 310, 70), 'Thân': (160, 236, 22), 'Lá': (205, 190, 45), 'Hoa': (160, 70, 58), 'Quả': (110, 216, 30)}
    x, y, r = spots[part]
    d.ellipse([x - r, y - r, x + r, y + r], outline=(255, 120, 0), width=6)
    return im


def level14() -> None:
    tok = lambda n: PICS[n].token  # noqa: E731
    # G01 vật sống / không sống.
    living = [n for n in LIVING if n in PICS]
    for k in range(120):
        n = 2 if k % 2 == 0 else 3
        if k % 3 == 2:
            l = rnd.sample(living, 3)
            nl = rnd.choice(NONLIVING)
            ask_nl = k % 2 == 0
            opts = [nl] + l if ask_nl else [rnd.choice(living)] + rnd.sample(NONLIVING, 3)
            add('L14_G01', {'type': 'choice', 'prompt': 'Hình nào là vật không sống?' if ask_nl else 'Hình nào là vật sống?',
                            'options': [tok(x) for x in opts], 'answer': 0, 'grid': True,
                            'explain': 'Vật sống thì ăn, uống, lớn lên và sinh sản. Đồ vật thì không.'}, 2, 'tu_nhien')
        else:
            add('L14_G01', {'type': 'sort', 'prompt': 'Xếp hình vào nhóm vật sống hoặc vật không sống',
                            'groups': ['Vật sống', 'Vật không sống'],
                            'items': [[tok(x) for x in rnd.sample(living, n)], [tok(x) for x in rnd.sample(NONLIVING, n)]]},
                n, 'tu_nhien')
    needs = [('Vật sống cần gì để sống?', 'Thức ăn, nước, không khí', ['Đồ chơi', 'Tivi']),
             ('Điều gì chỉ vật sống mới làm được?', 'Lớn lên', ['Bị vỡ', 'Bị bẩn']),
             ('Hòn đá có lớn lên được không?', 'Không', ['Có'])]
    for q, a, w in needs:
        add('L14_G01', {'type': 'choice', 'prompt': q, 'options': [a] + w, 'answer': 0}, 2, 'tu_nhien')

    # G02 con vật: lông, chân.
    for k in range(120):
        form = k % 3
        if form == 0:
            c = rnd.choice(list(COVER))
            a = rnd.choice([x for x in COVER[c] if x in PICS])
            add('L14_G02', {'type': 'choice', 'prompt': f'Cơ thể {a} được bao phủ bởi gì?', 'image': PICS[a].path,
                            'options': list(COVER), 'answer': list(COVER).index(c), 'shuffle': False}, 2, 'tu_nhien')
        elif form == 1:
            c = rnd.choice(list(COVER))
            right = rnd.choice([x for x in COVER[c] if x in PICS])
            wrong = [rnd.choice([x for x in COVER[o] if x in PICS]) for o in COVER if o != c]
            add('L14_G02', {'type': 'choice', 'prompt': f'Con vật nào có {c}?', 'options': [tok(x) for x in [right] + wrong],
                            'answer': 0, 'grid': True}, 2, 'tu_nhien')
        else:
            legs = rnd.choice(list(LEGS))
            a = rnd.choice([x for x in LEGS[legs] if x in PICS])
            o = ['0', '2', '4', '6']
            add('L14_G02', {'type': 'choice', 'prompt': f'{a.capitalize()} có mấy chân?', 'image': PICS[a].path,
                            'options': o, 'answer': o.index(str(legs)), 'shuffle': False,
                            'explain': 'Chim có 2 chân, côn trùng có 6 chân, cá và rắn không có chân.'}, 3, 'tu_nhien')

    # G03 vật nuôi, hoang dã, dưới nước.
    homes = {k: [x for x in v if x in PICS] for k, v in HOME.items()}
    for k in range(100):
        g1, g2 = rnd.sample(list(homes), 2)
        n = 2 if k % 2 == 0 else 3
        add('L14_G03', {'type': 'sort', 'prompt': 'Xếp con vật vào đúng nhóm', 'groups': [g1, g2],
                        'items': [[tok(x) for x in rnd.sample(homes[g1], n)], [tok(x) for x in rnd.sample(homes[g2], n)]]},
            n, 'tu_nhien')
    for k in range(40):
        g = rnd.choice(list(homes))
        right = rnd.choice(homes[g])
        wrong = [rnd.choice(homes[o]) for o in homes if o != g]
        label = {'Vật nuôi': 'là vật nuôi trong nhà', 'Động vật hoang dã': 'sống hoang dã trong rừng',
                 'Sống dưới nước': 'sống dưới nước'}[g]
        add('L14_G03', {'type': 'choice', 'prompt': f'Con vật nào {label}?', 'options': [tok(x) for x in [right] + wrong],
                        'answer': 0, 'grid': True}, 2, 'tu_nhien')

    # G04 bộ phận của cây.
    parts = ['Rễ', 'Thân', 'Lá', 'Hoa', 'Quả']
    srcs = {p: save(plant(p), f'cay/{parts.index(p)}.webp') for p in parts}
    for k in range(50):
        p = parts[k % 5]
        add('L14_G04', {'type': 'choice', 'prompt': 'Bộ phận được khoanh tròn là gì?', 'image': srcs[p],
                        'options': [p] + rnd.sample([x for x in parts if x != p], 2), 'answer': 0}, 2, 'tu_nhien')
    for q, a, w in PLANT_Q:
        add('L14_G04', {'type': 'choice', 'prompt': q, 'options': [a] + w, 'answer': 0}, 3, 'tu_nhien')

    # G05 thời tiết, mùa.
    for k in range(80):
        w = rnd.choice(list(WEATHER))
        icon, text, wear = WEATHER[w]
        right = rnd.choice([x for x in wear if x in PICS])
        wrong = [rnd.choice([x for x in WEATHER[o][2] if x in PICS]) for o in WEATHER if o != w]
        add('L14_G05', {'type': 'choice', 'prompt': f'{icon} {text}. Bé nên mặc hoặc mang gì?',
                        'options': [tok(x) for x in [right] + wrong], 'answer': 0, 'grid': True}, 2, 'tu_nhien')
    for q, a in SEASONS:
        add('L14_G05', {'type': 'choice', 'prompt': q,
                        'options': [a] + rnd.sample([x for x in ['Mùa xuân', 'Mùa hè', 'Mùa thu', 'Mùa đông'] if x != a], 3),
                        'answer': 0}, 2, 'tu_nhien')
    for q, a, w in WEATHER_Q:
        add('L14_G05', {'type': 'choice', 'prompt': q, 'options': [a] + w, 'answer': 0}, 3, 'tu_nhien')
    add('L14_G05', {'type': 'arrange', 'prompt': 'Xếp 4 mùa theo thứ tự, bắt đầu từ mùa xuân',
                    'answer': ['Mùa xuân', 'Mùa hè', 'Mùa thu', 'Mùa đông']}, 3, 'tu_nhien')

    # G06 đồ vật ở phòng nào.
    rooms = list(ROOMS)
    for k in range(80):
        if k % 2 == 0:
            r = rnd.choice(rooms)
            e = rnd.choice(ROOMS[r])
            add('L14_G06', {'type': 'choice', 'prompt': f'{e} thường ở phòng nào trong nhà?',
                            'options': [r] + rnd.sample([x for x in rooms if x != r], 2), 'answer': 0}, 2, 'tu_nhien')
        else:
            r1, r2 = rnd.sample(rooms, 2)
            n = min(3, len(ROOMS[r1]), len(ROOMS[r2]))
            add('L14_G06', {'type': 'sort', 'prompt': 'Xếp đồ vật vào đúng phòng', 'groups': [r1, r2],
                            'items': [rnd.sample(ROOMS[r1], n), rnd.sample(ROOMS[r2], n)]}, 2, 'tu_nhien')
    for k in range(40):
        r = rnd.choice(rooms)
        same = rnd.sample(ROOMS[r], 3)
        odd = rnd.choice(ROOMS[rnd.choice([x for x in rooms if x != r])])
        add('L14_G06', {'type': 'choice', 'prompt': f'Đồ vật nào không ở {r.lower()}?', 'options': [odd] + same, 'answer': 0,
                        'grid': True}, 3, 'tu_nhien')

    # G07 điền vần / âm còn thiếu.
    rests = sorted({r for _, _, _, r in RHYME})
    onsets = sorted({o for _, _, o, _ in RHYME if o})
    for k in range(2):
        for e, w, o, r in RHYME:
            if k == 0:
                wrong = rnd.sample([x for x in rests if x != r], 2)
                add('L14_G07', {'type': 'fill', 'prompt': f'{e} Điền vần còn thiếu', 'before': o, 'after': '',
                                'options': [r] + wrong, 'answer': 0, 'inline': True, 'explain': f'{o} + {r} = {w}'}, 2, 'danh_van')
            elif o:
                wrong = rnd.sample([x for x in onsets if x != o], 2)
                add('L14_G07', {'type': 'fill', 'prompt': f'{e} Điền âm đầu còn thiếu', 'before': '', 'after': r,
                                'options': [o] + wrong, 'answer': 0, 'inline': True, 'explain': f'{o} + {r} = {w}'}, 3, 'danh_van')

    # G08 dấu câu.
    for s, p in PUNCT:
        add('L14_G08', {'type': 'fill', 'prompt': 'Chọn dấu câu thích hợp', 'before': s, 'after': '',
                        'options': ['.', '?', '!'], 'answer': ['.', '?', '!'].index(p), 'inline': True, 'shuffle': False,
                        'explain': {'.': 'Câu kể kết thúc bằng dấu chấm.', '?': 'Câu hỏi kết thúc bằng dấu chấm hỏi.',
                                    '!': 'Câu bộc lộ cảm xúc kết thúc bằng dấu chấm than.'}[p]}, 3 if p == '!' else 2, 'cau')
    for s, p in PUNCT:
        if p == '.':
            add('L14_G08', {'type': 'arrange', 'prompt': 'Xếp các từ thành câu đúng', 'answer': s.split() + ['.'],
                            'separator': ' '}, 3, 'cau')

    # G09 sắp xếp câu chuyện theo thứ tự.
    for st in STORIES:
        add('L14_G09', {'type': 'arrange', 'prompt': 'Sắp xếp các việc theo đúng thứ tự', 'answer': st[:3], 'separator': ' → '}, 2, 'cau')
        add('L14_G09', {'type': 'arrange', 'prompt': 'Sắp xếp các việc theo đúng thứ tự', 'answer': st, 'separator': ' → '}, 3, 'cau')
        add('L14_G09', {'type': 'choice', 'prompt': f'"{st[0]}". Việc gì xảy ra tiếp theo?',
                        'options': [st[1], st[3]] + ([st[2]] if len(st) > 3 else []), 'answer': 0}, 3, 'cau')

    # G10 tìm từ ẩn trong bảng chữ.
    for k in range(120):
        w = rnd.choice(WORDS)
        letters = list(w)
        n = 4 if len(letters) <= 3 else 5
        # Other letters of the word are left out, so only one way to spell it.
        grid = [rnd.choice([x for x in LETTERS if x not in letters]) for _ in range(n * n)]
        vertical = k % 2 == 1
        r, c = rnd.randrange(n), rnd.randrange(n - len(letters) + 1)
        cells = [(c + i) * n + r if vertical else r * n + c + i for i in range(len(letters))]
        for i, idx in enumerate(cells):
            grid[idx] = letters[i]
        add('L14_G10', {'type': 'select', 'prompt': f'Tìm và chạm vào các chữ của từ {w} ({"hàng dọc" if vertical else "hàng ngang"})',
                        'cells': grid, 'targets': cells, 'cols': n}, 2 if not vertical else 3, 'danh_van')

    # G11 cảm xúc.
    faces = {'😄': 'vui', '😢': 'buồn', '😠': 'tức giận', '😨': 'sợ hãi', '😲': 'ngạc nhiên', '😴': 'buồn ngủ'}
    for q, e, name in FEEL:
        others = rnd.sample([x for x in faces if x != e], 3)
        add('L14_G11', {'type': 'choice', 'prompt': q, 'options': [e] + others, 'answer': 0, 'grid': True,
                        'explain': f'Bé cảm thấy {name}.'}, 2, 'tu_nhien')
    for e, name in faces.items():
        add('L14_G11', {'type': 'choice', 'prompt': f'Khuôn mặt nào đang {name}?',
                        'options': [e] + rnd.sample([x for x in faces if x != e], 3), 'answer': 0, 'grid': True}, 2, 'tu_nhien')
    for q, a, w in FEEL_KIND:
        add('L14_G11', {'type': 'choice', 'prompt': q, 'options': [a] + w, 'answer': 0}, 3, 'tu_nhien')


def main() -> None:
    shutil.rmtree(OUT, ignore_errors=True)
    for old in PACKS.glob('lop1_*.json'):
        old.unlink()
    level13()
    level14()
    for code, qs in sorted(out.items()):
        data = {
            '_thong_tin': {
                'bo_cau_hoi': 'Lớp 1 (6-7 tuổi): dạng bài theo bộ workbook mẫu giáo lớn - tiểu học',
                'nguon': [WORKBOOKS],
                'ghi_chu': 'Workbook tiếng Anh, làm lại bằng tiếng Việt; hình vẽ bằng code hoặc lấy từ kho emoji tool/own/library.py.',
                'tao_boi': 'tool/lop1.py (chạy lại sẽ ghi đè file này)',
            },
            'code': code,
            'mode': 'custom',
            'questions': qs,
        }
        (PACKS / f'lop1_{code}.json').write_text(json.dumps(data, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
        print(f'  {code}: {len(qs)} câu')
    import build
    build.update_pubspec()


if __name__ == '__main__':
    main()
