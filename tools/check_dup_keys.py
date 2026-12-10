#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""闸门：查重复 key（构建期会直接失败的那种）。

检查：
  · GameI18n.ets 的 DICT 每行 `"key": { ... }` 是否重复；
  · I18n.ets 的 EXTRA / GAME_NAME / GAME_TAGLINE 同上；
  · （HowTo 的块级解析容易误报，暂不纳入；由 catalog_check 覆盖语种数量。）

重复会让 ArkTS 编译报 duplicate key，或静默覆盖翻译。
"""
import io
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ETS = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core')

ROW = re.compile(r'^\s*"([^"]+)"\s*:\s*\{')


def scan_rows(path, start_marker=None):
    text = io.open(path, encoding='utf-8', errors='ignore').read()
    if start_marker is not None:
        i = text.find(start_marker)
        if i < 0:
            return {}
        text = text[i:]
    seen = {}
    dup = []
    for line in text.splitlines():
        m = ROW.match(line)
        if not m:
            continue
        key = m.group(1)
        if key in seen:
            dup.append(key)
        seen[key] = True
    return dup


def main() -> int:
    problems = []
    for fname, marker in [
        ('GameI18n.ets', 'const DICT'),
        ('I18n.ets', 'const EXTRA'),
    ]:
        path = os.path.join(ETS, fname)
        if os.path.exists(path):
            for k in scan_rows(path, marker):
                problems.append('%s 重复 key：%s' % (fname, k))

    if problems:
        print('DUPCHECK FAIL %d 处' % len(problems))
        for p in problems[:20]:
            print('  ✗ ' + p)
        return 1
    print('DUPCHECK PASS（DICT / EXTRA / GAME_NAME / GAME_TAGLINE 无重复 key）')
    return 0


if __name__ == '__main__':
    sys.exit(main())
