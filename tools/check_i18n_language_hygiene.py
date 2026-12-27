#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""译文语种卫生闸门（第 48 道，v2：2026-12-18 RC500 强化）。

检查 GameI18n.ets 的 DICT 两类语种卫生问题（值级静态检查）：
  A. 中文/假名残留：en/ko/fr/de/es/ru/ar/pt/it/tr/vi/id/hi/nl/pl（除 ja 与 zh-Hant 外的 15 个目标语）任意值不得含
     U+3400–U+9FFF（汉字）或 U+3040–U+30FF（假名）。ja / zh-Hant 不受此限。
  B. 英文回显/缺少本土文字（ru/ar/hi/ko/ja）：
       ru 需含西里尔字母（U+0400–U+04FF）；ar 需含阿拉伯字母（U+0600–U+06FF）；hi 需含天城文（U+0900–U+097F）；
       ko 需含谚文（U+AC00–U+D7AF）；ja 需含假名或汉字（U+3040–U+30FF / U+3400–U+9FFF）。
     v2 起不再设长度门槛：只要值里含拉丁字母（A–Z/a–z；忽略 {n} 占位符）却完全没有该语种本土文字，即判违规
     （所以 "Hit"、"Chips"、"Moves"、"Clear"、"block"、"Baiji" 这类短词回显也会被抓到）。
     合理缩写/单位/品牌（非回显）列入 LATIN_ALLOW 显式豁免并写明理由（当前 12 项）。

历史：
  - 2026-12-18 RC495–RC499：第 48 道首次登记的 53 行遗留（HAN 11 ko + SCRIPT 42 ru14/ar12/hi3/ko1/ja12）全部人工本地化，清空旧豁免。
  - 2026-12-18 RC500：v2 强化后抓出并修复 12 处短词/误译（ru/ar 人名 Baiji/Li Ye、ar 挡=block、ar 筹码=「炸薯条」误译、
    ko '步数 '/' 通关'=Moves/Clear、ja 筹码=Chips、hi/ko/ja 与=AND），并把长度门槛取消；保留 LATIN_ALLOW 12 项合理缩写。

LATIN_ALLOW（按 (lang, key) 精确登记；修好或删键后必须从豁免表移除，否则报「过期 LATIN 豁免」FAIL）：
  ('ru','联机') LAN、('ar','联机') LAN：LAN 是通用网络缩写。
  ('hi','AI：') AI：（AI 在印地语界面通用）、('hi','经验') XP（游戏经验值缩写）。
  ('ko','AI：') AI:、('ko','升到 LV ') LV 、('ko','{0} 米') m（国际单位）。注意 DICT 键 '升到 LV ' 带尾空格。
  ('ja','人机') CPU、('ja','AI：') AI：、('ja','升到 LV ') LV 、('ja','{0} 米') m、('ja','电脑 ○') CPU ○（CPU/AI/LV/m 日文界面通用）。

