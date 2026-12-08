"""Picture library made only from licensed art: Noto Color Emoji images
(https://github.com/googlefonts/noto-emoji, Apache License 2.0, see
data/content/images/own/NOTICE.txt). No picture here comes from a book.

    .venv-tools/Scripts/python tool/own/library.py      # download + render

Each picture is downloaded once (512 px PNG, cached in tool/own/.cache/),
then saved as data/content/images/own/hinh/<code>.webp (240 px, white
edges trimmed). load() returns them with the same fields the game builders
expect: name (Vietnamese), group, path, token, img.
"""
from __future__ import annotations

import urllib.request
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
CONTENT = ROOT / 'data' / 'content'
OUT = CONTENT / 'images' / 'own' / 'hinh'
CACHE = Path(__file__).with_name('.cache')
URL = 'https://raw.githubusercontent.com/googlefonts/noto-emoji/main/2D/png/512/emoji_u{}.png'

GROUPS = {
    'dong_vat': 'Con vật',
    'do_an': 'Đồ ăn',
    'quan_ao': 'Quần áo',
    'do_vat': 'Đồ vật',
    'thien_nhien': 'Cây lá',
    'hinh': 'Hình khối',
}

# (emoji, group, Vietnamese name). Names other scripts ask for by name
# (tool/lop1.py: heavy/light, COVER, HOME, LEGS, WEATHER...) are kept.
ITEMS = [
    # Con vật
    ('🐝', 'dong_vat', 'con ong'), ('🐈', 'dong_vat', 'con mèo'), ('🐘', 'dong_vat', 'con voi'),
    ('🐧', 'dong_vat', 'chim cánh cụt'), ('🐅', 'dong_vat', 'con hổ'), ('🐋', 'dong_vat', 'cá voi'),
    ('🐔', 'dong_vat', 'con gà'), ('🐸', 'dong_vat', 'con ếch'), ('🐇', 'dong_vat', 'con thỏ'),
    ('🦉', 'dong_vat', 'con cú'), ('🐢', 'dong_vat', 'con rùa'), ('🐍', 'dong_vat', 'con rắn'),
    ('🐌', 'dong_vat', 'ốc sên'), ('🐼', 'dong_vat', 'gấu trúc'), ('🐎', 'dong_vat', 'con ngựa'),
    ('🐑', 'dong_vat', 'con cừu'), ('🐒', 'dong_vat', 'con khỉ'), ('🐁', 'dong_vat', 'con chuột'),
    ('🐬', 'dong_vat', 'cá heo'), ('🐄', 'dong_vat', 'con bò'), ('🐟', 'dong_vat', 'con cá'),
    ('🦀', 'dong_vat', 'con cua'), ('🐞', 'dong_vat', 'bọ rùa'), ('🐊', 'dong_vat', 'cá sấu'),
    ('🦎', 'dong_vat', 'kỳ nhông'), ('🦁', 'dong_vat', 'sư tử'), ('🦚', 'dong_vat', 'chim công'),
    ('🦇', 'dong_vat', 'con dơi'), ('🐨', 'dong_vat', 'gấu koala'), ('🦊', 'dong_vat', 'con cáo'),
    ('🦌', 'dong_vat', 'con hươu'), ('🐻', 'dong_vat', 'con gấu'), ('🦛', 'dong_vat', 'hà mã'),
    ('🦭', 'dong_vat', 'hải cẩu'), ('🐻‍❄️', 'dong_vat', 'gấu bắc cực'), ('🦔', 'dong_vat', 'con nhím'),
    ('🐿️', 'dong_vat', 'con sóc'), ('🦋', 'dong_vat', 'con bướm'), ('🐓', 'dong_vat', 'gà trống'),
    ('🐛', 'dong_vat', 'sâu xanh'), ('🦃', 'dong_vat', 'gà tây'), ('🦜', 'dong_vat', 'vẹt'),
    ('🦅', 'dong_vat', 'đại bàng'), ('🦍', 'dong_vat', 'khỉ đột'), ('🦘', 'dong_vat', 'chuột túi'),
    ('🦆', 'dong_vat', 'con vịt'), ('🐺', 'dong_vat', 'con sói'), ('🦗', 'dong_vat', 'châu chấu'),
    ('🪲', 'dong_vat', 'bọ cánh cứng'), ('🐖', 'dong_vat', 'con lợn'), ('🐜', 'dong_vat', 'con kiến'),
    ('🦒', 'dong_vat', 'hươu cao cổ'), ('🐙', 'dong_vat', 'bạch tuộc'), ('🐦', 'dong_vat', 'con chim'),
    ('🦏', 'dong_vat', 'tê giác'), ('🐐', 'dong_vat', 'con dê'), ('🐕', 'dong_vat', 'con chó'),
    ('🐪', 'dong_vat', 'lạc đà'), ('🦓', 'dong_vat', 'ngựa vằn'), ('🦈', 'dong_vat', 'cá mập'),
    ('🦐', 'dong_vat', 'con tôm'), ('🦩', 'dong_vat', 'hồng hạc'), ('🐹', 'dong_vat', 'chuột hamster'),
    ('🦕', 'dong_vat', 'khủng long'), ('🐳', 'dong_vat', 'cá voi xanh'), ('🦦', 'dong_vat', 'rái cá'),
    ('🦥', 'dong_vat', 'con lười'), ('🦢', 'dong_vat', 'thiên nga'), ('🐠', 'dong_vat', 'cá nhiệt đới'),
    # Đồ ăn
    ('🍅', 'do_an', 'quả cà chua'), ('🍎', 'do_an', 'quả táo'), ('🍉', 'do_an', 'dưa hấu'),
    ('🍟', 'do_an', 'khoai tây chiên'), ('🧁', 'do_an', 'bánh cupcake'), ('🥒', 'do_an', 'quả dưa chuột'),
    ('🍓', 'do_an', 'quả dâu tây'), ('🍄', 'thien_nhien', 'cây nấm'), ('🥕', 'do_an', 'củ cà rốt'),
    ('🥔', 'do_an', 'củ khoai tây'), ('🍌', 'do_an', 'quả chuối'), ('🍊', 'do_an', 'quả cam'),
    ('🍍', 'do_an', 'quả dứa'), ('🍞', 'do_an', 'bánh mì'), ('🧀', 'do_an', 'phô mai'),
    ('🍩', 'do_an', 'bánh donut'), ('🍔', 'do_an', 'bánh hamburger'), ('🍦', 'do_an', 'kem ốc quế'),
    ('🍕', 'do_an', 'bánh pizza'), ('☕', 'do_an', 'cốc cà phê'), ('🍪', 'do_an', 'bánh quy'),
    ('🌭', 'do_an', 'xúc xích'), ('🍿', 'do_an', 'bỏng ngô'), ('🍮', 'do_an', 'bánh flan'),
    ('🥛', 'do_an', 'sữa'), ('🍯', 'do_an', 'mật ong'), ('🍐', 'do_an', 'quả lê'),
    ('🎃', 'do_an', 'quả bí ngô'), ('🌰', 'do_an', 'hạt dẻ'), ('🍇', 'do_an', 'chùm nho'),
    ('🍭', 'do_an', 'kẹo mút'), ('🌽', 'do_an', 'bắp ngô'),
    ('🍆', 'do_an', 'quả cà tím'), ('🫑', 'do_an', 'ớt chuông'), ('🍒', 'do_an', 'quả anh đào'),
    ('🥦', 'do_an', 'súp lơ xanh'), ('🥚', 'do_an', 'quả trứng'), ('🍋', 'do_an', 'quả chanh'),
    ('🥥', 'do_an', 'quả dừa'), ('🥑', 'do_an', 'quả bơ'), ('🍑', 'do_an', 'quả đào'),
    ('🥭', 'do_an', 'quả xoài'), ('🍰', 'do_an', 'bánh kem'), ('🍙', 'do_an', 'cơm nắm'),
    ('🧃', 'do_an', 'hộp nước quả'), ('🥐', 'do_an', 'bánh sừng bò'),
    # Quần áo
    ('☂️', 'quan_ao', 'cái ô'), ('👗', 'quan_ao', 'váy'), ('🧢', 'quan_ao', 'mũ'),
    ('👖', 'quan_ao', 'quần'), ('👢', 'quan_ao', 'đôi ủng'), ('🧥', 'quan_ao', 'áo khoác'),
    ('👕', 'quan_ao', 'áo phông'), ('🦺', 'quan_ao', 'áo gile'), ('🧤', 'quan_ao', 'găng tay'),
    ('👔', 'quan_ao', 'áo sơ mi'), ('🩳', 'quan_ao', 'quần đùi'), ('🧦', 'quan_ao', 'đôi tất'),
    ('🧣', 'quan_ao', 'khăn quàng'), ('👒', 'quan_ao', 'mũ rộng vành'), ('👟', 'quan_ao', 'giày thể thao'),
    ('🩱', 'quan_ao', 'đồ bơi'), ('🎒', 'quan_ao', 'ba lô'), ('🕶️', 'quan_ao', 'kính râm'),
    # Đồ vật
    ('🏠', 'do_vat', 'ngôi nhà'), ('⛵', 'do_vat', 'con tàu'), ('🪴', 'do_vat', 'chậu cây'),
    ('🚗', 'do_vat', 'ô tô'), ('🧸', 'do_vat', 'gấu bông'), ('🏫', 'do_vat', 'trường học'),
    ('🪆', 'do_vat', 'búp bê'), ('🚂', 'do_vat', 'tàu hỏa'), ('🚁', 'do_vat', 'trực thăng'),
    ('🚜', 'do_vat', 'máy cày'), ('🪀', 'do_vat', 'cái yo-yo'), ('🫖', 'do_vat', 'ấm trà'),
    ('⚽', 'do_vat', 'quả bóng'), ('🎈', 'do_vat', 'bóng bay'), ('🪁', 'do_vat', 'cái diều'),
    ('🚲', 'do_vat', 'xe đạp'), ('✏️', 'do_vat', 'bút chì'), ('📚', 'do_vat', 'quyển sách'),
    ('⏰', 'do_vat', 'đồng hồ'), ('🔑', 'do_vat', 'chìa khóa'), ('✂️', 'do_vat', 'cái kéo'),
    ('🥁', 'do_vat', 'cái trống'), ('🎸', 'do_vat', 'đàn ghi ta'), ('🚀', 'do_vat', 'tên lửa'),
    ('✈️', 'do_vat', 'máy bay'), ('🚌', 'do_vat', 'xe buýt'), ('🛴', 'do_vat', 'xe trượt'),
    ('🔦', 'do_vat', 'đèn pin'), ('🎁', 'do_vat', 'hộp quà'), ('🪣', 'do_vat', 'cái xô'),
    # Cây lá, thiên nhiên
    ('🍃', 'thien_nhien', 'chiếc lá'), ('🌳', 'thien_nhien', 'cây'), ('🌸', 'thien_nhien', 'bông hoa'),
    ('☁️', 'thien_nhien', 'đám mây'), ('🍁', 'thien_nhien', 'lá phong'), ('🌱', 'thien_nhien', 'mầm cây'),
    ('🌵', 'thien_nhien', 'cây xương rồng'), ('🌻', 'thien_nhien', 'hoa hướng dương'), ('🌙', 'thien_nhien', 'mặt trăng'),
    ('🌈', 'thien_nhien', 'cầu vồng'), ('🌷', 'thien_nhien', 'hoa tulip'), ('🌴', 'thien_nhien', 'cây dừa'),
    # Hình
    ('⭐', 'hinh', 'ngôi sao'), ('❤️', 'hinh', 'trái tim'), ('🔺', 'hinh', 'hình tam giác'),
]


