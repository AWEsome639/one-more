#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""规则页语种审计（只报告，不失败）。

目标：每款 HowTo 至少 12 语；当前有几款不足，作为已知缺口跟踪。
输出：under12 列表 + 每款语种数；全部 >=12 时打印 OK。
"""
import io
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PATH = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameHowTo.ets')


def main() -> int:
    text = io.open(PATH, encoding='utf-8').read()
    low = []
    total = 0
    starts = [(m.start(), m.group(1)) for m in re.finditer(r"\n  '([a-z0-9_]+)': \{", text)]
    for idx, (s, gid) in enumerate(starts):
        total += 1
        nxt = starts[idx + 1][0] if idx + 1 < len(starts) else len(text)
        seg = text[s:nxt]
        langs = set(re.findall(r'^\s{4}([a-zA-Z-]+)\s*:', seg, re.M))
        if len(langs) < 12:
            low.append((gid, len(langs)))
    print('HOWTOLANG total=%d under12=%d' % (total, len(low)))
    for gid, n in low:
        print('  - %s: %d' % (gid, n))
    if not low:
        print('OK 全部 >=12 语')
    return 0  # 只报告


if __name__ == '__main__':
    sys.exit(main())
