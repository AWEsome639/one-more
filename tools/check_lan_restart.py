#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""联机「投票重开」门禁。

判据：
  1. LanMatch 有 sendRestartReq()/answerRestart()/setRestartReqHandlers()；
  2. 接收 restartReq 走弹窗回调、restartNo 走提示回调；
  3. GameHost 的 ↻（点击与遥控器键）在联机时**只发请求**，不本地重置；
  4. 两条文案各 ≥12 语。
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
check('static sendRestartReq(' in lan, 'LanMatch 缺 sendRestartReq()')
check('static answerRestart(' in lan, 'LanMatch 缺 answerRestart()')
check('static setRestartReqHandlers(' in lan, 'LanMatch 缺 setRestartReqHandlers()')
check("m.t === 'restartReq'" in lan, "LanMatch 未处理 'restartReq'")
check("m.t === 'restartNo'" in lan, "LanMatch 未处理 'restartNo'")
# 同意后才发 restart 并本地重置
m = re.search(r"static answerRestart\(ok: boolean\): void \{(.{0,700}?)\n  \}", lan, re.S)
body = m.group(1) if m else ''
check("t: 'restart'" in body, 'answerRestart 同意时未发 restart')
check('onRemoteRestart()' in body, 'answerRestart 同意时未本地重置')

host = read('pages/GameHost.ets')
check('setRestartReqHandlers(' in host, 'GameHost 未注册重开请求回调')
check('sendRestartReq()' in host, 'GameHost 未发送重开请求')
check(host.count('LanMatch.requestRestart()') == 0, 'GameHost 仍有单方面 requestRestart() 调用')
check("TG('对手请求重开这一局，同意吗？')" in host, 'GameHost 缺重开确认弹窗文案')
check("TG('对方拒绝了重开')" in host, 'GameHost 缺拒绝提示文案')

i18n = read('core/GameI18n.ets')
langs = ['zh-Hant', 'en', 'ja', 'ko', 'fr', 'de', 'es', 'ru', 'ar', 'pt', 'it', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr']
for key in ('对手请求重开这一局，同意吗？', '对方拒绝了重开'):
    m = re.search(r'^\s*"%s":\s*\{([^}]*)\}' % re.escape(key), i18n, re.M)
    if not m:
        fails.append('字典缺「%s」' % key)
        continue
    have = [lg for lg in langs if ('"%s"' % lg) in m.group(1)]
    check(len(have) >= 26, '「%s」语言数 %d < 26' % (key, len(have)))

print('LANRESTART ' + ('PASS' if not fails else 'FAIL'))
for f in fails:
    print('  ✗ ' + f)
sys.exit(0 if not fails else 1)
