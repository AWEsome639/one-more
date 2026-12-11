#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""联机自测污染闸门。

背景（2026-12-12 真机实测抓到）：多款棋类在 `aboutToAppear` 里无条件调用
`this.runLanTest()`，而自测内部会 `LanMatch.begin(...)` 再 `LanMatch.end()`。
在**真实联机**进入游戏页时，这会把正在进行的联机会话直接结束
（Hex 实测：房间已开、PC 端握手成功，但进页面后 LanMatch 变 inactive，
棋盘退回本地 AI，走子不再同步）。

判据：若 aboutToAppear 里出现 `this.runLanTest();`，且该调用点前 160 字符内
没有 `!LanMatch.isActive()` 守卫，则 FAIL。

用法：python tools/check_lan_selftest.py
"""
import io
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GAMES = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games')


def main() -> int:
    bad = []
    checked = 0
    for f in sorted(os.listdir(GAMES)):
        if not f.endswith('.ets'):
            continue
        text = io.open(os.path.join(GAMES, f), encoding='utf-8', errors='ignore').read()
        a = text.find('aboutToAppear')
        if a < 0:
            continue
        seg_end = text.find('\n  }', a)
        seg = text[a:seg_end if seg_end > 0 else a + 4000]
        if 'this.runLanTest();' not in seg:
            continue
        checked += 1
        idx = seg.find('this.runLanTest();')
        window = seg[max(0, idx - 160):idx]
        if '!LanMatch.isActive()' not in window:
            line = text.count('\n', 0, a + idx) + 1
            bad.append('%s:%d aboutToAppear 里 runLanTest 未加联机守卫' % (f, line))
    if bad:
        print('LANSELFTEST FAIL %d 处（检查 %d 个在 aboutToAppear 跑联机自测的文件）' % (len(bad), checked))
        for b in bad:
            print('  - ' + b)
        return 1
    print('LANSELFTEST PASS（%d 个联机自测入口都只在非联机时运行）' % checked)
    return 0


if __name__ == '__main__':
    sys.exit(main())
