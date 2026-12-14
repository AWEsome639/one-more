#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""局域网大厅 ↔ 游戏接线一致门禁（防「白名单加了但没接线」）。

判据（每条都是踩过的坑）：
  1. `LanLobby.LAN_GAMES` 里每个 id 都必须存在于 `GameRegistry`；
  2. 每个 id 都必须在 `GameHost` 有分支（`this.gameId === '<id>'`）；
  3. 对应游戏文件（`games/G<PascalCase>.ets` 或通过 import 反查）里必须出现
     `LanMatch.setHandler(`（没有就收不到对方落子）；
  4. 反向：游戏里出现 `LanMatch.record(` 的 id，必须在 LAN_GAMES 白名单里
     （否则联机入口不可达 —— 亚马逊棋就是栽在这里）。
"""
import io
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ETS = os.path.join(ROOT, 'entry', 'src', 'main', 'ets')
LOBBY = os.path.join(ETS, 'pages', 'LanLobby.ets')
HOST = os.path.join(ETS, 'pages', 'GameHost.ets')
REG = os.path.join(ETS, 'core', 'GameRegistry.ets')

fails = []

lobby = io.open(LOBBY, encoding='utf-8', errors='ignore').read()
m = re.search(r'const LAN_GAMES: string\[\] = \[(.*?)\];', lobby, re.S)
if not m:
    print('LANLINK FAIL 找不到 LAN_GAMES')
    sys.exit(1)
lan = re.findall(r"'([a-z0-9_]+)'", m.group(1))

reg = io.open(REG, encoding='utf-8', errors='ignore').read()
ids = set(re.findall(r"\{ id: '([a-z0-9_]+)'", reg))

host = io.open(HOST, encoding='utf-8', errors='ignore').read()
branches = set(re.findall(r"this\.gameId === '([a-z0-9_]+)'", host))

# 游戏文件里是否接线：扫全部 games/*.ets，建立 id→文件映射由 import 名反推
game_files = {}
for f in os.listdir(os.path.join(ETS, 'games')):
    if f.endswith('.ets'):
        game_files[f] = io.open(os.path.join(ETS, 'games', f), encoding='utf-8', errors='ignore').read()

wired_ids = set()
record_ids = set()
for fname, src in game_files.items():
    if 'LanMatch.setHandler(' in src:
        for gid in re.findall(r"gameId: '([a-z0-9_]+)'", src):
            wired_ids.add(gid)
    if 'LanMatch.record(' in src:
        for gid in re.findall(r"gameId: '([a-z0-9_]+)'", src):
            record_ids.add(gid)

# 用 GameHost 的分支语句把 id 与 import 组件对应起来
imports = dict(re.findall(r"import \{ (G\w+) \} from '\.\./games/(G\w+)';", host))

for gid in lan:
    if gid not in ids:
        fails.append('LAN_GAMES 里的 %s 不在 GameRegistry' % gid)
    if gid not in branches:
        fails.append('%s 在 LAN_GAMES 但 GameHost 没有分支（点进去打不开）' % gid)

# 更严格：找该 id 分支后面紧跟的组件名，检查那个文件的 setHandler
for gid in lan:
    mm = re.search(r"this\.gameId === '%s'\)\s*\{(.{0,400})" % re.escape(gid), host, re.S)
    if not mm:
        continue
    comp = re.search(r'\b(G[A-Za-z0-9]+)\s*\(\s*\{', mm.group(1))
    if not comp:
        fails.append('%s 分支里没找到游戏组件调用' % gid)
        continue
    comp_name = comp.group(1)
    # 组件名不一定等于文件名（如 GJungqi → GJunqi.ets）⇒ 用 import 反查真实模块
    module = imports.get(comp_name, comp_name)
    fname = module + '.ets'
    if fname not in game_files:
        fails.append('%s 的组件 %s 找不到游戏文件' % (gid, comp_name))
    elif 'LanMatch.setHandler(' not in game_files[fname]:
        fails.append('%s（%s）没有 LanMatch.setHandler —— 联机会收不到对方落子' % (gid, comp_name))

lobby_set = set(lan)
for gid in sorted(record_ids - lobby_set):
    fails.append('%s 游戏里会发落子，但 LAN_GAMES 没有它（联机入口不可达）' % gid)

print('LAN_GAMES %d 款 / 注册表 %d 款 / GameHost 分支 %d 个' % (len(lan), len(ids), len(branches)))
print('LANLINK ' + ('PASS' if not fails else 'FAIL'))
for f in fails:
    print('  ✗ ' + f)
sys.exit(0 if not fails else 1)
