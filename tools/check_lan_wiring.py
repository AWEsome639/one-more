#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""联机接线闸门：LAN_GAMES 里每一款都必须真的接上了联机层。

判据（全部满足才算接上）：
  1. `LanLobby.LAN_GAMES` 里的 id 能在 `GameHost` 里找到对应组件 `GXxx(`；
  2. 该组件文件里有 `LanMatch.setHandler(`（收对方落子）；
  3. 该组件文件里有 `LanMatch.record(`（发自己的落子）。

用途：防止「大厅里列了某款，但游戏没接联机」这种静默缺口
（2026-12-09 新增 Hex/Yavalath 等时就靠人工核对，容易漏）。

用法：python tools/check_lan_wiring.py
"""
import io
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ETS = os.path.join(ROOT, 'entry', 'src', 'main', 'ets')
LOBBY = os.path.join(ETS, 'pages', 'LanLobby.ets')
HOST = os.path.join(ETS, 'pages', 'GameHost.ets')
GAMES = os.path.join(ETS, 'games')


def main() -> int:
    lobby = io.open(LOBBY, encoding='utf-8', errors='ignore').read()
    m = re.search(r"LAN_GAMES: string\[\] = \[(.*?)\];", lobby, re.S)
    if not m:
        print('LANWIRE FAIL 找不到 LAN_GAMES')
        return 1
    ids = re.findall(r"'([a-z0-9_]+)'", m.group(1))
    host = io.open(HOST, encoding='utf-8', errors='ignore').read()
    bad = []
    for gid in ids:
        mm = re.search(r"else if \(this\.gameId === '%s'\)" % re.escape(gid), host)
        pos = mm.start() if mm else -1
        if pos < 0:
            bad.append('%s：GameHost 没有分支' % gid)
            continue
        seg = host[pos:pos + 3000]
        comp = None
        for cm in re.finditer(r"G([A-Za-z0-9_]+)\(", seg):
            cand = 'G' + cm.group(1) + '.ets'
            if os.path.exists(os.path.join(GAMES, cand)):
                comp = cand
                break
        if comp is None:
            bad.append('%s：找不到对应组件文件' % gid)
            continue
        text = io.open(os.path.join(GAMES, comp), encoding='utf-8', errors='ignore').read()
        if 'LanMatch.setHandler(' not in text:
            bad.append('%s（%s）：缺 LanMatch.setHandler' % (gid, comp))
        if 'LanMatch.record(' not in text:
            bad.append('%s（%s）：缺 LanMatch.record' % (gid, comp))
    if bad:
        print('LANWIRE FAIL %d 处（%d 款联机棋）' % (len(bad), len(ids)))
        for b in bad:
            print('  - ' + b)
        return 1
    print('LANWIRE PASS（%d 款联机棋：大厅 id → GameHost 分支 → 组件 setHandler/record 全接上）' % len(ids))
    return 0


if __name__ == '__main__':
    sys.exit(main())
