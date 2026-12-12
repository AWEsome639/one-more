#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""联机悔棋接线闸门。

判据（每个接入悔棋的游戏都必须满足）：
  1. 调用 `LanMatch.setUndoHandlers(`；
  2. 定义 `private askLanUndo(`（对方请求时的确认 UI）；
  3. 定义 `private applyLanUndo(`（真正回退棋盘）；
  4. 某个按钮/按键里调用 `LanMatch.requestUndo()`（发起请求）。

当前接入：五子棋（GGomoku）、四子棋（GConnectFour）。

用法：python tools/check_lan_undo.py
"""
import io
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GAMES = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games')


def main() -> int:
    users = []
    bad = []
    for f in sorted(os.listdir(GAMES)):
        if not f.endswith('.ets'):
            continue
        text = io.open(os.path.join(GAMES, f), encoding='utf-8', errors='ignore').read()
        if 'LanMatch.setUndoHandlers(' not in text:
            continue
        users.append(f)
        for need, label in [('private askLanUndo(', '缺 askLanUndo'),
                            ('private applyLanUndo(', '缺 applyLanUndo'),
                            ('LanMatch.requestUndo()', '缺 requestUndo 调用')]:
            if need not in text:
                bad.append('%s：%s' % (f, label))
    if not users:
        print('LANUNDO FAIL 没有任何游戏接入联机悔棋')
        return 1
    if bad:
        print('LANUNDO FAIL %d 处（%d 个接入文件）' % (len(bad), len(users)))
        for b in bad:
            print('  - ' + b)
        return 1
    print('LANUNDO PASS（%d 个游戏接入：%s）' % (len(users), '、'.join(sorted(users))))
    return 0


if __name__ == '__main__':
    sys.exit(main())
