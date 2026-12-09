#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""HowTo 串接文案审计（只读，不失败）。

判据：字符串里出现 `\\', \\'`（转义单引号 + 逗号 + 转义单引号），
说明多款游戏的文案被粘成了一条。块边界按「下一个 'id': {」切分（已知格式）。

输出：总数、受影响游戏数、前 20 款；退出码恒 0（只报告）。
"""
import io
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PATH = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameHowTo.ets')
MERGED = "\\', \\'"


def main() -> int:
    text = io.open(PATH, encoding='utf-8').read()
    starts = [(m.start(), m.group(1)) for m in re.finditer(r"\n  '([a-z0-9_]+)': \{", text)]
    hit = []
    for i, (s, gid) in enumerate(starts):
        e = starts[i + 1][0] if i + 1 < len(starts) else len(text)
        seg = text[s:e]
        n = seg.count(MERGED)
        if n:
            hit.append((gid, n))
    total = sum(n for _, n in hit)
    print('MERGEDSTR occurrences=%d games=%d total_games=%d' % (total, len(hit), len(starts)))
    for gid, n in hit[:20]:
        print('  - %s: %d' % (gid, n))
    return 0


if __name__ == '__main__':
    sys.exit(main())
