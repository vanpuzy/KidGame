"""Creates the editable content folder data/content/.

Only files that do not exist yet are written, so running it again never
overwrites your edits. Run from the project root:

    python tool/gen_content.py
"""
import json
import re
import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / 'data' / 'content'
PLAN = ROOT / 'data' / '120_logic_language_games_3_6yo_v2.json'


def write_new(path: Path, text: str) -> None:
    if path.exists():
        print(f'giữ nguyên  {path.relative_to(ROOT)}')
        return
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding='utf-8', newline='\n')
    print(f'đã tạo      {path.relative_to(ROOT)}')


def dump(obj) -> str:
    return json.dumps(obj, ensure_ascii=False, indent=2) + '\n'


# ---------------------------------------------------------------- media.json
_BASE = '[\U0001F300-\U0001FAFF☀-➿⬀-⯿⌀-⏿]'
# One emoji: a base, an optional variation selector or skin tone, and
# optional zero-width-joined parts. Runs like 🍬🍬🍬 are not one emoji.
EMOJI = re.compile(_BASE + r'[️\U0001F3FB-\U0001F3FF]?(?:‍' + _BASE + r'️?)*')

# Names for pictures used by the games that have no built-in name.
EXTRA_NAMES = {
    '✅': ('dấu đúng', 'check mark'),
    '❌': ('dấu sai', 'cross mark'),
    '⚠️': ('biển báo', 'warning sign'),
    '🪜': ('cái thang', 'ladder'),
    '⚪': ('hình tròn trắng', 'white circle'),
    '🛤️': ('đường ray', 'railway'),
    '❓': ('dấu hỏi', 'question mark'),
    '🔊': ('cái loa', 'speaker'),
    '🔢': ('các con số', 'numbers'),
    '🔤': ('các chữ cái', 'letters'),
    '✨': ('lấp lánh', 'sparkles'),
    '🏃': ('bạn nhỏ chạy', 'runner'),
    '🤸': ('bạn nhỏ nhào lộn', 'cartwheel'),
    '🎤': ('cái micro', 'microphone'),
    '🏊': ('bạn nhỏ bơi', 'swimmer'),
    '📖': ('quyển sách', 'book'),
    '🧁': ('bánh cupcake', 'cupcake'),
    '🐈': ('con mèo', 'cat'),
    '🐕': ('con chó', 'dog'),
    '🐁': ('con chuột', 'mouse'),
    '🐇': ('con thỏ', 'rabbit'),
    '🏜️': ('sa mạc', 'desert'),
    '🍚': ('bát cơm', 'rice'),
    '🦷': ('cái răng', 'tooth'),
    '🌱': ('cây mầm', 'sprout'),
    '🫘': ('hạt đậu', 'beans'),
    '🧼': ('bánh xà phòng', 'soap'),
    '🫧': ('bong bóng xà phòng', 'bubbles'),
    '🚿': ('vòi hoa sen', 'shower'),
    '🧻': ('cuộn giấy', 'paper roll'),
    '🕳️': ('cái hố', 'hole'),
    '🪞': ('cái gương', 'mirror'),
    '🪮': ('cái lược', 'comb'),
    '🛣️': ('con đường', 'road'),
    '➕': ('dấu cộng', 'plus'),
    '💥': ('tiếng nổ', 'boom'),
    '💖': ('trái tim', 'heart'),
    '🙂': ('mặt cười', 'smiling face'),
    '💵': ('tờ tiền', 'banknote'),
    '🔐': ('ổ khóa', 'lock'),
    '🗝️': ('chìa khóa cổ', 'old key'),
    '🧰': ('hộp đồ nghề', 'toolbox'),
    '💎': ('viên kim cương', 'gem'),
}

def media() -> dict:
    content = (ROOT / 'lib' / 'data' / 'content.dart').read_text(encoding='utf-8')
    names = content[content.index('const _names'):content.index('final Map<String, (String, String)> emojiNames')]
    items = {}
    for e, vi, en in re.findall(r"\('([^']+)', '([^']*)', '([^']*)'\)", names):
        items.setdefault(e, {'vi': vi, 'en': en, 'image': ''})
    # Other pictures used by the games that have no name yet.
    for f in sorted((ROOT / 'lib' / 'data').rglob('*.dart')):
        for e in EMOJI.findall(f.read_text(encoding='utf-8')):
            vi, en = EXTRA_NAMES.get(e, ('', ''))
            items.setdefault(e, {'vi': vi, 'en': en, 'image': ''})
    return {
        '_huong_dan': [
            'Mỗi mục là một hình đang dùng trong game (emoji) hoặc một tên riêng do bạn đặt (vd. "bo_sua").',
            'vi / en: tên đọc to và dùng trong câu hỏi. Để trống = giữ tên có sẵn trong app.',
            'image: đường dẫn ảnh trong data/content/ (vd. "images/bo_sua.png") hoặc link https://...',
            'Có image thì ảnh này thay cho emoji ở MỌI trò chơi. Để trống = vẫn dùng emoji.',
            'Thêm ảnh mới vào data/content/images/ rồi khởi động lại app (không cần sửa code).',
        ],
        'items': items,
    }


# ------------------------------------------------------- questions/<code>.json
EXAMPLE_L1_G01 = [
    {
        'type': 'choice',
        'prompt': 'Con vật nào kêu “ùm bò”?',
        'options': ['🐄', '🐶', '🐱', '🐷'],
        'answer': '🐄',
        'explain': 'Bò sữa kêu “ùm bò”.',
    },
    {
        'type': 'truefalse',
        'prompt': 'Con vật trong tranh là con mèo. Đúng hay sai?',
        'picture': '🐶',
        'answer': False,
        'explain': 'Đây là con chó.',
    },
]


