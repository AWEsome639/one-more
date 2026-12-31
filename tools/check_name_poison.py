#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""名称/标语不许串味（踩过两次：生成器把 Peg Solitaire 的译文写进新游戏）。

判据：除 peg_solitaire 外，任何游戏的 GAME_NAME / GAME_TAGLINE 译文里都不许出现
Peg / Solitaire / pioli / clavijas / ペグ 等钉板纸牌游戏词（id 带 solitaire 的纸牌游戏与 #451 pyramid 除外）。
"""
import io, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
I18N = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'I18n.ets')
BAD = re.compile(r'(?<![A-Za-z])(Peg|Solitaire|pioli|clavijas|Солитер)(?![A-Za-z])|ペグ|페그|Пег', re.I)

src = io.open(I18N, encoding='utf-8', errors='ignore').read()
fails = []
for const in ('GAME_NAME', 'GAME_TAGLINE'):
    i = src.find('const %s: Record<string, Record<string, string>> = {' % const)
    if i < 0:
        fails.append('找不到 %s' % const)
        continue
    j = src.find('\n};', i)
    block = src[i:j]
    for line in block.split('\n'):
        m = re.match(r'^  "([a-z0-9_]+)": \{', line)
        if not m:
            continue
        gid = m.group(1)
        if gid == 'peg_solitaire' or 'solitaire' in gid or gid == 'pyramid':  # pyramid (#451) = 金字塔接龙 Pyramid Solitaire，正名即纸牌接龙，非串味
            continue
        if BAD.search(line):
            fails.append('%s 的 %s 译文串了 Peg Solitaire' % (gid, const))

print('NAMEPOISON ' + ('PASS' if not fails else 'FAIL'))
for f in fails:
    print('  ✗ ' + f)
sys.exit(0 if not fails else 1)
