#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""多语言覆盖闸门（第 46 道）。

在第 20 道「名称标语」（每行 ≥12 语）与第 45 道「占位符一致」之上，锁定以下完整口径：
  1) GameHowTo：每个注册游戏都有 HowTo 块、无多余块；必须包含规定 12 语
     zh/en/ko/es/fr/de/pt/it/ar/tr/nl/pl，且每个规定语种至少有 3 段非空文案（MIN_PARAS=3）。
  2) I18n.ts 的 GAME_NAME / GAME_TAGLINE：每个注册游戏都有行，且 15 个非中英语种
     ja/ko/fr/de/es/ru/ar/pt/it/tr/vi/id/hi/nl/pl 全部存在且非空（en 走 enName/enTagline，
     zh 走 registry name/tagline / 繁体 toTrad——这是工程的既定口径）。
  3) GameRegistry：每款 enName 与 enTagline 非空（支持单引号与含撇号的双引号写法）。

背景：§1076 盘点发现 HowTo 23 款缺规定 12 语、GAME_NAME 3 款缺语、GAME_TAGLINE 138 款缺语；
§1077 用 RC482 补齐后全部 427/427 达标。本闸门防止以后新增游戏或改译时静默回退。

用法：
    python tools/check_i18n_coverage.py
    python tools/check_i18n_coverage.py --selftest
