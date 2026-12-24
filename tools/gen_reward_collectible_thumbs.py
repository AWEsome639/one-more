#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""RC701: derive deterministic 192x192 RGBA thumbnails from the seven reviewed reward collectible artworks.

Used only at compact display sizes in the real periodic task list and equipped-title identity ribbon.
Ownership, claim and equip rules remain exclusively in PeriodicTasks's existing ledger.
"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "doubao-art-expansion"
OUT = ROOT / "entry" / "src" / "main" / "resources" / "base" / "media"
ITEMS = [
    ("badge_steady_week", "reward_badge_steady_week.png"),
    ("badge_monthly_focus", "reward_badge_monthly_focus.png"),
    ("badge_year_star", "reward_badge_year_star.png"),
    ("decor_sprout_pot", "reward_decor_sprout_pot.png"),
    ("decor_year_lantern", "reward_decor_year_lantern.png"),
    ("title_curious", "reward_title_curious.png"),
    ("title_persistent", "reward_title_persistent.png"),
]

for key, name in ITEMS:
    with Image.open(SRC / name) as im:
        assert im.format == "PNG" and im.size == (1024, 1024) and im.mode == "RGBA", name
        thumb = im.resize((192, 192), Image.Resampling.LANCZOS)
    dst = OUT / ("reward_art_" + key + ".png")
    thumb.save(dst, "PNG", optimize=True)
    print(dst.name, dst.stat().st_size, thumb.mode, thumb.size)
