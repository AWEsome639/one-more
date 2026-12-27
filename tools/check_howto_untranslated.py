# -*- coding: utf-8 -*-
import io
import re

p = r'D:\work\one-more\entry\src\main\ets\core\GameHowTo.ets'
t = io.open(p, encoding='utf-8').read()
body = t[t.find('export const HOW_TO'):]
entry_re = re.compile(r"'([A-Za-z0-9_]+)'\s*:\s*\{", re.S)
str_re = re.compile(r"'((?:[^'\\]|\\.)*)'")
zh_re = re.compile(r'[\u4e00-\u9fff]')
langs = ['fr', 'de', 'es', 'it', 'pt', 'ru', 'ja', 'ko', 'ar', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr']

starts = [(m.group(1), m.start()) for m in entry_re.finditer(body)]
stats = {l: {'zh': 0, 'same': 0, 'n': 0} for l in langs}
examples = {l: [] for l in langs}
count = 0
for gid, s in starts:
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
    def arr(lang):
        m = re.search(r'\n\s*' + lang + r':\s*\[', block)
        if not m:
            return []
        st = m.end() - 1
        en = block.find(']', st)
        return str_re.findall(block[st:en])
    zh = arr('zh')
    if not zh:
        continue
    count += 1
    for l in langs:
        a = arr(l)
        stats[l]['n'] += len(a)
        for i, s2 in enumerate(a):
            if zh_re.search(s2):
                stats[l]['zh'] += 1
                if len(examples[l]) < 3:
                    examples[l].append((gid, s2[:50]))
            if i < len(zh) and s2 == zh[i]:
                stats[l]['same'] += 1
print('entries', count)
for l in langs:
    print(l, stats[l], 'examples', examples[l])
