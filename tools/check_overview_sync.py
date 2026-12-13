#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""交付总览一致性门禁（文档里的数要有尺子）。

判据：
  1. `docs/2.1.0-交付总览-*.md` 里的包体积与 SHA256 必须等于 `release/` 里最新 HAP 的实测值；
  2. 总览里写的「N 道门禁」必须等于 `tools/check_all.py` 实际注册的门禁条数；
  3. 总览里写的游戏数必须等于 GameRegistry 的 id 数。
做法：只读 + 打印实测值，FAIL 时列出差异。
"""
import glob
import hashlib
import io
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
fails = []

overviews = sorted(glob.glob(os.path.join(ROOT, 'docs', '2.1.0-交付总览-*.md')))
haps = sorted(glob.glob(os.path.join(ROOT, 'release', 'onemore-*.hap')), key=os.path.getmtime)
if not overviews:
    fails.append('缺 docs/2.1.0-交付总览-*.md')
if not haps:
    fails.append('release/ 下没有 HAP')

if overviews and haps:
    doc = io.open(overviews[-1], encoding='utf-8').read()
    hap = haps[-1]
    size = os.path.getsize(hap)
    with open(hap, 'rb') as f:
        sha = hashlib.sha256(f.read()).hexdigest().upper()
    print('HAP: %s  %d B  %s' % (os.path.basename(hap), size, sha[:12] + '…'))

    m = re.search(r'([\d,]+)\s*B', doc)
    if not m:
        fails.append('总览里找不到包体积')
    elif int(m.group(1).replace(',', '')) != size:
        fails.append('总览体积 %s != 实测 %d' % (m.group(1), size))

    m2 = re.search(r'([0-9A-F]{16,64})', doc)
    if not m2:
        fails.append('总览里找不到 SHA256')
    elif not sha.startswith(m2.group(1)):
        fails.append('总览 SHA %s… != 实测 %s…' % (m2.group(1)[:12], sha[:12]))

    gates_src = io.open(os.path.join(ROOT, 'tools', 'check_all.py'), encoding='utf-8').read()
    n_gates = len(re.findall(r"^\s*\('[^']+',\s*\[", gates_src, re.M))
    m3 = re.search(r'(\d+)\s*道门禁', doc)
    if not m3:
        fails.append('总览里找不到「N 道门禁」')
    elif int(m3.group(1)) != n_gates:
        fails.append('总览门禁数 %s != 实测 %d' % (m3.group(1), n_gates))
    print('门禁实测：%d 道' % n_gates)

    reg = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameRegistry.ets'),
                  encoding='utf-8', errors='ignore').read()
    n_games = len(re.findall(r"\{ id: '[a-z0-9_]+'", reg))
    m4 = re.search(r'\*\*(\d+)\s*款游戏', doc) or re.search(r'(\d+)\s*款（每款', doc)
    if m4 and int(m4.group(1)) != n_games:
        fails.append('总览游戏数 %s != 实测 %d' % (m4.group(1), n_games))
    print('游戏实测：%d 款' % n_games)

print('OVERVIEWSYNC ' + ('PASS' if not fails else 'FAIL'))
for f in fails:
    print('  ✗ ' + f)
sys.exit(0 if not fails else 1)
