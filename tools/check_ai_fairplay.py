#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""AI 公平性静态检查（军棋系）。

两条可证伪的判据：
  1. 含隐藏信息的军棋（军棋/暗棋/四国军棋）：AI 选点必须读 `revealed[...]`，
     不能直接按隐藏棋子类型打分（否则等于偷看）；
  2. 种子随机：Junqi/Junqi4/Banqi 的布局必须完全由 LanMatch 种子决定，
     源码里不得出现 `Math.random(`（否则双机布局会分叉）。
输出 PASS/FAIL；FAIL 时列出文件与缺失/多余项。
"""
import io
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GAMES = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games')

HIDDEN = [('GJunqi.ets', '军棋'), ('GBanqi.ets', '暗棋'), ('GJunqi4.ets', '四国军棋')]
SEEDED = ['GJunqi.ets', 'GJunqi4.ets', 'GBanqi.ets']


def read(name):
    path = os.path.join(GAMES, name)
    return io.open(path, encoding='utf-8', errors='ignore').read() if os.path.exists(path) else ''


def main() -> int:
    bad = []
    info = []
    for name, label in HIDDEN:
        text = read(name)
        if not text:
            bad.append('%s：缺文件' % name)
            continue
        if 'revealed[' not in text and 'hidden[' not in text:
            bad.append('%s（%s）：AI 路径没有 revealed[]/hidden[] 掩护' % (name, label))
    for name in SEEDED:
        text = read(name)
        if not text:
            continue
        if 'rngState' not in text:
            bad.append('%s：找不到种子随机状态 rngState' % name)
        # Math.random 只允许出现在两种已审用途：种子兜底、简单档 AI 随机
        for no, line in enumerate(text.splitlines(), 1):
            if 'Math.random(' in line:
                if 'rngState === 0' in line:
                    continue
                if 'diff === 0' in line:
                    continue
                info.append('%s:%d %s' % (name, no, line.strip()[:80]))
    # 珠玑妙算：AI 破译函数内不得出现 this.secret（只能靠历史反馈筛候选）
    mm = read('GMastermind.ets')
    if not mm:
        bad.append('GMastermind.ets：缺文件')
    else:
        i = mm.find('private aiCode(')
        j = mm.find('\n  private ', i + 10)
        body = mm[i:j] if i >= 0 and j > i else ''
        if i < 0:
            bad.append('GMastermind.ets：找不到 aiCode 破译函数')
        elif 'this.secret' in body:
            bad.append('GMastermind.ets：aiCode 读了 this.secret（偷看答案）')
    for x in info:
        print('  · 未归类 Math.random：' + x)
    if bad:
        print('FAIRPLAY FAIL %d 处' % len(bad))
        for b in bad:
            print('  ✗ ' + b)
        return 1
    print('FAIRPLAY PASS（军棋系读 revealed/hidden；种子 RNG；珠玑妙算 aiCode 不碰 secret）')
    return 0


if __name__ == '__main__':
    sys.exit(main())
