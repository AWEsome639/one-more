#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""规则页转义污染检测（只读）。

背景：HowTo 用单引号字符串，历史批量插入时出现过「多款文案串成一条」的问题，
表现为字符串里含 `\\'`（转义单引号）且长度异常。

判据：
  · 单条文案含 `\\'`（转义单引号）⇒ 可疑（中英文规则几乎不用撇号）；
  · 单条文案长度 > 220 字符 ⇒ 可疑（正常一条 ≤ 120）。
输出前 20 条，便于逐款手修。
"""
import io
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PATH = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameHowTo.ets')


def main() -> int:
    text = io.open(PATH, encoding='utf-8').read()
    bad = []
    for gid in re.findall(r"\n  '([a-z0-9_]+)': \{", text):
        s = text.find("\n  '%s': {" % gid)
        e = text.find("\n  },", s)
        seg = text[s:e if e > 0 else s + 6000]
        # 匹配单引号字符串，允许 \' 转义
        for m in re.finditer(r"'((?:[^'\\]|\\.)*)'", seg):
            val = m.group(1)
            if "\\', \\'" in val or len(val) > 200:
                bad.append((gid, len(val)))
                break
    print('HOWTOSTR total_games=%d suspicious=%d' % (len(re.findall(r"\n  '([a-z0-9_]+)': \{", text)), len(bad)))
    for gid, n in bad[:20]:
        print('  - %s: %d chars' % (gid, n))
    return 0  # 只报告


if __name__ == '__main__':
    sys.exit(main())