def question_files(plan: dict) -> None:
    for level in plan['levels']:
        for g in level['games']:
            data = {
                '_thong_tin': {
                    'cap_do': level['level'],
                    'ten_tro_choi': g['title'],
                    'chuong': g['chapter'],
                    'cach_choi': g['mechanic'],
                    'vi_du': g['example'],
                    'ghi_chu': 'Phần _thong_tin chỉ để tham khảo, app không dùng. Xem data/content/README.md.',
                },
                'code': g['code'],
                'mode': 'generated',
                'questions': EXAMPLE_L1_G01 if g['code'] == 'L1_G01' else [],
            }
            write_new(OUT / 'questions' / f"{g['code']}.json", dump(data))


TEMPLATE = {
    '_thong_tin': 'File mẫu: có đủ các dạng câu hỏi. Tên bắt đầu bằng _ nên app bỏ qua file này.',
    'code': 'L1_G01',
    'mode': 'custom',
    'count': 5,
    'questions': [
        {'type': 'choice', 'prompt': 'Đâu là quả táo?', 'options': ['🍎', '🍌', '🍇'], 'answer': '🍎'},
        {'type': 'choice', 'prompt': 'Đây là con gì?', 'image': 'images/_mau.png',
         'options': ['con mèo', 'con chó', 'con gà'], 'answer': 'con mèo', 'grid': False},
        {'type': 'choice', 'prompt': 'Bạn nhỏ trong video đang làm gì?', 'video': 'videos/vi_du.mp4',
         'options': ['đá bóng', 'ngủ', 'ăn cơm'], 'answer': 0},
        {'type': 'choice', 'prompt': 'Chọn hình giống mẫu', 'picture': 'img:images/_mau.png',
         'options': ['img:images/_mau.png', '🍌', '🍇'], 'answer': 0},
        {'type': 'truefalse', 'prompt': 'Quả chanh có vị ngọt.', 'answer': False, 'explain': 'Quả chanh có vị chua.'},
        {'type': 'fill', 'prompt': 'Điền từ còn thiếu', 'picture': '🐟',
         'before': 'Con cá đang', 'after': 'dưới nước.', 'options': ['bơi', 'bay', 'chạy'], 'answer': 'bơi'},
        {'type': 'fill', 'prompt': 'Điền chữ cái đầu', 'picture': '🐔', 'inline': True,
         'before': '', 'after': 'à', 'options': ['g', 'c', 'b'], 'answer': 'g'},
        {'type': 'arrange', 'prompt': 'Xếp thành câu đúng', 'picture': '🌸',
         'answer': ['Bé', 'tưới', 'hoa'], 'distractors': ['bơi']},
        {'type': 'match', 'prompt': 'Nối con vật với thức ăn',
         'pairs': [['🐰', '🥕'], ['🐵', '🍌'], ['🐱', '🐟']]},
        {'type': 'memory', 'prompt': 'Lật thẻ tìm cặp chữ hoa - chữ thường',
         'pairs': [['A', 'a'], ['B', 'b'], ['Đ', 'đ']]},
        {'type': 'sort', 'prompt': 'Kéo vào đúng nhóm', 'groups': ['Biết bay', 'Bơi dưới nước'],
         'items': [['🐦', '🦋'], ['🐟', '🐙']]},
        {'type': 'select', 'prompt': 'Chạm vào tất cả quả táo', 'cols': 4,
         'cells': ['🍎', '🍌', '🍎', '🍇', '🍌', '🍎', '🍇', '🍌'], 'targets': [0, 2, 5]},
        {'type': 'select', 'prompt': 'Chạm vào từ chỉ hoạt động', 'chips': True, 'one': True,
         'cells': ['cái bàn', 'chạy', 'quả bóng'], 'targets': ['chạy']},
        {'type': 'choice', 'lang': 'en', 'prompt': 'Which one is an apple?',
         'options': ['🍎', '🍌', '🍇'], 'answer': '🍎'},
    ],
}


def png(path: Path, size: int = 96) -> None:
    """Tiny placeholder picture (a smiling sun) so the template works."""
    if path.exists():
        return
    rows = []
    c = size / 2
    for y in range(size):
        row = bytearray([0])
        for x in range(size):
            d = ((x - c) ** 2 + (y - c) ** 2) ** 0.5
            eye = ((x - c + 14) ** 2 + (y - c + 10) ** 2) ** 0.5 < 6 or ((x - c - 14) ** 2 + (y - c + 10) ** 2) ** 0.5 < 6
            mouth = abs(d - 22) < 3 and y > c + 6
            if d < size * 0.42 and not (eye or mouth):
                row += bytes([255, 200, 0, 255])
            elif d < size * 0.42:
                row += bytes([75, 75, 75, 255])
            else:
                row += bytes([0, 0, 0, 0])
        rows.append(bytes(row))

    def chunk(t, data):
        return struct.pack('>I', len(data)) + t + data + struct.pack('>I', zlib.crc32(t + data) & 0xffffffff)

    raw = b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', size, size, 8, 6, 0, 0, 0)) \
        + chunk(b'IDAT', zlib.compress(b''.join(rows), 9)) + chunk(b'IEND', b'')
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(raw)
    print(f'đã tạo      {path.relative_to(ROOT)}')


def main() -> None:
    plan = json.loads(PLAN.read_text(encoding='utf-8'))
    write_new(OUT / 'media.json', dump(media()))
    question_files(plan)
    write_new(OUT / 'questions' / '_mau.json', dump(TEMPLATE))
    png(OUT / 'images' / '_mau.png')
    write_new(OUT / 'videos' / 'README.txt',
              'Đặt video (.mp4) vào đây, rồi ghi "video": "videos/ten_file.mp4" trong câu hỏi.\n')


if __name__ == '__main__':
    main()