def code(emoji: str) -> str:
    """Noto file name part: code points in hex, without variation selectors."""
    return '_'.join(f'{ord(c):x}' for c in emoji if ord(c) != 0xFE0F)


class Pic:
    def __init__(self, emoji: str, group: str, name: str):
        self.emoji, self.group, self.name = emoji, group, name
        self.path = f'images/own/hinh/{code(emoji)}.webp'
        self._img = None

    @property
    def token(self) -> str:
        return f'img:{self.path}'

    @property
    def img(self) -> Image.Image:
        """RGBA picture, transparent around it."""
        if self._img is None:
            self._img = Image.open(CONTENT / self.path).convert('RGBA')
        return self._img


def fetch() -> None:
    CACHE.mkdir(exist_ok=True)
    OUT.mkdir(parents=True, exist_ok=True)
    for emoji, _, name in ITEMS:
        c = code(emoji)
        png = CACHE / f'{c}.png'
        for attempt in range(4):
            if png.exists():
                break
            try:
                req = urllib.request.Request(URL.format(c), headers={'User-Agent': 'kidgame-tools'})
                with urllib.request.urlopen(req, timeout=60) as r:
                    png.write_bytes(r.read())
            except OSError as e:
                if attempt == 3:
                    raise SystemExit(f'Không tải được {name} ({emoji}, {c}): {e}')
        im = Image.open(png).convert('RGBA')
        im = im.crop(im.getbbox())
        im.thumbnail((240, 240), Image.LANCZOS)
        im.save(OUT / f'{c}.webp', 'WEBP', quality=88, method=6)
    print(f'{len(ITEMS)} hình -> {OUT.relative_to(ROOT)}')


def load() -> list[Pic]:
    pics = [Pic(*x) for x in ITEMS]
    missing = [p.name for p in pics if not (CONTENT / p.path).exists()]
    if missing:
        raise SystemExit(f'Chưa có hình ({", ".join(missing[:5])}...): chạy tool/own/library.py trước')
    return pics


if __name__ == '__main__':
    fetch()
