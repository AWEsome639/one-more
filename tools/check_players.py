#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""人数支持闸门。

奥森要求「人数不设 2/3/4 上限，规则允许多少就支持多少（热座 + 空位 AI 补齐）」，
可证伪的最小判据：
  1. 飞行棋必须有 2/3/4 人选择器（`ForEach([2, 3, 4]`）；
  2. 至少有 15 款棋类提供「热座（同机轮流）」；
  3. 必须有 3 人局（Tripod / 三国军棋）与 4 人局（四国军棋）实现。

用法：python tools/check_players.py
"""
import io
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GAMES = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games')


def read(name: str) -> str:
    p = os.path.join(GAMES, name)
    return io.open(p, encoding='utf-8', errors='ignore').read() if os.path.exists(p) else ''


def main() -> int:
    bad = []
    ludo = read('GLudo.ets')
    if 'ForEach([2, 3, 4]' not in ludo:
        bad.append('GLudo 缺 2/3/4 人选择器')
    if 'startGame(this.seatCount)' not in ludo and 'startGame(n)' not in ludo:
        bad.append('GLudo 切换人数后未按 seatCount 重开')
    hot = 0
    for f in os.listdir(GAMES):
        if f.endswith('.ets') and 'hotSeat' in io.open(os.path.join(GAMES, f), encoding='utf-8', errors='ignore').read():
            hot += 1
    if hot < 15:
        bad.append('热座游戏只有 %d 款（要求 >= 15）' % hot)
    tri = read('GTripod.ets')
    tk = read('GThreeKingdoms.ets')
    j4 = read('GJunqi4.ets')
    if 'SEATS' not in tri and '3' not in tri:
        bad.append('GTripod 看不出 3 人实现')
    if 'SEATS: number = 3' not in tk:
        bad.append('三国军棋不是 3 人常量')
    if 'SEATS' not in j4 and '4' not in j4:
        bad.append('GJunqi4 看不出 4 人实现')
    if bad:
        print('PLAYERS FAIL（%d 处）' % len(bad))
        for b in bad:
            print('  - ' + b)
        return 1
    print('PLAYERS PASS（飞行棋 2/3/4；热座 %d 款；3 人/4 人局均在）' % hot)
    return 0


if __name__ == '__main__':
    sys.exit(main())
