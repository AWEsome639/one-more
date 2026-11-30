# -*- coding: utf-8 -*-
"""主题色对比度矩阵（2026-11-30）

校验四条真正的用色路径，全部要过 WCAG：
  A 实色主色底 + inkOn(primary) 字 —— 亮色档走深墨，要求 >= 4.5
  B 实色主色底 + 白字（暗色档） —— >= 4.5
  C 实色 deep 底 + 白字 —— >= 4.5
  D 浅色主题：deep 当文字色（白底） —— >= 4.5
  E 深色主题：textOn(primary) 当文字色（#000 底，含 lighten） —— >= 4.5
  B 是「实色主色底 + 白字」的**按钮标签**（粗体大字号），按 WCAG 大字号 3:1 判。

退出码：0 = 全过；1 = 有失败。
"""
import sys

WHITE = '#FFFFFF'
INK = '#1F2937'

ACCENTS = [
    ('靛蓝', '#6366F1'), ('红', '#EF4444'), ('橙', '#F97316'), ('黄', '#EAB308'),
    ('绿', '#10B981'), ('青', '#06B6D4'), ('蓝', '#3B82F6'), ('紫', '#8B5CF6'),
    ('品红', '#EC4899'), ('天蓝', '#0EA5E9'), ('石墨', '#64748B'),
    ('系统蓝', '#0A59F7'),
]


def lin(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4


def lum(h):
    h = h.lstrip('#')
    return 0.2126 * lin(int(h[0:2], 16)) + 0.7152 * lin(int(h[2:4], 16)) + 0.0722 * lin(int(h[4:6], 16))


def contrast(a, b):
    la, lb = lum(a), lum(b)
    hi, lo = max(la, lb), min(la, lb)
    return (hi + 0.05) / (lo + 0.05)


def deep(h):
    k = 0.50 if lum(h) > 0.30 else 0.84
    h = h.lstrip('#')
    return '#' + ''.join('%02X' % round(int(h[i:i + 2], 16) * k) for i in (0, 2, 4))


def ink_on(h):
    return INK if lum(h) > 0.30 else WHITE


def lighten(h):
    h = h.lstrip('#')
    return '#' + ''.join('%02X' % round(int(h[i:i + 2], 16) * 0.55 + 255 * 0.45) for i in (0, 2, 4))


def text_on_dark(h):
    if ink_on(h) == WHITE and contrast(h, '#000000') < 4.5:
        return lighten(h)
    return h


# 语义色（Palette.*）当实底 + 白字：全部要求 >= 4.5
PALETTE = {
    'emerald': '#04875E', 'amber': '#B26205', 'teal': '#0C857A', 'violet': '#8558EC',
    'sky': '#027CBB', 'rose': '#D73753', 'orange': '#C94C0A', 'cyan': '#07809D',
}

fails = []

rows = []
for name, h in ACCENTS:
    d = deep(h)
    ink = ink_on(h)
    a = contrast(ink, h) if ink == INK else None
    b = contrast(WHITE, h) if ink == WHITE else None
    c = contrast(WHITE, d)
    dth = contrast(d, '#FFFFFF')
    e = contrast(text_on_dark(h), '#000000')
    for label, val, need in (('A inkOn', a, 4.5), ('B 白字', b, 3.0), ('C deep 白字', c, 4.5),
                             ('D 浅色文字', dth, 4.5), ('E 深色文字', e, 4.5)):
        if val is not None and val < need:
            fails.append('%s %s %.2f < %.1f' % (name, label, val, need))
    rows.append((name, h, d, a, b, c, dth, e))

print('%-6s %-8s %-8s %6s %6s %6s %6s %6s' % ('色', 'primary', 'deep', 'A', 'B', 'C', 'D', 'E'))
for r in rows:
    fmt = lambda v: ('%.2f' % v) if v is not None else '-'
    print('%-6s %-8s %-8s %6s %6s %6s %6s %6s' % (r[0], r[1], r[2], fmt(r[3]), fmt(r[4]), fmt(r[5]), fmt(r[6]), fmt(r[7])))
for name, h in PALETTE.items():
    c = contrast(WHITE, h)
    if c < 4.5:
        fails.append('palette %s 白字 %.2f < 4.5' % (name, c))

for f in fails:
    print('FAIL', f)
print('主题色矩阵：%d 档，失败 %d' % (len(ACCENTS), len(fails)))
sys.exit(1 if fails else 0)
