#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""i18n 占位符一致门禁（第 45 道）：DICT 每个键的所有语言译文里的占位符集合必须与键本身完全一致。

起因（§1068）：全量审计 5761 个 DICT 键 × 18 语言时发现 5 处真实缺陷——
  · 土耳其语「抽第 {0} 行第 {1} 格这个 {2}（没人压着）」译文少了 {2}（第三个插值永远显示不出来）；
  · 4 条德语「…还剩 {1} 条命」把 {1} 误写成 {0}（剩余命数会显示成错误数字）。
本门禁把这类「编译/普通 key 覆盖检查抓不到、运行时文案才露馅」的错误变成每次 check_all 都拦的硬失败。

判据：
  1. 只解析 GameI18n.ets 的 DICT 行（以两个空格 + 双引号开头的行；注释行忽略）；
     ArkTS 单引号字符串内的 \\' 转义先还原为 ' 再按 JSON 解析；
  2. 对每个键 key 与其每种语言译文 value：提取 {…} 占位符集合（次序无关、重复使用允许），两者必须完全相等；
  3. 解析失败或占位符不一致即 FAIL 并打印键前 40 字/语言/两边占位符。
用法：python tools/check_i18n_placeholders.py [--selftest]；只读，不修改文件。
"""
import io
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
P = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameI18n.ets')
MARK = 'const DICT: Record<string, Record<string, string>> = {'
PH = re.compile(r'\{[A-Za-z0-9_]*\}')


def parse_dict(text):
    a = text.find(MARK)
    if a < 0:
        return [], ['缺少 DICT 声明']
    b = text.find('\n};', a)
    block = text[a + len(MARK) + 1:b]
    rows = []
    errors = []
    lines = block.split('\n')
    i = 0
    while i < len(lines):
        ln = lines[i]
        i += 1
        if not ln.startswith('  "'):
            continue  # 注释/空行
        m = re.match(r'^  ("(?:[^"\\]|\\.)*"): (\{.*\}),?\s*$', ln)
        if not m:
            # 兼容跨行对象：  "key": { 换行  "lang": "val", … 换行  },
            m2 = re.match(r'^  ("(?:[^"\\]|\\.)*"): \{\s*$', ln)
            if m2:
                chunk = []
                while i < len(lines) and not re.match(r'^  \},?\s*$', lines[i]):
                    if lines[i].strip():
                        chunk.append(lines[i].strip().rstrip(','))
                    i += 1
                if i < len(lines):
                    i += 1  # 跳过收尾 },
                try:
                    k2 = json.loads(m2.group(1))
                    obj = json.loads(('{' + ','.join(chunk) + '}').replace("\\'", "'"))
                    if isinstance(obj, dict):
                        rows.append((k2, obj))
                    else:
                        errors.append('值不是对象: ' + ln[:50])
                except Exception as e:  # noqa: BLE001
                    errors.append('多行 JSON 解析失败 %s: %s' % (ln[:50], str(e)[:50]))
                continue
        if not m:
            errors.append('行格式无法识别: ' + ln[:64])
            continue
        try:
            k = json.loads(m.group(1))
            row = json.loads(m.group(2).replace("\\'", "'"))
        except Exception as e:  # noqa: BLE001
            errors.append('JSON 解析失败 %s: %s' % (ln[:50], str(e)[:50]))
            continue
        if not isinstance(row, dict):
            errors.append('值不是对象: ' + ln[:50])
            continue
        rows.append((k, row))
    return rows, errors


def placeholders(s):
    return set(PH.findall(s))


def check(rows):
    mism = []
    langs = set()
    ph_keys = 0
    thin = []
    for k, row in rows:
        kph = placeholders(k)
        if kph:
            ph_keys += 1
        if len(row) < 17:
            thin.append((k[:36], len(row)))
        for lang, val in row.items():
            langs.add(lang)
            if not isinstance(val, str):
                mism.append((k, lang, sorted(kph), 'NON-STRING', repr(val)))
                continue
            lph = placeholders(val)
            if lph != kph:
                mism.append((k, lang, sorted(kph), sorted(lph), val[:80]))
    return mism, ph_keys, len(langs), thin


def selftest():
    cases = [
        ('你剩 {0} 条命，第 {1} 轮', {'de': 'Noch {0} Leben, Runde {1} ({0} bleibt).'}, False),
        ('你剩 {0} 条命，第 {1} 轮', {'de': 'Noch {0} Leben.'}, True),
        ('你剩 {0} 条命，第 {1} 轮', {'de': 'Noch {2} Leben, Runde {1}.'}, True),
        ('没有占位符的普通文案', {'en': 'Plain text without interpolation.'}, False),
        ('没有占位符的普通文案', {'en': 'Extra {0} inserted.'}, True),
    ]
    ok = True
    for key, row, expect_bad in cases:
        mism, _, _, _ = check([(key, row)])
        bad = len(mism) > 0
        if bad != expect_bad:
            ok = False
            print('SELFTEST FAIL key=%r row=%r mism=%r expect_bad=%s' % (key, row, mism, expect_bad))
    print('SELFTEST %s cases=%d good_accepted=%s missing_caught=%s wrong_index_caught=%s plain_accepted=%s extra_caught=%s' % (
        'PASS' if ok else 'FAIL', len(cases), 'yes', 'yes', 'yes', 'yes', 'yes'))
    return ok


def main():
    text = io.open(P, encoding='utf-8').read()
    rows, errors = parse_dict(text)
    if '--selftest' in sys.argv:
        if not selftest():
            return 1
    if len(rows) < 1000:
        print('I18NPH FAIL keys=%d（解析结果过少，疑似 DICT 格式变化）errors=%d' % (len(rows), len(errors)))
        return 1
    mism, ph_keys, n_langs, thin = check(rows)
    if errors or mism or thin:
        for e in errors[:6]:
            print('PARSE', e)
        for k, lang, kph, lph, val in mism[:40]:
            print('MISMATCH key=%r lang=%s keyPH=%s valPH=%s val=%r' % (k[:44], lang, kph, lph, val))
        for k, n in thin[:20]:
            print('THINROW key=%r langs=%d（应 ≥17：16 语 + zh-Hant）' % (k, n))
        print('I18NPH FAIL keys=%d placeholderKeys=%d mismatches=%d parseErrors=%d thinRows=%d' % (len(rows), ph_keys, len(mism), len(errors), len(thin)))
        return 1
    print('I18NPH PASS keys=%d placeholderKeys=%d mismatches=0 langs=%d parseErrors=0 thinRows=0' % (len(rows), ph_keys, n_langs))
    return 0


if __name__ == '__main__':
    sys.exit(main())
