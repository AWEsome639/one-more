#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""皮肤文字对比度闸门（WCAG 2.1）。

读 `core/Skin.ets` 的 DEFS，对每套皮肤计算：
  ink / bg、ink / surface、inkSoft / bg、inkSoft / surface
要求全部 >= 4.5（正文与次文字都要过 AA 正文级）。低于阈值即 FAIL。

用法：python tools/check_skin_contrast.py
"""
import io
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SKIN = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'Skin.ets')
THRESHOLD = 4.5


def lum(hex_color: str) -> float:
    h = hex_color.lstrip('#')
    r, g, b = [int(h[k:k + 2], 16) / 255.0 for k in (0, 2, 4)]

    def f(c: float) -> float:
        return c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4

    return 0.2126 * f(r) + 0.7152 * f(g) + 0.0722 * f(b)


def contrast(a: str, b: str) -> float:
    la, lb = lum(a), lum(b)
    hi, lo = max(la, lb), min(la, lb)
    return (hi + 0.05) / (lo + 0.05)


def main() -> int:
    text = io.open(SKIN, encoding='utf-8', errors='ignore').read()
    i = text.find('static readonly DEFS')
    j = text.find('\n  ];', i)
    if i < 0 or j < 0:
        print('SKINCHECK FAIL 找不到 Skin.DEFS')
        return 1
    seg = text[i:j]
    blocks = list(re.finditer(r"\{\s*id: '(\w+)'.*?pieceBlack: '(#\w+)'\s*\}", seg, re.S))
    if len(blocks) < 6:
        print('SKINCHECK FAIL 皮肤数量异常：%d' % len(blocks))
        return 1

    bad = []
    for b in blocks:
        blk = b.group(0)
        sid = b.group(1)

        def g(key: str) -> str:
            m = re.search(key + r": '(#\w+)'", blk)
            return m.group(1) if m else ''

        bg, surf, ink, soft = g('bg'), g('surface'), g('ink'), g('inkSoft')
        for label, fg, bgs in (('ink/bg', ink, bg), ('ink/surface', ink, surf),
                               ('inkSoft/bg', soft, bg), ('inkSoft/surface', soft, surf)):
            if not fg or not bgs:
                bad.append('%s %s 颜色缺失' % (sid, label))
                continue
            ratio = contrast(fg, bgs)
            if ratio < THRESHOLD:
                bad.append('%s %s = %.2f < %.1f' % (sid, label, ratio, THRESHOLD))

    # ★ 2026-12-11：棋盘可读性（图形 3:1 口径）
    #   白棋子填色在白棋盘上必然低对比（classic 1.35）——它靠**深色描边**区分
    #   ⇒ 真正要量的两条：黑棋子 vs 棋盘、棋盘线（同时用作棋子描边）vs 棋盘。
    GRAPHIC = 3.0
    for b in blocks:
        blk = b.group(0)
        sid = b.group(1)

        def gg(key: str) -> str:
            mm = re.search(key + r": '(#\w+)'", blk)
            return mm.group(1) if mm else ''

        board = gg('boardLight')
        pb, bline = gg('pieceBlack'), gg('boardLine')
        for label, fg in (('pieceBlack/boardLight', pb), ('boardLine/boardLight', bline)):
            if not board or not fg:
                bad.append('%s %s 颜色缺失' % (sid, label))
                continue
            ratio = contrast(fg, board)
            if ratio < GRAPHIC:
                bad.append('%s %s = %.2f < %.1f' % (sid, label, ratio, GRAPHIC))

    if bad:
        print('SKINCHECK FAIL')
        for x in bad:
            print('  - ' + x)
        return 1
    print('SKINCHECK PASS（%d 套皮肤：文字 >= %.1f，黑棋子/棋盘线 >= 3.0）' % (len(blocks), THRESHOLD))
    return 0


if __name__ == '__main__':
    sys.exit(main())
