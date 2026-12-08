"""Question packs made only from licensed pictures (no book pages).

    .venv-tools/Scripts/python tool/own/library.py   # once: download the pictures
    .venv-tools/Scripts/python tool/own/build.py [set ...]

Pictures: Noto emoji (Apache 2.0, tool/own/library.py) and pictures drawn
in code. Every question is generated here, so the answer is always known.
Writes data/content/packs/own_<set>_<code>.json and data/content/images/own/<set>/,
then lists the image folders in pubspec.yaml. Packs are rewritten on every
run: put your own edits in data/content/questions/.

Sets:
  tro_choi  memory, flashlight, find the same, count, sort, sudoku, maze... (games.py)
  mau_sac   colours, shapes, copy the model, sudoku, spot the difference (colorgames.py)
  tim_bong  find the shadow (L1_G03, L1_G14, L2_G14)
  nua_hinh  find the other half (L1_G04)
  quy_luat  what comes next / find the mistake (L7_G01, L7_G02, L7_G06)
"""
from __future__ import annotations

import json
import random
import shutil
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, str(Path(__file__).parent))
from games import Pic, load, unique_names  # noqa: E402
from library import CONTENT, ROOT  # noqa: E402

IMAGES = CONTENT / 'images' / 'own'
PACKS = CONTENT / 'packs'
FONT = ROOT / 'assets' / 'fonts' / 'Nunito-ExtraBold.ttf'
SOURCE = ['Hình emoji Noto (Apache License 2.0, xem data/content/images/own/NOTICE.txt)', 'Hình vẽ bằng code']

# Games added later (not in the original 120): only these questions.
NEW_GAMES = {'L1_G11', 'L1_G12', 'L1_G13', 'L1_G14', 'L2_G11', 'L2_G12', 'L2_G13', 'L2_G14',
             'L3_G11', 'L3_G12', 'L9_G11', 'L9_G12', 'L9_G13', 'L9_G14',
             'L1_G15', 'L1_G16', 'L1_G17', 'L2_G15', 'L2_G16', 'L2_G17', 'L2_G18'}

rnd = random.Random(7)


def rel(p: Path) -> str:
    return p.relative_to(CONTENT).as_posix()


