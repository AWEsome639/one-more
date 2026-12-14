# -*- coding: utf-8 -*-
import io, os, re

ROOT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'entry', 'src', 'main', 'ets')
LIGHT = r'(emerald|amber|cyan|orange|sky|lime|teal|yellow)'
pat = re.compile(r'fontColor\(Palette\.' + LIGHT + r'\)')
rows = []
for dp, _, fs in os.walk(ROOT):
    for fn in fs:
        if not fn.endswith('.ets'):
            continue
        p = os.path.join(dp, fn)
        lines = io.open(p, encoding='utf-8').read().split('\n')
        for i, line in enumerate(lines):
            if not pat.search(line):
                continue
            rows.append((fn, i + 1, line.strip()[:88]))
for r in rows:
    print('%s:%d %s' % r)
print('total', len(rows))
