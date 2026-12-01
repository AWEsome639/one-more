# -*- coding: utf-8 -*-
"""扫描 entry 下所有 .ets 直接传给 UI 的中文硬编码（未走 TG/t）。忽略注释。"""
import glob
import io
import re

pat = re.compile(r"(Text|Button|Label)\(\s*'([^']*[\u4e00-\u9fff][^']*)'")
hits = {}
for p in sorted(glob.glob(r'entry/src/main/ets/**/*.ets', recursive=True)):
    t = io.open(p, encoding='utf-8').read()
    # 去掉块注释与行注释（简单处理，足够扫 UI 字面量）
    t = re.sub(r'/\*.*?\*/', '', t, flags=re.S)
    t = re.sub(r'//[^\n]*', '', t)
    ms = pat.findall(t)
    if ms:
        hits[p.split('\\')[-1]] = [(m[0], m[1][:40]) for m in ms]

print('硬编码中文 UI 文件数:', len(hits))
for f, ms in hits.items():
    print(f, len(ms), ms[:5])
