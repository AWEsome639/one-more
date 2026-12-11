#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""联机「演示模式」互斥闸门。

背景：多款棋类开场 3 秒无操作会自动「演示」两步。联机对局里如果演示照跑，
演示的落子会被 `LanMatch.record()` 同步给对手 —— 玩家还没动，对手先看到一串走子。
（2026-12-12 用 PC 端协议客户端连真机时实测抓到：井字棋房主自动发出 4/2/6。）

判据：文件里同时出现 `Hint.demoOnce(` 与 `LanMatch.setHandler(` 时，
每个 `Hint.demoOnce(` 调用点附近（同一行或前 160 字符内）必须出现
`LanMatch.isActive()` 守卫。

用法：python tools/check_demo_lan.py
"""
import io
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GAMES = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games')
NEED = 'LanMatch.isActive()'


def main() -> int:
    bad = []
    checked = 0
    for f in sorted(os.listdir(GAMES)):
        if not f.endswith('.ets'):
            continue
        text = io.open(os.path.join(GAMES, f), encoding='utf-8', errors='ignore').read()
        if 'Hint.demoOnce(' not in text or 'LanMatch.setHandler(' not in text:
            continue
        checked += 1
        idx = 0
        while True:
            i = text.find('Hint.demoOnce(', idx)
            if i < 0:
                break
            idx = i + 1
            window = text[max(0, i - 160):i + 80]
            if NEED not in window:
                line = text.count('\n', 0, i) + 1
                bad.append('%s:%d demoOnce 未与联机互斥' % (f, line))
    if bad:
        print('DEMOLAN FAIL %d 处（检查了 %d 个联机棋类）' % (len(bad), checked))
        for b in bad:
            print('  - ' + b)
        return 1
    print('DEMOLAN PASS（%d 个联机棋类的演示都已与 LanMatch.isActive 互斥）' % checked)
    return 0


if __name__ == '__main__':
    sys.exit(main())
