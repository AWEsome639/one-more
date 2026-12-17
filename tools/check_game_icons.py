#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""游戏图标门禁：emoji → 位图（gico_<id>.png）。

判据：
  1. GameRegistry 里每个游戏的 id 都必须有 `media/gico_<id>.png`；
  2. `core/GameIcons.ets` 必须存在，且 case 数量 == 游戏数、id 集合完全一致；
  3. 源码里不得再用 `Text(this.meta.icon…)` 直接渲染游戏图标 emoji
     （必须走 `Image(GameIcons.res(...))` 或本文件里的 iconRes 辅助）。
  4. 位图规格（§1064）：每张 gico_*.png 必须是合法 PNG（签名 + IHDR），且尺寸只能是
     192×192 或 256×256（历史两批资源的真实规格；文档口径以此为准）；
  5. 任意两张 gico_*.png 的文件 SHA-256 不得完全相同（拒绝复制粘贴占位图标）。
"""
import collections
import hashlib
import io
import os
import re
import struct
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ETS = os.path.join(ROOT, 'entry', 'src', 'main', 'ets')
MEDIA = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media')

fails = []

reg = io.open(os.path.join(ETS, 'core', 'GameRegistry.ets'), encoding='utf-8', errors='ignore').read()
ids = re.findall(r"\{ id: '([a-z0-9_]+)'", reg)
if len(ids) < 300:
    fails.append('GameRegistry 只解析到 %d 个游戏 id' % len(ids))

have = {f for f in os.listdir(MEDIA) if f.startswith('gico_') and f.endswith('.png')}
missing = [i for i in ids if ('gico_%s.png' % i) not in have]
if missing:
    fails.append('%d 个游戏缺图标，例如 %s' % (len(missing), ', '.join(missing[:5])))

gi_path = os.path.join(ETS, 'core', 'GameIcons.ets')
if not os.path.exists(gi_path):
    fails.append('缺 core/GameIcons.ets（图标资源表）')
else:
    gi = io.open(gi_path, encoding='utf-8', errors='ignore').read()
    cases = re.findall(r"case '([a-z0-9_]+)':\s*return \$r\('app\.media\.gico_", gi)
    miss_case = [i for i in ids if i not in cases]
    extra_case = [c for c in cases if c not in ids]
    if miss_case:
        fails.append('GameIcons 缺 %d 个 case，例如 %s' % (len(miss_case), ', '.join(miss_case[:5])))
    if extra_case:
        fails.append('GameIcons 多出 %d 个 case（注册表里没有），例如 %s'
                     % (len(extra_case), ', '.join(extra_case[:5])))

bad_sites = []
for dp, _, fs in os.walk(ETS):
    for f in fs:
        if not f.endswith('.ets'):
            continue
        p = os.path.join(dp, f)
        src = io.open(p, encoding='utf-8', errors='ignore').read()
        for m in re.finditer(r"Text\(this\.meta[^\n]*\.icon[^\n]*", src):
            bad_sites.append('%s: %s' % (f, m.group(0).strip()[:60]))
if bad_sites:
    fails.append('仍有直接渲染图标 emoji 的地方：%s' % '; '.join(bad_sites[:3]))

n_cases = 0
if os.path.exists(gi_path):
    n_cases = len(re.findall(r"case '", io.open(gi_path, encoding='utf-8').read()))

PNG_SIG = b'\x89PNG\r\n\x1a\n'
ALLOWED_DIMS = {(192, 192), (256, 256)}
size_count = collections.Counter()
bad_format = []
bad_dim = []
hashes = collections.defaultdict(list)
for f in sorted(have):
    p = os.path.join(MEDIA, f)
    data = open(p, 'rb').read()
    hashes[hashlib.sha256(data).hexdigest()].append(f)
    if len(data) < 24 or data[:8] != PNG_SIG or data[12:16] != b'IHDR':
        bad_format.append(f)
        continue
    w, h = struct.unpack('>II', data[16:24])
    size_count[(w, h)] += 1
    if (w, h) not in ALLOWED_DIMS:
        bad_dim.append('%s(%dx%d)' % (f, w, h))
if bad_format:
    fails.append('%d 张图标不是合法 PNG：%s' % (len(bad_format), ', '.join(bad_format[:5])))
if bad_dim:
    fails.append('%d 张图标尺寸不在 192×192/256×256：%s' % (len(bad_dim), ', '.join(bad_dim[:5])))
dup_hash = [(h, fs2) for h, fs2 in hashes.items() if len(fs2) > 1]
if dup_hash:
    fails.append('%d 组图标文件内容完全相同：%s' % (len(dup_hash), '; '.join('/'.join(v) for _, v in dup_hash[:3])))
size_txt = ', '.join('%dx%d:%d' % (w, h, n) for (w, h), n in sorted(size_count.items()))
print('游戏 %d 款 / 图标 %d 张 / GameIcons case %d / 规格 %s / 重复哈希 %d'
      % (len(ids), len(have), n_cases, size_txt or '-', len(dup_hash)))

print('GAMEICONS ' + ('PASS' if not fails else 'FAIL'))
for f in fails:
    print('  ✗ ' + f)
sys.exit(0 if not fails else 1)
