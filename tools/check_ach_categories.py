#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""成就分类覆盖闸门。

目标：确保「成就」不是只集中在少数玩法上。按奥森目标里的分类，要求每类
至少 1 个专属成就（id 前缀匹配）。缺任何一类即 FAIL。

分类与判据（前缀命中其一即可）：
  棋类   chess / xiangqi / shogi / go9 / checkers / draughts / junqi / jungle / ludo /
          chinese_checkers / mancala / backgammon / reversi / morris
  牌类   solitaire / spider / freecell / mahjong / dominoes
  街机   snake / breakout / pong / flappy
  节奏   rhythm
  反应   reflex / ghost / reaction
  文字   word / scramble / search / anagram
  数学   math / 24 / calc / number
  记忆   memory / nback / n_back / simon
  空间   rotation / mirror / spatial
  解谜   sudoku / kenken / nonogram / minesweeper / sokoban / hanoi / klotski

用法：python tools/check_ach_categories.py
"""
import io
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STORE = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'ProgressStore.ets')

CATS = {
    '棋类': ['chess', 'xiangqi', 'shogi', 'go9', 'checkers', 'draughts', 'junqi', 'jungle', 'ludo',
             'chinese_checkers', 'mancala', 'backgammon', 'reversi', 'morris'],
    '牌类': ['solitaire', 'spider', 'freecell', 'mahjong', 'dominoes'],
    '街机': ['snake', 'breakout', 'pong', 'flappy'],
    '节奏': ['rhythm'],
    '反应': ['reflex', 'ghost', 'reaction'],
    '文字': ['word', 'scramble', 'search', 'anagram'],
    '数学': ['math', 'calc', 'number'],
    '记忆': ['memory', 'nback', 'n_back', 'simon'],
    '空间': ['rotation', 'mirror', 'spatial'],
    '解谜': ['sudoku', 'kenken', 'nonogram', 'minesweeper', 'sokoban', 'hanoi', 'klotski'],
}


def main() -> int:
    text = io.open(STORE, encoding='utf-8', errors='ignore').read()
    ids = re.findall(r"\['([a-z0-9_]+)', '[^']*', '[^']*', '[^']*', '[^']*', '[^']*'\]", text)
    if len(ids) < 100:
        print('ACHCOV FAIL 只解析到 %d 个成就（解析或数据异常）' % len(ids))
        return 1
    miss = []
    hit_count = {}
    for cat, keys in CATS.items():
        n = 0
        for aid in ids:
            if any(aid.startswith(k) or ('_' + k + '_') in aid or aid.endswith('_' + k) for k in keys):
                n += 1
        hit_count[cat] = n
        if n == 0:
            miss.append(cat)
    if miss:
        print('ACHCOV FAIL 这些分类没有专属成就：%s' % '、'.join(miss))
        return 1
    detail = '，'.join('%s %d' % (k, v) for k, v in hit_count.items())
    print('ACHCOV PASS（%d 个成就；%s）' % (len(ids), detail))
    return 0


if __name__ == '__main__':
    sys.exit(main())
