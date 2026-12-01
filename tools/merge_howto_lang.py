# -*- coding: utf-8 -*-
"""把翻译批次的 JSON 合并进 GameHowTo.ets。

用法：python tools/merge_howto_lang.py <lang> <json_path>
  lang: fr / de / ja / ko / es / pt / ru / it / ar
  json: [{id, <lang>: [...]}, ...]

行为：按 id 找条目块（花括号配对），在块尾插入 `,\n    <lang>: [...]`；
已存在该语言则报错退出（避免静默覆盖）。条数必须与 zh 一致。
"""
import io
import json
import sys

SRC = 'entry/src/main/ets/core/GameHowTo.ets'
lang = sys.argv[1]
path = sys.argv[2]

t = io.open(SRC, encoding='utf-8').read()
rows = json.load(io.open(path, encoding='utf-8'))
if not isinstance(rows, list):
    raise SystemExit('json 必须是数组')

# 先检查所有 id 都存在
missing = []
for r in rows:
    if r.get('id') and ("'" + r['id'] + "':") not in t:
        missing.append(r['id'])
if missing:
    raise SystemExit('条目不存在: ' + ', '.join(missing))

inserted = 0
skipped = []
for r in rows:
    gid = r['id']
    arr = r.get(lang)
    if not arr:
        raise SystemExit(f'{gid}: 缺 {lang} 数组')
    start_key = "'" + gid + "':"
    i = t.find(start_key)
    b = t.find('{', i)
    depth = 0
    end = -1
    for j in range(b, len(t)):
        c = t[j]
        if c == '{':
            depth += 1
        elif c == '}':
            depth -= 1
            if depth == 0:
                end = j
                break
    if end < 0:
        raise SystemExit(gid + ': 找不到条目结束')
    block = t[b:end]
    if ('\n    ' + lang + ': [') in block:
        skipped.append(gid)
        continue
    # zh 条数
    zh_i = block.find('zh: [')
    zh_end = block.find(']', zh_i)
    zh_count = block[zh_i:zh_end].count("'") // 2
    if zh_count != len(arr):
        raise SystemExit(f'{gid}: 条数不符 zh={zh_count} {lang}={len(arr)}')
    arr_s = ',\n    ' + lang + ': [\n' + ',\n'.join(
        "      '" + s.replace('\\', '\\\\').replace("'", "\\'") + "'" for s in arr
    ) + '\n    ]'
    t = t[:end] + arr_s + t[end:]
    inserted += 1

io.open(SRC, 'w', encoding='utf-8', newline='\n').write(t)
print(f'{lang}: merged {inserted} entries, skipped {len(skipped)} existing: {skipped}')
