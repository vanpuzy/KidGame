"""Games built from the pictures cut out of the books (tool/bip/library.json).

Each kind of worksheet in the book folder that cannot be cut out as-is
(memory cards, flashlight, find the same, count, sort, sudoku, maze,
jigsaw, copy the model...) is rebuilt here from those pictures, so the
answer is always known.
"""
from __future__ import annotations

import json
import random
from collections import defaultdict
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from pdfcut import fg_similarity

ROOT = Path(__file__).resolve().parents[2]
CONTENT = ROOT / 'data' / 'content'
OUT = CONTENT / 'images' / 'bip' / 'tro_choi'

GROUPS = {
    'dong_vat': 'Con vật',
    'do_an': 'Đồ ăn',
    'quan_ao': 'Quần áo',
    'do_vat': 'Đồ vật',
    'thien_nhien': 'Cây lá',
    'hinh': 'Hình khối',
}


class Pic:
    def __init__(self, path: str, group: str, name: str):
        self.path, self.group, self.name = path, group, name
        self._img = None

    @property
    def token(self) -> str:
        return f'img:{self.path}'

    @property
    def img(self) -> Image.Image:
        if self._img is None:
            self._img = Image.open(CONTENT / self.path).convert('RGBA')
        return self._img


def load() -> list[Pic]:
    data = json.loads((Path(__file__).with_name('library.json')).read_text(encoding='utf-8'))['hinh']
    return [Pic(p, v['nhom'], v['ten']) for p, v in data.items() if (CONTENT / p).exists()]


def rel(p: Path) -> str:
    return p.relative_to(CONTENT).as_posix()


def save(im: Image.Image, name: str, size: int = 240) -> str:
    path = OUT / name
    path.parent.mkdir(parents=True, exist_ok=True)
    im = im.copy()
    im.thumbnail((size, size), Image.LANCZOS)
    im.save(path, 'WEBP', quality=82, method=6)
    return rel(path)


def on_white(im: Image.Image) -> Image.Image:
    bg = Image.new('RGB', im.size, 'white')
    bg.paste(im, mask=im.split()[3])
    return bg


def asymmetric(p: Pic) -> bool:
    a = np.array(on_white(p.img))
    return fg_similarity(a, a[:, ::-1]) < 0.8


STOP = {'con', 'quả', 'củ', 'cái', 'chiếc', 'hình', 'bánh', 'đôi', 'cây', 'hũ', 'cốc', 'tách', 'áo', 'quần'}


def clash(a: str, b: str) -> bool:
    """Names a child could mix up ("con gà" / "gà trống", "mũ" / "mũ len")."""
    if a == b:
        return True
    wa = set(a.split()) - STOP or set(a.split())
    wb = set(b.split()) - STOP or set(b.split())
    return bool(wa & wb)


def unique_names(pics: list[Pic]) -> list[Pic]:
    out: list[Pic] = []
    for p in pics:
        if all(not clash(p.name, x.name) for x in out):
            out.append(p)
    return out


