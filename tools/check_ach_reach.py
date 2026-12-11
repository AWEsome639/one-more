#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""成就可达性闸门。

成就的进度条件通常写成 `cleared.indexOf('<gameId>') >= 0`。
如果 gameId 拼错/已改名，这个成就就永远解锁不了（静默不可达）。
本闸门把所有条件里的 gameId 与 GameRegistry 的 id 集比对，缺一个即 FAIL。

用法：python tools/check_ach_reach.py
"""
import io
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REG = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameRegistry.ets')
STORE = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'ProgressStore.ets')


def main() -> int:
    reg = io.open(REG, encoding='utf-8', errors='ignore').read()
    ids = set(re.findall(r"id: '([a-z0-9_]+)'", reg))
    store = io.open(STORE, encoding='utf-8', errors='ignore').read()
    conds = set(re.findall(r"cleared\.indexOf\('([a-z0-9_]+)'\)", store))
    if not conds:
        print('ACHREACH FAIL 没有解析到任何 cleared.indexOf(...) 条件')
        return 1
    dead = sorted(c for c in conds if c not in ids)
    if dead:
        print('ACHREACH FAIL 这些成就条件引用了不存在的游戏 id：%s' % '、'.join(dead))
        return 1
    print('ACHREACH PASS（%d 个成就条件游戏 id 全部存在于 %d 款注册表）' % (len(conds), len(ids)))
    return 0


if __name__ == '__main__':
    sys.exit(main())
