#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""每日挑战个性化闸门（只读）。

判据：
  · dailyGameId 里必须读 ProgressStore.playsOf（按玩过的次数个性化）；
  · 必须有 DAILYPICKTEST 自测（同日两次一致 + 结果属于候选集）。
"""
import io
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PATH = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'ProgressStore.ets')


def main() -> int:
    t = io.open(PATH, encoding='utf-8').read()
    start = t.find('static dailyGameId(')
    end = t.find('static runDailySelfTest(', start)
    body = t[start:end if end > start else start + 3000]
    bad = []
    if 'playsOf(' not in body:
        bad.append('dailyGameId 未使用 playsOf（没有个性化）')
    if 'tie' not in body:
        bad.append('dailyGameId 缺少同分 tie-break（同日不稳定）')
    if 'DAILYPICKTEST' not in t:
        bad.append('缺少 DAILYPICKTEST')
    if bad:
        print('DAILYPICK FAIL %d 处' % len(bad))
        for b in bad:
            print('  ✗ ' + b)
        return 1
    print('DAILYPICK PASS（按 playsOf 个性化 + 同日 tie-break + 自测）')
    return 0


if __name__ == '__main__':
    sys.exit(main())
