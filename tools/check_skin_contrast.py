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

blocks = re.findall(r"id: '([a-z]+)'.*?bg: '(#[0-9A-Fa-f]{6})'.*?surface: '(#[0-9A-Fa-f]{6})'.*?ink: '(#[0-9A-Fa-f]{6})'.*?inkSoft: '(#[0-9A-Fa-f]{6})'", src, re.S)
print('皮肤数：', len(blocks))
fail = 0
for sid, bg, surf, ink, soft in blocks:
    r1 = ratio(ink, bg)
    r2 = ratio(soft, bg)
    ok = r1 >= 4.5 and r2 >= 3.0
    if not ok:
        fail += 1
    print(f'{sid:8s} bg={bg} ink={ink} {r1:5.2f}:1  soft={soft} {r2:5.2f}:1  {"PASS" if ok else "FAIL"}')
print('SKINCONTRAST=' + ('PASS' if fail == 0 else f'FAIL({fail})'))
sys.exit(0 if fail == 0 else 1)
