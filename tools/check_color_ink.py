# -*- coding: utf-8 -*-
"""颜色对比度静态检查（2026-11-30）

规则：
  E1  `Text((Palette.primaryInk` —— 把字色常量当成了文本内容（机械替换事故）。
  W1  `Color.White` / `Overlay.onColor` 出现在 `backgroundColor(Palette.primary` 附近 —— 亮主题色下白字。
  W2  `Palette.primaryInk` 最近背景含 `theme.surface`/`surfaceAlt` —— 黄色主题下深墨压深底。

用法：python3 tools/check_color_ink.py [--warn]
退出码：0 = 无 E1（W 仅打印）；1 = 有 E1。
"""
import os
import re
import sys

ROOT = os.path.join(os.path.dirname(__file__), '..', 'entry', 'src', 'main', 'ets')
errs = []
warns = []

for dirpath, _, files in os.walk(ROOT):
    for fn in files:
        if not fn.endswith('.ets'):
            continue
        p = os.path.join(dirpath, fn)
        rel = os.path.relpath(p, ROOT)
        lines = open(p, encoding='utf-8').read().split('\n')
        for i, line in enumerate(lines):
            if 'Text((Palette.primaryInk' in line:
                errs.append((rel, i + 1, 'E1 文本内容被替换成字色常量'))
            if 'backgroundColor(Palette.primary' in line:
                window = '\n'.join(lines[max(0, i - 8):i + 8])
                if 'Color.White' in window or 'Overlay.onColor' in window:
                    warns.append((rel, i + 1, 'W1 主色底附近仍有白字'))
            if 'Palette.primaryInk' in line and 'fontColor' in line:
                near = ''
                for k in range(i, max(0, i - 3), -1):
                    if '.backgroundColor(' in lines[k]:
                        near = lines[k]
                        break
                if 'surface' in near and '?' not in near:
                    warns.append((rel, i + 1, 'W2 primaryInk 压在 surface 上'))

            # W5：固定亮色 Palette（amber/emerald/...）+ 白字
            m5 = re.search(r'backgroundColor\(Palette\.(emerald|amber|cyan|orange|sky|lime|teal|yellow)\)', line)
            if m5 and any(w in line for w in ('Color.White', "'#FFFFFF'", 'Overlay.onColor')):
                warns.append((rel, i + 1, 'W5 固定亮色底 + 白字（%s）' % m5.group(1)))

            # W4：primaryInk（亮主题色下是深墨）压在 primaryDeep（加深后是深底）上
            if 'Palette.primaryInk' in line and 'fontColor' in line:
                near = ''
                for k in range(i, max(0, i - 8), -1):
                    if '.backgroundColor(' in lines[k]:
                        near = lines[k]
                        break
                if 'primaryDeep' in near:
                    warns.append((rel, i + 1, 'W4 primaryInk 压在 primaryDeep 上'))

            # W3：backgroundColor(...) 表达式里含 Palette.primary（非 primaryDeep），附近仍有白字
            if '.backgroundColor(' in line and 'Palette.primary' in line and 'Palette.primaryDeep' not in line:
                window = '\n'.join(lines[max(0, i - 8):i + 8])
                if any(w in window for w in ('Color.White', "'#FFFFFF'", 'Overlay.onColor')):
                    warns.append((rel, i + 1, 'W3 条件主色底附近仍有白字'))

for e in errs:
    print('ERROR %s:%d %s' % e)
for w in warns:
    print('WARN  %s:%d %s' % w)
print('颜色检查：错误 %d 处，警告 %d 处' % (len(errs), len(warns)))
sys.exit(1 if errs else 0)
