# -*- coding: utf-8 -*-
"""RC1554 gate: style-picker descriptions must render in full for every language.

RC1554 audit: MemoryStyle.packDesc translations for 14 legacy packs exceed four wrapped lines in
many of the 18 languages (e.g. steel EN155 / DE155, origami EN156, inkwash EN145 which was
visibly clipped at "Each" on device). The picker Scroll already scrolls by content height, so
the fixed Text.maxLines(4) cap was removed from the pack-description rows of all three
style-pack pickers (Memory Match / BaghChal / Whac-a-Mole). Keep those rows uncapped.
"""
import io
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CASES = [
    (r'entry\src\main\ets\games\GMemory.ets', 'MemoryStyle.packDesc(pid)'),
    (r'entry\src\main\ets\games\GBaghChal.ets', 'BaghStyle.packDesc(pid)'),
    (r'entry\src\main\ets\games\GWhac.ets', 'WhacStyle.packDesc(pid)'),
    (r'entry\src\main\ets\games\GOneLine.ets', 'OneLineStyle.packDesc(pid)'),
    (r'entry\src\main\ets\games\GBeatTrack.ets', 'BeatTrackStyle.packDesc(pid)'),
]
bad = []
for rel, marker in CASES:
    p = os.path.join(ROOT, rel)
    if not os.path.isfile(p):
        bad.append('%s missing' % rel)
        continue
    t = io.open(p, encoding='utf-8').read()
    hits = [l.strip() for l in t.splitlines() if marker in l]
    if len(hits) != 1:
        bad.append('%s: expected 1 desc row for %s, found %d' % (rel, marker, len(hits)))
        continue
    line = hits[0]
    if '.maxLines(' in line:
        bad.append('%s: %s still capped (%s)' % (rel, marker, line[:100]))
    if 'fontSize(FontSize.xxs)' not in line or "width('100%')" not in line:
        bad.append('%s: unexpected desc row style (%s)' % (rel, line[:100]))
    # The rows live inside a Scroll with a bounded maxHeight; it must remain present.
    if 'Scroll()' not in t or '.scrollBar(BarState.Off)' not in t or '.constraintSize({ maxHeight:' not in t:
        bad.append('%s: picker Scroll constraint missing' % rel)
if bad:
    print('STYLEPICKER FAIL ' + '; '.join(bad))
    sys.exit(1)
# RC560 regression: a style listed by a game's picker must also be accepted by the
# GameStyle.ids() whitelist, otherwise GameStyle.set() silently falls back to standard.
import re
gs = io.open(os.path.join(ROOT, r'entry\src\main\ets\core\GameStyle.ets'), encoding='utf-8').read()
def whitelist(game):
    m = re.search(r"if \(gameId === '" + re.escape(game) + r"'\) \{\s*return \[([^\]]*)\];", gs)
    return re.findall(r"'([^']+)'", m.group(1)) if m else []
def style_ids(rel, cls):
    t = io.open(os.path.join(ROOT, rel), encoding='utf-8').read()
    m = re.search(r'class ' + cls + r'\b[\s\S]*?static readonly IDS: string\[\] = \[([^\]]*)\];', t)
    return re.findall(r"'([^']+)'", m.group(1)) if m else []
for game, rel, cls in [('memory', r'entry\src\main\ets\core\MemoryStyle.ets', 'MemoryStyle'), ('whac', r'entry\src\main\ets\core\WhacStyle.ets', 'WhacStyle'), ('bagh_chal', r'entry\src\main\ets\core\BaghStyle.ets', 'BaghStyle'), ('one_line', r'entry\src\main\ets\core\OneLineStyle.ets', 'OneLineStyle'), ('beat_track', r'entry\src\main\ets\core\BeatTrackStyle.ets', 'BeatTrackStyle')]:
    ids = style_ids(rel, cls); allow = whitelist(game)
    missing = [x for x in ids if x not in allow]
    if not ids or missing:
        bad.append('%s: picker ids not accepted by GameStyle.ids: %s (ids=%d allow=%d)' % (game, ','.join(missing), len(ids), len(allow)))
    if len(ids) != len(set(ids)):
        bad.append('%s: duplicate picker ids' % game)
if bad:
    print('STYLEPICKER FAIL ' + '; '.join(bad))
    sys.exit(1)
print('STYLEPICKER PASS 5/5 packDesc rows adaptive (no maxLines cap), Scroll present; WHITELIST PASS memory=%d whac=%d bagh_chal=%d one_line=%d beat_track=%d' % (len(style_ids(r'entry\src\main\ets\core\MemoryStyle.ets', 'MemoryStyle')), len(style_ids(r'entry\src\main\ets\core\WhacStyle.ets', 'WhacStyle')), len(style_ids(r'entry\src\main\ets\core\BaghStyle.ets', 'BaghStyle')), len(style_ids(r'entry\src\main\ets\core\OneLineStyle.ets', 'OneLineStyle')), len(style_ids(r'entry\src\main\ets\core\BeatTrackStyle.ets', 'BeatTrackStyle'))))
