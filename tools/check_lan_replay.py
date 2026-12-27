#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""联机「复盘共享」门禁。

判据（缺一即 FAIL）：
  1. LanMatch 有 replayText()，按 m:/r: 输出 ●/○，且最多 60 手；
  2. TicTacToe 有「复盘」按钮（联机且 steps>0 可见）与 replayOn 面板；
  3. 字典里有「复盘」「还没有落子」，且各 ≥12 种语言；
  4. TTT 的 place/tap 与远端 handler 都写 history（否则复盘缺步）。
"""
import io
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ETS = os.path.join(ROOT, 'entry', 'src', 'main', 'ets')
fails = []


def read(rel):
    with io.open(os.path.join(ETS, rel), encoding='utf-8') as f:
        return f.read()


def check(cond, msg):
    if not cond:
        fails.append(msg)


lan = read('core/LanMatch.ets')
check('static replayText(' in lan, 'LanMatch 缺 replayText()')
check("'●'" in lan and "'○'" in lan, 'replayText 未用 ●/○ 区分双方')
check('60' in lan and 'length > 60' in lan, 'replayText 缺「最多 60 手」截断')
check("'m:'" in lan and "startsWith('m:')" in lan, 'replayText 未按 m: 前缀判断我方')

ttt = read('games/GTicTacToe.ets')
check("Button(TG('复盘'))" in ttt, 'TTT 缺「复盘」按钮')
check('replayOn' in ttt, 'TTT 缺 replayOn 状态')
check('LanMatch.replayText()' in ttt, 'TTT 未调用 replayText()')
check('this.history.push(i)' in ttt, 'TTT 未记录落子历史')
check(ttt.count('this.history.push(') >= 2, 'TTT 历史只记一侧（本地/远端应各记一次）')

gomoku = read('games/GGomoku.ets')
nim = read('games/GNim.ets')
check("TG('复盘')" in nim and 'LanMatch.replayText()' in nim, 'Nim 缺复盘（统计格 + 面板）')
rev = read('games/GReversi.ets')
check("TG('复盘')" in rev and 'LanMatch.replayText()' in rev, '黑白棋缺复盘（统计格 + 面板）')
c4 = read('games/GConnectFour.ets')
check("TG('复盘')" in c4 and 'LanMatch.replayText()' in c4, 'ConnectFour 缺复盘（统计行格子 + 面板）')
check("Button(TG('复盘'))" in gomoku, 'Gomoku 缺复盘按钮')
check('LanMatch.replayText()' in gomoku, 'Gomoku 未调用 replayText()')

i18n = read('core/GameI18n.ets')
langs = ['zh-Hant', 'en', 'ja', 'ko', 'fr', 'de', 'es', 'ru', 'ar', 'pt', 'it', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr']
for key in ('复盘', '还没有落子'):
    m = re.search(r'^\s*"%s":\s*\{([^}]*)\}' % re.escape(key), i18n, re.M)
    if not m:
        fails.append('字典缺「%s」' % key)
        continue
    body = m.group(1)
    have = [lg for lg in langs if ('"%s"' % lg) in body]
    check(len(have) >= 26, '「%s」语言数 %d < 26（%s）' % (key, len(have), ','.join(have)))

print('LANREPLAY ' + ('PASS' if not fails else 'FAIL'))
for f in fails:
    print('  ✗ ' + f)
sys.exit(0 if not fails else 1)
