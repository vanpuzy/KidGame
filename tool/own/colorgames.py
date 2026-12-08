"""Màu sắc - Hình khối, Sắp xếp theo mẫu, Sudoku dễ, Tìm điểm khác biệt.

Every coloured picture is drawn here (buttons, eggs, balloons, flowers,
T-shirts, cups in each colour), and so are the shapes; other pictures come
from the licensed library (tool/own/library.py).
"""
from __future__ import annotations

import math
import random
from collections import defaultdict
from pathlib import Path

from PIL import Image, ImageDraw

from games import CONTENT, load, unique_names

OUT = CONTENT / 'images' / 'own' / 'mau_sac'

# Vietnamese name, and the colour (RGB) to draw it.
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


class Item:
    def __init__(self, path: str, obj: str | None, color: str):
        self.path, self.obj, self.color = path, obj, color

    @property
    def token(self) -> str:
        return f'img:{self.path}'

    def name(self) -> str:
        return f'{self.obj} màu {self.color}'


def rel(p: Path) -> str:
    return p.relative_to(CONTENT).as_posix()


def save(im: Image.Image, name: str, size: int = 240) -> str:
    out = OUT / name
    out.parent.mkdir(parents=True, exist_ok=True)
    im = im.convert('RGB')
    im.thumbnail((size, size), Image.LANCZOS)
    im.save(out, 'WEBP', quality=88)
    return rel(out)


def _shade(c, k: float):
    return tuple(max(0, min(255, int(v * k))) for v in c)


def _light(c, k: float):
    return tuple(int(v + (255 - v) * k) for v in c)


def draw_object(obj: str, fill) -> Image.Image:
    """One object in one colour, on white (240 x 240)."""
    S = 4  # drawn large, then scaled down for smooth edges
    im = Image.new('RGB', (240 * S, 240 * S), 'white')
    d = ImageDraw.Draw(im)
    line = _shade(fill, 0.55) if sum(fill) > 120 else (90, 90, 90)
    hi = _light(fill, 0.55)
    w = 6 * S

    def e(x0, y0, x1, y1, **kw):
        d.ellipse([x0 * S, y0 * S, x1 * S, y1 * S], **kw)

    def poly(pts, **kw):
        d.polygon([(x * S, y * S) for x, y in pts], **kw)

    if obj == 'cúc áo':
        e(30, 30, 210, 210, fill=fill, outline=line, width=w)
        e(55, 55, 185, 185, outline=_shade(fill, 0.8), width=4 * S)
        for x, y in ((100, 100), (140, 100), (100, 140), (140, 140)):
            e(x - 11, y - 11, x + 11, y + 11, fill=_shade(fill, 0.45))
    elif obj == 'quả trứng':
        e(55, 20, 185, 220, fill=fill, outline=line, width=w)
        e(85, 50, 115, 95, fill=hi)
    elif obj == 'bóng bay':
        d.line([(120 * S, 190 * S), (110 * S, 205 * S), (128 * S, 220 * S), (118 * S, 238 * S)], fill=(120, 120, 120),
               width=3 * S)
        poly([(108, 196), (132, 196), (120, 182)], fill=_shade(fill, 0.8))
        e(45, 10, 195, 190, fill=fill, outline=line, width=w)
        e(78, 40, 108, 85, fill=hi)
    elif obj == 'bông hoa':
        for i in range(6):
            a = math.radians(i * 60)
            cx, cy = 120 + 58 * math.cos(a), 120 + 58 * math.sin(a)
            e(cx - 45, cy - 45, cx + 45, cy + 45, fill=fill, outline=line, width=w)
        center = (255, 200, 40) if fill != COLORS['vàng'] else (230, 120, 20)
        e(85, 85, 155, 155, fill=center, outline=_shade(center, 0.6), width=w)
    elif obj == 'áo phông':
        poly([(80, 30), (100, 30), (120, 50), (140, 30), (160, 30), (220, 70), (195, 110), (175, 95), (175, 215),
              (65, 215), (65, 95), (45, 110), (20, 70)], fill=fill, outline=line, width=w)
        poly([(100, 30), (120, 50), (140, 30)], fill=_shade(fill, 0.75))
    elif obj == 'chiếc cốc':
        d.arc([150 * S, 80 * S, 215 * S, 165 * S], -90, 90, fill=line, width=16 * S)
        d.arc([150 * S, 80 * S, 215 * S, 165 * S], -90, 90, fill=fill, width=9 * S)
        d.rounded_rectangle([40 * S, 50 * S, 170 * S, 205 * S], 22 * S, fill=fill, outline=line, width=w)
        d.rounded_rectangle([58 * S, 70 * S, 78 * S, 170 * S], 10 * S, fill=hi)
    return im.resize((240, 240), Image.LANCZOS)


