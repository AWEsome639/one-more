#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""扫描 entry 下所有 .ets 直接传给 UI 的中文硬编码（未走 TG/t）。

判据：`Text(` / `Button(` / `Label(` 后面紧跟的字符串字面量（单引号、双引号、
模板串三种写法）里含 CJK 统一汉字 → 违规。走 `L(...)` / `TG(...)` / `t(...)`
的是函数调用不是字面量，不命中。注释先剥掉再扫。

用法：
  python3 tools/check_hardcoded_zh.py              # 全仓扫，有命中退出码 1
  python3 tools/check_hardcoded_zh.py --self-test  # 反证尺子
退出码：0 = 干净 ｜ 1 = 有命中 ｜ 2 = 自检失败
"""
import glob
import io
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ETS = os.path.join(ROOT, 'entry', 'src', 'main', 'ets')

# 三种引号：'…' / "…" / `…`（模板串里 ${} 插值不单独拆，整段只看有没有汉字）
PAT = re.compile(
    r"(Text|Button|Label)\(\s*"
    r"(?:'([^']*[\u4e00-\u9fff][^']*)'"
    r'|"([^"]*[\u4e00-\u9fff][^"]*)"'
    r"|`([^`]*[\u4e00-\u9fff][^`]*)`)"
)


def strip_comments(t):
    t = re.sub(r'/\*.*?\*/', '', t, flags=re.S)
    t = re.sub(r'//[^\n]*', '', t)
    return t


def scan_text(t):
    """返回 [(组件名, 硬编码文本)]；纯函数，自检直接喂字符串。"""
    t = strip_comments(t)
    out = []
    for m in PAT.finditer(t):
        lit = m.group(2) or m.group(3) or m.group(4) or ''
        out.append((m.group(1), lit[:40]))
    return out


def self_test():
    cases = [
        ("Text('你好')", 1),
        ('Button("确定")', 1),
        ("Label(`标签`)", 1),
        ("Row() { Text('中文') }", 1),
        ("Text('hello')", 0),
        ("Text(L('好棋', 'Good move'))", 0),
        ("Text(TG('key'))", 0),
        ("// Text('你好')", 0),
        ("/* Button('确定') */", 0),
    ]
    bad = []
    for src, want in cases:
        got = len(scan_text(src))
        if got != want:
            bad.append('want %d got %d :: %r' % (want, got, src[:40]))
    for b in bad:
        print('     ⚠️ ' + b)
    return (not bad), len(cases)


def main():
    if '--self-test' in sys.argv:
        ok, n = self_test()
        print('  %s（%d 条反证）' % ('✅ 通过' if ok else '❌ 失败', n))
        return 0 if ok else 2

    if not os.path.isdir(ETS):
        print('  🔴 目录不存在：%s' % ETS)
        return 2
    hits = []
    for p in sorted(glob.glob(os.path.join(ETS, '**', '*.ets'), recursive=True)):
        t = io.open(p, encoding='utf-8').read()
        ms = scan_text(t)
        if ms:
            hits.append((os.path.relpath(p, ETS), ms))
    print('硬编码中文 UI 文件数: %d' % len(hits))
    for f, ms in hits:
        print('  %s  %d 处  %s' % (f, len(ms), ms[:5]))
    if hits:
        return 1
    print('OK 无直传 UI 的硬编码中文（单引号/双引号/模板串均已扫）')
    return 0


if __name__ == '__main__':
    sys.exit(main())