def write_pack(set_id: str, title: str, targets: dict[str, list], note: str, difficulty=None) -> None:
    for code, qs in sorted(targets.items()):
        if not qs:
            continue
        for q in qs:
            if 'do_kho' not in q and difficulty is not None:
                q['do_kho'] = difficulty(q)
        data = {
            '_thong_tin': {
                'bo_cau_hoi': title,
                'nguon': SOURCE,
                'ghi_chu': note,
                'tao_boi': 'tool/own/build.py (chạy lại sẽ ghi đè file này)',
            },
            'code': code,
            **({'mode': 'custom'} if code in NEW_GAMES else {'mode': 'mix', 'per_lesson': 3}),
            'questions': qs,
        }
        out = PACKS / f'own_{set_id}_{code}.json'
        out.write_text(json.dumps(data, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
        print(f'  -> {out.relative_to(ROOT)}: {len(qs)} câu')


def save(im: Image.Image, path: Path, size: int = 240) -> str:
    path.parent.mkdir(parents=True, exist_ok=True)
    im = im.copy()
    im.thumbnail((size, size), Image.LANCZOS)
    im.save(path, 'WEBP', quality=86, method=6)
    return rel(path)


def mask(p: Pic):
    import numpy as np
    return np.array(p.img.split()[3]) > 40


def outline_iou(a: Pic, b: Pic, n: int = 64) -> float:
    """How much two outlines overlap once both are squeezed to n x n."""
    import numpy as np
    ma = np.array(a.img.split()[3].resize((n, n))) > 40
    mb = np.array(b.img.split()[3].resize((n, n))) > 40
    return (ma & mb).sum() / max(1, (ma | mb).sum())


def named() -> list[Pic]:
    return [p for p in unique_names(load()) if p.group != 'hinh']


# ------------------------------------------------------------------ shadows
def shadows() -> None:
    """Tìm bóng: each picture as one flat dark shape. Wrong answers are
    pictures whose outline differs clearly (overlap < 80%)."""
    print('Tìm bóng')
    d = IMAGES / 'tim_bong'
    pics = named()
    sil: dict[str, str] = {}
    for i, p in enumerate(pics):
        a = p.img.split()[3].point(lambda v: 255 if v > 40 else 0)
        dark = Image.new('RGBA', p.img.size, (55, 60, 80, 255))
        im = Image.new('RGBA', p.img.size, (0, 0, 0, 0))
        im.paste(dark, mask=a)
        sil[p.name] = save(im, d / f'{i:03d}_bong.webp')
    qs, rev, match_qs = [], [], []
    for p in pics:
        same = [x for x in pics if x is not p and x.group == p.group and outline_iou(p, x) < 0.8]
        far = [x for x in pics if x is not p and x.group != p.group and outline_iou(p, x) < 0.8]
        # Easy: wrong answers from other groups; harder: same group (similar shapes).
        hard = len(same) >= 3 and rnd.random() < 0.5
        others = unique_names(rnd.sample(same if hard else far, len(same if hard else far)))[:3]
        if len(others) < 3:
            continue
        lvl = 2 if hard else 1
        qs.append({'type': 'choice', 'prompt': 'Đâu là cái bóng của hình này?', 'image': p.path,
                   'options': [f'img:{sil[p.name]}'] + [f'img:{sil[x.name]}' for x in others], 'answer': 0, 'grid': True,
                   'explain': f'Bóng có hình dáng giống hệt {p.name}.', 'do_kho': lvl})
        rev.append({'type': 'choice', 'prompt': 'Cái bóng này là của hình nào?', 'image': sil[p.name],
                    'options': [p.token] + [x.token for x in others], 'answer': 0, 'grid': True,
                    'explain': f'Đó là bóng của {p.name}.', 'do_kho': lvl})
    for k in range(60):
        n = 3 if k % 2 == 0 else 4
        g = unique_names(rnd.sample(pics, len(pics)))[:n]
        match_qs.append({'type': 'match', 'prompt': 'Nối mỗi hình với cái bóng của nó',
                         'pairs': [[x.token, f'img:{sil[x.name]}'] for x in g], 'do_kho': 1 if n == 3 else 2})
    write_pack('tim_bong', 'Tìm bóng - Nối bóng', {'L1_G03': qs, 'L1_G14': rev, 'L2_G14': match_qs},
               'Bóng = hình emoji tô một màu tối; đáp án sai có đường viền khác rõ (trùng < 80%).')


# ------------------------------------------------------------------- halves
def halves() -> None:
    """Ghép nửa hình: the left half shown, find its right half."""
    print('Ghép nửa hình')
    d = IMAGES / 'nua_hinh'
    pics = [p for p in named() if p.img.width >= 120]
    parts = {}
    for i, p in enumerate(pics):
        w, h = p.img.size
        parts[p.name] = (save(p.img.crop((0, 0, w // 2, h)), d / f'{i:03d}_trai.webp'),
                         save(p.img.crop((w // 2, 0, w, h)), d / f'{i:03d}_phai.webp'))
    qs, match_qs = [], []
    for p in pics:
        hard = rnd.random() < 0.5
        pool = [x for x in pics if x is not p and (x.group == p.group) == hard]
        others = unique_names(rnd.sample(pool, len(pool)))[:3]
        if len(others) < 3:
            continue
        qs.append({'type': 'choice', 'prompt': 'Chọn nửa còn lại của hình', 'image': parts[p.name][0],
                   'options': [f'img:{parts[p.name][1]}'] + [f'img:{parts[x.name][1]}' for x in others],
                   'answer': 0, 'grid': True, 'explain': f'Hai nửa ghép lại thành {p.name}.', 'do_kho': 2 if hard else 1})
    for k in range(40):
        n = 3 if k % 2 == 0 else 4
        g = unique_names(rnd.sample(pics, len(pics)))[:n]
        match_qs.append({'type': 'match', 'prompt': 'Nối hai nửa của cùng một hình',
                         'pairs': [[f'img:{parts[x.name][0]}', f'img:{parts[x.name][1]}'] for x in g], 'do_kho': 2})
    write_pack('nua_hinh', 'Ghép nửa hình', {'L1_G04': qs + match_qs}, 'Hình emoji cắt đôi theo chiều dọc.')


# ------------------------------------------------------------- pattern rows
# Repeating units: letters stand for different pictures.
UNITS = {'AB': 1, 'ABC': 2, 'AAB': 2, 'ABB': 2, 'AABB': 3, 'ABCD': 3}
UNIT_NAMES = {'AB': 'hai hình', 'ABC': 'ba hình', 'AAB': 'ba hình', 'ABB': 'ba hình', 'AABB': 'bốn hình', 'ABCD': 'bốn hình'}


def compose(pics: list[Pic], h: int = 90, gap: int = 10) -> Image.Image:
    """Row of pictures followed by a dashed ? box."""
    box = h
    w = (h + gap) * len(pics) + gap * 2 + box
    sheet = Image.new('RGB', (w, h + 2 * gap), 'white')
    x = gap
    for p in pics:
        im = p.img.copy()
        im.thumbnail((h, h), Image.LANCZOS)
        sheet.paste(im, (x + (h - im.width) // 2, gap + (h - im.height) // 2), im)
        x += h + gap
    d = ImageDraw.Draw(sheet)
    c = (28, 176, 246)
    for k in range(0, box, 12):
        d.line([(x + k, gap), (x + min(k + 6, box), gap)], fill=c, width=3)
        d.line([(x + k, gap + box), (x + min(k + 6, box), gap + box)], fill=c, width=3)
        d.line([(x, gap + k), (x, gap + min(k + 6, box))], fill=c, width=3)
        d.line([(x + box, gap + k), (x + box, gap + min(k + 6, box))], fill=c, width=3)
    d.text((x + box / 2, gap + box / 2), '?', fill=c, font=ImageFont.truetype(str(FONT), int(h * 0.6)), anchor='mm')
    return sheet


def patterns() -> None:
    print('Dãy quy luật')
    d = IMAGES / 'quy_luat'
    pics = named()
    out: dict[str, list] = {'L7_G01': [], 'L7_G02': [], 'L7_G06': []}
    for k in range(160):
        unit = list(UNITS)[k % len(UNITS)]
        kinds = sorted(set(unit))
        chosen = unique_names(rnd.sample(pics, len(pics)))[:len(kinds) + 2]
        pic = dict(zip(kinds, chosen))
        extra = chosen[len(kinds):]
        reps = 2 if len(unit) >= 3 else 3
        seq = (unit * (reps + 1))
        shown = len(unit) * reps + rnd.randrange(len(unit))  # stop anywhere in the next round
        ans = pic[seq[shown]]
        src = save(compose([pic[c] for c in seq[:shown]]), d / f'{k:03d}.webp', size=900)
        opts = [ans] + [x for x in pic.values() if x is not ans] + extra
        code = 'L7_G01' if unit == 'AB' else 'L7_G02'
        out[code].append({'type': 'choice', 'prompt': 'Hình nào đến tiếp theo?', 'image': src,
                          'options': [x.token for x in opts[:4]], 'answer': 0, 'grid': True,
                          'explain': f'Dãy lặp lại từng nhóm {UNIT_NAMES[unit]}.', 'do_kho': UNITS[unit]})
        # Find the mistake: change one picture after the first round.
        cells = [pic[c] for c in seq[:len(unit) * reps]]
        i = rnd.randrange(len(unit), len(cells))
        cells[i] = rnd.choice([x for x in pic.values() if x is not cells[i]])
        out['L7_G06'].append({'type': 'select', 'prompt': 'Hình nào đặt sai quy luật?', 'cells': [x.token for x in cells],
                              'targets': [i], 'cols': len(cells) if len(cells) <= 6 else (len(cells) + 1) // 2,
                              'one': True, 'explain': f'Dãy lặp lại từng nhóm {UNIT_NAMES[unit]}.',
                              'do_kho': min(3, UNITS[unit] + 1)})
    write_pack('quy_luat', 'Dãy quy luật', out, 'Dãy hình emoji lặp theo nhóm AB, ABC, AAB, ABB, AABB, ABCD.')


def picture_games() -> None:
    import games
    print('Trò chơi từ kho hình')
    write_pack('tro_choi', 'Trò chơi từ kho hình', games.build(random.Random(11)),
               'Câu hỏi sinh tự động từ kho hình emoji (lật thẻ, đèn pin, đếm, phân loại, sudoku, mê cung, ghép hình...).')


def color_games() -> None:
    import colorgames
    print('Màu sắc, hình khối, theo mẫu, sudoku, khác biệt')
    write_pack('mau_sac', 'Màu sắc, hình khối, theo mẫu, sudoku, điểm khác biệt', colorgames.build(random.Random(12)),
               'Đồ vật màu và hình khối vẽ bằng code; hình khác từ kho emoji.')


SETS = {'tro_choi': picture_games, 'mau_sac': color_games, 'tim_bong': shadows, 'nua_hinh': halves, 'quy_luat': patterns}

BEGIN = '    # >>> thư mục ảnh (tool/bip/extract.py tự cập nhật)'
END = '    # <<< thư mục ảnh'


def update_pubspec() -> None:
    """Flutter only bundles the folders listed in pubspec.yaml, not their
    sub-folders: list every folder under data/content/images/."""
    pub = ROOT / 'pubspec.yaml'
    text = pub.read_text(encoding='utf-8')
    dirs = sorted(d for d in (CONTENT / 'images').rglob('*') if d.is_dir() and any(f.is_file() for f in d.iterdir()))
    block = '\n'.join([BEGIN] + [f'    - {d.relative_to(ROOT).as_posix()}/' for d in dirs] + [END])
    if BEGIN in text:
        a = text.index(BEGIN)
        b = text.index(END) + len(END)
        text = text[:a] + block + text[b:]
    else:
        anchor = '    - data/content/videos/\n'
        text = text.replace(anchor, anchor + block + '\n', 1)
    pub.write_text(text, encoding='utf-8')
    print(f'pubspec.yaml: {len(dirs)} thư mục ảnh')


def main() -> None:
    only = sys.argv[1:] or list(SETS)
    for s in only:
        shutil.rmtree(IMAGES / s, ignore_errors=True)
        for old in PACKS.glob(f'own_{s}_*.json'):
            old.unlink()
        SETS[s]()
    update_pubspec()


if __name__ == '__main__':
    main()