OBJECTS = ['cúc áo', 'quả trứng', 'bóng bay', 'bông hoa', 'áo phông', 'chiếc cốc']


def cut(_src=None) -> list[Item]:
    """The coloured things: every object in every colour (no black egg or flower)."""
    items: list[Item] = []
    for k, obj in enumerate(OBJECTS):
        for j, (c, rgb) in enumerate(COLORS.items()):
            if c == 'đen' and obj in ('quả trứng', 'bông hoa'):
                continue
            items.append(Item(save(draw_object(obj, rgb), f'vat/{k:02d}_{j:02d}.webp'), obj, c))
    return items


# ------------------------------------------------------------------ shapes
SHAPES = {
    'hình tròn': 1, 'hình vuông': 1, 'hình tam giác': 1, 'hình chữ nhật': 1,
    'hình ngôi sao': 2, 'hình trái tim': 2, 'hình bầu dục': 2, 'hình thoi': 2,
    'hình ngũ giác': 3, 'hình lục giác': 3,
}


def _poly(n: int, r: float, c: float = 120, rot: float = -90) -> list[tuple[float, float]]:
    return [(c + r * math.cos(math.radians(rot + 360 * i / n)), c + r * math.sin(math.radians(rot + 360 * i / n)))
            for i in range(n)]


def draw_shape(shape: str, fill, scale: float = 1.0) -> Image.Image:
    im = Image.new('RGB', (240, 240), 'white')
    d = ImageDraw.Draw(im)
    r = 95 * scale
    kw = {'fill': fill, 'outline': (40, 40, 40), 'width': 5}
    if shape == 'hình tròn':
        d.ellipse([120 - r, 120 - r, 120 + r, 120 + r], **kw)
    elif shape == 'hình vuông':
        d.rectangle([120 - r * .8, 120 - r * .8, 120 + r * .8, 120 + r * .8], **kw)
    elif shape == 'hình chữ nhật':
        d.rectangle([120 - r, 120 - r * .55, 120 + r, 120 + r * .55], **kw)
    elif shape == 'hình bầu dục':
        d.ellipse([120 - r, 120 - r * .62, 120 + r, 120 + r * .62], **kw)
    elif shape == 'hình tam giác':
        d.polygon([(120, 120 - r), (120 + r, 120 + r * .75), (120 - r, 120 + r * .75)], **kw)
    elif shape == 'hình thoi':
        d.polygon([(120, 120 - r), (120 + r * .65, 120), (120, 120 + r), (120 - r * .65, 120)], **kw)
    elif shape == 'hình ngũ giác':
        d.polygon(_poly(5, r), **kw)
    elif shape == 'hình lục giác':
        d.polygon(_poly(6, r, rot=0), **kw)
    elif shape == 'hình ngôi sao':
        pts = []
        for i in range(10):
            rr = r if i % 2 == 0 else r * 0.45
            a = math.radians(-90 + 36 * i)
            pts.append((120 + rr * math.cos(a), 125 + rr * math.sin(a)))
        d.polygon(pts, **kw)
    elif shape == 'hình trái tim':
        pts = []
        for i in range(120):
            t = 2 * math.pi * i / 120
            x = 16 * math.sin(t) ** 3
            y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
            pts.append((120 + x * r / 16, 112 - y * r / 16))
        d.polygon(pts, **kw)
    return im


class Shapes:
    """Drawn shapes, saved once per (shape, colour, scale)."""

    def __init__(self):
        self.cache: dict[tuple, str] = {}

    def token(self, shape: str, color: str | None, scale: float = 1.0) -> str:
        key = (shape, color, scale)
        if key not in self.cache:
            ids = list(SHAPES).index(shape), list(COLORS).index(color) if color else 99, int(scale * 100)
            fill = COLORS[color] if color else (35, 35, 35)
            im = draw_shape(shape, fill, scale)
            self.cache[key] = 'img:' + save(im, f'hinh/{ids[0]:02d}_{ids[1]:02d}_{ids[2]}.webp')
        return self.cache[key]


