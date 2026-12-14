#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""联机禁悔棋闸门（奥森 2026-12-14 指示）。

规则：**悔棋只在单人/本地生效，局域网联机不允许悔棋。**
判据：任何游戏文件都不许出现
  - `LanMatch.setUndoHandlers(`（注册联机悔棋监听）
  - `LanMatch.requestUndo(`（发起联机悔棋）
  - `LanMatch.answerUndo(`（应答联机悔棋）
本闸门由旧版「必须有联机悔棋」反向改写而来（旧规则已废）。
"""
import io
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GAMES = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games')
BAD = ['LanMatch.setUndoHandlers(', 'LanMatch.requestUndo(', 'LanMatch.answerUndo(']

bad = []
for f in sorted(os.listdir(GAMES)):
    if not f.endswith('.ets'):
        continue
    text = io.open(os.path.join(GAMES, f), encoding='utf-8', errors='ignore').read()
    for b in BAD:
        if b in text:
            bad.append('%s 仍含 %s' % (f, b))

if bad:
    print('LANUNDO FAIL（联机不允许悔棋，却仍接线 %d 处）' % len(bad))
    for b in bad:
        print('  - ' + b)
    sys.exit(1)
print('LANUNDO PASS（联机禁悔棋：0 个游戏接入联机悔棋；单人悔棋不受影响）')
