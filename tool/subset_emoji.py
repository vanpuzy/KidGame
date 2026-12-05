"""Build the fallback fonts in assets/fonts, cut down to the characters this
app actually uses:

  NotoColorEmoji-subset.ttf   emoji
  NotoSansMath-subset.ttf     symbols missing from Nunito, e.g. → ☆
  NotoSansSymbols2-subset.ttf other symbols, e.g. 𝍸 (tally marks)

Flutter web otherwise downloads emoji from fonts.gstatic.com at run time, which
fails offline or behind firewalls (emoji then show as empty boxes). The full
font is 25MB; the subset is a few hundred KB.

Run again after adding new emoji to the app:

    pip install fonttools
    python tool/subset_emoji.py NotoColorEmoji-Regular.ttf NotoSansMath-Regular.ttf NotoSansSymbols2-Regular.ttf

The full fonts come from https://github.com/google/fonts/tree/main/ofl
(notocoloremoji, notosansmath, notosanssymbols2; SIL Open Font License, see
assets/fonts/*-OFL.txt).
"""
import glob
import os
import re
import sys

from fontTools import subset
from fontTools.ttLib import TTFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONTS = os.path.join(ROOT, 'assets', 'fonts')
OUT = os.path.join(FONTS, 'NotoColorEmoji-subset.ttf')
SOURCES = ['lib/**/*.dart', 'assets/**/*.json', 'assets/**/*.txt']

_E = r'[\U0001F000-\U0001FAFF☀-➿]️?'
SEQUENCE = re.compile(
    rf'(?:{_E}‍)+{_E}'          # ZWJ sequences, e.g. 👨‍👩‍👧
    r'|[\U0001F1E6-\U0001F1FF]{2}'   # flags, e.g. 🇻🇳
    r'|[0-9#*]️?⃣'         # keycaps, e.g. 1️⃣
)


def read_sources():
    for pattern in SOURCES:
        for path in glob.glob(os.path.join(ROOT, pattern), recursive=True):
            if 'piper' in path:  # voice phoneme tables, never shown on screen
                continue
            with open(path, encoding='utf-8', errors='ignore') as f:
                yield f.read()


def options(closure):
    o = subset.Options()
    o.layout_features = ['*']
    o.layout_closure = closure
    o.name_IDs = ['*']
    o.notdef_outline = True
    return o


def main():
    sys.stdout.reconfigure(encoding='utf-8')
    src = sys.argv[1]
    texts = list(read_sources())
    cps = {ord(ch) for t in texts for ch in t if ord(ch) > 0x7F}
    sequences = {m.group() for t in texts for m in SEQUENCE.finditer(t)}

    # Glyphs for the multi-character emoji: let fontTools follow the ligature
    # rules, but only for the characters that appear in those sequences.
    seq_glyphs = set()
    if sequences:
        font = TTFont(src)
        s = subset.Subsetter(options(closure=True))
        s.populate(unicodes={ord(c) for q in sequences for c in q})
        s._closure_glyphs(font)
        seq_glyphs = set(s.glyphs_retained)

    font = TTFont(src)
    cmap = font.getBestCmap()
    wanted = sorted(cp for cp in cps if cp in cmap)
    s = subset.Subsetter(options(closure=False))
    s.populate(unicodes=wanted, glyphs=seq_glyphs)
    s.subset(font)
    font.save(OUT)
    print(f'{len(wanted)} characters + {len(sequences)} sequences ({" ".join(sorted(sequences))}) '
          f'-> {len(font.getGlyphOrder())} glyphs, {os.path.getsize(OUT) // 1024} KB')

    # Symbols that neither Nunito nor the emoji font has.
    covered = set(cmap) | set(TTFont(os.path.join(FONTS, 'Nunito-Regular.ttf')).getBestCmap())
    missing = {cp for cp in cps if cp not in covered} - {0x200D, 0xFE0E, 0xFE0F, 0x20E3}
    for path, name in zip(sys.argv[2:4], ['NotoSansMath', 'NotoSansSymbols2']):
        f = TTFont(path)
        take = sorted(cp for cp in missing if cp in f.getBestCmap())
        missing -= set(take)
        out = os.path.join(FONTS, f'{name}-subset.ttf')
        if not take:
            if os.path.exists(out):
                os.remove(out)
            continue
        s = subset.Subsetter(options(closure=True))
        s.populate(unicodes=take)
        s.subset(f)
        f.save(out)
        print(f'{name}: {"".join(map(chr, take))} -> {os.path.getsize(out) // 1024} KB')
    if missing:
        print('NOT COVERED (will need a network font):', ' '.join(f'{chr(c)} U+{c:04X}' for c in sorted(missing)))


if __name__ == '__main__':
    main()
