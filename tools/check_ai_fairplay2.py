#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""棋盘 AI 公平性补充检查（井字棋 / 五子棋 / 四子棋）。

三条可证伪判据：
  1. **不偷看对手**：三款 AI 的核心函数体（aiMove/bestMove/bestCol/aiTurn）
     不得出现 `LanMatch`（联机对局里 AI 只能看棋盘，不能读对端消息）；
  2. **井字棋困难档必须搜索**：文件里要出现 `minimax`（不是纯随机/贪心）；
  3. **随机只能落在合法集合**：三款里每处 `Math.random(` 必须来自
     `empty` / `pool` 之类候选数组，或显式被 `level <= 0` / `diff === 0` /
     `Math.random() < 0.`（简单档抖动，已登记）守卫。
"""
import io
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GAMES = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games')
fails = []


def read(name):
    p = os.path.join(GAMES, name)
    return io.open(p, encoding='utf-8', errors='ignore').read() if os.path.exists(p) else ''


def fn_body(text, sig):
    i = text.find(sig)
    if i < 0:
        return ''
    j = text.find('\n  private ', i + 10)
    return text[i:(j if j > 0 else i + 2000)]


AI_FNS = {
    'GTicTacToe.ets': ['private aiTurn(', 'private aiMove('],
    'GGomoku.ets': ['private bestMove(', 'private aiMove(', 'private aiTurn('],
    'GConnectFour.ets': ['private bestCol(', 'private aiTurn('],
}

for name, sigs in AI_FNS.items():
    text = read(name)
    if not text:
        fails.append('%s：缺文件' % name)
        continue
    found = []
    for sig in sigs:
        body = fn_body(text, sig)
        if body:
            found.append(sig)
            if 'LanMatch' in body:
                fails.append('%s：%s 读了 LanMatch（联机时 AI 可能偷看对端）' % (name, sig))
    if not found:
        fails.append('%s：找不到 AI 核心函数 %s' % (name, ' / '.join(sigs)))
    # 随机只允许落在合法候选或显式简单档守卫
    for no, line in enumerate(text.splitlines(), 1):
        if 'Math.random(' not in line:
            continue
        # 合法形态：① 显式候选数组（empty/pool/e/win…）取下标 ② 简单档/抖动守卫
        ok = (re.search(r'Math\.random\(\) \* \w+\.length', line) is not None) or any(
            k in line for k in ('empty', 'pool', 'level <= 0', 'diff === 0', 'Math.random() < 0.'))
        if not ok:
            fails.append('%s:%d 未归类的 Math.random：%s' % (name, no, line.strip()[:90]))

ttt = read('GTicTacToe.ets')
if 'minimax' not in ttt:
    fails.append('GTicTacToe.ets：困难档没有 minimax 搜索')

print('FAIRPLAY2 ' + ('PASS' if not fails else 'FAIL'))
for f in fails:
    print('  ✗ ' + f)
sys.exit(0 if not fails else 1)
