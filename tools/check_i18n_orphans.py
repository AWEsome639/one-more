#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""多语言表归属闸门（第 47 道）。

补第 46 道「多语言覆盖」（registry -> HowTo/GAME_NAME/GAME_TAGLINE 正向检查）的反方向：
  1) GameRegistry 的每款游戏都必须在 GAME_NAME 与 GAME_TAGLINE 有行（与第 46 道互为正反）。
  2) GAME_NAME / GAME_TAGLINE 中任何行键若不在 GameRegistry 的 id 中，即为「孤立行」→ FAIL；
     唯一例外是显式历史豁免（LEGACY_NAME_ORPHANS）：life、sieve（§1083 发现的两条历史遗留键，
     不在当前 429 款中；保留不删，避免误伤历史引用；将来清理时请同时更新此处）。
  3) 允许列表外的孤立行、或已豁免键但行无法解析，均 FAIL。

用法：
    python tools/check_i18n_orphans.py
    python tools/check_i18n_orphans.py --selftest
退出码 0=通过，1=有缺口（或自测失败）。
"""
import io
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import check_i18n_coverage as cov  # 复用注册表/表解析，避免两套口径漂移

ETS = os.path.join(ROOT, 'entry', 'src', 'main', 'ets')
REG = os.path.join(ETS, 'core', 'GameRegistry.ets')
I18N = os.path.join(ETS, 'core', 'I18n.ets')

# 历史遗留孤立行（不在当前 GameRegistry；§1083 发现；如清理/恢复请同步改这里）
LEGACY_NAME_ORPHANS = {'life', 'sieve'}
LEGACY_TAG_ORPHANS = set()


def validate(ids, names, tags, allow_name=None, allow_tag=None):
    """ids: 注册表 id 列表；names/tags: {id: {lang: value} | None}。返回 (problems, stats)。"""
    allow_name = LEGACY_NAME_ORPHANS if allow_name is None else allow_name
    allow_tag = LEGACY_TAG_ORPHANS if allow_tag is None else allow_tag
    probs = []
    idset = set(ids)
    if not ids:
        probs.append('registry: 未解析到任何游戏')
    for gid in ids:
        if gid not in names:
            probs.append('%s: 缺 GAME_NAME 行' % gid)
        if gid not in tags:
            probs.append('%s: 缺 GAME_TAGLINE 行' % gid)
    allown = set(allown_ for allown_ in allow_name)
    allogt = set(allow_tag)
    for k in names:
        if k not in idset:
            if k in allown:
                if names[k] is None:
                    probs.append('%s: 豁免 GAME_NAME 行无法解析' % k)
            else:
                probs.append('GAME_NAME 孤立行（不在注册表）: %s' % k)
    for k in tags:
        if k not in idset:
            if k in allogt:
                if tags[k] is None:
                    probs.append('%s: 豁免 GAME_TAGLINE 行无法解析' % k)
            else:
                probs.append('GAME_TAGLINE 孤立行（不在注册表）: %s' % k)
    stats = {
        'games': len(ids),
        'nameRows': len(names),
        'tagRows': len(tags),
        'legacy_name_orphans': len([k for k in names if k not in idset and k in allown]),
        'legacy_tag_orphans': len([k for k in tags if k not in idset and k in allogt]),
    }
    return probs, stats


def load():
    reg = io.open(REG, encoding='utf-8').read()
    ids, _meta = cov.parse_registry(reg)
    i18n = io.open(I18N, encoding='utf-8').read()
    names = cov.parse_maps(i18n, 'GAME_NAME')
    tags = cov.parse_maps(i18n, 'GAME_TAGLINE')
    return ids, names, tags


def selftest():
    def base():
        ids = ['a', 'b']
        names = {'a': {'en': 'A'}, 'b': {'en': 'B'}, 'life': {'en': 'Legacy Life'}}
        tags = {'a': {'en': 'TA'}, 'b': {'en': 'TB'}}
        return ids, names, tags

    cases = 0
    probs, stats = validate(*base())
    if probs or stats['games'] != 2 or stats['nameRows'] != 3 or stats['tagRows'] != 2 or stats['legacy_name_orphans'] != 1:
        print('I18NOWN SELFTEST FAIL baseline', probs[:3], stats)
        return 1
    cases += 1

    def expect_fail(mutator, label):
        data = base()
        mutator(data)
        p2, _ = validate(*data)
        return len(p2) > 0

    neg = {
        '缺 GAME_NAME 行': lambda d: d[1].pop('b'),
        '缺 GAME_TAGLINE 行': lambda d: d[2].pop('a'),
        'GAME_NAME 新孤立行': lambda d: d[1].update({'zzz': {'en': 'Z'}}),
        'GAME_TAGLINE 孤立行': lambda d: d[2].update({'yyy': {'en': 'Y'}}),
        '豁免 GAME_NAME 行解析失败': lambda d: d[1].update({'sieve': None}),
        '空注册表': lambda d: (d[0].clear()),
    }
    for label, fn in neg.items():
        if not expect_fail(fn, label):
            print('I18NOWN SELFTEST FAIL 未检出: ' + label)
            return 1
        cases += 1
    # 豁免集合口径：自定义 allowlist 外仍报
    ids, names, tags = base()
    names['x'] = {'en': 'X'}
    p3, _ = validate(ids, names, tags, allow_name={'life'}, allow_tag=set())
    if not any('x' in p for p in p3) or any('life' in p for p in p3):
        print('I18NOWN SELFTEST FAIL allowlist 行为', p3)
        return 1
    cases += 1
    print('I18NOWN SELFTEST PASS cases=%d' % cases)
    return 0


def main() -> int:
    if '--selftest' in sys.argv[1:]:
        return selftest()
    ids, names, tags = load()
    probs, stats = validate(ids, names, tags)
    if probs:
        print('I18NOWN FAIL problems=%d games=%d nameRows=%d tagRows=%d legacy_name_orphans=%d legacy_tag_orphans=%d' % (
            len(probs), stats['games'], stats['nameRows'], stats['tagRows'], stats['legacy_name_orphans'], stats['legacy_tag_orphans']))
        for p in probs[:25]:
            print('  - ' + p)
        return 1
    print('I18NOWN PASS games=%d nameRows=%d tagRows=%d legacy_name_orphans=%d legacy_tag_orphans=%d orphan_problems=0' % (
        stats['games'], stats['nameRows'], stats['tagRows'], stats['legacy_name_orphans'], stats['legacy_tag_orphans']))
    return 0


if __name__ == '__main__':
    sys.exit(main())
