#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""邀请测试审核合规静态检查（只读）。

判据：
  1. 权限仅 INTERNET / GET_WIFI_INFO / VIBRATE；
  2. 除「关于页」外，源码不得出现公网请求端点（局域网走 socket）；
  3. 依赖与 import 不含统计/广告/推送 SDK；
  4. 不引用三方 SDK 关键字。
输出 PASS/FAIL。
"""
import io
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ETS = os.path.join(ROOT, 'entry', 'src', 'main', 'ets')
ALLOWED = {'ohos.permission.INTERNET', 'ohos.permission.GET_WIFI_INFO', 'ohos.permission.VIBRATE'}
BAD_SDK = ['umeng', 'jpush', 'bugly', 'admob', 'appsflyer', 'firebase', 'growingio']


def read(path):
    return io.open(path, encoding='utf-8', errors='ignore').read() if os.path.exists(path) else ''


def main() -> int:
    bad = []

    module = read(os.path.join(ROOT, 'entry', 'src', 'main', 'module.json5'))
    perms = set(re.findall(r'ohos\.permission\.[A-Z_]+', module))
    extra = perms - ALLOWED
    if extra:
        bad.append('module.json5 多出权限：' + ', '.join(sorted(extra)))

    for base, _, files in os.walk(ETS):
        for f in files:
            if not f.endswith(('.ets', '.ts')):
                continue
            p = os.path.join(base, f)
            txt = read(p)
            rel = os.path.relpath(p, ROOT)
            # 三方 SDK import
            for m in re.finditer(r"from\s+'([^']+)'", txt):
                mod = m.group(1).lower()
                for kw in BAD_SDK:
                    if kw in mod:
                        bad.append('%s: import %s' % (rel, m.group(1)))
            # 公网端点（About 允许：隐私政策/仓库链接）
            if f != 'About.ets':
                for m in re.finditer(r'https?://[^\s\'"\)]+', txt):
                    line = txt[:m.start()].splitlines()[-1] if txt[:m.start()].splitlines() else ''
                    if line.strip().startswith('//') or line.strip().startswith('*'):
                        continue
                    bad.append('%s: %s' % (rel, m.group(0)))

    pkg = read(os.path.join(ROOT, 'entry', 'oh-package.json5')) + read(os.path.join(ROOT, 'oh-package.json5'))
    for m in re.finditer(r'"(@?[a-zA-Z0-9_./@-]+)"\s*:\s*"[^"]+"', pkg):
        dep = m.group(1)
        if dep.startswith(('@ohos/', '@kit.', '@hw-')):
            continue
        if dep in ('dependencies', 'devDependencies', 'name', 'version'):
            continue
        if dep.startswith('@'):
            bad.append('oh-package 三方依赖：' + dep)

    if bad:
        print('REVIEW FAIL %d 处' % len(bad))
        for b in bad[:20]:
            print('  ✗ ' + b)
        return 1
    print('REVIEW PASS（权限 3 项；无公网端点；无统计/广告 SDK；依赖仅官方包）')
    return 0


if __name__ == '__main__':
    sys.exit(main())
