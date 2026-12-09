#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""HowTo 结构审计（只读，不失败）：找出「一条语言数组里塞了 >=6 条规则」的损坏。

历史批量插入曾把多款游戏的文案粘进同一条字符串；修复后应为 0。
块边界：从 \n  'id': { 到下一个同样的起点（文件格式如此，块尾是 ]},）。
"""
import io
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PATH = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameHowTo.ets')
ARRAY = re.compile(r"^(\s{4})([a-zA-Z-]+): \[(.*?)\]\}?,?\s*$", re.S | re.M)
STR = re.compile(r"'((?:[^'\\]|\\.)*)'")


def main() -> int:
    text = io.open(PATH, encoding='utf-8').read()
    starts = [(m.start(), m.group(1)) for m in re.finditer(r"\n  '([a-z0-9_]+)': \{", text)]
    bad = []
    for i, (s, gid) in enumerate(starts):
        e = starts[i + 1][0] if i + 1 < len(starts) else len(text)
        for m in ARRAY.finditer(text[s:e]):
            n = len(STR.findall(m.group(3)))
            if n >= 6:
                bad.append((gid, m.group(2), n))
    print('HOWTOSTR games=%d arrays_over5=%d' % (len(starts), len(bad)))
    for gid, lang, n in bad[:20]:
        print('  - %s/%s: %d strings' % (gid, lang, n))
    return 0


if __name__ == '__main__':
    sys.exit(main())
