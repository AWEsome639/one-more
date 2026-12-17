#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""选品别名探测工具（新游戏动手写代码之前必跑；配套第 44 道门禁 check_game_dupes.py，报告 §1061/§1063）。

为什么：选品时只查中文名或只查 id，会漏掉「同一玩法已有另一个入口」的游戏——历史上
  · #424 轮先写的 Lights Out 撞了已有 🔴 `lights_out`（灭灯）；
  · #425 轮写的「关盒对决」撞了已有 #410 `shutbox`（关盒）：同 enName "Shut the Box"、同 🎲、同机制。
本工具把候选的中文名 / 英文名 / 别名一起搜：对注册表全部 424 条的 id、中文名、enName、
tagline、enTagline、tags 做规范化（NFKC、小写、去空白标点）子串匹配；并自动展开高风险别名组
（例如输入「关盒对决」会自动带上 shutbox / shut the box / 关盒 / 顶针… 去查）。

用法（在仓库根目录）：
    python tools/check_game_aliases.py 关盒对决
    python tools/check_game_aliases.py "Lights Out"
    python tools/check_game_aliases.py Hearts 红心大战
    python tools/check_game_aliases.py --selftest

退出码：0 = 完全无命中（候选看起来缺位；仍需人工核对机制）；1 = 有命中（打印条目与命中字段，必须人工确认是否重复）；
        2 = 用法错误/查询词过短。本工具不修改任何文件。
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from check_game_dupes import ALIAS_GROUPS, REG, norm, parse_registry  # noqa: E402

FIELDS = ['id', 'name', 'enName', 'tagline', 'enTagline']


def expand_terms(raw_terms):
    """把查询词规范化为 (原词, 规范词) 列表，并在命中任一高风险别名组的别名词时自动展开全组别名。"""
    pairs = []
    seen = set()

    def add(orig, normed):
        if normed and normed not in seen:
            seen.add(normed)
            pairs.append((orig, normed))

    for t in raw_terms:
        nt = norm(t)
        if len(nt) < 2:
            raise ValueError('查询词过短（规范化后 <2 字符）：%r' % t)
        add(t, nt)
    groups_hit = []
    for g in ALIAS_GROUPS:
        aliases_n = [(a, norm(a)) for a in g['aliases'] if norm(a)]
        # 原始查询词（规范化后）与组内任一别名互为包含 → 视为在问这一族
        hit = any(nt in na or na in nt for _, nt in list(pairs) for _, na in aliases_n)
        if hit:
            groups_hit.append(g['key'])
            for a, na in aliases_n:
                add(a, na)
    return pairs, groups_hit


def probe(entries, raw_terms):
    pairs, groups_hit = expand_terms(raw_terms)
    matches = {}
    for e in entries:
        hits = []
        for field in FIELDS:
            fv = norm(e.get(field, ''))
            if not fv:
                continue
            for orig, nt in pairs:
                if nt in fv:
                    hits.append((field, orig))
        tag_norms = [(t, norm(t)) for t in e.get('tags', [])]
        for t, tn in tag_norms:
            if not tn:
                continue
            for orig, nt in pairs:
                if nt in tn:
                    hits.append(('tags', orig))
        # 去重（同字段同词只留一条）
        uniq = []
        for h in hits:
            if h not in uniq:
                uniq.append(h)
        if uniq:
            matches[e['id']] = {'entry': e, 'hits': uniq}
    return matches, groups_hit, pairs


