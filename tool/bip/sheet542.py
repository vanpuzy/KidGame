"""Answer sheets for the 542 book: sheet542.py <first> <last> <out_dir>"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

D = Path(__file__).resolve().parents[2] / 'data/content/images/bip/iq542'
a, b, out = int(sys.argv[1]), int(sys.argv[2]), Path(sys.argv[3])
f = ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf', 22)
pages = list(range(a, b + 1))
for s in range(0, len(pages), 4):
    chunk = pages[s:s + 4]
    sheet = Image.new('RGB', (1000, 560 * ((len(chunk) + 1) // 2)), 'white')
    d = ImageDraw.Draw(sheet)
    for i, p in enumerate(chunk):
        x, y = (i % 2) * 500, (i // 2) * 560
        de = Image.open(D / f'{p:03d}_de.webp').convert('RGB')
        de.thumbnail((480, 380))
        sheet.paste(de, (x + 10, y + 30))
        for k, L in enumerate('ABCD'):
            t = Image.open(D / f'{p:03d}_{L}.webp').convert('RGB')
            t.thumbnail((115, 115))
            sheet.paste(t, (x + 8 + k * 122, y + 420))
        d.text((x + 8, y + 2), f'#{p}', fill='red', font=f)
        d.rectangle([x, y, x + 499, y + 559], outline='grey')
    sheet.save(out / f'q542_{chunk[0]:03d}.jpg', quality=80)
