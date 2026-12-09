#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""译文残留中文检查（只读）。

中文/繁体/日文允许汉字；其余语种（en/ko/fr/de/es/pt/it/ru/ar/tr/vi/id/hi/nl/pl）
若单条规则文案里出现 >3 个汉字，判为未翻译/复读。
输出违规前 20 条；有违规则 FAIL。
"""
import io
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PATH = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameHowTo.ets')
ARRAY = re.compile(r"^(\s{4})([a-zA-Z-]+): \[(.*?)\]\}?,?\s*$", re.S | re.M)
STR = re.compile(r"'((?:[^'\\]|\\.)*)'")
CJK = re.compile(r'[\u4e00-\u9fff]')
ALLOW = {'zh', 'zh-Hant', 'ja'}


def main() -> int:
    text = io.open(PATH, encoding='utf-8').read()
    starts = [(m.start(), m.group(1)) for m in re.finditer(r"\n  '([a-z0-9_]+)': \{", text)]
    bad = []
    checks = 0
    for i, (s, gid) in enumerate(starts):
        e = starts[i + 1][0] if i + 1 < len(starts) else len(text)
        for m in ARRAY.finditer(text[s:e]):
            lang = m.group(2)
            if lang in ALLOW:
                continue
            for val in STR.findall(m.group(3)):
                checks += 1
                n = len(CJK.findall(val))
                if n > 3:
                    bad.append((gid, lang, n, val[:50]))
    print('CJKTEXT checked=%d violations=%d' % (checks, len(bad)))
    for gid, lang, n, v in bad[:20]:
        print('  - %s/%s: %d 汉字  %s' % (gid, lang, n, v))
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(main())
