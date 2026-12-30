"""Derive slashed-zero families from the installed JetBrainsMono Nerd Font.

usage: font_slashed_zero.py <source-dir> <dest-dir>

  JetBrainsMono Nerd Font       ->  JetBrainsMono Nerd Font Zero       (Alacritty, VSCodium)
  JetBrainsMono Nerd Font Mono  ->  JetBrainsMono Nerd Font Mono Zero  (GNOME)

JetBrains Mono ships a slashed zero behind the OpenType `zero` feature, but
neither Alacritty nor GNOME's font settings can enable it. So map the character
0 straight to that glyph, and rename the family so the copy sits next to the
original. Every weight is converted: GNOME uses more than Regular and Bold.
"""

import re
import sys
from pathlib import Path

from fontTools.ttLib import TTFont

# Family, unique id, full name, PostScript name, typographic family.
NAME_IDS = (1, 3, 4, 6, 16)
# Long and short family names; the PostScript name has no spaces.
FAMILY = re.compile(r"JetBrainsMono (?:Nerd Font(?: Mono)?|NFM?)\b")
POSTSCRIPT = re.compile(r"JetBrainsMonoNFM?(?=-)")

source, dest = Path(sys.argv[1]), Path(sys.argv[2])
dest.mkdir(parents=True, exist_ok=True)

files = sorted(
    [*source.glob("JetBrainsMonoNerdFont-*.ttf"), *source.glob("JetBrainsMonoNerdFontMono-*.ttf")]
)
if not files:
    sys.exit(f"no JetBrainsMono Nerd Font in {source}")

for path in files:
    font = TTFont(path)

    if "zero.zero" not in font.getGlyphOrder():
        sys.exit(f"{path.name}: no zero.zero glyph, did upstream rename it?")
    for table in font["cmap"].tables:
        if ord("0") in table.cmap:
            table.cmap[ord("0")] = "zero.zero"

    for record in font["name"].names:
        if record.nameID in NAME_IDS:
            text = FAMILY.sub(r"\g<0> Zero", record.toUnicode())
            record.string = POSTSCRIPT.sub(r"\g<0>Zero", text)

    font.save(dest / path.name.replace("-", "Zero-", 1))
