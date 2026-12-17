#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""游戏查重门禁：注册表不得有重复游戏（永久防复发；源于 #425 关盒对决 与 #410 关盒 重复事故，报告 §1061）。

检查三层：
  1) 规范化后的 id / 中文名 / enName 不得出现精确重复（NFKC、小写、去空白与标点后比较）；
  2) 高风险别名组：组内任一别名若同时命中两个及以上不同条目即 FAIL
     （如 Shut the Box / 关盒 / 关盒对决 / 顶针 只能有一个游戏；Lights Out / 灭灯 / 熄灯 / 关灯 同理）；
  3) 输出仅作提示的统计：缺 enName 条数、同分类名称包含对（系列/变体很多，不据此判重）。

用法：
    python tools/check_game_dupes.py            # 正式检查，退出码 0/1
    python tools/check_game_dupes.py --selftest # 反向自测：注入重复 enName、仅别名冲突必须被抓，新玩法必须放行

实现只读 GameRegistry.ets，不依赖第三方库、不改任何文件。
"""
import io
import os
import re
import sys
import unicodedata

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REG = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameRegistry.ets')

# 高风险别名组：aliases 均为规范化后的形式（norm() 会去空白/标点/小写）。
# 组内别名同时命中 ≥2 个不同条目即视为重复品上线，必须改为单一合法条目。
ALIAS_GROUPS = [
    {
        'key': 'shut_the_box',
        'label': 'Shut the Box / 关盒',
        'canonical': 'shutbox',
        'aliases': ['shutbox', 'shut the box', 'shut-the-box', 'shut_the_box', '关盒', '关盒对决', '顶针', '顶针盒'],
    },
    {
        'key': 'lights_out',
        'label': 'Lights Out / 灭灯',
        'canonical': 'lights_out',
        'aliases': ['lights_out', 'lightsout', 'lights out', 'lights-out', '灭灯', '熄灯', '熄灯谜题', '关灯谜题', '关灯游戏'],
    },
]


def norm(s: str) -> str:
    """NFKC + 小写 + 去掉所有非字母数字（含 CJK 保留）。"""
    s = unicodedata.normalize('NFKC', s or '').lower()
    return re.sub(r'[\W_]+', '', s, flags=re.UNICODE)


def parse_registry(src: str):
    i = src.find('export const GAMES')
    if i < 0:
        raise ValueError('GameRegistry.ets 缺少 export const GAMES')
    body = src[i:]
    starts = [m.start() for m in re.finditer(r"\{\s*id:\s*'", body)]
    entries = []
    for k, st in enumerate(starts):
        en = starts[k + 1] if k + 1 < len(starts) else body.find('\n];', st)
        blk = body[st:en]

        def f(pat, default=''):
            m = re.search(pat, blk, re.S)
            return m.group(1).strip() if m else default

        it = {
            'id': f(r"id:\s*'([^']+)'"),
            'name': f(r"name:\s*'([^']+)'"),
            'enName': f(r"enName:\s*'([^']*)'"),
            'category': f(r'category:\s*(\w+(?:\.\w+)?)'),
            'icon': f(r"icon:\s*'([^']*)'"),
        }
        tm = re.search(r'tags:\s*\[([^\]]*)\]', blk, re.S)
        it['tags'] = re.findall(r"'([^']+)'", tm.group(1)) if tm else []
        if it['id']:
            entries.append(it)
    return entries


def check(entries):
    problems = []
    # 1) 精确重复：id / name / enName
    for key, label in (('id', 'id'), ('name', '中文名'), ('enName', 'enName')):
        seen = {}
        for e in entries:
            n = norm(e.get(key, ''))
            if not n:
                continue
            seen.setdefault(n, []).append(e['id'])
        for n, ids in sorted(seen.items()):
            if len(ids) > 1:
                problems.append('duplicate %s「%s」=> %s' % (label, n, ', '.join(ids)))
    # 2) 高风险别名组：同组命中 ≥2 个条目 → FAIL
    alias_stats = []
    for g in ALIAS_GROUPS:
        hits = []
        for e in entries:
            fields = [norm(e.get('id', '')), norm(e.get('name', '')), norm(e.get('enName', ''))]
            tagset = [norm(t) for t in e.get('tags', [])]
            matched = []
            for a in g['aliases']:
                na = norm(a)
                if not na:
                    continue
                if any(na in fld for fld in fields if fld) or na in tagset:
                    matched.append(a)
            if matched:
                hits.append((e['id'], e.get('name', ''), matched))
        alias_stats.append((g['key'], len(hits), hits))
        if len(hits) > 1:
            desc = '; '.join('%s|%s(别名:%s)' % (h[0], h[1], ','.join(h[2])) for h in hits)
            problems.append('alias group %s「%s」命中 %d 个条目 → 疑似重复品：%s' % (g['key'], g['label'], len(hits), desc))
    # 3) 仅提示统计
    missing_en = [e['id'] for e in entries if not norm(e.get('enName', ''))]
    containment = 0
    for a in range(len(entries)):
        na = norm(entries[a].get('name', ''))
        if len(na) < 2:
            continue
        for b in range(a + 1, len(entries)):
            nb = norm(entries[b].get('name', ''))
            if len(nb) >= 2 and na != nb and (na in nb or nb in na):
                containment += 1
    stats = {
        'entries': len(entries),
        'missing_en': len(missing_en),
        'containment': containment,
        'alias_stats': alias_stats,
    }
    return problems, stats


def inject(base, extra):
    """返回在 base 注册表文本末尾（]; 之前）注入 extra 条目后的源码。"""
    i = base.find('export const GAMES')
    j = base.find('\n];', i)
    lines = []
    for e in extra:
        tags = ', '.join("'%s'" % t for t in e.get('tags', []))
        lines.append("  { id: '%s', name: '%s', tagline: '', category: %s, icon: '%s', difficulty: Difficulty.NORMAL, baseXp: 10, tags: [%s], enName: '%s', enTagline: '' },"
                     % (e['id'], e['name'], e.get('category', 'GameCategory.CLASSIC'), e.get('icon', '🎮'), tags, e.get('enName', '')))
    return base[:j + 1] + '\n'.join(lines) + '\n' + base[j + 1:]


def selftest(src, entries):
    ok = True
    # A. 注入「中文名不同、英文名精确重复」的 Shut the Box 变体 → 必须被精确 enName 查重抓住
    fake_en = {'id': 'box_showdown_probe', 'name': '盒盖竞速', 'enName': 'Shut the Box', 'tags': ['dice', 'probe'], 'icon': '🎲'}
    # B. 注入「英文名不同、仅中文名含别名」的熄灯变体 → 必须被别名组抓住
    fake_alias = {'id': 'novel_lamp_probe', 'name': '熄灯谜题', 'enName': 'Novel Lamp Probe', 'tags': ['puzzle', 'probe'], 'icon': '💡'}
    # C. 注入完全新玩法 → 必须放行
    fake_new = {'id': 'totally_novel_probe', 'name': '全新玩法测试', 'enName': 'Totally Novel Probe', 'tags': ['probe'], 'icon': '🧪'}
    src_a = inject(src, [fake_en])
    pa, _ = check(parse_registry(src_a))
    if not any('duplicate enName' in p and 'box_showdown_probe' in p for p in pa):
        ok = False
        print('SELFTEST FAIL: duplicate enName injection not caught:', pa[:3])
    src_b = inject(src, [fake_alias])
    pb, _ = check(parse_registry(src_b))
    if not any('alias group lights_out' in p and 'novel_lamp_probe' in p for p in pb):
        ok = False
        print('SELFTEST FAIL: alias-only Lights Out injection not caught:', pb[:3])
    src_c = inject(src, [fake_new])
    pc, _ = check(parse_registry(src_c))
    if pc:
        ok = False
        print('SELFTEST FAIL: novel entry rejected:', pc[:3])
    # D. 注入同时英文名重复的关盒对决 → 必须同时被精确 enName 与 shut_the_box 别名组抓住
    fake_shut = {'id': 'box_duel_probe', 'name': '关盒对决', 'enName': 'Shut the Box', 'tags': ['dice', 'probe'], 'icon': '🎲'}
    pd, _ = check(parse_registry(inject(src, [fake_shut])))
    if not (any('alias group shut_the_box' in p for p in pd) and any('duplicate enName' in p for p in pd)):
        ok = False
        print('SELFTEST FAIL: Shut the Box variant not caught by both layers:', pd[:4])
    print('SELFTEST %s injected_duplicate_enName=%s injected_alias_only=%s novel_entry=%s injected_shutbox_variant=%s' % (
        'PASS' if ok else 'FAIL', 'caught' if any('duplicate enName' in p for p in pa) else 'MISSED',
        'caught' if any('alias group lights_out' in p for p in pb) else 'MISSED',
        'accepted' if not pc else 'REJECTED', 'caught' if any('alias group shut_the_box' in p for p in pd) else 'MISSED'))
    return ok


def main() -> int:
    src = io.open(REG, encoding='utf-8').read()
    entries = parse_registry(src)
    if len(entries) < 10:
        print('DUPGAME FAIL entries=%d（解析结果过少，疑似注册表格式变化）' % len(entries))
        return 1
    if '--selftest' in sys.argv:
        if not selftest(src, entries):
            return 1
    problems, stats = check(entries)
    if problems:
        for p in problems:
            print('DUP', p)
        print('DUPGAME FAIL entries=%d problems=%d' % (stats['entries'], len(problems)))
        return 1
    alias_brief = ','.join('%s:%d' % (k, n) for k, n, _ in stats['alias_stats'])
    print('DUPGAME PASS entries=%d dup_id=0 dup_name=0 dup_enName=0 aliasGroups=%d hits[%s] missingEnName=%d nameContainment=%d' % (
        stats['entries'], len(stats['alias_stats']), alias_brief, stats['missing_en'], stats['containment']))
    return 0


if __name__ == '__main__':
    sys.exit(main())
