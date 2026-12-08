#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""闸门：每款游戏都必须接竞速钩子（LanRace.noteStart / noteDone）。

判据：
  · 每个 entry/src/main/ets/games/*.ets 同时出现 LanRace.noteStart 与 LanRace.noteDone；
  · 覆盖率必须 100%，否则退出码 1。
"""
import io
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GAMES = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games')


def main() -> int:
    total = 0
    miss = []
    for name in sorted(os.listdir(GAMES)):
        if not name.endswith('.ets'):
            continue
        total += 1
        path = os.path.join(GAMES, name)
        text = io.open(path, encoding='utf-8', errors='ignore').read()
        if 'LanRace.noteStart' in text and 'LanRace.noteDone' in text:
            continue
        miss.append(name)
    ok = total - len(miss)
    print('RACECHECK %d/%d 款已接竞速钩子' % (ok, total))
    if miss:
        print('缺钩子：' + ', '.join(miss))
        return 1
    print('✅ 竞速钩子覆盖 100%')
    return 0


if __name__ == '__main__':
    sys.exit(main())
