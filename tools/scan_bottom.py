#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""扫 dumpLayout 的「最底部控件」：找出贴屏（y2 接近屏底）的文字/按钮。

用途：每次出新包后，对可疑游戏 `uitest dumpLayout` 一次，喂给本脚本，
就能得到「最底 y2 / 余量 / 是否越过阈值」的表，不再人肉读 json。

用法：
  python tools/scan_bottom.py dumps/*.json
  python tools/scan_bottom.py --screen 1600 --threshold 1590 a.json b.json
输出：TSV（game 标题、y2、余量、文本、bounds），按 y2 降序；越过阈值的行尾带 "!!"。
"""
import argparse
import glob
import json
import os
import re
import sys

BOUNDS = re.compile(r'\[(-?\d+),(-?\d+)\]\[(-?\d+),(-?\d+)\]')


def walk(node, out, title_box):
    a = node.get('attributes', {}) or {}
    t = a.get('text', '') or ''
    b = a.get('bounds', '') or ''
    m = BOUNDS.match(b)
    if t and m:
        x1, y1, x2, y2 = map(int, m.groups())
        # 排除状态栏（y1 很小）与明显装饰
        if y1 > 300:
            out.append((y2, t, b))
        # 标题：header 区、左侧、字号较大的短文本（取最靠上的第一个）
        symbol_only = all(ch in '‹›?☆↻⌫⏎☀️🌙·—- ' for ch in t)
        if (title_box[0] is None and y1 < 400 and x1 < 900
                and 2 <= len(t) <= 14 and not symbol_only):
            title_box[0] = t
    for c in node.get('children', []) or []:
        walk(c, out, title_box)


def scan(path, screen, threshold):
    d = json.load(open(path, encoding='utf-8'))
    out = []
    title_box = [None]
    walk(d, out, title_box)
    if not out:
        return (title_box[0] or '?', None, None, '', '')
    out.sort(key=lambda r: r[0])
    y2, text, bounds = out[-1]
    margin = screen - y2
    flag = ' !!' if y2 >= threshold else ''
    return (title_box[0] or '?', y2, margin, text[:40], bounds + flag)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('files', nargs='+', help='dumpLayout json（支持通配符）')
    ap.add_argument('--screen', type=int, default=1600, help='屏幕高（px，默认 1600）')
    ap.add_argument('--threshold', type=int, default=1590, help='越过该 y2 标 !!（默认 1590）')
    args = ap.parse_args()

    files = []
    for pat in args.files:
        hits = glob.glob(pat)
        files.extend(hits if hits else [pat])

    print('game\ty2\tmargin\ttext\tbounds')
    rows = []
    for p in files:
        if not os.path.isfile(p):
            print('MISSING\t-\t-\t%s\t-' % p)
            continue
        try:
            rows.append((p, scan(p, args.screen, args.threshold)))
        except Exception as e:
            print('ERROR\t-\t-\t%s\t%s' % (os.path.basename(p), e))
    rows.sort(key=lambda r: -(r[1][1] or -1))
    for p, (game, y2, margin, text, bounds) in rows:
        print('%s\t%s\t%s\t%s\t%s' % (game, y2 if y2 is not None else '-',
                                      margin if margin is not None else '-', text, bounds))


if __name__ == '__main__':
    main()
