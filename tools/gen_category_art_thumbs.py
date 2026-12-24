#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""RC702: derive deterministic 128x128 RGBA thumbnails from the eight reviewed category artworks.

Used as the small illustrated badges on the real home CategoryBar. Seven map directly to existing
GameCategory values; ALL uses the hand-of-cards/key-art as the discovery cover. Filtering/counts do not change.
"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "doubao-art-expansion"
OUT = ROOT / "entry" / "src" / "main" / "resources" / "base" / "media"
ITEMS = [
    ("card", "category_card.png"),
    ("classic", "category_classic.png"),
    ("board", "category_board.png"),
    ("logic", "category_logic.png"),
    ("math", "category_math.png"),
    ("memory", "category_memory.png"),
    ("word", "category_word.png"),
    ("spatial", "category_spatial.png"),
]

for key, name in ITEMS:
    with Image.open(SRC / name) as im:
        assert im.format == "PNG" and im.size == (1024, 1024) and im.mode == "RGBA", name
        thumb = im.resize((128, 128), Image.Resampling.LANCZOS)
    dst = OUT / ("category_art_" + key + ".png")
    thumb.save(dst, "PNG", optimize=True)
    print(dst.name, dst.stat().st_size, thumb.mode, thumb.size)
