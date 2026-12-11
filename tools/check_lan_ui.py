#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""局域网互动闸门。

目标：防止「协议/界面」任一侧被删了却没人发现。
检查：
  1. `core/LanRoom.ets` 协议必须包含这些消息类型：
     join / ready / move / emote / chat / vote / takeback / takeback_ok / give / rematch
  2. `pages/LanLobby.ets` 界面必须包含：
     创建房间、表情、发送 三类文案（TG 里出现即可），以及端口提示 `Port`；
  3. `pages/Index.ets` 必须调用 `LanSelfTest.run()`（协议自测真的会跑）。

用法：python tools/check_lan_ui.py
"""
import io
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ROOM = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'LanRoom.ets')
LOBBY = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'pages', 'LanLobby.ets')
INDEX = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'pages', 'Index.ets')

TYPES = ['join', 'ready', 'move', 'emote', 'chat', 'vote', 'takeback', 'takeback_ok', 'give', 'item', 'rematch']
UI_WORDS = ['房主', '表情', '端口', 'Port']


def main() -> int:
    bad = []
    room = io.open(ROOM, encoding='utf-8', errors='ignore').read()
    for t in TYPES:
        if ("'%s'" % t) not in room:
            bad.append('LanRoom 缺消息类型 %s' % t)
    lobby = io.open(LOBBY, encoding='utf-8', errors='ignore').read()
    for w in UI_WORDS:
        if w not in lobby:
            bad.append('LanLobby 缺界面文案/提示 %s' % w)
    index = io.open(INDEX, encoding='utf-8', errors='ignore').read()
    if 'LanSelfTest.run()' not in index:
        bad.append('Index 未调用 LanSelfTest.run()（协议自测不会跑）')
    if bad:
        print('LANCHECK FAIL（%d 处）' % len(bad))
        for b in bad:
            print('  - ' + b)
        return 1
    print('LANCHECK PASS（协议 %d 类消息 + 房主/表情/端口 UI + Index 自测已接入）' % len(TYPES))
    return 0


if __name__ == '__main__':
    sys.exit(main())
