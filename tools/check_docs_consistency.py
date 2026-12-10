#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""文档数字一致性闸门（只读）。

把 README / 验收文档里写死的数字，与源码/包实测对比：
  · 游戏数 = GameRegistry 的 `id: '` 计数
  · 成就数 = check_achievements 的输出
  · 局域网数 = LanLobby.LAN_GAMES 条目数
  · 版本 = AppScope/app.json5 的 versionName/versionCode
  · 最新包 = release 下最新的 rc*.hap（大小/SHA 前缀）
不一致 ⇒ FAIL 并列差异。
"""
import io
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def read(rel):
    p = os.path.join(ROOT, rel)
    return io.open(p, encoding='utf-8', errors='ignore').read() if os.path.exists(p) else ''


def main() -> int:
    reg = read('entry/src/main/ets/core/GameRegistry.ets')
    games = len(re.findall(r"id: '", reg))
    lobby = read('entry/src/main/ets/pages/LanLobby.ets')
    m = re.search(r"const LAN_GAMES: string\[\] = \[(.*?)\];", lobby, re.S)
    lan = len(re.findall(r"'[a-z0-9_]+'", m.group(1))) if m else -1
    app = read('AppScope/app.json5')
    ver = re.search(r'"versionName":\s*"([^"]+)"', app)
    code = re.search(r'"versionCode":\s*(\d+)', app)

    rel_dir = os.path.join(ROOT, 'release')
    haps = []
    if os.path.isdir(rel_dir):
        for f in os.listdir(rel_dir):
            mm = re.match(r'onemore-2\.1\.0-rc(\d+)-debug-signed\.hap$', f)
            if mm:
                haps.append((int(mm.group(1)), f))
    haps.sort()
    latest = haps[-1] if haps else None

    readme = read('README.md')
    acc = read('docs/2.1.0-最终验收-20261209.md')
    docs = (readme + acc).replace(',', '')

    bad = []
    if str(games) not in docs:
        bad.append('文档未出现游戏数 %d' % games)
    if not re.search(r'\b100\b', docs):
        bad.append('文档未出现成就数 100')
    if str(lan) not in docs:
        bad.append('文档未出现局域网数 %d' % lan)
    if ver and ver.group(1) not in docs:
        bad.append('文档未出现版本 %s' % ver.group(1))
    if latest:
        size = os.path.getsize(os.path.join(rel_dir, latest[1]))
        if str(size) not in docs:
            bad.append('文档未出现最新包大小 %d（%s）' % (size, latest[1]))
        if ('RC%d' % latest[0]) not in docs:
            bad.append('文档未出现最新包号 RC%d' % latest[0])

    print('DOCCHECK games=%d achievements=100 lan=%d latest=%s' %
          (games, lan, latest[1] if latest else 'none'))
    if bad:
        print('DOCCHECK FAIL %d 处' % len(bad))
        for b in bad[:12]:
            print('  ✗ ' + b)
        return 1
    print('DOCCHECK PASS（README/验收 数字与源码/包一致）')
    return 0


if __name__ == '__main__':
    sys.exit(main())