def build(rnd: random.Random) -> dict[str, list]:
    pics = load()
    by_group = defaultdict(list)
    for p in pics:
        by_group[p.group].append(p)
    out: dict[str, list] = defaultdict(list)
    # One picture per name (first seen), for questions that say the name.
    seen: dict[str, Pic] = {}
    for p in pics:
        seen.setdefault(p.name, p)
    named = list(seen.values())

    def others(p: Pic, n: int, same_group: bool = True) -> list[Pic]:
        pool = [x for x in (by_group[p.group] if same_group else pics) if not clash(x.name, p.name)]
        pool = unique_names(rnd.sample(pool, len(pool)))
        return pool[:n]

    def add(code: str, q: dict, do_kho: int, loai: str | None = None) -> None:
        q['do_kho'] = do_kho
        if loai:
            q['loai'] = loai
        out[code].append(q)

    def mixed(n: int) -> list[Pic]:
        return unique_names(rnd.sample(pics, len(pics)))[:n]

    # 1. Lật thẻ trí nhớ: 2-3 pairs (L1), 3-4 (L3_G10, with letters), 5-6 (L3_G11).
    for code, sizes, d in (('L1_G13', [2, 3], 1), ('L3_G10', [3, 4], 2), ('L3_G11', [5, 6], 3)):
        for k in range(40):
            group = mixed(rnd.choice(sizes))
            add(code, {'type': 'memory', 'prompt': 'Lật 2 thẻ giống nhau để ghép đôi',
                       'pairs': [[p.token, p.token] for p in group]}, d, 'tri_nho')

    # 2. Soi đèn pin (Trò chơi soi đèn pin - đoán con vật): only a round spot is lit.
    lit = [p for p in named if p.group in ('dong_vat', 'do_an', 'quan_ao', 'do_vat')]
    for i, p in enumerate(rnd.sample(lit, min(110, len(lit)))):
        im = on_white(p.img)
        w, h = im.size
        big_spot = i % 2 == 0
        r = int(min(w, h) * (0.45 if big_spot else 0.32))
        # The spot sits a little off the middle of the picture.
        a = np.array(im).astype(int).min(axis=2) < 200
        ys, xs = np.where(a)
        cx = int(np.clip(xs.mean() + rnd.uniform(-0.15, 0.15) * w, r, w - r))
        cy = int(np.clip(ys.mean() + rnd.uniform(-0.15, 0.15) * h, r, h - r))
        mask = Image.new('L', im.size, 0)
        ImageDraw.Draw(mask).ellipse([cx - r, cy - r, cx + r, cy + r], fill=255)
        mask = mask.filter(ImageFilter.GaussianBlur(r * 0.15))
        dark = Image.new('RGB', im.size, (20, 24, 48))
        shot = Image.composite(im, dark, mask)
        src = save(shot, f'den_pin/{i:03d}.webp')
        opts = [p] + others(p, 3 if big_spot else 3, same_group=not big_spot)
        if len(opts) < 4:
            continue
        add('L1_G11', {'type': 'choice', 'prompt': 'Đèn pin soi thấy một phần. Đó là hình nào?',
                       'image': src, 'options': [x.token for x in (opts[:3] if big_spot else opts)], 'answer': 0,
                       'grid': True, 'explain': f'Đó là {p.name}.'}, 1 if big_spot else 2, 'quan_sat')

    # 3. Nghe gọi tên & chạm đúng: 3 pictures of other groups (easy),
    #    4 mixed (medium), 4 of the same group (hard).
    for code, n, same, d in (('L1_G12', 2, False, 1), ('L3_G01', 3, None, 2), ('L3_G12', 3, True, 3)):
        for p in named:
            sg = rnd.random() < 0.5 if same is None else same
            if same is False:
                pool = [x for x in pics if x.group != p.group]
                opts = [p] + unique_names(rnd.sample(pool, len(pool)))[:n]
            else:
                opts = [p] + others(p, n, same_group=sg)
            if len(opts) == n + 1:
                add(code, {'type': 'choice', 'prompt': f'Chạm vào {p.name}', 'speech': f'Bé hãy chạm vào {p.name}',
                           'options': [x.token for x in opts], 'answer': 0, 'grid': True}, d, 'nghe_goi_ten')

    # 4. Tìm 2 hình giống hệt nhau / hình quay ngược chiều (non-symmetric pictures).
    asym = [p for p in named if asymmetric(p)]
    for i, p in enumerate(asym):
        flip = f'img:{save(on_white(p.img).transpose(Image.FLIP_LEFT_RIGHT), f"nguoc/{i:03d}.webp")}'
        straight = p.token
        other = others(p, 1)
        # Easy: 3 cards, one turned; medium: + another picture; hard: 2 turned + 2 others.
        for cells, d, code in (([straight, straight, flip], 1, 'L2_G12'),
                               ([straight, straight, flip] + [x.token for x in other], 2, 'L2_G12'),
                               ([straight, straight, flip, flip] + [x.token for x in others(p, 2)], 3, 'L9_G05')):
            order = list(range(len(cells)))
            rnd.shuffle(order)
            add(code, {'type': 'select', 'prompt': 'Tìm 2 hình giống hệt nhau', 'cells': [cells[k] for k in order],
                       'targets': [order.index(0), order.index(1)], 'cols': 3 if len(cells) in (3, 6) else 2,
                       'explain': 'Hình bị lật ngược chiều thì không giống hệt.'}, d, 'quan_sat')
        add('L2_G13', {'type': 'choice', 'prompt': 'Hình nào bị quay ngược chiều?',
                       'options': [flip, straight, straight] + ([straight] if i % 2 else []), 'answer': 0, 'grid': True,
                       'explain': 'Các hình kia quay cùng một phía, chỉ một hình quay ngược lại.'},
            2 if i % 2 else 1, 'khong_gian')

    # 5. Tìm vật khác nhóm (Nhận biết, phân loại).
    big = ['dong_vat', 'do_an', 'quan_ao', 'do_vat']

    def two_groups() -> tuple[str, str]:
        # Objects and clothes overlap (an umbrella, boots...): never pit them together.
        while True:
            g1, g2 = rnd.sample(big, 2)
            if {g1, g2} != {'quan_ao', 'do_vat'}:
                return g1, g2
    for k in range(100):
        g1, g2 = two_groups()
        n = 2 if k % 2 == 0 else 3
        same = unique_names(rnd.sample(by_group[g1], len(by_group[g1])))[:n]
        odd = rnd.choice(by_group[g2])
        add('L1_G08', {'type': 'choice', 'prompt': 'Hình nào khác nhóm?',
                       'options': [odd.token] + [x.token for x in same], 'answer': 0, 'grid': True,
                       'explain': f'Các hình kia là {GROUPS[g1].lower()}, còn {odd.name} thì không.'}, 1 if n == 2 else 2,
            'phan_loai')

    # 6. Xếp nhóm (phân loại đồ dùng, con vật, đồ ăn...): 2 or 3 pictures per group.
    for k in range(60):
        g1, g2 = two_groups()
        n = 2 if k % 2 == 0 else 3
        a = unique_names(rnd.sample(by_group[g1], len(by_group[g1])))[:n]
        b = unique_names(rnd.sample(by_group[g2], len(by_group[g2])))[:n]
        add('L2_G05', {'type': 'sort', 'prompt': 'Xếp mỗi hình vào đúng nhóm',
                       'groups': [GROUPS[g1], GROUPS[g2]],
                       'items': [[x.token for x in a], [x.token for x in b]]}, 1 if n == 2 else 2, 'phan_loai')

    # 7. To - nhỏ: the same picture at different sizes on the same canvas.
    for i, p in enumerate(rnd.sample(named, min(80, len(named)))):
        easy = i % 2 == 0
        scales = [1.0, 0.6, 0.35] if easy else [1.0, 0.82, 0.66, 0.5]
        files = []
        for sc in scales:
            canvas = Image.new('RGB', (240, 240), 'white')
            im = on_white(p.img)
            im.thumbnail((int(230 * sc), int(230 * sc)), Image.LANCZOS)
            canvas.paste(im, ((240 - im.width) // 2, (240 - im.height) // 2))
            files.append(f'img:{save(canvas, f"to_nho/{i:03d}_{int(sc * 100)}.webp")}')
        biggest = (i // 2) % 2 == 0
        add('L1_G06', {'type': 'choice', 'prompt': 'Chạm vào hình to nhất' if biggest else 'Chạm vào hình nhỏ nhất',
                       'options': files if biggest else files[::-1], 'answer': 0, 'grid': True},
            1 if easy else 2, 'so_sanh')

    # 8. Đếm trong tranh / hình xuất hiện nhiều nhất.
    def scene(items: list[Pic], name: str) -> str:
        W, H, cell = 640, 440, 106
        slots = [(x, y) for x in range(6) for y in range(4)]
        rnd.shuffle(slots)
        canvas = Image.new('RGB', (W, H), (255, 252, 240))
        for p, (x, y) in zip(items, slots):
            im = p.img.copy()
            im.thumbnail((88, 88), Image.LANCZOS)
            im = im.rotate(rnd.uniform(-15, 15), expand=True, resample=Image.BICUBIC)
            px = 6 + x * cell + rnd.randint(0, 14)
            py = 6 + y * cell + rnd.randint(0, 14)
            canvas.paste(im, (px, py), im)
        return save(canvas, name, size=640)

    for k in range(100):
        target = rnd.choice(named)
        # Easy: up to 5 among a few others; medium: up to 9; hard: up to 12 in a busy picture.
        d = 1 + k % 3
        n = rnd.randint(*((2, 5), (4, 9), (7, 12))[d - 1])
        rest = others(target, 3, same_group=d == 3)
        if not rest:
            continue
        extra = rnd.randint(*((2, 4), (4, 8), (6, 24 - n)) [d - 1])
        items = [target] * n + [rnd.choice(rest) for _ in range(min(extra, 24 - n))]
        src = scene(items, f'dem/{k:03d}.webp')
        lo = max(1, n - rnd.randint(1, 2))
        opts = [str(x) for x in range(lo, lo + (3 if d == 1 else 4))]
        add('L6_G02', {'type': 'choice', 'prompt': f'Trong tranh có bao nhiêu {target.name}?', 'image': src,
                       'options': opts, 'answer': opts.index(str(n)), 'shuffle': False,
                       'explain': f'Có {n} {target.name}.'}, d, 'dem')
    for k in range(60):
        easy = k % 2 == 0
        kinds = unique_names(rnd.sample(named, 12))[:3]
        counts = rnd.sample(range(1, 7), 3) if easy else [c + 2 for c in rnd.sample(range(1, 7), 3)]
        if not easy:  # close numbers are harder to tell apart
            counts = sorted(counts)
            counts[0] = max(1, counts[2] - 2)
            counts[1] = counts[2] - 1
            rnd.shuffle(counts)
        items = [p for p, c in zip(kinds, counts) for _ in range(c)]
        src = scene(items, f'nhieu/{k:03d}.webp')
        best = kinds[counts.index(max(counts))]
        add('L2_G02', {'type': 'choice', 'prompt': 'Hình nào xuất hiện nhiều nhất?', 'image': src,
                       'options': [best.token] + [x.token for x in kinds if x is not best], 'answer': 0,
                       'grid': True, 'explain': f'Có {max(counts)} {best.name}, nhiều hơn các hình khác.'},
            1 if easy else 2, 'dem')

    # 9. Sudoku hình: 3x3 (L9_G07), 4x4 (L9_G12); a new puzzle every time.
    for k in range(40):
        syms = unique_names(rnd.sample(named, 12))[:3]
        add('L9_G07', {'type': 'sudoku', 'prompt': 'Điền hình vào ô trống: mỗi hàng, mỗi cột không có hình trùng nhau',
                       'symbols': [x.token for x in syms], 'blanks': 3 if k % 2 == 0 else 5}, 2 if k % 2 == 0 else 3, 'sudoku')
        syms = unique_names(rnd.sample(named, 12))[:4]
        add('L9_G12', {'type': 'sudoku', 'prompt': 'Điền hình vào ô trống: mỗi hàng, mỗi cột có đủ 4 hình',
                       'symbols': [x.token for x in syms], 'blanks': 5 if k % 2 == 0 else 8}, 2 if k % 2 == 0 else 3, 'sudoku')

    # 10. Mê cung: lead an animal to its food (a new maze every time).
    walkers = [p for p in by_group['dong_vat'] if p in named]
    goals = [p for p in by_group['do_an'] if p in named]
    for code, sizes in (('L2_G07', (4, 5)), ('L9_G14', (6, 7))):
        for k in range(40):
            w, g = rnd.choice(walkers), rnd.choice(goals)
            size = sizes[k % 2]
            add(code, {'type': 'maze', 'prompt': f'Chạm từng ô để đưa {w.name} tới {g.name}. Không đi vào cây nhé!',
                       'walker': w.token, 'goal': g.token, 'size': size}, {4: 1, 5: 2, 6: 2, 7: 3}[size], 'me_cung')

    # 11. Ghép hình 2-3 mảnh (L2_G11) and 4 mảnh (L9_G13): strips put in order.
    for i, p in enumerate(rnd.sample(named, min(150, len(named)))):
        n = [2, 3, 4][i % 3]
        im = on_white(p.img)
        w, h = im.size
        strips = []
        for k in range(n):
            part = im.crop((k * w // n, 0, (k + 1) * w // n, h))
            strips.append(f'img:{save(part, f"manh/{i:03d}_{k}.webp")}')
        q = {'type': 'arrange', 'prompt': f'Xếp {n} mảnh theo thứ tự để ghép thành {p.name}',
             'answer': strips, 'separator': ''}
        if n < 4:
            q['image'] = p.path  # the whole picture as a model for the little ones
        add('L2_G11' if n < 4 else 'L9_G13', q, {2: 1, 3: 2, 4: 3}[n], 'ghep_hinh')

    # 12. Sắp xếp theo mẫu: copy the order of a model row.
    for k in range(80):
        n = [3, 4, 5][k % 3]
        row = unique_names(rnd.sample(named, 14))[:n]
        canvas = Image.new('RGB', (120 * len(row) + 20, 140), 'white')
        for j, p in enumerate(row):
            im = on_white(p.img)
            im.thumbnail((110, 110), Image.LANCZOS)
            canvas.paste(im, (10 + j * 120 + (110 - im.width) // 2, 15 + (110 - im.height) // 2))
        ImageDraw.Draw(canvas).rounded_rectangle([2, 2, canvas.width - 3, 137], 16, outline=(28, 176, 246), width=4)
        src = save(canvas, f'mau/{k:03d}.webp', size=600)
        add('L9_G11', {'type': 'arrange', 'prompt': 'Xếp các hình theo đúng thứ tự như mẫu', 'image': src,
                       'answer': [p.token for p in row]}, n - 2, 'theo_mau')
    return out
