#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""包体预算门禁（对应目标「4GB 是可用空间」）。

判据：
  1. 最新 HAP 必须存在且 < 4096 MiB（硬上限），同时报出当前占用与 Top 5 资源；
  2. 单个资源文件不得 > 12 MiB（防「一张图吃掉几十 MB」的膨胀）；
  3. media 目录总量与文件数报数，便于和文档里的包表对账。
失败即 FAIL；只读，不改文件。
"""
import glob
import io
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REL = os.path.join(ROOT, 'release')
MEDIA = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media')
HAP_CAP = 4096 * 1024 * 1024
FILE_CAP = 12 * 1024 * 1024
fails = []

haps = sorted(glob.glob(os.path.join(REL, 'onemore-*.hap')), key=os.path.getmtime)
if not haps:
    fails.append('release/ 下没有 HAP')
    hap = None
else:
    hap = haps[-1]
    size = os.path.getsize(hap)
    print('HAP %s = %.1f MiB (cap 4096 MiB, %.2f%%)' % (
        os.path.basename(hap), size / 1024 / 1024, size * 100.0 / HAP_CAP))
    if size >= HAP_CAP:
        fails.append('HAP 超过 4 GiB 上限')

files = []
if os.path.isdir(MEDIA):
    for name in os.listdir(MEDIA):
        p = os.path.join(MEDIA, name)
        if os.path.isfile(p):
            files.append((os.path.getsize(p), name))
files.sort(reverse=True)
total = sum(s for s, _ in files)
print('media: %d 个文件，合计 %.2f MiB' % (len(files), total / 1024 / 1024))
for s, n in files[:5]:
    print('  top: %-40s %.2f MiB' % (n, s / 1024 / 1024))
    if s > FILE_CAP:
        fails.append('%s 单文件 %.1f MiB 超过 12 MiB 膨胀线' % (n, s / 1024 / 1024))

print('PACKBUDGET ' + ('PASS' if not fails else 'FAIL'))
for f in fails:
    print('  ✗ ' + f)
sys.exit(0 if not fails else 1)
