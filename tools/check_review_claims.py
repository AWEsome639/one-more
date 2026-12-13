#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""提审口径门禁：文档里的权限/版本/依赖声明必须和工程一致。

判据：
  1. `module.json5` 申请的全部权限必须 ⊆ 允许集合（INTERNET / GET_WIFI_INFO / VIBRATE）；
     多一个就 FAIL（多申请=审核风险）；
  2. 每个权限都必须在 `docs/2.1.0-提审口径-*.md` 里出现；
  3. 文档里的 versionName / versionCode 必须等于 `AppScope/app.json5`；
  4. `oh-package.json5`（根与 entry）里不得出现广告/统计/推送类关键字；
  5. 文档必须写明「局域网」「离线」「不采集」三条口径。
"""
import glob
import io
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MODULE = os.path.join(ROOT, 'entry', 'src', 'main', 'module.json5')
APP = os.path.join(ROOT, 'AppScope', 'app.json5')
DOCS = sorted(glob.glob(os.path.join(ROOT, 'docs', '2.1.0-提审口径-*.md')))
ALLOWED = {'ohos.permission.INTERNET', 'ohos.permission.GET_WIFI_INFO', 'ohos.permission.VIBRATE'}
BAD_DEPS = ['ads', 'advert', 'tracking', 'umeng', 'jpush', 'growingio', 'bugly', 'analytics', 'sensors']

fails = []
module = io.open(MODULE, encoding='utf-8').read()
perms = re.findall(r'"name"\s*:\s*"(ohos\.permission\.[A-Z_]+)"', module)
extra = sorted(set(perms) - ALLOWED)
if extra:
    fails.append('module.json5 多申请了权限：%s' % ', '.join(extra))
if not perms:
    fails.append('module.json5 里找不到任何 requestPermissions')

app = io.open(APP, encoding='utf-8').read()
m = re.search(r'"versionCode"\s*:\s*(\d+)', app)
ver_code = m.group(1) if m else ''
m2 = re.search(r'"versionName"\s*:\s*"([^"]+)"', app)
ver_name = m2.group(1) if m2 else ''
if not ver_code or not ver_name:
    fails.append('AppScope/app.json5 缺 versionCode / versionName')

for dep_file in ('oh-package.json5', os.path.join('entry', 'oh-package.json5')):
    path = os.path.join(ROOT, dep_file)
    if not os.path.exists(path):
        continue
    txt = io.open(path, encoding='utf-8').read().lower()
    for bad in BAD_DEPS:
        if bad in txt:
            fails.append('%s 出现第三方依赖关键字 %s' % (dep_file, bad))

if not DOCS:
    fails.append('缺 docs/2.1.0-提审口径-*.md')
else:
    doc = io.open(DOCS[-1], encoding='utf-8').read()
    for p in perms:
        if p not in doc:
            fails.append('提审文档没写权限 %s' % p)
    if ver_code not in doc:
        fails.append('提审文档没有 versionCode %s' % ver_code)
    if ver_name not in doc:
        fails.append('提审文档没有 versionName %s' % ver_name)
    for kw in ('局域网', '离线', '不采集'):
        if kw not in doc:
            fails.append('提审文档缺口径关键词「%s」' % kw)
    print('提审文档：%s' % os.path.basename(DOCS[-1]))

print('权限：%s' % ', '.join(sorted(perms)) if perms else '权限：无')
print('版本：%s / %s' % (ver_name, ver_code))
print('REVIEWCLAIMS ' + ('PASS' if not fails else 'FAIL'))
for f in fails:
    print('  ✗ ' + f)
sys.exit(0 if not fails else 1)
