# -*- coding: utf-8 -*-
"""扫描 HowTo 俄/阿/日/韩里连续 4+ 拉丁字母的条目（疑似未翻译英文）。"""
import io
import os
import re

t = io.open(os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'entry', 'src', 'main', 'ets', 'core', 'GameHowTo.ets'), encoding='utf-8').read()
body = t[t.find('export const HOW_TO'):]
entry_re = re.compile(r"'([A-Za-z0-9_]+)'\s*:\s*\{", re.S)
str_re = re.compile(r"'((?:[^'\\]|\\.)*)'")
lat = re.compile(r'[A-Za-z]{4,}')
langs = ['ru', 'ar', 'ja', 'ko']
res = {l: [] for l in langs}
count = 0
for m in entry_re.finditer(body):
    gid = m.group(1); s = m.start()
    b = body.find('{', s); depth = 0; end = -1
    for j in range(b, len(body)):
        if body[j] == '{': depth += 1
        elif body[j] == '}':
            depth -= 1
            if depth == 0: end = j; break
    block = body[b:end]
    count += 1
    for l in langs:
        mm = re.search(r'\n\s*' + l + r':\s*\[', block)
        if not mm: continue
        st = mm.end() - 1; en = block.find(']', st)
        for s2 in str_re.findall(block[st:en]):
            if lat.search(s2):
                res[l].append((gid, s2[:60]))

for l in langs:
    print(l, len(res[l]))
    for gid, s in res[l][:6]:
        print('  ', gid, '|', s)
