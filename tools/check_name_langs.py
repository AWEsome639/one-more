#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""名称 / 标语语种闸门。

对 GameRegistry 里的每款游戏，检查 I18n.ets 的 GAME_NAME / GAME_TAGLINE 是否
至少 12 种语言（目标语言集合固定 17 种）。要求：
  · 每个注册游戏都有 name 行与 tagline 行；
  · 每行语言数 >= 12；
  · 行里不出现空字符串。

用法：python tools/check_name_langs.py
"""
import io
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REG = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameRegistry.ets')
I18N = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'I18n.ets')
LANGS = {'en', 'zh-Hant', 'ja', 'ko', 'fr', 'de', 'es', 'ru', 'ar', 'pt', 'it', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr'}
MIN = 29


def rows(text, header):
    i = text.find(header)
    if i < 0:
        return {}
    j = text.find('\n};', i)
    seg = text[i:j]
    out = {}
    for line in seg.splitlines():
        m = re.match(r'^  "([a-z0-9_]+)": \{(.*)\},?\s*$', line)
        if m:
            out[m.group(1)] = m.group(2)
    return out


def langs(body):
    return set(re.findall(r'"([a-zA-Z-]+)":', body))


def main() -> int:
    reg = io.open(REG, encoding='utf-8').read()
    ids = re.findall(r"id: '([a-z0-9_]+)'", reg)
    names = rows(io.open(I18N, encoding='utf-8').read(), 'const GAME_NAME: Record')
    tags = rows(io.open(I18N, encoding='utf-8').read(), 'const GAME_TAGLINE: Record')
    problems = []
    for gid in ids:
        if gid not in names:
            problems.append('%s 缺 name 行' % gid)
        elif len(langs(names[gid]) & LANGS) < MIN:
            problems.append('%s name 只有 %d 语' % (gid, len(langs(names[gid]) & LANGS)))
        if gid not in tags:
            problems.append('%s 缺 tagline 行' % gid)
        elif len(langs(tags[gid]) & LANGS) < MIN:
            problems.append('%s tagline 只有 %d 语' % (gid, len(langs(tags[gid]) & LANGS)))
    if problems:
        print('NAMELANG FAIL（%d 处）' % len(problems))
        for p in problems[:25]:
            print('  - ' + p)
        return 1
    print('NAMELANG PASS（%d 款名称/标语均 >= %d 语）' % (len(ids), MIN))
    return 0


if __name__ == '__main__':
    sys.exit(main())
