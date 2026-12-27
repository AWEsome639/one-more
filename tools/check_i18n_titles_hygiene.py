#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""名称/标语语种卫生闸门（第 49 道，2026-12-18 RC507）。

第 48 道门禁只覆盖 GameI18n.ets 的 DICT（规则/界面字符串），不覆盖 I18n.ets 的
GAME_NAME / GAME_TAGLINE（首页列表、游戏顶栏、每日/成就里展示的名称与标语）。
2026-12-18 审计发现：GAME_TAGLINE 干净，而 GAME_NAME 的印地语列有 367/431 条仍是英文
（仅 64 条本地化），ru/ar/ko/ja 各有 Y / Go / No-Go / N-back 等专名；本轮把 367 条 hi 名称
全部本地化为天城文，并立此闸门防止回退。

检查（逐行 JSON 解析两个 const 块）：
  A. 汉字/假名泄漏：GAME_NAME / GAME_TAGLINE 的每个非 ja / 非 zh / 非 zh-Hant 值不得含
     U+3400–U+9FFF（汉字）或 U+3040–U+30FF（假名）。ja、zh、zh-Hant 允许。
  B. 英文回显/缺少本土文字（ru/ar/hi/ko/ja）：值里含拉丁字母 A–Z/a–z（忽略 {n} 占位符）
     却完全没有该语种本土文字（ru 西里尔 / ar 阿拉伯 / hi 天城文 / ko 谚文 / ja 假名或汉字）
     即违规（任意长度）。

白名单 LATIN_ALLOW（专名/商标/测试名，按 (块名, 语种, id) 精确登记；不再命中会报「过期豁免」FAIL）：
  y_game: ru/ar/ko/ja = "Y"（字母 Y 棋）；go_no_go: ru = "Go / No-Go"（经典实验范式名）；
  n_back: ru/ar/ko/ja = "N-back"（经典认知范式名）。共 9 项。
  印地语列不得再出现纯拉丁名称（367 条已于 RC507 全部本地化，0 豁免）。

