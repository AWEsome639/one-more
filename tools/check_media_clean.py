#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""media 资源卫生门禁。

判据：
  1. media 目录里不得残留临时/探针文件（`*_raw*`、`zz_*`、`.tmp`）；
  2. 每个 media 文件都必须被代码引用（`app.media.<name>` 或 `$r('app.media.<name>')`），
     未被引用的列出来（> 20 张才算 FAIL，避免少量预留资源误报）；
  3. 报告 media 总量与最大文件，便于和包体预算对账。
"""
import io
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ETS = os.path.join(ROOT, 'entry', 'src', 'main', 'ets')
MEDIA = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media')
fails = []

code = []
for dp, _, fs in os.walk(ETS):
    for f in fs:
        if f.endswith('.ets'):
            code.append(io.open(os.path.join(dp, f), encoding='utf-8', errors='ignore').read())
code_text = '\n'.join(code)

files = [f for f in os.listdir(MEDIA) if os.path.isfile(os.path.join(MEDIA, f))]
bad_names = [f for f in files if re.search(r'_raw|^zz_|\.tmp$', f)]
for f in bad_names:
    fails.append('media 残留临时文件：%s' % f)

unused = []
used = 0
for f in files:
    stem = re.sub(r'\.(png|jpg|jpeg|webp|svg|wav|mp3)$', '', f, flags=re.I)
    if ('app.media.%s' % stem) in code_text or ('rawfile/%s' % f) in code_text or ('rawfile/%s' % stem) in code_text:
        used += 1
    else:
        unused.append(f)

if len(unused) > 20:
    fails.append('有 %d 个 media 文件未被引用（上限 20）' % len(unused))

sizes = sorted(((os.path.getsize(os.path.join(MEDIA, f)), f) for f in files), reverse=True)
print('media: %d 个文件，引用 %d，未引用 %d，合计 %.2f MiB'
      % (len(files), used, len(unused), sum(s for s, _ in sizes) / 1024 / 1024))
for s, f in sizes[:3]:
    print('  top: %-36s %.0f KB' % (f, s / 1024))
if unused:
    print('  未引用示例：' + ', '.join(sorted(unused)[:8]))

print('MEDIACLEAN ' + ('PASS' if not fails else 'FAIL'))
for f in fails:
    print('  ✗ ' + f)
sys.exit(0 if not fails else 1)
