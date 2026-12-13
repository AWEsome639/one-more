#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""联机回合守卫门禁（防止新游戏在联机里「抢着走」）。

判据：
  每个会 `LanMatch.record(...)` 发棋的游戏，必须在 record 前 ~60 行内出现一种回合守卫：
    `LanMatch.myTurn()`、`myColor()`、`mySeat()`、`mySide()`、`canAct`、
    `turn ===`、`cur ===`、`cur !==`、`this.current ===` 等。
  没有守卫 ⇒ 本地玩家可能在对方回合也能落子 ⇒ FAIL。

输出每个游戏命中的守卫关键字（便于人工复核语义），全部命中则 PASS。
"""
import io
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GAMES = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games')

GUARDS = [
    'LanMatch.myTurn()', 'myTurn()', 'myColor()', 'mySeat()', 'mySide()',
    'canAct', 'turn ===', 'cur ===', 'cur !==', 'this.current ===',
    'remoteApplying',
]

fails = []
rows = []
for name in sorted(os.listdir(GAMES)):
    if not name.endswith('.ets'):
        continue
    text = io.open(os.path.join(GAMES, name), encoding='utf-8', errors='ignore').read()
    if 'LanMatch.record(' not in text:
        continue
    lines = text.split('\n')
    def is_comment(l: str) -> bool:
        s = l.strip()
        return s.startswith('*') or s.startswith('//') or s.startswith('/*')

    idxs = [i for i, l in enumerate(lines) if 'LanMatch.record(' in l and not is_comment(l)]
    if not idxs:
        continue

    def enclosing_fn(i: int) -> str:
        for j in range(i, max(-1, i - 80), -1):
            m = re.search(r'(?:private|public)?\s*(\w+)\s*\([^)]*\)\s*:\s*\w+\s*\{', lines[j])
            if m:
                return m.group(1)
        return ''

    checked = []
    for i in idxs:
        fn = enclosing_fn(i)
        if 'LanTest' in fn or 'test' in fn.lower():
            continue
        window = '\n'.join(lines[max(0, i - 60):i + 3])
        hit = [g for g in GUARDS if g in window]
        checked.append((i + 1, fn, hit))
        if not hit:
            fails.append('%s:%d（%s）发棋但前 60 行没有任何回合守卫' % (name, i + 1, fn or '?'))
    if checked:
        rows.append((name, checked[0][0], checked[0][2]))

print('联机发棋游戏 %d 款' % len(rows))
for name, ln, hit in rows:
    print('  %-28s record@%-5d guards: %s' % (name, ln, ', '.join(hit) if hit else '（无）'))

print('LANGUARD ' + ('PASS' if not fails else 'FAIL'))
for f in fails:
    print('  ✗ ' + f)
sys.exit(0 if not fails else 1)
