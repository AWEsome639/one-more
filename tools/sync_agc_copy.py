# -*- coding: utf-8 -*-
import io

p = r'D:\work\one-more\docs\2.0.1-AGC发布文案.md'
t = io.open(p, encoding='utf-8').read()
pairs = [
    ('release/onemore-2.0.1-release-signed-20261129-0420.app',
     'release/onemore-2.0.1-release-signed-20261130-3300.app'),
    ('15,162,875', '15,200,332'),
    ('4FE31D40…60C76', '06B748F1…C5FC5A'),
    ('（2026-11-29 06:35 快照）', '（2026-11-30 17:55 快照）'),
]
for a, b in pairs:
    assert t.count(a) >= 1, a
    t = t.replace(a, b)
io.open(p, 'w', encoding='utf-8', newline='\n').write(t)
print('agc copy synced')
