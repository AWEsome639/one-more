#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""CI 白名单一致性门禁（防「main branch failed」邮件复发）。

背景：`.github/workflows/ci.yml` 的 Secret scan 只放行形如
`0000001B<hex>` / `0000003A<hex>` 的 DevEco 密文口令。签名材料一旦换前缀
（例如重新生成签名证书），CI 就会把 build-profile.json5 当成明文口令报 FAIL，
GitHub 每次都发「main branch failed」邮件——2026-12-12/13 曾连发 6 次。

判据：
  1. build-profile.json5 里出现的每个 storePassword/keyPassword 前缀，
     都必须在 ci.yml 的白名单正则里；
  2. ci.yml 必须仍保留 Secret scan 那一步（有人删掉也算回归）。
"""
import io
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
fails = []

ci_path = os.path.join(ROOT, '.github', 'workflows', 'ci.yml')
bp_path = os.path.join(ROOT, 'build-profile.json5')
if not os.path.exists(ci_path):
    fails.append('缺 .github/workflows/ci.yml')
if not os.path.exists(bp_path):
    fails.append('缺 build-profile.json5')

if not fails:
    ci = io.open(ci_path, encoding='utf-8', errors='ignore').read()
    bp = io.open(bp_path, encoding='utf-8', errors='ignore').read()
    if 'Secret scan' not in ci:
        fails.append('ci.yml 缺 Secret scan 步（可以删，但要先确认不再检查口令）')
    m = re.search(r"grep -vE '([^']*)'", ci)
    allowed = m.group(1) if m else ''
    if not allowed:
        fails.append('ci.yml 里找不到口令白名单正则')
    values = []
    for name, value in re.findall(r'"(storePassword|keyPassword)"\s*:\s*"([^"]*)"', bp):
        values.append(value)
    if not values:
        fails.append('build-profile.json5 里找不到签名口令字段（结构变了？）')
    pm = re.search(r'000000\(([0-9A-F|]+)\)', allowed)
    prefixes = set('000000' + x for x in pm.group(1).split('|')) if pm else set()
    if not prefixes:
        fails.append('CI 白名单里找不到 000000<XX> 前缀列表：%s' % allowed)
    for v in values:
        if v[:8] not in prefixes:
            fails.append('签名口令前缀 %s 不在 CI 白名单 %s 里 ⇒ push 后必然 FAIL'
                         % (v[:8], sorted(prefixes)))
    print('CI 白名单 %s；本地签名口令 %d 条（%s…）' % (allowed or '-', len(values), values[0][:8] if values else '-'))

print('CIWHITELIST ' + ('PASS' if not fails else 'FAIL'))
for f in fails:
    print('  ✗ ' + f)
sys.exit(0 if not fails else 1)
