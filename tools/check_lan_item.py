#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""联机「道具/干扰」门禁。

判据：
  1. LanMatch 有 sendItem()/setItemHandler()/接收 'item' 分支；
  2. 炸弹进历史（B:/R:）且 replayText 用 💣 显示；
  3. TTT 有 bombLeft/bombArmed、「干扰」按钮、setItemHandler、oppColor；
     使用后 sendItem + setTurn（换手）；
  4. 四条文案各 ≥12 语。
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


lan = read('core/LanMatch.ets')
check('static sendItem(' in lan, 'LanMatch 缺 sendItem()')
check('static setItemHandler(' in lan, 'LanMatch 缺 setItemHandler()')
check("m.t === 'item'" in lan, "LanMatch 未处理 'item' 消息")
check("'B:'" in lan and "'R:'" in lan, '炸弹未写入历史（B:/R:）')
check("'💣'" in lan, 'replayText 未用 💣 显示炸弹')

ttt = read('games/GTicTacToe.ets')
check('bombLeft' in ttt, 'TTT 缺 bombLeft')
check('bombArmed' in ttt, 'TTT 缺 bombArmed')
check("Button(TG('干扰'))" in ttt, 'TTT 缺「干扰」按钮')
check('LanMatch.sendItem(' in ttt, 'TTT 未发送道具')
check('LanMatch.setTurn(' in ttt, 'TTT 用道具后未换手')
check('private oppColor(' in ttt, 'TTT 缺 oppColor()')

i18n = read('core/GameI18n.ets')
langs = ['zh-Hant', 'en', 'ja', 'ko', 'fr', 'de', 'es', 'ru', 'ar', 'pt', 'it', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr']
for key in ('干扰', '请点击对手的一枚棋子', '已炸掉对方一子，等对手', '对手用干扰炸掉你一子'):
    m = re.search(r'^\s*"%s":\s*\{([^}]*)\}' % re.escape(key), i18n, re.M)
    if not m:
        fails.append('字典缺「%s」' % key)
        continue
    have = [lg for lg in langs if ('"%s"' % lg) in m.group(1)]
    check(len(have) >= 26, '「%s」语言数 %d < 26' % (key, len(have)))

print('LANITEM ' + ('PASS' if not fails else 'FAIL'))
for f in fails:
    print('  ✗ ' + f)
sys.exit(0 if not fails else 1)
