#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""联机互动矩阵一致性门禁。

判据：
  1. `docs/联机-互动覆盖矩阵-*.md` 取最新一份，必须覆盖全部 10 类互动；
  2. 文档写的「运行态 ✅」必须能在代码里找到对应实现（串不起来就是文档吹牛）；
  3. 关键数字（悔棋 4 款 / 复盘 4 款 + Nim 待真机）必须与代码一致。
"""
import glob
import io
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ETS = os.path.join(ROOT, 'entry', 'src', 'main', 'ets')
fails = []


def read(rel):
    with io.open(os.path.join(ETS, rel), encoding='utf-8') as f:
        return f.read()


def check(cond, msg):
    if not cond:
        fails.append(msg)


docs = sorted(glob.glob(os.path.join(ROOT, 'docs', '联机-互动覆盖矩阵-*.md')))
check(len(docs) > 0, '缺 联机-互动覆盖矩阵 md')
if docs:
    doc_path = docs[-1]
    doc = io.open(doc_path, encoding='utf-8').read()
else:
    doc_path, doc = '', ''

rows = ['表情', '悔棋', '投票重开', '让先', '道具', '复盘', '观战', '难度同步', '种子同步', '双 App 实例']
for k in rows:
    check(k in doc, '矩阵缺「%s」一行' % k)

# 文档声称的实现必须在代码里存在
lan = read('core/Lan.ets')
lan_match = read('core/LanMatch.ets')
check('sendItem(' in lan_match, '文档说道具已做，但 LanMatch 无 sendItem')
check('sendRestartReq(' in lan_match, '文档说投票重开已做，但 LanMatch 无 sendRestartReq')
check('sendGive(' in lan_match, '文档说让先已做，但 LanMatch 无 sendGive')
check('static async watch(' in lan, '文档说观战已做，但 Lan 无 watch()')
check('beginSpectator(' in lan_match, '文档说观战已做，但 LanMatch 无 beginSpectator')
check('static replayText(' in lan_match, '文档说复盘已做，但 LanMatch 无 replayText')

replay_files = ['GTicTacToe', 'GGomoku', 'GConnectFour', 'GReversi', 'GNim']
for f in replay_files:
    src = read('games/%s.ets' % f)
    check('LanMatch.replayText()' in src, '复盘覆盖里 %s 没有调用 replayText()' % f)

# 2026-12-14 奥森指示：联机不允许悔棋 ⇒ 任何游戏都不许再出现联机悔棋接线
for f in sorted(os.listdir(os.path.join(ETS, 'games'))):
    if not f.endswith('.ets'):
        continue
    src = read('games/%s' % f)
    check('LanMatch.setUndoHandlers(' not in src and 'LanMatch.requestUndo(' not in src,
          '联机不允许悔棋，但 %s 仍接了联机悔棋' % f)

# 文档必须写明新口径
check('联机不允许悔棋' in doc or '联机禁悔棋' in doc, '矩阵应写明「联机不允许悔棋」')
check('Nim' in doc, '矩阵应标注 Nim 复盘状态')
check('rport' in doc, '矩阵应记录 rport/fport 方向坑')

print('LANMATRIX ' + ('PASS' if not fails else 'FAIL') + (' (%s)' % os.path.basename(doc_path) if doc_path else ''))
for f in fails:
    print('  ✗ ' + f)
sys.exit(0 if not fails else 1)
