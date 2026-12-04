"""Turn the BIP KIDS worksheet folder into question packs for the app.

    .venv-tools/Scripts/python tool/bip/extract.py "data/3. Tư duy, IQ- BIP KIDS- Lã Thu Hà ( Mẹ Bíp)"

For each worksheet set below it cuts the pictures into
data/content/images/bip/<set>/ and writes data/content/packs/bip_<set>.json
(same format as data/content/questions/*.json). Answers are worked out from
the pictures themselves (see each set), never typed by hand. Packs are
rewritten on every run: put your own edits in data/content/questions/.
"""
from __future__ import annotations

import json
import random
import shutil
import sys
from pathlib import Path

import numpy as np

from pdfcut import (Box, crop, darkness, frames, grid_cells, iou, objects, page_count, parts, render, save,
                    shape_mask, similarity, sort_rows, trim)

ROOT = Path(__file__).resolve().parents[2]
CONTENT = ROOT / 'data' / 'content'
IMAGES = CONTENT / 'images' / 'bip'
PACKS = CONTENT / 'packs'
SRC: Path

rnd = random.Random(7)


def find(*parts: str, start: str | None = None) -> Path:
    """File under SRC whose path contains every part; with [start], whose
    name starts with it exactly."""
    hits = [p for p in SRC.rglob('*') if p.is_file() and all(x.lower() in str(p).lower() for x in parts)
            and (start is None or p.name.startswith(start))]
    if not hits:
        raise FileNotFoundError(' / '.join(parts))
    return sorted(hits)[0]


def rel(path: Path) -> str:
    return path.relative_to(CONTENT).as_posix()


# Games added for the books (not in the original 120): only book questions.
NEW_GAMES = {'L1_G11', 'L1_G12', 'L1_G13', 'L1_G14', 'L2_G11', 'L2_G12', 'L2_G13', 'L2_G14',
             'L3_G11', 'L3_G12', 'L9_G11', 'L9_G12', 'L9_G13', 'L9_G14',
             'L1_G15', 'L1_G16', 'L1_G17', 'L2_G15', 'L2_G16', 'L2_G17', 'L2_G18'}


