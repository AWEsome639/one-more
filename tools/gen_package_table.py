# -*- coding: utf-8 -*-
"""生成发布包真实校验表（以磁盘上的 .app 实算，防台账被改写后失真）。"""
import glob
import hashlib
import io
import os

OUT = r'docs\发布包-真实校验表.md'
rows = []
for p in sorted(glob.glob(r'release\*.app')):
    b = os.path.getsize(p)
    h = hashlib.sha256(open(p, 'rb').read()).hexdigest().upper()
    rows.append((os.path.basename(p), b, h))

lines = [
    '# 发布包真实校验表（磁盘实算）',
    '',
    '> 用途：台账/报告里的历史字节与 SHA 曾被「同步包号」脚本全局替换污染；',
    '> 本表由磁盘上的 `.app` 逐一实算生成，**以本表为准**。',
    f'> 生成时间：2026-12-02；共 **{len(rows)}** 个包。',
    '',
    '| 文件 | 字节 | SHA256 |',
    '|---|---|---|',
]
for name, b, h in rows:
    lines.append(f'| `{name}` | {b:,} | `{h}` |')

io.open(OUT, 'w', encoding='utf-8', newline='\n').write('\n'.join(lines) + '\n')
print('wrote', OUT, len(rows), 'rows')
