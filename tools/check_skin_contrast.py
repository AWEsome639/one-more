# -*- coding: utf-8 -*-
"""皮肤对比度审计：解析 Skin.ets 的 DEFS，算 WCAG 对比度。"""
import io
import re
import sys

SRC = r'D:\work\one-more\entry\src\main\ets\core\Skin.ets'
src = io.open(SRC, encoding='utf-8').read()

def lum(hexs):
    h = hexs.lstrip('#')
    if len(h) == 8:
        h = h[:6]
    r, g, b = (int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))
    def f(c):
        return c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4
    return 0.2126 * f(r) + 0.7152 * f(g) + 0.0722 * f(b)

def ratio(a, b):
    la, lb = lum(a), lum(b)
    hi, lo = max(la, lb), min(la, lb)
    return (hi + 0.05) / (lo + 0.05)

blocks = re.findall(r"id: '([a-z]+)'.*?bg: '(#[0-9A-Fa-f]{6})'.*?surface: '(#[0-9A-Fa-f]{6})'.*?ink: '(#[0-9A-Fa-f]{6})'.*?inkSoft: '(#[0-9A-Fa-f]{6})'.*?boardLight: '(#[0-9A-Fa-f]{6})'.*?boardDark: '(#[0-9A-Fa-f]{6})'.*?boardLine: '(#[0-9A-Fa-f]{6})'.*?pieceWhite: '(#[0-9A-Fa-f]{6})'.*?pieceBlack: '(#[0-9A-Fa-f]{6})'", src, re.S)
print('皮肤数：', len(blocks))
fail = 0
for sid, bg, surf, ink, soft, bl, bd, bline, pw, pb in blocks:
    r1 = ratio(ink, bg)
    r2 = ratio(soft, bg)
    r3 = ratio(pw, bd)   # 白子压深格
    r4 = ratio(pb, bl)   # 黑子压浅格
    r5 = ratio(bline, bl)  # 棋盘线（装饰，≥1.5）
    ok = r1 >= 4.5 and r2 >= 3.0 and r3 >= 3.0 and r4 >= 3.0 and r5 >= 1.5
    if not ok:
        fail += 1
    print(f'{sid:8s} ink/bg {r1:5.2f}  soft/bg {r2:5.2f}  white/dark {r3:5.2f}  black/light {r4:5.2f}  line/light {r5:4.2f}  {"PASS" if ok else "FAIL"}')
print('SKINCONTRAST=' + ('PASS' if fail == 0 else f'FAIL({fail})'))
sys.exit(0 if fail == 0 else 1)