def write_pack(set_id: str, title: str, targets: dict[str, list], source: list[str], note: str,
               difficulty=None) -> None:
    """One pack file per target game code. [difficulty] gives "do_kho"
    (1 easy, 2 medium, 3 hard: see lib/data/ages.dart) to questions without one."""
    for code, qs in targets.items():
        if not qs:
            continue
        for q in qs:
            if 'do_kho' not in q and difficulty is not None:
                q['do_kho'] = difficulty(q)
        data = {
            '_thong_tin': {
                'bo_cau_hoi': title,
                'nguon': source,
                'ghi_chu': note,
                'tao_boi': 'tool/bip/extract.py (chạy lại sẽ ghi đè file này)',
            },
            'code': code,
            **({'mode': 'custom'} if code in NEW_GAMES else {'mode': 'mix', 'per_lesson': 3}),
            'questions': qs,
        }
        out = PACKS / f'bip_{set_id}_{code}.json'
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_text(json.dumps(data, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
        print(f'  -> {out.relative_to(ROOT)}: {len(qs)} câu')


# ------------------------------------------------------------------ shadows
SHADOW_FILES = [
    ('con_vat', 'Bóc dán bóng con vật', 1, 2),
    ('noi_bong', 'Bóc dán Nối bóng', 1, 2),
    ('quan_ao', 'Bóng quần áo', 1, 2),
    ('dong_vat', 'Trò chơi bóc dán tìm con vật', 1, 3),
    ('con_ong', 'Tìm bóng con ong', 1, 2),
    ('do_an', 'Tìm bóng đồ ăn', 1, 2),
]


def shadows() -> None:
    """Tìm bóng: a page of shadows and a page of pictures in the same grid.

    The pair is the cell at the same position; we keep it only when the
    shadow's outline really fits the picture (shape overlap >= 0.75).
    """
    print('Tìm bóng')
    choice_qs, match_qs, sources = [], [], []
    for set_id, name, p_shadow, p_color in SHADOW_FILES:
        f = find('Nối bóng, Tìm bóng', start=name)
        sources.append(f.name)
        a, b = render(f, p_shadow), render(f, p_color)
        ca, cb = grid_cells(a), grid_cells(b)
        if len(ca) != len(cb) or not ca:
            print('  bỏ qua (lưới không khớp):', f.name)
            continue
        ma = [shape_mask(crop(a, c)) for c in ca]
        mb = [shape_mask(crop(b, c)) for c in cb]
        items = []
        for i in range(len(ca)):
            fit = iou(ma[i], mb[i])
            if fit < 0.75 or darkness(crop(a, ca[i])) < 0.05:
                continue
            sh = IMAGES / 'tim_bong' / set_id / f'{i:02d}_bong.webp'
            co = IMAGES / 'tim_bong' / set_id / f'{i:02d}_hinh.webp'
            save(trim(crop(a, ca[i])), sh, transparent_white=True)
            save(trim(crop(b, cb[i])), co)
            items.append((i, rel(co), rel(sh), ma[i]))
        print(f'  {f.name[:50]}: {len(items)}/{len(ca)} cặp')
        for i, co, sh, m in items:
            # Distractors: the shadows most like this one, but clearly different.
            others = sorted((x for x in items if x[0] != i), key=lambda x: -iou(m, x[3]))
            others = [x for x in others if iou(m, x[3]) < 0.85][:3]
            if len(others) < 3:
                continue
            choice_qs.append({
                'type': 'choice',
                'prompt': 'Đâu là cái bóng của hình này?',
                'image': co,
                'options': [f'img:{sh}'] + [f'img:{x[2]}' for x in others],
                'answer': 0,
                'grid': True,
                'explain': 'Bóng có hình dáng giống hệt hình màu.',
            })
        shuffled = items[:]
        rnd.shuffle(shuffled)
        for k in range(0, len(shuffled) - 2, 4):
            group = shuffled[k:k + 4]
            if len(group) >= 3:
                match_qs.append({
                    'type': 'match',
                    'prompt': 'Nối mỗi hình với cái bóng của nó',
                    'pairs': [[f'img:{x[1]}', f'img:{x[2]}'] for x in group],
                })
    write_pack('tim_bong', 'Tìm bóng - Nối bóng (BIP KIDS)', {'L1_G03': choice_qs, 'L2_G14': match_qs}, sources,
               'Hình màu và bóng nằm cùng ô trên 2 trang; cặp được giữ khi hình dáng trùng khít >= 75%.',
               difficulty=lambda q: 1 if q['type'] == 'choice' or len(q['pairs']) <= 3 else 2)


# ------------------------------------------------------- missing piece (4 copies)
def missing_piece() -> None:
    """Tư duy cắt dán phần còn thiếu: 4 cards with copies of one picture,
    each with a round hole in a different place, and 4 round pieces.

    The hole in card k is intact on the other cards, so the right piece is
    the one most like that spot cut from another card (compared inside the
    circle only). Unsure cases are skipped.
    """
    import cv2
    print('Tìm phần còn thiếu')
    f = find('Tư duy cắt dán phần còn thiếu')
    qs = []
    for p in range(1, page_count(f) + 1):
        img = render(f, p, dpi=150)
        for pi, panel in enumerate(frames(img)):
            region = crop(img, panel.inset(8))
            W = region.shape[1]
            pieces = [b for b in parts(region) if b.x0 > W * 0.65]
            cards = [b for b in frames(region[:, :int(W * 0.65)], min_area=0.08, tol=8)]
            if len(cards) != 4 or len(pieces) != 4:
                print(f'  bỏ qua trang {p} khung {pi}: {len(cards)} thẻ, {len(pieces)} mảnh')
                continue
            # Align the copies on each card's inner white square, then the
            # hole is the round white blob inside it.
            inner, holes = [], []
            for c in cards:
                card = crop(region, c)
                white = (card > 242).all(axis=2).astype(np.uint8)
                n, _, st, _ = cv2.connectedComponentsWithStats(white)
                big = max(range(1, n), key=lambda i: st[i][4])
                x, y, bw, bh, _ = st[big]
                inner.append(card[y:y + bh, x:x + bw])
            side = min(min(c.shape[:2]) for c in inner)
            copies = [c[:side, :side] for c in inner]
            for c in copies:
                # Holes are pure white too, but merged with the square; find
                # them as white areas that the other copies do not have.
                holes.append(None)
            masks = [(c > 242).all(axis=2) for c in copies]
            for k in range(4):
                others = np.logical_or.reduce([masks[j] for j in range(4) if j != k])
                only = (masks[k] & ~others).astype(np.uint8)
                only = cv2.morphologyEx(only, cv2.MORPH_OPEN, np.ones((5, 5), np.uint8))
                n, _, st, _ = cv2.connectedComponentsWithStats(only)
                if n < 2:
                    continue
                i = max(range(1, n), key=lambda i: st[i][4])
                x, y, bw, bh, area = st[i]
                if area < side * side * 0.03:
                    continue
                # The hole is round: use the circle that bounds the blob.
                r = max(bw, bh) // 2
                cx, cy = x + bw // 2, y + bh // 2
                holes[k] = Box(cx - r, cy - r, cx + r, cy + r)
            if None in holes:
                print(f'  bỏ qua trang {p} khung {pi}: không thấy đủ lỗ')
                continue
            piece_imgs = [crop(region, b) for b in sorted(pieces, key=lambda b: b.cy)]
            tag = f'p{p}_{pi}'
            out = IMAGES / 'phan_con_thieu' / tag
            piece_paths = []
            for k, pc in enumerate(piece_imgs):
                pth = out / f'manh_{k}.webp'
                save(trim(pc), pth, max_side=140, transparent_white=True)
                piece_paths.append(rel(pth))
            for k in range(4):
                hb = holes[k]
                donors = [j for j in range(4) if j != k and not _overlap(holes[j], hb)]
                if not donors:
                    continue
                spot = crop(copies[donors[0]], hb)
                scores = [_circle_similarity(spot, trim(pc, pad=0)) for pc in piece_imgs]
                order = sorted(scores)
                ans = int(np.argmax(scores))
                if order[-1] - order[-2] < 0.015:
                    continue  # not sure: skip rather than risk a wrong answer
                pic = out / f'hinh_{k}.webp'
                save(copies[k], pic, max_side=320)
                qs.append({
                    'type': 'choice',
                    'prompt': 'Mảnh ghép nào lấp vừa chỗ trống?',
                    'image': rel(pic),
                    'options': [f'img:{x}' for x in piece_paths],
                    'answer': ans,
                    'grid': True,
                    'explain': 'Nhìn kỹ hoa văn quanh chỗ trống nhé!',
                })
        print(f'  trang {p}: tổng {len(qs)} câu')
    write_pack('phan_con_thieu', 'Tìm phần còn thiếu (BIP KIDS)', {'L2_G03': qs}, [f.name], difficulty=lambda q: 2, note=
               'Đáp án = mảnh giống nhất với chỗ đó trên một bản khác của cùng bức tranh.')


def _circle_similarity(a: np.ndarray, b: np.ndarray, size: int = 48) -> float:
    import cv2
    ra = cv2.resize(a, (size, size), interpolation=cv2.INTER_AREA).astype(float)
    rb = cv2.resize(b, (size, size), interpolation=cv2.INTER_AREA).astype(float)
    yy, xx = np.mgrid[:size, :size]
    m = (xx - size / 2 + 0.5) ** 2 + (yy - size / 2 + 0.5) ** 2 < (size * 0.42) ** 2
    return 1 - float(np.abs(ra - rb)[m].mean()) / 255


def _overlap(a: Box, b: Box) -> bool:
    return not (a.x1 < b.x0 or b.x1 < a.x0 or a.y1 < b.y0 or b.y1 < a.y0)


# ------------------------------------------------------------- 542 IQ book
IQ542_ANSWERS = ROOT / 'tool' / 'bip' / 'answers_542.json'


def iq542_cut() -> None:
    """Cut every page of "542 câu tư duy": puzzle on top, options A-D below.

    The book has no answer key: answers live in tool/bip/answers_542.json
    (page -> "A".."D", or "?" when unsure) and only answered pages become
    questions. Option tiles keep their printed letters, so "shuffle" is off.
    """
    f = find('542 câu tư duy')
    out = IMAGES / 'iq542'
    k = 1.5  # coordinates below were measured at 100 dpi; render at 150
    for p in range(1, page_count(f) + 1):
        img = render(f, p, dpi=150)
        card = img[int(192 * k):int(978 * k), int(20 * k):int(806 * k)]
        save(trim(card[int(146 * k):int(548 * k), int(44 * k):int(742 * k)], tol=12), out / f'{p:03d}_de.webp', max_side=520)
        for i in range(4):
            x0 = int((57 + i * 168 + 6) * k)
            x1 = int((57 + (i + 1) * 168 - 6) * k)
            tile = card[int(568 * k):int(724 * k), x0:x1]
            save(tile, out / f'{p:03d}_{"ABCD"[i]}.webp', max_side=200)
    print(f'  đã cắt {page_count(f)} trang')


def iq542() -> None:
    print('542 câu tư duy')
    if not (IMAGES / 'iq542' / '001_de.webp').exists():
        iq542_cut()
    answers = json.loads(IQ542_ANSWERS.read_text(encoding='utf-8')) if IQ542_ANSWERS.exists() else {}
    by_level: dict[str, list] = {}
    for page, info in sorted(answers.items(), key=lambda kv: int(kv[0])):
        ans = info['answer'] if isinstance(info, dict) else info
        if ans not in ('A', 'B', 'C', 'D'):
            continue
        p = int(page)
        code = info.get('game', 'L9_G05') if isinstance(info, dict) else 'L9_G05'
        q = {
            'type': 'choice',
            'prompt': info.get('prompt', 'Chọn hình đúng thay cho dấu ?') if isinstance(info, dict) else 'Chọn hình đúng thay cho dấu ?',
            'image': f'images/bip/iq542/{p:03d}_de.webp',
            'options': [f'img:images/bip/iq542/{p:03d}_{x}.webp' for x in 'ABCD'],
            'answer': 'ABCD'.index(ans),
            'grid': True,
            'shuffle': False,
            '_trang': p,
        }
        if isinstance(info, dict) and info.get('explain'):
            q['explain'] = info['explain']
        by_level.setdefault(code, []).append(q)
    write_pack('iq542', '542 câu tư duy (Cerebral Neurotrainer)', by_level, [find('542 câu tư duy').name],
               'Đáp án do người soạn giải, lưu ở tool/bip/answers_542.json.', difficulty=lambda q: 3)


# -------------------------------------------------- shadows anywhere in a file
SHADOW_MORE = ['Nối bóng 1', 'Nối bóng 6', 'Nối bóng động vật', 'ShadowMatchingWorksheetFree', 'Bóc dán Bóng động vật trên tàu',
               'Bóc dán nối bóng Mèo', 'Bóc dán Tìm bóng 1', 'Bóc dán Tìm bóng 3', 'Bóc dán Bóng hình dạng', 'Bóng hình dạng',
               'Tìm bóng con vật']


def shadows_more() -> None:
    """Tìm bóng (more files): shadows and pictures anywhere in the file.

    Every picture is classed as a shadow (one flat dark colour) or not, then
    each shadow is paired with the picture of the same outline. A pair is
    kept only when it fits >= 90% and clearly better than any other picture.
    """
    from shadowmine import pairs
    print('Tìm bóng (thêm)')
    qs, rev, match_qs, sources = [], [], [], []
    seen = set()
    for n, name in enumerate(SHADOW_MORE):
        for f in sorted(p for p in SRC.rglob('*') if p.is_file() and p.name.startswith(name) and p.suffix.lower() == '.pdf'):
            if f in seen:
                continue
            seen.add(f)
            sources.append(f.name)
            items = []
            for i, (co, sh, m, fit) in enumerate(pairs(f, min_fit=0.9)):
                if (shape_mask(co) > 0).mean() > 0.95:
                    continue  # a plain square: too easy and often a frame
                d = IMAGES / 'tim_bong2' / f'{n:02d}_{len(seen)}'
                save(co, d / f'{i:02d}_hinh.webp')
                save(sh, d / f'{i:02d}_bong.webp', transparent_white=True)
                items.append((i, rel(d / f'{i:02d}_hinh.webp'), rel(d / f'{i:02d}_bong.webp'), m))
            print(f'  {f.name[:50]}: {len(items)} cặp')
            for i, co, sh, m in items:
                others = sorted((x for x in items if x[0] != i), key=lambda x: -iou(m, x[3]))
                others = [x for x in others if iou(m, x[3]) < 0.85][:3]
                if len(others) < 2:
                    continue
                qs.append({'type': 'choice', 'prompt': 'Đâu là cái bóng của hình này?', 'image': co,
                           'options': [f'img:{sh}'] + [f'img:{x[2]}' for x in others], 'answer': 0, 'grid': True,
                           'explain': 'Bóng có hình dáng giống hệt hình màu.'})
                rev.append({'type': 'choice', 'prompt': 'Cái bóng này là của hình nào?', 'image': sh,
                            'options': [f'img:{co}'] + [f'img:{x[1]}' for x in others], 'answer': 0, 'grid': True,
                            'explain': 'Hình màu có cùng hình dáng với cái bóng.'})
            group = items[:]
            rnd.shuffle(group)
            for k in range(0, len(group) - 2, 4):
                g = group[k:k + 4]
                if len(g) >= 3:
                    match_qs.append({'type': 'match', 'prompt': 'Nối mỗi hình với cái bóng của nó',
                                     'pairs': [[f'img:{x[1]}', f'img:{x[2]}'] for x in g]})
    write_pack('tim_bong2', 'Tìm bóng - nhiều sách (BIP KIDS)', {'L1_G03': qs, 'L1_G14': rev, 'L2_G14': match_qs}, sources,
               'Bóng = hình một màu tối; ghép với hình màu cùng đường viền (khớp >= 90% và hơn hẳn các hình khác).',
               difficulty=lambda q: 1 if q['type'] == 'choice' or len(q['pairs']) <= 3 else 2)


# ------------------------------------------------------------------- halves
HALF_FILES = [
    # (name start, [(card pages, page of cut-out halves)])
    ('Tìm phần còn lại của que kem', [((1, 2), 3)]),
    ('Ghép phần quả cầu còn thiếu', [((1,), 2), ((3,), 4)]),
]


def halves() -> None:
    """Ghép nửa hình: cards with the left half drawn + a page of right halves.

    A card is paired with the half whose cut edge has the same colours,
    kept only when the edges really match (difference < 70).
    """
    from halves import cards_and_halves, pair_up
    print('Ghép nửa hình')
    qs, match_qs, sources = [], [], []
    for n, (name, groups) in enumerate(HALF_FILES):
        f = find(start=name)
        sources.append(f.name)
        items = []
        for cps, hp in groups:
            cards, hs = cards_and_halves(f, cps, hp)
            lefts, pr = pair_up(cards, hs)
            for i, j, dist, _ in pr:
                if dist >= 70:
                    continue
                d = IMAGES / 'nua_hinh' / f'{n}'
                k = len(items)
                save(lefts[i], d / f'{k:02d}_trai.webp')
                save(hs[j], d / f'{k:02d}_phai.webp')
                items.append((rel(d / f'{k:02d}_trai.webp'), rel(d / f'{k:02d}_phai.webp')))
        print(f'  {f.name[:50]}: {len(items)} cặp')
        for k, (le, ri) in enumerate(items):
            others = rnd.sample([x for x in items if x[1] != ri], 3)
            qs.append({'type': 'choice', 'prompt': 'Chọn nửa còn lại của hình', 'image': le,
                       'options': [f'img:{ri}'] + [f'img:{x[1]}' for x in others], 'answer': 0, 'grid': True,
                       'explain': 'Hai nửa khớp nhau ở đường cắt: cùng màu, cùng hoa văn.'})
        group = items[:]
        rnd.shuffle(group)
        for k in range(0, len(group) - 2, 4):
            g = group[k:k + 4]
            if len(g) >= 3:
                match_qs.append({'type': 'match', 'prompt': 'Nối hai nửa của cùng một hình',
                                 'pairs': [[f'img:{a}', f'img:{b}'] for a, b in g]})
    write_pack('nua_hinh', 'Ghép nửa hình (BIP KIDS)', {'L1_G04': qs + match_qs}, sources, difficulty=lambda q: 1 if q['type'] == 'choice' else 2, note=
               'Nửa trái trên thẻ được ghép với nửa phải có màu dọc đường cắt trùng nhau.')


# ------------------------------------------------------------- pattern rows
PATTERN_FILES = [
    # (set name, folder part, file name start, how strips are found)
    ('domino', 'IQ, logic', '4. Domino', 'rects'),
    ('abby', 'quy luật', 'Tư duy Tìm hình theo quy luật', 'grid'),
    ('quy_luat', 'quy luật', 'Tìm hình theo quy luật.pdf', 'rects'),
]
PATTERN_NAMES = {2: 'AB', 3: 'ba hình', 4: 'bốn hình'}


def patterns() -> None:
    """Dãy quy luật: rows of pictures that repeat.

    Pictures in a row are grouped by look (shape + colour); the row is kept
    only when the groups repeat with a period of 2, 3 or 4, so the next
    picture is known for sure. Each row gives "what comes next" questions
    (cut at two places) and a "find the odd one" question.
    """
    from patterns import compose
    from pdfcut import fg_similarity, grid_cells, items_in, labels_of, period_labels, rects
    print('Dãy quy luật')
    out: dict[str, list] = {'L7_G01': [], 'L7_G02': [], 'L7_G06': []}
    sources = []
    for set_id, folder, start, how in PATTERN_FILES:
        try:
            f = find(folder, start=start)
        except FileNotFoundError:
            print('  không thấy', start)
            continue
        sources.append(f.name)
        found = 0
        for page in range(1, page_count(f) + 1):
            img = render(f, page, dpi=120)
            boxes = rects(img) if how == 'rects' else grid_cells(img)
            rows = []
            for b in boxes:
                if not 2.5 < b.w / b.h < 14:
                    continue
                it = items_in(crop(img, b.inset(3)))
                if len(it) < 4:
                    continue
                # Two pictures stuck together look twice as wide: skip the row.
                ws = sorted(x.shape[1] / x.shape[0] for x in it)
                if ws[-1] > 1.6 * ws[len(ws) // 2]:
                    continue
                lab = labels_of(it)
                p = period_labels(lab)
                if p:
                    rows.append((it, lab, p))
            for r, (it, lab, p) in enumerate(rows):
                d = IMAGES / 'quy_luat' / set_id / f'{page:02d}_{r}'
                reps = {}
                for i, l in enumerate(lab):
                    if l not in reps:
                        reps[l] = d / f'h{l}.webp'
                        save(trim(it[i], pad=4), reps[l], max_side=160)
                # Pictures from other rows of the page, as extra wrong answers.
                firsts = [it[lab.index(l)] for l in reps]
                extra = []
                for k, (it2, _, _) in enumerate(rows):
                    x = it2[0]
                    if k != r and all(fg_similarity(x, y) < 0.8 for y in firsts + extra):
                        extra.append(x)
                for j, x in enumerate(extra[:2]):
                    save(trim(x, pad=4), d / f'x{j}.webp', max_side=160)
                wrong_more = [f'img:{rel(d / f"x{j}.webp")}' for j in range(min(2, len(extra)))]
                code = 'L7_G01' if p == 2 else 'L7_G02'
                for k in sorted({len(it), len(it) - 1}):
                    if k < p + 2:
                        continue
                    seq = d / f'day{k}.webp'
                    seq.parent.mkdir(parents=True, exist_ok=True)
                    im = compose(it[:k])
                    im.thumbnail((900, 200))
                    im.save(seq, 'WEBP', quality=82, method=6)
                    ans = lab[k] if k < len(lab) else lab[k - p]
                    opts = [f'img:{rel(reps[ans])}'] + [f'img:{rel(reps[l])}' for l in reps if l != ans]
                    opts += wrong_more[:max(0, 3 - len(opts))]
                    out[code].append({
                        'type': 'choice',
                        'prompt': 'Hình nào đến tiếp theo?',
                        'image': rel(seq),
                        'options': opts[:4],
                        'answer': 0,
                        'grid': True,
                        'explain': f'Dãy lặp lại từng nhóm {PATTERN_NAMES[p]}.',
                    })
                    found += 1
                # Find the mistake: change one picture (not in the first group).
                if len(it) >= 2 * p and len(reps) >= 2:
                    i = rnd.randrange(p, len(it))
                    bad = rnd.choice([l for l in reps if l != lab[i]])
                    cells = [f'img:{rel(reps[l])}' for l in lab]
                    cells[i] = f'img:{rel(reps[bad])}'
                    out['L7_G06'].append({
                        'type': 'select',
                        'prompt': 'Hình nào đặt sai quy luật?',
                        'cells': cells,
                        'targets': [i],
                        'cols': len(cells) if len(cells) <= 6 else (len(cells) + 1) // 2,
                        'one': True,
                        'explain': f'Dãy lặp lại từng nhóm {PATTERN_NAMES[p]}.',
                    })
                    found += 1
        print(f'  {f.name[:50]}: {found} câu')
    write_pack('quy_luat', 'Dãy quy luật (BIP KIDS)', out, sources,
               'Hình trong mỗi dãy được nhóm theo hình dáng + màu; chỉ giữ dãy lặp đúng chu kỳ 2, 3 hoặc 4.',
               difficulty=_pattern_difficulty)


def _pattern_difficulty(q: dict) -> int:
    """AB 1, ABC/AAB 2, AABB 3; finding the mistake is one step harder."""
    base = 1 if 'AB.' in q['explain'] else 2 if 'ba hình' in q['explain'] else 3
    return min(3, base + (q['type'] == 'select'))


def picture_games() -> None:
    """Trò chơi dựng lại từ hình trong sách (xem tool/bip/games.py)."""
    import games
    print('Trò chơi từ kho hình')
    out = games.build(random.Random(11))
    write_pack('tro_choi', 'Trò chơi từ kho hình sách (BIP KIDS)', out, ['tool/bip/library.json'],
               'Hình cắt từ các sách tìm bóng, gán nhóm/tên bằng tay; câu hỏi dựng lại theo các dạng bài trong thư mục sách.')


def color_games() -> None:
    """Màu sắc - hình khối, sắp xếp theo mẫu, sudoku dễ, tìm điểm khác biệt (tool/bip/colorgames.py)."""
    import colorgames
    print('Màu sắc, hình khối, theo mẫu, sudoku, khác biệt')
    out = colorgames.build(SRC, random.Random(12))
    write_pack('mau_sac', 'Màu sắc, hình khối, theo mẫu, sudoku, điểm khác biệt (BIP KIDS)', out,
               ['2. Màu sắc- Hình khối', '11. Sắp xếp theo mẫu', '12. Sudoku', '13. Tìm điểm, hình khác biệt'],
               'Hình màu cắt từ trang bóc dán, màu tự nhận (tool/bip/colors.py); hình khối vẽ bằng code.')


SETS = {'mau_sac': color_games, 'tro_choi': picture_games, 'nua_hinh': halves, 'tim_bong': shadows, 'tim_bong2': shadows_more, 'quy_luat': patterns, 'phan_con_thieu': missing_piece, 'iq542': iq542}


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
    global SRC
    SRC = Path(sys.argv[1]).resolve()
    only = sys.argv[2:] or list(SETS)
    for s in only:
        if s != 'iq542':
            shutil.rmtree(IMAGES / s, ignore_errors=True)
        for old in PACKS.glob(f'bip_{s}_*.json'):
            old.unlink()
        SETS[s]()
    update_pubspec()


if __name__ == '__main__':
    main()
