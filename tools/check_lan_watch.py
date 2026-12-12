#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""联机观战（多连接 + 转发）门禁。

判据：
  1. Lan 支持多连接：conns 数组、连接加入/移除；
  2. watch 握手进入 spectators，且不被派发到对局层；
  3. 房主把玩家消息 relay 给观战者；
  4. send 走 conns 广播（观战者也能收到房主自己的走子）；
  5. closeAll 清空 conns/spectators。
"""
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


lan = read('core/Lan.ets')
check('private static conns:' in lan, 'Lan 缺 conns 多连接数组')
check('private static spectators:' in lan, 'Lan 缺 spectators')
check('"t":"watch"' in lan or "'t':'watch'" in lan, 'Lan 未识别 watch 握手')
check('Lan.spectators.push(' in lan, 'watch 未登记到 spectators')
check('private static relay(' in lan, 'Lan 缺 relay()')
check('static watchCount(' in lan, 'Lan 缺 watchCount()')

m = re.search(r'static async send\(m: LanMsg\): Promise<void> \{(.{0,900}?)\n  \}', lan, re.S)
body = m.group(1) if m else ''
check('Lan.conns.length' in body, 'send 未按 conns 广播')

m2 = re.search(r'static closeAll\(\): void \{(.{0,700}?)\n  \}', lan, re.S)
body2 = m2.group(1) if m2 else ''
check('Lan.conns = []' in body2, 'closeAll 未清空 conns')
check('Lan.spectators = []' in body2, 'closeAll 未清空 spectators')

print('LANWATCH ' + ('PASS' if not fails else 'FAIL'))
for f in fails:
    print('  ✗ ' + f)
sys.exit(0 if not fails else 1)
