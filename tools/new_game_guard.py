# -*- coding: utf-8 -*-
"""新游戏守卫：加游戏前先查「id / 文件 / 类名」是否已被占用。

用法：
  python tools/new_game_guard.py <id> [--file GXxx.ets]

退出码：0 = 可用；1 = 冲突（已存在同名 id 或文件）。
还会列出几个「经典但尚未收录」的候选 id，供选品时避开重复。
"""
import io
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REG = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameRegistry.ets')
GAMES = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games')

CANDIDATES = ['yavalath', 'twixt', 'santorini', 'halma', 'fanorona', 'alquerque', 'dara', 'sholo_guti',
              'bagh_chal', 'oware', 'senet', 'ur', 'goose', 'parcheesi', 'mahjong', 'pyramid', 'klondike',
              'spider', 'battleship', 'dvonn', 'yinsh', 'gipf', 'zertz', 'tzaar', 'amazons', 'epsilon']


def main() -> int:
    if len(sys.argv) < 2:
        print(__doc__)
        return 1
    gid = sys.argv[1].strip()
    fname = None
    if '--file' in sys.argv:
        try:
            fname = sys.argv[sys.argv.index('--file') + 1]
        except IndexError:
            fname = None
    title = None
    if '--name' in sys.argv:
        try:
            title = sys.argv[sys.argv.index('--name') + 1]
        except IndexError:
            title = None

    registry = io.open(REG, encoding='utf-8').read()
    ids = set(re.findall(r"id: '([a-z0-9_]+)'", registry))
    files = set(n.lower() for n in os.listdir(GAMES))

    problems = []
    if gid in ids:
        problems.append('id 已存在：%s' % gid)
    if fname:
        if fname.lower() in files:
            problems.append('文件已存在：%s' % fname)
        cls = os.path.splitext(fname)[0]
        if re.search(r'export struct ' + re.escape(cls) + r'\b', registry + ''.join(
                io.open(os.path.join(GAMES, n), encoding='utf-8', errors='ignore').read()
                for n in os.listdir(GAMES))):
            problems.append('类名已存在：%s' % cls)

    free = [c for c in CANDIDATES if c not in ids]
    print('registry ids: %d ｜ game files: %d' % (len(ids), len(files)))

    # 语义重名：显示名 / 英文名完全一致，或名字里的数字相同（防「换个 id 再做一遍同一玩法」）
    if title:
        norm = re.sub(r'[^0-9a-z\u4e00-\u9fff]+', '', title.lower())
        digits = set(re.findall(r'\d+', title))
        entries = re.findall(
            r"\{ id: '([a-z0-9_]+)', name: '([^']*)', tagline: '([^']*)'.*?enName: '([^']*)'(?:, enTagline: '([^']*)')?",
            registry)
        for e in entries:
            names = [e[1], e[3]]
            if norm and any(norm == re.sub(r'[^0-9a-z\u4e00-\u9fff]+', '', n.lower()) for n in names):
                problems.append('语义重名：%s ≈ %s（%s）' % (title, e[1], e[0]))
            elif digits and any(digits & set(re.findall(r'\d+', n)) for n in names):
                problems.append('疑似同玩法（数字同名）：%s ≈ %s（%s）' % (title, e[1], e[0]))

    if problems:
        print('❌ 冲突：' + '；'.join(problems))
        print('可用候选（未占用）：' + ', '.join(free[:12]))
        return 1
    print('✅ 可用：id=%s%s' % (gid, ('，文件=%s' % fname) if fname else ''))
    print('未收录候选：' + ', '.join(free[:12]))
    return 0


if __name__ == '__main__':
    sys.exit(main())
