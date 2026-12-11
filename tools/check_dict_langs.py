#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""字典语种完整性审计（只读，不失败）。

检查 GameI18n.DICT 每个词条包含的语种数（目标 18：zh + 17 译语），
输出缺口最大的前 20 条，并给出总词条/达标数。
"""
import io
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PATH = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameI18n.ets')
ROW = re.compile(r'^\s*"([^"]+)":\s*\{(.*)\},?\s*$')


def main() -> int:
    text = io.open(PATH, encoding='utf-8').read()
    rows = []
    for line in text.splitlines():
        m = ROW.match(line)
        if not m:
            continue
        key, body = m.group(1), m.group(2)
        langs = set(re.findall(r'"([a-zA-Z-]+)"\s*:', body))
        rows.append((key, len(langs)))
    low = sorted([r for r in rows if r[1] < 17], key=lambda x: x[1])
    print('DICTLANG rows=%d full17=%d below=%d' % (len(rows), len(rows) - len(low), len(low)))
    for k, n in low[:20]:
        print('  - %s: %d 语' % (k, n))
    if low:
        print('DICTLANG FAIL（%d 行不足 17 语）' % len(low))
        return 1
    print('DICTLANG PASS（全部 %d 行 17 语）' % len(rows))
    return 0


if __name__ == '__main__':
    sys.exit(main())
