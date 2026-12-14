# -*- coding: utf-8 -*-
import io
import os

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FILES = ['docs/2.0.1-提审操作清单.md', 'docs/2.0.1-五分钟验收卡.md', 'docs/2.0.1-发布说明-RELEASE.md']
OLD_APPS = ['onemore-2.0.1-release-signed-20261129-0420.app',
            'onemore-2.0.1-release-signed-20261129-0300.app']
NEW_APP = 'onemore-2.0.1-release-signed-20261130-3300.app'
OLD_SIZES = ['15,162,875', '15,161,544', '15,149,815']
NEW_SIZE = '15,200,332'
OLD_SHAS = ['4FE31D409C5BA48C400647CD689B3DBBAC6910678E616E595C3357B800660C76']
NEW_SHA = '06B748F16097FDD09C7A5E08D77AA7298A8BCA1FC7F03E6166E2E07D48C5FC5A'
TEXT = [
    ('2026-11-29 更新（以此块为准', '2026-11-30 更新（以此块为准'),
    ('2026-11-29 04:18', '2026-11-30 15:47'),
    ('2026-11-29 06:35', '2026-11-30 17:55'),
]
for rel in FILES:
    p = os.path.join(BASE, *rel.split('/'))
    t = io.open(p, encoding='utf-8').read()
    n = 0
    for a in OLD_APPS:
        n += t.count(a)
        t = t.replace(a, NEW_APP)
    for a in OLD_SIZES:
        n += t.count(a)
        t = t.replace(a, NEW_SIZE)
    for a in OLD_SHAS:
        n += t.count(a)
        t = t.replace(a, NEW_SHA)
    for a, b in TEXT:
        n += t.count(a)
        t = t.replace(a, b)
    io.open(p, 'w', encoding='utf-8', newline='\n').write(t)
    print(rel, 'replacements', n)
