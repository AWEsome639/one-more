#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""新六局页面文字对比度门禁（RC375 修复的防回退）。

背景（§984）：wood / pixel / neon 是深色系皮肤（ink 是浅色），而新六局页面底色跟 theme；
若页面级 Text 用 `Skin.inkColor(this.theme.ink)`，浅主题下会变成「浅字落白底」（标题对比度 1.26:1）。
修法：页面级 Text 跟 theme.ink / theme.inkSoft；底色是 Skin.surfaceBg(...) 的**按钮**仍用 Skin.inkColor。

判据：对六局新游戏（亚马逊/突破/孔纳内/维京棋/卡拉哈/节奏轨道）逐行扫描，
凡 `Text(` 所属的 `.fontColor(` 行里出现 `Skin.inkColor(this.theme` 或 `Skin.inkSoftColor(this.theme` 即失败。
"""
import io
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GAMES = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games')
TARGETS = ['GAmazons.ets', 'GBreakthrough.ets', 'GKonane.ets', 'GTafl.ets', 'GKalah.ets', 'GBeatTrack.ets']
fails = []
checked = 0
for f in TARGETS:
    p = os.path.join(GAMES, f)
    if not os.path.exists(p):
        fails.append('缺文件 %s' % f)
        continue
    lines = io.open(p, encoding='utf-8', errors='ignore').read().split('\n')
    for i, l in enumerate(lines):
        if 'Skin.inkColor(this.theme' not in l and 'Skin.inkSoftColor(this.theme' not in l:
            continue
        comp = ''
        for k in range(i, max(-1, i - 12), -1):
            m = re.search(r'\b(Text|Button|Span)\(', lines[k])
            if m:
                comp = m.group(1)
                break
        if comp == 'Text':
            fails.append('%s:%d Text 使用 Skin.ink*(this.theme…)（应改用 this.theme.ink/inkSoft）' % (f, i + 1))
        checked += 1

print('TEXTCONTRAST ' + ('PASS' if not fails else 'FAIL') + '（六局新棋文本着色 %d 处已查）' % checked)
for x in fails:
    print('  ✗ ' + x)
sys.exit(0 if not fails else 1)