用法：python tools/check_i18n_language_hygiene.py [--selftest]；退出码 0=通过，1=违规。
"""
import io
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import check_i18n_placeholders as ph  # 复用 DICT 解析（同口径）

I18N = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameI18n.ets')
HAN_KANA = re.compile(r'[\u3400-\u9fff\u3040-\u30ff]')
LATIN = re.compile(r'[A-Za-z]')
LETTER = re.compile(r'[A-Za-z\u0400-\u04ff\u0600-\u06ff\u0900-\u097f\uac00-\ud7af\u3040-\u30ff\u3400-\u9fff]')
TARGET15 = ['en', 'ko', 'fr', 'de', 'es', 'ru', 'ar', 'pt', 'it', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr']
SCRIPT_LANGS = {
    'ru': re.compile(r'[\u0400-\u04ff]'),
    'uk': re.compile(r'[\u0400-\u04ff]'),
    'el': re.compile(r'[\u0370-\u03ff]'),
    'ar': re.compile(r'[\u0600-\u06ff]'),
    'fa': re.compile(r'[\u0600-\u06ff]'),
    'ur': re.compile(r'[\u0600-\u06ff]'),
    'he': re.compile(r'[\u0590-\u05ff]'),
    'hi': re.compile(r'[\u0900-\u097f]'),
    'mr': re.compile(r'[\u0900-\u097f]'),
    'ko': re.compile(r'[\uac00-\ud7af]'),
    'ja': re.compile(r'[\u3040-\u30ff\u3400-\u9fff]'),
}

HAN_ALLOW = set()   # RC495–RC499 已清零；机制保留，新增需显式 (lang, key) 并写理由；不再命中会报过期
SCRIPT_ALLOW = set()  # 同上；语义：B 类违规但经允许的历史整句豁免（当前无）
LATIN_ALLOW = {
    ('ru', '联机'), ('ar', '联机'),                                  # LAN
    ('hi', 'AI：'), ('hi', '经验'),                                   # AI / XP
    ('ko', 'AI：'), ('ko', '升到 LV '), ('ko', '{0} 米'),            # AI / LV / m
    ('ja', '人机'), ('ja', 'AI：'), ('ja', '升到 LV '), ('ja', '{0} 米'), ('ja', '电脑 ○'),  # CPU / AI / LV / m / CPU ○
}


def violation_b(value, lang):
    """含拉丁字母（忽略 {n} 占位符）却无该语种本土文字 → 疑似英文回显/未译（任意长度，含短词）。"""
    plain = re.sub(r'\{\d+\}', '', value.strip())
    return bool(LATIN.search(plain)) and not SCRIPT_LANGS[lang].search(value)


def validate(rows, han_allow=None, script_allow=None, latin_allow=None):
    han_allow = HAN_ALLOW if han_allow is None else set(han_allow)
    script_allow = SCRIPT_ALLOW if script_allow is None else set(script_allow)
    latin_allow = LATIN_ALLOW if latin_allow is None else set(latin_allow)
    probs = []
    used_h = set()
    used_s = set()
    used_l = set()
    han_checked = 0
    script_checked = 0
    if not rows:
        probs.append('DICT 为空或解析失败')
    for key, row in rows:
        if not isinstance(row, dict):
            continue
        for lg in TARGET15:
            v = row.get(lg)
            if not isinstance(v, str):
                continue
            han_checked += 1
            if HAN_KANA.search(v):
                pair = (lg, key)
                if pair in han_allow:
                    used_h.add(pair)
                else:
                    probs.append('中文/假名残留 [%s] key=%s => %s' % (lg, key[:28], v[:46]))
        for lg in SCRIPT_LANGS:
            v = row.get(lg)
            if not isinstance(v, str):
                continue
            script_checked += 1
            if violation_b(v, lg):
                pair = (lg, key)
                if pair in latin_allow:
                    used_l.add(pair)
                elif pair in script_allow:
                    used_s.add(pair)
                else:
                    probs.append('英文回显/缺少本土文字 [%s] key=%s => %s' % (lg, key[:28], v[:46]))
    for pair in sorted(han_allow - used_h):
        probs.append('过期 HAN 豁免（已不再违规，请从 HAN_ALLOW 移除）: [%s] %s' % (pair[0], pair[1][:30]))
    for pair in sorted(script_allow - used_s):
        probs.append('过期 SCRIPT 豁免（已不再违规，请从 SCRIPT_ALLOW 移除）: [%s] %s' % (pair[0], pair[1][:30]))
    for pair in sorted(latin_allow - used_l):
        probs.append('过期 LATIN 豁免（已不再触发或缺键，请从 LATIN_ALLOW 移除）: [%s] %s' % (pair[0], pair[1][:30]))
    stats = {
        'rows': len(rows), 'han_checked': han_checked, 'script_checked': script_checked,
        'han_legacy': len(used_h), 'script_legacy': len(used_s), 'latin_legacy': len(used_l),
        'han_allow': len(han_allow), 'script_allow': len(script_allow), 'latin_allow': len(latin_allow),
    }
    return probs, stats


def selftest():
    cases = 0
    clean = ('key-clean', {'en': 'Play now', 'ru': 'Играть сейчас', 'ar': 'العب الآن', 'hi': 'अभी खेलें',
                           'ko': '지금 플레이', 'ja': '今すぐプレイ', 'zh-Hant': '現在就玩', 'es': 'Juega ahora',
                           'de': 'Jetzt spielen', 'fr': 'Jouer maintenant'})
    p, st = validate([clean], set(), set(), set())
    if p or st['rows'] != 1 or st['han_checked'] != 8 or st['script_checked'] != 5 or st['latin_legacy'] != 0:
        print('I18NLANG SELFTEST FAIL baseline', p[:3], st)
        return 1
    cases += 1

    def one(rows, allow_h=None, allow_s=None, allow_l=None):
        return validate(rows, set() if allow_h is None else allow_h, set() if allow_s is None else allow_s,
                        set() if allow_l is None else allow_l)[0]

    # A 类：中文/假名残留
    if not one([('k1', {'ko': '3개 미만或 이동 불가로'})]): print('I18NLANG SELFTEST FAIL ko 或 未检出'); return 1
    cases += 1
    if not one([('k2', {'es': 'Tú 黑 · capturas {0} pares'})]): print('I18NLANG SELFTEST FAIL es 黑 未检出'); return 1
    cases += 1
    if one([('k3', {'ja': '今すぐプレイ', 'zh-Hant': '現在就玩'})]): print('I18NLANG SELFTEST FAIL ja/zh-Hant 误报'); return 1
    cases += 1
    # B 类：长句英文回显
    for k, lg, v in [('k4', 'ru', 'Already 21 — stand'), ('k5', 'ar', 'blocks your open three or four'),
                     ('k6', 'hi', 'blocks your path'), ('k7', 'ko', '🎉 Clear!'), ('k8', 'ja', 'Hit or stand?')]:
        if not one([(k, {lg: v})]): print('I18NLANG SELFTEST FAIL 长句英文未检出', lg, v); return 1
        cases += 1
    # B 类 v2：短词回显也必须检出
    for k, lg, v in [('k9', 'ru', 'OK'), ('k10', 'ar', 'block'), ('k11', 'ko', 'Moves '), ('k12', 'ja', 'Chips'), ('k13', 'hi', 'AND')]:
        if not one([(k, {lg: v})]): print('I18NLANG SELFTEST FAIL 短词英文未检出', lg, v); return 1
        cases += 1
    # 非拉丁内容（数字/符号/emoji/中文 key 值仅符号）不误报
    if one([('k14', {'ru': '2048', 'ko': '🎉 12 / 20', 'ja': '{0} × {1} = {2}', 'ar': '★ ★ ★'})]):
        print('I18NLANG SELFTEST FAIL 纯数字/符号/emoji 误报'); return 1
    cases += 1
    # LATIN_ALLOW：全部 12 项合理缩写命中并正确计数
    allowed_rows = [('联机', {'ru': 'LAN', 'ar': 'LAN'}), ('AI：', {'hi': 'AI：', 'ko': 'AI:', 'ja': 'AI：'}), ('经验', {'hi': 'XP'}),
                    ('升到 LV ', {'ko': 'LV ', 'ja': 'LV '}), ('{0} 米', {'ko': '{0} m', 'ja': '{0} m'}), ('人机', {'ja': 'CPU'}), ('电脑 ○', {'ja': 'CPU ○'})]
    p_l, st_l = validate(allowed_rows, set(), set(), LATIN_ALLOW)
    if p_l or st_l['latin_legacy'] != 12 or st_l['latin_allow'] != 12:
        print('I18NLANG SELFTEST FAIL LATIN_ALLOW 命中/计数', p_l[:3], st_l); return 1
    cases += 1
    # 未登记短词仍违规（即使同值在其他语言被允许）
    if not one([('联机', {'ru': 'LAN', 'ko': 'LAN'})], allow_l={('ru', '联机')}): print('I18NLANG SELFTEST FAIL 未登记语言 LAN 未检出'); return 1
    cases += 1
    # HAN / SCRIPT 豁免机制仍可用且正确计数
    p2, st2 = validate([('legacy-key-ko', {'ko': '周原'}), ('legacy-key-ru', {'ru': 'Already 21 — stand'})], han_allow={('ko', 'legacy-key-ko')}, script_allow={('ru', 'legacy-key-ru')}, latin_allow=set())
    if p2 or st2['han_legacy'] != 1 or st2['script_legacy'] != 1:
        print('I18NLANG SELFTEST FAIL HAN/SCRIPT 豁免', p2, st2); return 1
    cases += 1
    # 过期豁免检测：HAN / SCRIPT / LATIN
    p3 = one([('fixed-key', {'ko': '지금 플레이'})], allow_h={('ko', 'fixed-key')})
    if not any('过期 HAN 豁免' in x for x in p3): print('I18NLANG SELFTEST FAIL 过期 HAN 豁免未报', p3); return 1
    cases += 1
    p4 = one([('fixed2', {'ru': 'Уже 21 — стоп'})], allow_s={('ru', 'fixed2')})
    if not any('过期 SCRIPT 豁免' in x for x in p4): print('I18NLANG SELFTEST FAIL 过期 SCRIPT 豁免未报', p4); return 1
    cases += 1
    p5 = one([('fixed3', {'ru': 'Сеть', 'ja': 'AI：'})], allow_l={('ru', 'fixed3')})
    if not any('过期 LATIN 豁免' in x for x in p5): print('I18NLANG SELFTEST FAIL 过期 LATIN 豁免未报', p5); return 1
    cases += 1
    if not one([]): print('I18NLANG SELFTEST FAIL 空表未报'); return 1
    cases += 1
    print('I18NLANG SELFTEST PASS cases=%d' % cases)
    return 0


def main():
    if '--selftest' in sys.argv[1:]:
        return selftest()
    text = io.open(I18N, encoding='utf-8').read()
    rows, errs = ph.parse_dict(text)
    probs, st = validate(rows)
    for e in errs[:10]:
        probs.insert(0, '解析错误: ' + e)
    if probs:
        print('I18NLANG FAIL violations=%d rows=%d hanChecked=%d scriptChecked=%d hanLegacy=%d scriptLegacy=%d latinLegacy=%d latinAllow=%d' % (
            len(probs), st['rows'], st['han_checked'], st['script_checked'], st['han_legacy'], st['script_legacy'], st['latin_legacy'], st['latin_allow']))
        for x in probs[:25]:
            print('  - ' + x)
        return 1
    print('I18NLANG PASS rows=%d hanChecked=%d hanLegacy=%d scriptChecked=%d scriptLegacy=%d latinLegacy=%d latinAllow=%d violations=0 staleAllow=0' % (
        st['rows'], st['han_checked'], st['han_legacy'], st['script_checked'], st['script_legacy'], st['latin_legacy'], st['latin_allow']))
    return 0


if __name__ == '__main__':
    sys.exit(main())