def print_report(entries, raw_terms):
    matches, groups_hit, pairs = probe(entries, raw_terms)
    shown = [p[0] for p in pairs]
    print('ALIASPROBE queries=%s groups_hit=%s expanded_terms=%d' % (raw_terms, ','.join(groups_hit) if groups_hit else '-', len(pairs)))
    print('  expanded: ' + ' | '.join(shown))
    print('MATCHES %d (entry→命中字段)' % len(matches))
    for mid, m in matches.items():
        e = m['entry']
        print('  %s | %s | %s | %s | %s' % (e['id'], e['name'], e.get('enName', ''), e.get('icon', ''), e.get('category', '')))
        byfield = {}
        for field, orig in m['hits']:
            byfield.setdefault(field, [])
            if orig not in byfield[field]:
                byfield[field].append(orig)
        for field in FIELDS + ['tags']:
            if field in byfield:
                print('      %-9s ← %s' % (field, ', '.join(byfield[field])))
    if matches:
        print('结论：候选疑似已存在/家族相关（%d 条命中）——人工核对机制后再决定是否收；若确为缺位新玩法，再走 gate「游戏查重」。' % len(matches))
    else:
        print('结论：在注册表全部 %d 条的所有字段中无命中——仍须人工确认不是换皮玩法。' % len(entries))
    return matches, groups_hit


def selftest(entries):
    ok = True
    cases = [
        ('关盒对决', {'shutbox'}, ['shut_the_box']),
        ('Shut the Box', {'shutbox'}, ['shut_the_box']),
        ('顶针', {'shutbox'}, ['shut_the_box']),
        ('shutbox', {'shutbox'}, ['shut_the_box']),
        ('熄灯谜题', {'lights_out'}, ['lights_out']),
        ('Lights Out', {'lights_out'}, ['lights_out']),
        ('灭灯', {'lights_out'}, ['lights_out']),
    ]
    for q, exp_ids, exp_groups in cases:
        m, gh, _ = probe(entries, [q])
        good = set(m.keys()) == exp_ids and all(g in gh for g in exp_groups) and 'shut_the_box' not in m
        if not good:
            ok = False
            print('SELFTEST FAIL query=%r got=%s groups=%s expected=%s/%s' % (q, sorted(m.keys()), gh, sorted(exp_ids), exp_groups))
    m, gh, _ = probe(entries, ['Hearts', '红心大战'])
    if 'hearts' not in m:
        ok = False
        print('SELFTEST FAIL hearts query got=%s' % sorted(m.keys()))
    m, gh, _ = probe(entries, ['zzz绝对不存在的别名zzz'])
    if m:
        ok = False
        print('SELFTEST FAIL nonsense query matched=%s' % sorted(m.keys()))
    # 必须能复现事故：用「关盒对决」仅凭中文名也命中 #410 shutbox（而不是只查 enName 才能找到）
    m1, _, _ = probe(entries, ['关盒对决'])
    repro = ('shutbox' in m1) and ('shut_the_box' not in m1)
    if not repro:
        ok = False
    print('SELFTEST %s queries=%d shutbox_alias_only=%s lights_out_alias_only=%s hearts_query=%s nonsense_empty=%s accident_424_would_be_caught=%s' % (
        'PASS' if ok else 'FAIL', len(cases) + 2,
        'caught' if set(probe(entries, ['关盒对决'])[0].keys()) == {'shutbox'} else 'MISSED',
        'caught' if set(probe(entries, ['熄灯谜题'])[0].keys()) == {'lights_out'} else 'MISSED',
        'caught' if 'hearts' in probe(entries, ['Hearts', '红心大战'])[0] else 'MISSED',
        'empty' if not probe(entries, ['zzz绝对不存在的别名zzz'])[0] else 'NOT_EMPTY',
        'yes' if repro else 'no'))
    return ok


def main():
    argv = sys.argv[1:]
    try:
        import io
        entries = parse_registry(io.open(REG, encoding='utf-8').read())
    except Exception as e:  # noqa: BLE001
        print('ALIASPROBE ERROR: %s' % e)
        return 2
    if not argv:
        print(__doc__)
        return 2
    if argv[0] == '--selftest':
        return 0 if selftest(entries) else 1
    try:
        matches, _ = print_report(entries, argv)
    except ValueError as e:
        print('ALIASPROBE ERROR: %s' % e)
        return 2
    return 1 if matches else 0


if __name__ == '__main__':
    sys.exit(main())
