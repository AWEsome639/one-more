#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""RC698: derive lightweight 256x256 skin-picker thumbnails from reviewed Doubao originals.

The full 1024x1024 originals remain the selected-skin hero material (SkinArt).
Only the six small choice cards use these deterministic Lanczos derivatives (SkinThumb),
so opening Settings does not decode six full-resolution 1024 PNGs on the UI thread.

Usage: python tools/gen_skin_material_thumbs.py
"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "doubao-art-expansion"
OUT = ROOT / "entry" / "src" / "main" / "resources" / "base" / "media"
ITEMS = [
    ("classic", "skin_classic.png"),
    ("wood", "skin_wood.png"),
    ("paper", "skin_paper.png"),
    ("neon", "skin_neon.png"),
    ("pixel", "skin_pixel.png"),
    ("eye_care", "skin_eye_care.png"),
]

for key, name in ITEMS:
    with Image.open(SRC / name) as im:
        assert im.format == "PNG" and im.size == (1024, 1024) and im.mode == "RGBA", name
        thumb = im.resize((256, 256), Image.Resampling.LANCZOS)
    dst = OUT / ("skin_thumb_" + key + ".png")
    thumb.save(dst, "PNG", optimize=True)
    print(dst.name, dst.stat().st_size, thumb.mode, thumb.size)
