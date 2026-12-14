# -*- coding: utf-8 -*-
"""统计「固定亮色底 + 白字」剩余点（跨多行写法），供已知缺口引用。"""
import io, os, re

ROOT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'entry', 'src', 'main', 'ets')
LIGHT = r'(emerald|rose|teal|violet|sky|orange|amber|cyan|berry|lime|yellow)'
TOKENS = ('Color.White', "'#FFFFFF'", 'Overlay.onColor')
rows = []
for dp, _, fs in os.walk(ROOT):
    for fn in fs:
        if not fn.endswith('.ets'):
            continue
        p = os.path.join(dp, fn)
        lines = io.open(p, encoding='utf-8').read().split('\n')
        for i, line in enumerate(lines):
            if '.backgroundColor(' not in line:
                continue
            m = re.search(r'backgroundColor\((.*)\)', line)
            if not m or not re.search(r'Palette\.' + LIGHT, m.group(1)):
                continue
            window = '\n'.join(lines[max(0, i - 3):i + 3])
            if any(t in window for t in TOKENS):
                rows.append((fn, i + 1))
print('remaining light-fill white sites:', len(rows))
print('files:', len(set(r[0] for r in rows)))
