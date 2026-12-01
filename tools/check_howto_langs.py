# -*- coding: utf-8 -*-
"""校验 GameHowTo 每个条目的 9 种语言数组齐全且长度与 zh 一致。"""
import io
import re

SRC = r'entry/src/main/ets/core/GameHowTo.ets'
LANGS = ['fr', 'de', 'es', 'it', 'pt', 'ru', 'ja', 'ko', 'ar']

t = io.open(SRC, encoding='utf-8').read()
body = t[t.find('export const HOW_TO'):]
entry_re = re.compile(r"'([A-Za-z0-9_]+)'\s*:\s*\{", re.S)
str_re = re.compile(r"'((?:[^'\\]|\\.)*)'")

starts = [(m.group(1), m.start()) for m in entry_re.finditer(body)]
missing = []
mismatch = []
checked = 0
for i, (gid, s) in enumerate(starts):
    b = body.find('{', s)
    depth = 0
    end = -1
    for j in range(b, len(body)):
        if body[j] == '{':
            depth += 1
        elif body[j] == '}':
            depth -= 1
            if depth == 0:
                end = j
                break
    block = body[b:end]
    zh_i = block.find('zh: [')
    zh_end = block.find(']', zh_i)
    zh_count = len(str_re.findall(block[zh_i:zh_end]))
    checked += 1
    for lang in LANGS:
        k = '\n    ' + lang + ': ['
        if k not in block:
            missing.append(f'{gid}.{lang}')
            continue
        li = block.find(k)
        le = block.find(']', li)
        cnt = len(str_re.findall(block[li:le]))
        if cnt != zh_count:
            mismatch.append(f'{gid}.{lang}: {cnt}!={zh_count}')

print(f'entries={checked} missing={len(missing)} mismatch={len(mismatch)}')
if missing:
    print('missing:', ', '.join(missing[:20]))
if mismatch:
    print('mismatch:', ', '.join(mismatch[:20]))
