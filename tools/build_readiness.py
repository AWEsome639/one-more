#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""构建待办清单（只读）：列出「已改未构建」的讲解功能与所需真机断言。

运行不编译、不开模拟器，只读源码与 git 状态。
"""
import io
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GAMES = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games')

ITEMS = [
    ('国际象棋', 'GChess.ets', 'whyMove', 'CHESSWHYTEST', 'AI：'),
    ('中国象棋', 'GXiangqi.ets', 'whyXq', 'XQWHYTEST', 'AI：'),
    ('将棋', 'GShogi.ets', 'whyShogi', 'SHOGIWHYTEST', 'AI：'),
    ('军棋', 'GJunqi.ets', 'whyJunqi', 'JQWHYTEST', 'AI：'),
    ('四国军棋', 'GJunqi4.ets', 'whyJunqi4', 'J4WHYTEST', 'AI：'),
    ('21 点', 'GBlackjack.ets', 'whyBj', 'BJWHYTEST', '建议：'),
    ('视频扑克', 'GVideoPoker.ets', 'whyVp', 'VPWHYTEST', '建议：'),
    ('五子棋', 'GGomoku.ets', 'whyGomoku', 'GOMOKUWHYTEST', 'AI：'),
    ('黑白棋', 'GReversi.ets', 'whyReversi', 'REVERSIWHYTEST', 'AI：'),
]


def git_changed():
    # 与「最后一次打包（release/*.hap 变更）」相比，游戏目录里有哪些文件改过
    try:
        rel = subprocess.run(['git', 'log', '-1', '--format=%H', '--', 'release'],
                             cwd=ROOT, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, timeout=30)
        base = rel.stdout.decode('utf-8', errors='replace').strip()
        if base:
            r = subprocess.run(['git', 'diff', '--name-only', base + '..HEAD', '--',
                                'entry/src/main/ets/games', 'entry/src/main/ets/core'],
                               cwd=ROOT, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, timeout=30)
            return r.stdout.decode('utf-8', errors='replace')
        r = subprocess.run(['git', 'status', '--porcelain'], cwd=ROOT,
                           stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, timeout=30)
        return r.stdout.decode('utf-8', errors='replace')
    except Exception:
        return ''


def main() -> int:
    changed = git_changed()
    print('%-8s %-8s %-10s %-16s %s' % ('功能', '函数', '前缀', '自测', '状态'))
    missing = 0
    for label, fname, fn, tag, prefix in ITEMS:
        path = os.path.join(GAMES, fname)
        text = io.open(path, encoding='utf-8', errors='ignore').read() if os.path.exists(path) else ''
        ok_fn = fn in text
        ok_tag = tag in text
        ok_prefix = prefix in text
        dirty = fname in changed
        status = 'BUILT' if not dirty else 'PENDING-BUILD'
        if not (ok_fn and ok_tag and ok_prefix):
            status = 'INCOMPLETE'
            missing += 1
        print('%-8s %-8s %-10s %-16s %s' % (label, 'Y' if ok_fn else 'N',
                                            'Y' if ok_prefix else 'N', tag, status))
    print('—' * 48)
    dirty_count = 0
    for item in ITEMS:
        if item[1] in changed:
            dirty_count += 1
    print('待构建文件数（git 脏）：%d' % dirty_count)
    return 1 if missing else 0


if __name__ == '__main__':
    sys.exit(main())