def flat(token: str) -> Image.Image:
    """Picture of an img: token on white (library pictures are transparent)."""
    im = Image.open(CONTENT / token[4:]).convert('RGBA')
    bg = Image.new('RGB', im.size, 'white')
    bg.paste(im, mask=im.split()[3])
    return bg


def row_image(tokens: list[str], name: str, cell: int = 110) -> str:
    """A framed model row of pictures."""
    canvas = Image.new('RGB', (cell * len(tokens) + 20 + 10 * (len(tokens) - 1), cell + 30), 'white')
    for j, t in enumerate(tokens):
        im = flat(t)
        im.thumbnail((cell, cell), Image.LANCZOS)
        canvas.paste(im, (10 + j * (cell + 10) + (cell - im.width) // 2, 15 + (cell - im.height) // 2))
    ImageDraw.Draw(canvas).rounded_rectangle([2, 2, canvas.width - 3, canvas.height - 3], 16,
                                             outline=(28, 176, 246), width=4)
    out = OUT / name
    out.parent.mkdir(parents=True, exist_ok=True)
    canvas.save(out, 'WEBP', quality=88)
    return rel(out)


def grid_image(tokens: list[str | None], cols: int, name: str, cell: int = 120) -> str:
    """A picture laid out in a grid, as the model for spot-the-difference."""
    rows = (len(tokens) + cols - 1) // cols
    canvas = Image.new('RGB', (cols * cell + 20, rows * cell + 20), (255, 252, 240))
    d = ImageDraw.Draw(canvas)
    for j, t in enumerate(tokens):
        x, y = 10 + (j % cols) * cell, 10 + (j // cols) * cell
        d.rounded_rectangle([x + 3, y + 3, x + cell - 3, y + cell - 3], 12, fill='white', outline=(220, 220, 220), width=2)
        if t:
            im = flat(t)
            im.thumbnail((cell - 20, cell - 20), Image.LANCZOS)
            canvas.paste(im, (x + (cell - im.width) // 2, y + (cell - im.height) // 2))
    d.rounded_rectangle([2, 2, canvas.width - 3, canvas.height - 3], 16, outline=(255, 150, 0), width=4)
    out = OUT / name
    out.parent.mkdir(parents=True, exist_ok=True)
    canvas.save(out, 'WEBP', quality=88)
    return rel(out)


def build(rnd: random.Random) -> dict[str, list]:
    items = cut()
    print(f'  {len(items)} hình màu: ' + ', '.join(f'{c} {sum(i.color == c for i in items)}' for c in COLORS))
    by_obj: dict[str, list[Item]] = defaultdict(list)
    by_color: dict[str, list[Item]] = defaultdict(list)
    for it in items:
        if it.obj:
            by_obj[it.obj].append(it)
        by_color[it.color].append(it)
    objs = [o for o, xs in by_obj.items() if len(xs) >= 4]
    sh = Shapes()
    pics = unique_names(load())
    blank = 'img:' + save(Image.new('RGB', (240, 240), 'white'), 'trong.webp')
    out: dict[str, list] = defaultdict(list)

    def add(code: str, q: dict, d: int, loai: str) -> None:
        q['do_kho'] = d
        q['loai'] = loai
        out[code].append(q)

    colors = list(COLORS)

    # 1. Tìm đúng màu: the same object in 3 (easy) or 4 (medium) colours.
    for k in range(160):
        obj = rnd.choice(objs)
        n = 3 if k % 2 == 0 else 4
        opts = rnd.sample(by_obj[obj], n)
        add('L1_G15', {'type': 'choice', 'prompt': f'Chạm vào {opts[0].name()}',
                       'speech': f'Bé hãy chạm vào {opts[0].name()}',
                       'options': [x.token for x in opts], 'answer': 0, 'grid': True}, 1 if n == 3 else 2, 'mau_hinh')
    # ... and a colour among different things (hard: the name alone does not help).
    for k in range(60):
        c = rnd.choice([c for c in colors if len(by_color[c]) >= 2])
        right = rnd.choice(by_color[c])
        wrong = [rnd.choice(by_color[x]) for x in rnd.sample([x for x in colors if x != c and by_color[x]], 3)]
        add('L1_G15', {'type': 'choice', 'prompt': f'Hình nào có màu {c}?', 'speech': f'Hình nào có màu {c}?',
                       'options': [right.token] + [x.token for x in wrong], 'answer': 0, 'grid': True}, 2, 'mau_hinh')
    # Colour questions in the original game too.
    out['L1_G02'] = list(out['L1_G15'][:40])

    # 2. Nhận biết hình dạng: drawn shapes in colours.
    names = list(SHAPES)
    for k in range(180):
        d = 1 + k % 3
        pool = [s for s in names if SHAPES[s] <= max(d, 2)] if d < 3 else names
        right = rnd.choice([s for s in pool if SHAPES[s] == d] or pool)
        others = rnd.sample([s for s in pool if s != right], 2 if d == 1 else 3)
        if d < 3:
            opts = [sh.token(s, rnd.choice(colors[:8])) for s in [right] + others]
            add('L1_G16', {'type': 'choice', 'prompt': f'Chạm vào {right}', 'speech': f'Bé hãy chạm vào {right}',
                           'options': opts, 'answer': 0, 'grid': True}, d, 'mau_hinh')
        else:
            # Shape and colour: the same shape in another colour, the colour on another shape.
            c, c2 = rnd.sample(colors[:8], 2)
            opts = [sh.token(right, c), sh.token(right, c2), sh.token(others[0], c), sh.token(others[1], c2)]
            add('L1_G16', {'type': 'choice', 'prompt': f'Chạm vào {right} màu {c}',
                           'speech': f'Bé hãy chạm vào {right} màu {c}',
                           'options': opts, 'answer': 0, 'grid': True}, 3, 'mau_hinh')
    out['L1_G05'] = list(out['L1_G16'][:40])

    # 3. Sắp xếp theo mẫu: copy a model row of coloured things or shapes.
    for k in range(150):
        n = [2, 3, 3, 4, 4, 5][k % 6]
        if k % 3 == 2:
            row = [sh.token(s, c) for s, c in zip(rnd.sample(names[:8], n), rnd.sample(colors[:8], n))]
        else:
            obj = rnd.choice([o for o in objs if len(by_obj[o]) >= n])
            row = [x.token for x in rnd.sample(by_obj[obj], n)]
        src = row_image(row, f'mau/{k:03d}.webp')
        d = {2: 1, 3: 1, 4: 2, 5: 3}[n]
        add('L1_G17' if n <= 4 else 'L9_G11', {'type': 'arrange', 'prompt': 'Xếp các hình theo đúng thứ tự như mẫu',
                                               'image': src, 'answer': row, 'separator': ''}, d, 'theo_mau')

    # 4. Nối cùng màu: a thing with another thing of the same colour.
    for k in range(120):
        n = 3 if k % 2 == 0 else 4
        a, b = rnd.sample(objs, 2)
        common = [c for c in colors if any(x.color == c for x in by_obj[a]) and any(x.color == c for x in by_obj[b])]
        if len(common) < n:
            continue
        cs = rnd.sample(common, n)
        pairs = [[next(x for x in by_obj[a] if x.color == c).token, next(x for x in by_obj[b] if x.color == c).token]
                 for c in cs]
        add('L2_G15', {'type': 'match', 'prompt': 'Nối 2 hình cùng màu với nhau', 'pairs': pairs},
            1 if n == 3 else 2, 'mau_hinh')
    # Shape with its shadow (Bóng hình dạng).
    for k in range(80):
        n = 3 if k % 2 == 0 else 4
        ss = rnd.sample(names[:8] if n == 3 else names, n)
        pairs = [[sh.token(s, rnd.choice(colors[:8])), sh.token(s, None)] for s in ss]
        add('L2_G15', {'type': 'match', 'prompt': 'Nối mỗi hình với cái bóng của nó', 'pairs': pairs},
            1 if n == 3 else 2, 'mau_hinh')

    # 5. Phân loại theo màu / theo hình.
    for k in range(120):
        n = 2 if k % 2 == 0 else 3
        if k % 3 < 2:
            c1, c2 = rnd.sample([c for c in colors if len(by_color[c]) >= n], 2)
            g1 = rnd.sample(by_color[c1], n)
            g2 = rnd.sample(by_color[c2], n)
            add('L2_G16', {'type': 'sort', 'prompt': 'Xếp mỗi hình vào nhóm cùng màu',
                           'groups': [f'Màu {c1}', f'Màu {c2}'],
                           'items': [[x.token for x in g1], [x.token for x in g2]]}, n - 1, 'mau_hinh')
        else:
            s1, s2 = rnd.sample(names[:8], 2)
            add('L2_G16', {'type': 'sort', 'prompt': 'Xếp mỗi hình vào nhóm cùng hình dạng',
                           'groups': [s1.capitalize(), s2.capitalize()],
                           'items': [[sh.token(s, c) for c in rnd.sample(colors[:8], n)] for s in (s1, s2)]}, n, 'mau_hinh')
    # Odd colour out: 3 things of one colour, 1 of another.
    for k in range(60):
        c1, c2 = rnd.sample([c for c in colors if len(by_color[c]) >= 3], 2)
        same = rnd.sample(by_color[c1], 3)
        odd = rnd.choice(by_color[c2])
        add('L2_G16', {'type': 'choice', 'prompt': 'Hình nào khác màu với các hình còn lại?',
                       'options': [odd.token] + [x.token for x in same], 'answer': 0, 'grid': True,
                       'explain': f'Các hình kia màu {c1}, còn hình này màu {c2}.'}, 1, 'mau_hinh')

    # 6. Sudoku dễ 3x3 with coloured things, shapes or pictures (Sudoku đơn giản).
    for k in range(120):
        kind = k % 3
        if kind == 0:
            obj = rnd.choice(objs)
            syms = [x.token for x in rnd.sample(by_obj[obj], 3)]
        elif kind == 1:
            syms = [sh.token(s, c) for s, c in zip(rnd.sample(names[:8], 3), rnd.sample(colors[:8], 3))]
        else:
            syms = [p.token for p in rnd.sample(pics, 3)]
        blanks = [1, 2, 3][k % 3 if k < 60 else 2]
        add('L2_G17', {'type': 'sudoku', 'prompt': 'Điền hình vào ô trống: mỗi hàng, mỗi cột không có hình trùng nhau',
                       'symbols': syms, 'blanks': blanks}, 1 if blanks < 3 else 2, 'sudoku')

    # 7. Tìm điểm khác biệt: the picture below differs from the model in 1-3 places.
    for k in range(180):
        d = 1 + k % 3
        cols, rows = ((3, 2), (3, 3), (4, 3))[d - 1]
        n = cols * rows
        base: list[str | None] = []
        meta: list[tuple] = []
        for j in range(n):
            r = rnd.random()
            if r < 0.4:
                it = rnd.choice(items)
                base.append(it.token)
                meta.append(('item', it))
            elif r < 0.7:
                s, c = rnd.choice(names[:8]), rnd.choice(colors[:8])
                base.append(sh.token(s, c))
                meta.append(('shape', s, c))
            else:
                p = rnd.choice(pics)
                base.append(p.token)
                meta.append(('pic', p))
        # Same picture twice in the grid would make "which one changed" unclear.
        if len(set(base)) < n:
            continue
        changed = rnd.sample(range(n), d)
        after = list(base)
        what = []
        for j in changed:
            m = meta[j]
            if m[0] == 'item' and m[1].obj and len(by_obj[m[1].obj]) > 1:
                after[j] = rnd.choice([x for x in by_obj[m[1].obj] if x.color != m[1].color]).token
                what.append('đổi màu')
            elif m[0] == 'shape':
                if rnd.random() < 0.5:
                    after[j] = sh.token(m[1], rnd.choice([c for c in colors[:8] if c != m[2]]))
                    what.append('đổi màu')
                else:
                    after[j] = sh.token(rnd.choice([s for s in names[:8] if s != m[1]]), m[2])
                    what.append('đổi hình')
            elif rnd.random() < 0.35:
                after[j] = blank
                what.append('bị mất')
            else:
                after[j] = rnd.choice(pics).token
                what.append('đổi hình')
        if any(after[j] == base[j] for j in changed) or len({t for t in after if t != blank}) < n - after.count(blank):
            continue
        model = grid_image(base, cols, f'khac/{k:03d}.webp')
        add('L2_G18', {'type': 'select', 'prompt': f'Tranh dưới khác tranh mẫu ở {d} chỗ. Chạm vào chỗ khác nhau'
                       if d > 1 else 'Tranh dưới khác tranh mẫu ở 1 chỗ. Chạm vào chỗ đó',
                       'image': model, 'cells': after, 'targets': changed, 'cols': cols,
                       'explain': 'Có hình ' + ', '.join(sorted(set(what))) + ' so với tranh mẫu.'}, d, 'khac_biet')
    out['L2_G01'] = [q for q in out['L2_G18'] if q['do_kho'] == 1][:40]
    return out