用法：python tools/check_i18n_titles_hygiene.py [--selftest]；退出码 0=通过，1=违规。
"""
import io
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
I18N = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'I18n.ets')
BLOCKS = ['GAME_NAME', 'GAME_TAGLINE']
HAN_KANA = re.compile(r'[\u3400-\u9fff\u3040-\u30ff]')
LATIN = re.compile(r'[A-Za-z]')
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
EXEMPT_HAN_LANGS = ('ja', 'zh', 'zh-Hant')
LATIN_ALLOW = {
    ('GAME_NAME', 'ru', 'y_game'), ('GAME_NAME', 'ru', 'go_no_go'), ('GAME_NAME', 'ru', 'n_back'),
    ('GAME_NAME', 'ar', 'y_game'), ('GAME_NAME', 'ar', 'n_back'),
    ('GAME_NAME', 'ko', 'y_game'), ('GAME_NAME', 'ko', 'n_back'),
    ('GAME_NAME', 'ja', 'y_game'), ('GAME_NAME', 'ja', 'n_back'),
}


def parse_blocks(text):
    """返回 {block_name: [(id, dict), ...]}, errors[]。块边界：const NAME ... 到行首 };。"""
    blocks = {}
    errors = []
    for name in BLOCKS:
        marker = 'const ' + name
        a = text.find(marker)
        if a < 0:
            errors.append('找不到 const ' + name)
            blocks[name] = []
            continue
        b = text.find('\n};', a)
        if b < 0:
            errors.append(name + ' 缺少结束 };')
            blocks[name] = []
            continue
        rows = []
        for line in text[a:b].split('\n'):
            m = re.match(r'^  "([a-zA-Z0-9_]+)":\s*(\{.*?\})\s*,?\s*$', line)
            if not m:
                continue
            try:
                obj = json.loads(m.group(2))
            except Exception as ex:
                errors.append('%s/%s JSON 解析失败: %s' % (name, m.group(1), str(ex)[:40]))
                continue
            if not isinstance(obj, dict):
                errors.append('%s/%s 不是对象' % (name, m.group(1)))
                continue
            rows.append((m.group(1), obj))
        blocks[name] = rows
        if not rows:
            errors.append(name + ' 未解析到任何条目')
    return blocks, errors


def violation_b(value, lang):
    plain = re.sub(r'\{[^}]+\}', '', value.strip())
    return bool(LATIN.search(plain)) and not SCRIPT_LANGS[lang].search(value)


def validate(blocks, latin_allow=None):
    latin_allow = LATIN_ALLOW if latin_allow is None else set(latin_allow)
    probs = []
    used = set()
    stats = {'names': 0, 'tags': 0, 'name_values': 0, 'tag_values': 0, 'han_hits': 0}
    for name in BLOCKS:
        rows = blocks.get(name) or []
        if not rows:
            probs.append(name + ' 为空')
            continue
        stats['names' if name == 'GAME_NAME' else 'tags'] = len(rows)
        for rid, obj in rows:
            if not isinstance(obj, dict) or not obj:
                probs.append('%s/%s 值为空' % (name, rid))
                continue
            for lg, v in obj.items():
                if not isinstance(v, str):
                    probs.append('%s/%s [%s] 不是字符串' % (name, rid, lg))
                    continue
                stats['name_values' if name == 'GAME_NAME' else 'tag_values'] += 1
                if lg not in EXEMPT_HAN_LANGS and HAN_KANA.search(v):
                    stats['han_hits'] += 1
                    probs.append('汉字/假名残留 [%s] %s/%s => %s' % (lg, name, rid, v[:36]))
                if lg in SCRIPT_LANGS and violation_b(v, lg):
                    pair = (name, lg, rid)
                    if pair in latin_allow:
                        used.add(pair)
                    else:
                        probs.append('英文回显/缺少本土文字 [%s] %s/%s => %s' % (lg, name, rid, v[:40]))
    for pair in sorted(latin_allow - used):
        probs.append('过期 LATIN 豁免（已不再违规或条目不存在，请从 LATIN_ALLOW 移除）: %s/%s/%s' % pair)
    stats['latin_legacy'] = len(used)
    stats['latin_allow'] = len(latin_allow)
    return probs, stats


def selftest():
    cases = 0
    clean = {
        'GAME_NAME': [('g1', {'en': 'Chess', 'ja': 'チェス', 'ko': '체스', 'ru': 'Шахматы', 'ar': 'شطرنج', 'hi': 'शतरंज', 'zh-Hant': '西洋棋', 'fr': 'Échecs'})],
        'GAME_TAGLINE': [('g1', {'en': 'Classic game', 'ja': '定番ゲーム', 'ko': '클래식 게임', 'ru': 'Классика', 'ar': 'لعبة كلاسيكية', 'hi': 'क्लासिक खेल', 'zh-Hant': '經典遊戲'})],
    }
    p, st = validate(clean, set())
    if p or st['names'] != 1 or st['tags'] != 1 or st['latin_legacy'] != 0:
        print('I18NTITLE SELFTEST FAIL baseline', p[:3], st)
        return 1
    cases += 1

    def one(blocks, allow=None):
        return validate(blocks, set() if allow is None else allow)[0]

    # A 类：非 ja/zh 汉字/假名泄漏
    if not one({'GAME_NAME': [('x', {'fr': 'Échecs 棋'})], 'GAME_TAGLINE': [('x', {'en': 'ok'})]}):
        print('I18NTITLE SELFTEST FAIL fr 汉字未检出')
        return 1
    cases += 1
    if not one({'GAME_NAME': [('x', {'en': 'ok'})], 'GAME_TAGLINE': [('x', {'ru': 'Игра チェス'})]}):
        print('I18NTITLE SELFTEST FAIL ru 假名未检出')
        return 1
    cases += 1
    if one({'GAME_NAME': [('x', {'ja': '将棋', 'zh-Hant': '將棋', 'zh': '将棋'})], 'GAME_TAGLINE': [('x', {'ja': '定番', 'zh-Hant': '經典'})]}):
        print('I18NTITLE SELFTEST FAIL ja/zh-Hant 汉字误报')
        return 1
    cases += 1
    # B 类：英文回显
    TAG_OK = {'ru': 'Игра', 'ar': 'لعبة', 'hi': 'खेल', 'ko': '게임', 'ja': 'ゲーム'}
    for lg, bad, good in [('ru', 'Pentago', 'Пентаго'), ('ar', 'Chess', 'شطرنج'), ('hi', 'Pentago', 'पेंटागो'), ('ko', 'Chess', '체스'), ('ja', 'Chess', 'チェス')]:
        if not one({'GAME_NAME': [('x', {lg: bad})], 'GAME_TAGLINE': [('x', {lg: TAG_OK[lg]})]}):
            print('I18NTITLE SELFTEST FAIL %s 英文回显未检出' % lg)
            return 1
        cases += 1
        if one({'GAME_NAME': [('x', {lg: good})], 'GAME_TAGLINE': [('x', {lg: TAG_OK[lg]})]}):
            print('I18NTITLE SELFTEST FAIL %s 正常译文误报: %s' % (lg, good))
            return 1
        cases += 1
    # 无拉丁字母（纯数字/符号/emoji）不误报
    if one({'GAME_NAME': [('x', {'en': '2048', 'ru': '2048', 'ar': '2048', 'hi': '2048', 'ko': '2048', 'ja': '2048'})], 'GAME_TAGLINE': [('x', {'en': 'ok'})]}):
        print('I18NTITLE SELFTEST FAIL 2048 误报')
        return 1
    cases += 1
    # 白名单命中 & 计数
    allow_rows = {'GAME_NAME': [('y_game', {'ru': 'Y', 'ar': 'Y', 'ko': 'Y', 'ja': 'Y'}), ('go_no_go', {'ru': 'Go / No-Go'}), ('n_back', {'ru': 'N-back', 'ar': 'N-back', 'ko': 'N-back', 'ja': 'N-back'})], 'GAME_TAGLINE': [('y_game', {'en': 'Y'})]}
    p2, st2 = validate(allow_rows, LATIN_ALLOW)
    if p2 or st2['latin_legacy'] != 9 or st2['latin_allow'] != 9:
        print('I18NTITLE SELFTEST FAIL LATIN_ALLOW 命中/计数', p2[:3], st2)
        return 1
    cases += 1
    # hi 不允许纯拉丁（Y 也不在白名单）
    if not one({'GAME_NAME': [('y_game', {'hi': 'Y'})], 'GAME_TAGLINE': [('y_game', {'en': 'Y'})]}, LATIN_ALLOW):
        print('I18NTITLE SELFTEST FAIL hi 纯拉丁未检出')
        return 1
    cases += 1
    # 过期豁免
    p3 = one({'GAME_NAME': [('y_game', {'ru': 'Икс'})], 'GAME_TAGLINE': [('y_game', {'en': 'x'})]}, {('GAME_NAME', 'ru', 'y_game')})
    if not any('过期 LATIN 豁免' in x for x in p3):
        print('I18NTITLE SELFTEST FAIL 过期豁免未报', p3)
        return 1
    cases += 1
    # 空块 / 空值
    if not one({'GAME_NAME': [], 'GAME_TAGLINE': [('x', {'en': 'ok'})]}):
        print('I18NTITLE SELFTEST FAIL 空 GAME_NAME 未报')
        return 1
    cases += 1
    if not one({'GAME_NAME': [('x', {})], 'GAME_TAGLINE': [('x', {'en': 'ok'})]}):
        print('I18NTITLE SELFTEST FAIL 空值未报')
        return 1
    cases += 1
    print('I18NTITLE SELFTEST PASS cases=%d' % cases)
    return 0


def main():
    if '--selftest' in sys.argv[1:]:
        return selftest()
    text = io.open(I18N, encoding='utf-8').read()
    blocks, errs = parse_blocks(text)
    probs, st = validate(blocks)
    probs = list(errs) + probs
    if probs:
        print('I18NTITLE FAIL violations=%d names=%d taglines=%d nameValues=%d tagValues=%d hanHits=%d latinLegacy=%d latinAllow=%d' % (
            len(probs), st['names'], st['tags'], st['name_values'], st['tag_values'], st['han_hits'], st['latin_legacy'], st['latin_allow']))
        for x in probs[:25]:
            print('  - ' + x)
        return 1
    print('I18NTITLE PASS names=%d taglines=%d nameValues=%d tagValues=%d hanHits=0 latinLegacy=%d latinAllow=%d violations=0 staleAllow=0' % (
        st['names'], st['tags'], st['name_values'], st['tag_values'], st['latin_legacy'], st['latin_allow']))
    return 0


if __name__ == '__main__':
    sys.exit(main())
