#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""规则页语种审计：每款 HowTo 至少 12 语。

判据：`GameHowTo.ets` 里每个游戏块内、缩进 4 空格的 `lang:` 键的个数 >= 12。
不足 12 的列出来并退出 1。
（旧版只打印、恒 return 0；现在退出码表达结果，不足即红。）

用法：
  python3 tools/check_howto_langs.py              # 退出码 1 = 有不足 12 语的游戏
  python3 tools/check_howto_langs.py --self-test  # 反证尺子
退出码：0 = 全部 >=12 语 ｜ 1 = 有不足 ｜ 2 = 自检失败/文件缺失
"""
import io
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PATH = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameHowTo.ets')
MIN_LANGS = 12


def audit(text):
    low = []
    total = 0
    starts = [(m.start(), m.group(1)) for m in re.finditer(r"\n  '([a-z0-9_]+)': \{", text)]
    for idx, (s, gid) in enumerate(starts):
        total += 1
        nxt = starts[idx + 1][0] if idx + 1 < len(starts) else len(text)
        seg = text[s:nxt]
        langs = set(re.findall(r'^\s{4}([a-zA-Z-]+)\s*:', seg, re.M))
        if len(langs) < MIN_LANGS:
            low.append((gid, len(langs)))
    return total, low


def self_test():
    def block(gid, langs):
        out = "\n  '%s': {\n    zh: [\n      'x',\n    ],\n" % gid
        for l in langs:
            out += "    %s: [\n      'y',\n    ],\n" % l
        return out + "  },\n"
    full = ['en', 'ja', 'ko', 'fr', 'de', 'es', 'it', 'pt', 'ru', 'ar', 'zh-Hant']
    short = full[:-1]
    tw = "export const HOW_TO = {\n" + block('a', full) + block('b', short) + "}\n"
    total, low = audit(tw)
    tw2 = "export const HOW_TO = {\n" + block('a', full) + block('b', full) + "}\n"
    total2, low2 = audit(tw2)
    ok = (total == 2 and low == [('b', 11)] and total2 == 2 and low2 == [])
    if not ok:
        print('     ⚠️ got', total, low, total2, low2)
    return ok, 2


def main():
    if '--self-test' in sys.argv:
        ok, n = self_test()
        print('  %s（%d 条反证）' % ('✅ 通过' if ok else '❌ 失败', n))
        return 0 if ok else 2
    if not os.path.exists(PATH):
        print('  🔴 缺文件：%s' % PATH)
        return 2
    text = io.open(PATH, encoding='utf-8').read()
    total, low = audit(text)
    print('HOWTOLANG total=%d under12=%d' % (total, len(low)))
    for gid, n in low:
        print('  - %s: %d' % (gid, n))
    if low:
        return 1
    print('OK 全部 >=12 语')
    return 0


if __name__ == '__main__':
    sys.exit(main())
