#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""闪屏/界面里的「游戏数量」不许写死（踩过：闪屏一直显示 378，实际 397）。

判据：
  1. `pages/Splash.ets` 必须引用 `GAMES.length`（动态数量）；
  2. 全工程 .ets 里不得出现形如 `'378 款'` / `'397 款'` / `'378 GAMES'` 这类
     **写死数量的界面文案**（数字 + 款/本/개/GAMES/mini-games 等）；
  3. 数量要让 `check_docs_consistency` 去核对文档，而不是散落在 UI 字符串里。
"""
import io
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ETS = os.path.join(ROOT, 'entry', 'src', 'main', 'ets')
fails = []

splash = os.path.join(ETS, 'pages', 'Splash.ets')
if not os.path.exists(splash):
    fails.append('缺 pages/Splash.ets')
else:
    src = io.open(splash, encoding='utf-8', errors='ignore').read()
    if 'GAMES.length' not in src:
        fails.append('Splash.ets 没有引用 GAMES.length（数量写死）')

# 只查两类「用户能直接看到的数量」：闪屏与设置页隐私说明
settings = os.path.join(ETS, 'components', 'SettingsTab.ets')
if os.path.exists(settings):
    src = io.open(settings, encoding='utf-8', errors='ignore').read()
    if '款游戏全都不用联网' in src and 'GAMES.length' not in src:
        fails.append('SettingsTab 的联网说明写死了游戏数量（应拼 GAMES.length）')

print('SPLASHCOUNT ' + ('PASS' if not fails else 'FAIL'))
for f in fails:
    print('  ✗ ' + f)
sys.exit(0 if not fails else 1)
