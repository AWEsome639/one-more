#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""复核批量写入的门槛表达式：`Math.max(1, Math.round(X * this.diffTotal / BASE))`

- X 与 BASE 必须是该文件内已声明的 const，或数字；
- BASE 不能等于 X（自比恒 1）；
- 统计每个文件出现次数，打印违反项的行号。

用法：
  python3 tools/check_threshold_expr.py              # 有违反退出 1
  python3 tools/check_threshold_expr.py --self-test  # 反证尺子
退出码：0 = 无违反 ｜ 1 = 有违反 ｜ 2 = 自检失败/目录缺失
"""
import io
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GAMES = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games')
PAT = re.compile(r'Math\.max\(1,\s*Math\.round\((\w+)\s*\*\s*this\.diffTotal\s*/\s*(\w+)\)\)')
DECL = re.compile(r'const\s+([A-Z_][A-Z0-9_]*)\s*:')


def scan_text(fn, t):
    """返回 (表达式条数, [(fn, line, why)])。"""
    hits = list(PAT.finditer(t))
    if not hits:
        return 0, []
    declared = set(DECL.findall(t))
    issues = []
    n = 0
    for m in hits:
        n += 1
        x, base = m.group(1), m.group(2)
        line = t[:m.start()].count('\n') + 1
        if x == base:
            issues.append((fn, line, 'X == BASE (%s)' % x))
        for name in (x, base):
            if not name.isdigit() and name not in declared:
                issues.append((fn, line, '未声明常量 ' + name))
    return n, issues


def self_test():
    cases = [
        ('const BASE_X: number = 10;\nconst BASE_Y: number = 20;\n'
         'Math.max(1, Math.round(BASE_X * this.diffTotal / BASE_Y))', 0),
        ('const BASE_X: number = 10;\n'
         'Math.max(1, Math.round(BASE_X * this.diffTotal / BASE_X))', 1),
        ('Math.max(1, Math.round(FOO * this.diffTotal / 10))', 1),
        ('Math.max(1, Math.round(8 * this.diffTotal / 100))', 0),
    ]
    bad = []
    for src, want_issues in cases:
        n, issues = scan_text('x.ets', src)
        if n != 1 or len(issues) != want_issues:
            bad.append('want issues=%d got n=%d %r :: %r' % (want_issues, n, issues, src[:40]))
    for b in bad:
        print('     ⚠️ ' + b)
    return (not bad), len(cases)


def main():
    if '--self-test' in sys.argv:
        ok, n = self_test()
        print('  %s（%d 条反证）' % ('✅ 通过' if ok else '❌ 失败', n))
        return 0 if ok else 2
    if not os.path.isdir(GAMES):
        print('  🔴 目录不存在：%s' % GAMES)
        return 2
    issues = []
    count = 0
    files = 0
    for fn in sorted(f for f in os.listdir(GAMES) if f.endswith('.ets')):
        t = io.open(os.path.join(GAMES, fn), encoding='utf-8').read()
        n, iss = scan_text(fn, t)
        if n:
            files += 1
            count += n
            issues += iss
    for fn, line, why in issues:
        print('%-34s L%-4d %s' % (fn, line, why))
    print('\nfiles:', files, 'expressions:', count, 'issues:', len(issues))
    return 1 if issues else 0


if __name__ == '__main__':
    sys.exit(main())
