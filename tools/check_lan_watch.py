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

lan_ui = read('core/LanMatch.ets')
check('static applySync(' in lan_ui, 'LanMatch 缺 applySync（观战补历史）')
check("m.t === 'syncReq'" in lan_ui, 'LanMatch 未处理 syncReq')
check("m.t === 'sync'" in lan_ui, 'LanMatch 未处理 sync')
check("t: 'syncReq'" in lan, 'Lan.watch 未请求补历史')
check('static beginSpectator(' in lan_ui, 'LanMatch 缺 beginSpectator()')
check('spectating' in lan_ui, 'LanMatch 缺 spectating 标记')
lobby = read('pages/LanLobby.ets')
check('static async watch(' in lan, 'Lan 缺 watch() 加入')
check('manualWatch(' in lobby, 'LanLobby 缺 manualWatch()')
check("TG('观战（输房主 IP）')" in lobby, 'LanLobby 缺观战按钮')
host = read('pages/GameHost.ets')
check('watchMode' in host, 'GameHost 缺 watchMode')
check('beginSpectator(' in host, 'GameHost 未调用 beginSpectator')
i18n = read('core/GameI18n.ets')
for key in ('观战（输房主 IP）', '正在观战连接 {s}…', '已连上，观战中…'):
    # ★ 翻译里可能带 {s}，用 [^\n]* 整行匹配，别在第一个 } 截断
    m = re.search(r'^\s*"%s":\s*\{([^\n]*)\}' % re.escape(key), i18n, re.M)
    if not m:
        fails.append('字典缺「%s」' % key)
    else:
        have = [lg for lg in ('zh-Hant','en','ja','ko','fr','de','es','ru','ar','pt','it','tr','vi','id','hi','nl','pl','uk','sv','da','nb','ms','el','fi','cs','ro','fil','fa','ur','he','mr') if ('"%s"' % lg) in m.group(1)]
        check(len(have) >= 26, '「%s」语言数 %d < 26' % (key, len(have)))

print('LANWATCH ' + ('PASS' if not fails else 'FAIL'))
for f in fails:
    print('  ✗ ' + f)
sys.exit(0 if not fails else 1)