退出码 0=通过，1=有缺口（或自测失败）。
"""
import io
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ETS = os.path.join(ROOT, 'entry', 'src', 'main', 'ets')
REG = os.path.join(ETS, 'core', 'GameRegistry.ets')
I18N = os.path.join(ETS, 'core', 'I18n.ets')
HOWTO = os.path.join(ETS, 'core', 'GameHowTo.ets')

REQ12 = ['zh', 'en', 'ko', 'es', 'fr', 'de', 'pt', 'it', 'ar', 'tr', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr']
EX15 = ['ja', 'ko', 'fr', 'de', 'es', 'ru', 'ar', 'pt', 'it', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr']
MIN_PARAS = 3


def parse_registry(text):
    """返回 (ids, meta{id:{enName,enTagline}})。"""
    a = text.find('export const GAMES')
    if a < 0:
        return [], {}
    b = text.find('\n];', a)
    blk = text[a:b] if b > a else text[a:]
    ids = []
    meta = {}
    for part in blk.split("{ id: '")[1:]:
        gid = part.split("'", 1)[0]
        body = part.split('}', 1)[0]
        ids.append(gid)

        def grab(field):
            m = re.search(field + r":\s*'((?:[^'\\]|\\.)*)'", body)
            if not m:
                m = re.search(field + r':\s*"((?:[^"\\]|\\.)*)"', body)
            if not m:
                return ''
            return m.group(1).replace("\\'", "'").replace('\\"', '"')

        meta[gid] = {'enName': grab('enName'), 'enTagline': grab('enTagline')}
    return ids, meta


def parse_maps(text, const):
    """解析 GAME_NAME / GAME_TAGLINE 单行对象行，返回 {id: {lang: value}}（解析失败为 None）。"""
    a = text.find('const ' + const)
    if a < 0:
        return {}
    b = text.find('\n};', a)
    out = {}
    for line in text[a:b].split('\n'):
        m = re.match(r'^  "([a-zA-Z0-9_]+)": \{(.*)\},?\s*$', line)
        if not m:
            continue
        try:
            obj = json.loads('{' + m.group(2).replace("\\'", "'") + '}')
            out[m.group(1)] = obj if isinstance(obj, dict) else None
        except Exception:
            out[m.group(1)] = None
    return out


def parse_howto(text):
    """返回 {id: {lang: 段落数}}（只统计有非空字符串段落的语种）。"""
    lines = text.split('\n')
    starts = []
    for i, ln in enumerate(lines):
        m = re.match(r"^  '([a-z0-9_]+)': \{\s*$", ln)
        if m:
            starts.append((i, m.group(1)))
    out = {}
    seen = set()
    for k, (i, gid) in enumerate(starts):
        j = starts[k + 1][0] if k + 1 < len(starts) else len(lines)
        block = lines[i:j]
        counts = {}
        idx = 0
        while idx < len(block):
            m = re.match(r'^    ([a-zA-Z-]+): \[(.*)$', block[idx])
            if not m:
                idx += 1
                continue
            lang = m.group(1)
            rest = m.group(2)
            if ']' in rest:
                seg = rest[:rest.rfind(']')]
                idx += 1
            else:
                buf = [rest]
                idx += 1
                while idx < len(block) and not re.match(r'^    \],?\s*$', block[idx]):
                    buf.append(block[idx])
                    idx += 1
                idx += 1
                seg = '\n'.join(buf)
            n = len(re.findall(r"'((?:[^'\\]|\\.)*)'", seg))
            n += len(re.findall(r'"((?:[^"\\]|\\.)*)"', seg))
            if n > 0:
                counts[lang] = counts.get(lang, 0) + n
        out[gid] = counts
        seen.add(gid)
    return out, len(starts), len(seen)


def validate(ids, meta, names, tags, howto, howto_raw_count, howto_unique):
    probs = []
    if not ids:
        probs.append('registry: 未解析到任何游戏（格式变化？）')
    if len(set(ids)) != len(ids):
        probs.append('registry: 存在重复 id')
    if howto_raw_count != howto_unique:
        probs.append('howto: 存在重复的游戏块（blocks=%d unique=%d）' % (howto_raw_count, howto_unique))
    id_set = set(ids)
    for gid in ids:
        if gid not in howto:
            probs.append('%s: 缺 HowTo 块' % gid)
        else:
            counts = howto[gid]
            miss = [lg for lg in REQ12 if counts.get(lg, 0) < MIN_PARAS]
            if miss:
                probs.append('%s: HowTo 缺规定 12 语或段数<%d: %s' % (gid, MIN_PARAS, ','.join(miss)))
        nm = names.get(gid)
        if nm is None:
            probs.append('%s: GAME_NAME 行缺失或无法解析' % gid)
        elif isinstance(nm, dict):
            bad = [lg for lg in EX15 if not (isinstance(nm.get(lg), str) and nm[lg].strip())]
            if bad:
                probs.append('%s: GAME_NAME 缺语种: %s' % (gid, ','.join(bad)))
        tg = tags.get(gid)
        if tg is None:
            probs.append('%s: GAME_TAGLINE 行缺失或无法解析' % gid)
        elif isinstance(tg, dict):
            bad = [lg for lg in EX15 if not (isinstance(tg.get(lg), str) and tg[lg].strip())]
            if bad:
                probs.append('%s: GAME_TAGLINE 缺语种: %s' % (gid, ','.join(bad)))
        m = meta.get(gid, {})
        if not (isinstance(m.get('enName'), str) and m['enName'].strip()):
            probs.append('%s: enName 为空' % gid)
        if not (isinstance(m.get('enTagline'), str) and m['enTagline'].strip()):
            probs.append('%s: enTagline 为空' % gid)
    for gid in howto:
        if gid not in id_set:
            probs.append('%s: GameHowTo 有块但不在 GameRegistry' % gid)
    stats = {
        'games': len(ids),
        'howto12min3': sum(1 for gid in ids if gid in howto and all(howto[gid].get(lg, 0) >= MIN_PARAS for lg in REQ12)),
        'name15': sum(1 for gid in ids if isinstance(names.get(gid), dict) and all(isinstance(names[gid].get(lg), str) and names[gid][lg].strip() for lg in EX15)),
        'tag15': sum(1 for gid in ids if isinstance(tags.get(gid), dict) and all(isinstance(tags[gid].get(lg), str) and tags[gid][lg].strip() for lg in EX15)),
        'enFields': sum(1 for gid in ids if isinstance(meta.get(gid, {}).get('enName'), str) and meta[gid]['enName'].strip() and isinstance(meta.get(gid, {}).get('enTagline'), str) and meta[gid]['enTagline'].strip()),
    }
    return probs, stats


def load():
    reg = io.open(REG, encoding='utf-8').read()
    ids, meta = parse_registry(reg)
    i18n = io.open(I18N, encoding='utf-8').read()
    names = parse_maps(i18n, 'GAME_NAME')
    tags = parse_maps(i18n, 'GAME_TAGLINE')
    htext = io.open(HOWTO, encoding='utf-8').read()
    howto, raw_count, uniq = parse_howto(htext)
    return ids, meta, names, tags, howto, raw_count, uniq


def selftest():
    """合成数据集正负向测试（不读真实仓库）。"""
    def base():
        ids = ['a', 'b']
        meta = {g: {'enName': 'Game ' + g.upper(), 'enTagline': 'Tagline ' + g.upper()} for g in ids}
        names = {g: {lg: 'N-' + g + '-' + lg for lg in EX15} for g in ids}
        tags = {g: {lg: 'T-' + g + '-' + lg for lg in EX15} for g in ids}
        howto = {g: {lg: 3 for lg in REQ12} | {'ja': 3} for g in ids}
        return ids, meta, names, tags, howto, 2, 2

    def bad(mutator):
        data = base()
        mutator(data)
        probs, _ = validate(*data)
        return len(probs) > 0

    cases = 0
    probs, stats = validate(*base())
    if probs or stats['howto12min3'] != 2 or stats['name15'] != 2 or stats['tag15'] != 2 or stats['enFields'] != 2:
        print('I18NCOV SELFTEST FAIL baseline', probs[:3], stats)
        return 1
    cases += 1
    neg = {
        'howto 缺 pl 规定语': lambda d: d[4]['a'].pop('pl'),
        'howto 规定语空段': lambda d: d[4]['b'].update({'en': 0}),
        'howto 规定语仅 2 段': lambda d: d[4]['a'].update({'ja': 2, 'en': 2}),
        '缺 HowTo 块': lambda d: d[4].pop('b'),
        '多余 HowTo 块': lambda d: d[4].update({'zzz': d[4]['a']}),
        'name 缺 hi': lambda d: d[2]['a'].pop('hi'),
        'name 空值': lambda d: d[2]['b'].update({'nl': '  '}),
        'tag 缺 nl': lambda d: d[3]['a'].pop('nl'),
        'tag 空值': lambda d: d[3]['b'].update({'ja': ''}),
        'enName 空': lambda d: d[1]['a'].update({'enName': ''}),
        'enTagline 空': lambda d: d[1]['b'].update({'enTagline': ''}),
    }
    for name, fn in neg.items():
        if not bad(fn):
            print('I18NCOV SELFTEST FAIL 未检出: ' + name)
            return 1
        cases += 1
    # 重复块检测
    d = base()
    probs, _ = validate(d[0], d[1], d[2], d[3], d[4], 3, 2)
    if not probs:
        print('I18NCOV SELFTEST FAIL 未检出重复 HowTo 块')
        return 1
    cases += 1
    print('I18NCOV SELFTEST PASS cases=%d' % cases)
    return 0


def main() -> int:
    if '--selftest' in sys.argv[1:]:
        return selftest()
    ids, meta, names, tags, howto, raw_count, uniq = load()
    probs, stats = validate(ids, meta, names, tags, howto, raw_count, uniq)
    if probs:
        print('I18NCOV FAIL problems=%d games=%d howto12min3=%d name15=%d tag15=%d enFields=%d' % (
            len(probs), stats['games'], stats['howto12min3'], stats['name15'], stats['tag15'], stats['enFields']))
        for p in probs[:25]:
            print('  - ' + p)
        return 1
    print('I18NCOV PASS games=%d howto12min3=%d name15=%d tag15=%d enFields=%d' % (
        stats['games'], stats['howto12min3'], stats['name15'], stats['tag15'], stats['enFields']))
    return 0


if __name__ == '__main__':
    sys.exit(main())
