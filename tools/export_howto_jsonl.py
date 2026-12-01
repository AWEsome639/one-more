# -*- coding: utf-8 -*-
"""导出 core/GameHowTo.ets 的 355 条玩法要点为 JSONL（供多语言翻译批次使用）。

用法：python tools/export_howto_jsonl.py [输出路径]
默认：build/howto_export.jsonl
"""
import io
import json
import re
import sys

SRC = 'entry/src/main/ets/core/GameHowTo.ets'
OUT = sys.argv[1] if len(sys.argv) > 1 else 'build/howto_export.jsonl'

t = io.open(SRC, encoding='utf-8').read()

# 去掉块注释里的示例，避免误匹配
body = t[t.find('export const HOW_TO'):]

entry_re = re.compile(
    r"'([A-Za-z0-9_]+)'\s*:\s*\{\s*zh\s*:\s*\[(.*?)\]\s*,\s*en\s*:\s*\[(.*?)\]\s*\}",
    re.S,
)
str_re = re.compile(r"'((?:[^'\\]|\\.)*)'")


def parse_arr(s: str):
    out = []
    for m in str_re.finditer(s):
        raw = m.group(1)
        out.append(raw.replace("\\'", "'").replace('\\\\', '\\'))
    return out


rows = []
for m in entry_re.finditer(body):
    gid, zh_s, en_s = m.group(1), m.group(2), m.group(3)
    zh, en = parse_arr(zh_s), parse_arr(en_s)
    rows.append({'id': gid, 'zh': zh, 'en': en})

if not rows:
    raise SystemExit('no entries parsed')

bad = [r['id'] for r in rows if len(r['zh']) != len(r['en']) or not r['zh']]
if bad:
    raise SystemExit('zh/en 条数不一致或为空: ' + ', '.join(bad[:10]))

with io.open(OUT, 'w', encoding='utf-8', newline='\n') as f:
    for r in rows:
        f.write(json.dumps(r, ensure_ascii=False) + '\n')

total = sum(len(r['zh']) for r in rows)
print(f'entries={len(rows)} strings={total} -> {OUT}')
