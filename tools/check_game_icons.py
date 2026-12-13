#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""游戏图标门禁：emoji → 位图（gico_<id>.png）。

判据：
  1. GameRegistry 里每个游戏的 id 都必须有 `media/gico_<id>.png`；
  2. `core/GameIcons.ets` 必须存在，且 case 数量 == 游戏数、id 集合完全一致；
  3. 源码里不得再用 `Text(this.meta.icon…)` 直接渲染游戏图标 emoji
     （必须走 `Image(GameIcons.res(...))` 或本文件里的 iconRes 辅助）。
"""
import io
import os
import re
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
print('游戏 %d 款 / 图标 %d 张 / GameIcons case %d' % (len(ids), len(have), n_cases))

print('GAMEICONS ' + ('PASS' if not fails else 'FAIL'))
for f in fails:
    print('  ✗ ' + f)
sys.exit(0 if not fails else 1)
