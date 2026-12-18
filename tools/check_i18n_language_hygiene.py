#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""译文语种卫生闸门（第 48 道）。

动机：2026-12-18 新增 #431 Pente 时实测发现两个会骗过第 45/46/47 道门禁的真实缺陷：
  (a) 非日语译文混入汉字/假名（例如西语/土耳其语 youStat 混入「黑」；自动翻译偶尔原样回显中文）；
  (b) 需要本土文字的语种（俄语/阿拉伯语/印地语/韩语/日语）整段回显英文，或串成别的语种。
第 45/46/47 道只看占位符、覆盖率和表归属，发现不了「语种不对」。

本闸门对 GameI18n.ets 的 DICT 做两类静态检查：
  A. 中文/假名残留：en/ko/fr/de/es/ru/ar/pt/it/tr/vi/id/hi/nl/pl（即除 ja 与 zh-Hant 外全部目标语种）的
     任意值不得含 U+3400–U+9FFF（汉字）或 U+3040–U+30FF（假名）。ja / zh-Hant 不受此限。
  B. 本土文字缺失（仅限 SCRIPT_LANGS）：
       ru 需含西里尔字母（U+0400–U+04FF）
       ar 需含阿拉伯字母（U+0600–U+06FF）
       hi 需含天城文（U+0900–U+097F）
       ko 需含谚文（U+AC00–U+D7AF）
       ja 需含假名或汉字（U+3040–U+30FF / U+3400–U+9FFF）
     判定口径：把 {0} 等占位符去掉后，plain 长度 >= 6 且字母数 >= 4，却完全没有该语种本土文字 → 违规
     （短词如 OK / N-Back / 2048 / 纯数字 / 符号被排除，避免误伤）。

遗留豁免（历史存量，显式列出、不隐藏；修好或删掉对应行后必须同时从豁免表移除，否则报「过期豁免」）：
  - HAN_ALLOW 11 行（全为 ko）：
      * 2 行真实韩语漏译：`成三吃子；把对方打到不足三子或无路可走`（残留「或」）、`第 {0}/{1} 回合 · 预备`（残留「回合」）；
      * 9 个中文人名刺激词：周原/白芨/黎夜/陶然/陈风/韦岚/海玥/石敢/温言（人名游戏内容，是否本地化需产品决策）。
  - SCRIPT_ALLOW 42 行：ru 14（黑杰克提示 5 行英文、压线停车/潮汐四连/人名 9 行英文）、ar 12（N 皇后、五子棋提示 4 行、
    人名 7 行英文）、hi 3（五子棋提示 2 行英文、四性棋 Quarto）、ko 1（`🎉 通关！` 为 `🎉 Clear!`）、
    ja 12（黑杰克 11 行英文 + 1 行旧键内容误为印地语）。
  这些是历史游戏（黑杰克/五子棋/人名配对/四性棋/压线停车/潮汐四连/猪骰子旧键等）的存量问题，本轮只立闸门不批量改文案；
  任何新增违规（如新游戏译文回显英文或混入中文）会立即 FAIL。

用法：python tools/check_i18n_language_hygiene.py [--selftest]；退出码 0=通过，1=违规。
"""
import io
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import check_i18n_placeholders as ph  # 复用 DICT 解析（与第 45/48 道同口径）

I18N = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameI18n.ets')
HAN_KANA = re.compile(r'[\u3400-\u9fff\u3040-\u30ff]')
TARGET15 = ['en', 'ko', 'fr', 'de', 'es', 'ru', 'ar', 'pt', 'it', 'tr', 'vi', 'id', 'hi', 'nl', 'pl']
SCRIPT_LANGS = {
    'ru': re.compile(r'[\u0400-\u04ff]'),
    'ar': re.compile(r'[\u0600-\u06ff]'),
    'hi': re.compile(r'[\u0900-\u097f]'),
    'ko': re.compile(r'[\uac00-\ud7af]'),
    'ja': re.compile(r'[\u3040-\u30ff\u3400-\u9fff]'),
}
LETTER = re.compile(r'[A-Za-z\u0400-\u04ff\u0600-\u06ff\u0900-\u097f\uac00-\ud7af\u3040-\u30ff\u3400-\u9fff]')

HAN_ALLOW = {
    ('ko', '成三吃子；把对方打到不足三子或无路可走'),
    ('ko', '第 {0}/{1} 回合 · 预备'),
    ('ko', '周原'), ('ko', '白芨'), ('ko', '黎夜'), ('ko', '陶然'), ('ko', '陈风'),
    ('ko', '韦岚'), ('ko', '海玥'), ('ko', '石敢'), ('ko', '温言'),
}
SCRIPT_ALLOW = {
    ('ru', '已到 21 点，别再加'), ('ru', '17 点以上，再要容易爆'), ('ru', '庄家明牌弱，等他爆'),
    ('ru', '点数还低，要牌不会爆'), ('ru', '庄家明牌强，必须搏一张'),
    ('ru', '压线停车'), ('ru', '潮汐四连'),
    ('ru', '周原'), ('ru', '陶然'), ('ru', '陈风'), ('ru', '韦岚'), ('ru', '海玥'), ('ru', '石敢'), ('ru', '温言'),
    ('ar', 'N 皇后'), ('ar', '挡住你的活三或冲四'), ('ar', '扩张要冲'), ('ar', '连成五子'), ('ar', '做成活三'),
    ('ar', '周原'), ('ar', '陶然'), ('ar', '陈风'), ('ar', '韦岚'), ('ar', '海玥'), ('ar', '石敢'), ('ar', '温言'),
    ('hi', '挡住你的路'), ('hi', '缩短连接'), ('hi', '四性棋'),
    ('ko', '🎉 通关！'),
    ('ja', '轮流掷一颗骰子，比赛谁先攒够 100 分。掷出 2–6 累加到本回合得分，可继续掷或随时「收手」把本回合分永久加进总分；掷出 1 则本回合分清零，轮到对方。'),
    ('ja', '下一局'), ('ja', '收手'), ('ja', '要牌，还是停牌？'), ('ja', '爆牌，输了这局'),
    ('ja', 'Blackjack！1.5 倍'), ('ja', '庄家爆牌，你赢'), ('ja', '点数更大，你赢'), ('ja', '庄家更大，你输'),
    ('ja', '平局，退回下注'), ('ja', '本局收手，筹码'), ('ja', '庄家 17 点停；起手 21 点按 1.5 倍赔'),
}


def violation_b(plain, lang):
    """返回 True 表示缺少该语种本土文字（疑似整段回显英文/串语种）。"""
    return len(plain) >= 6 and len(LETTER.findall(plain)) >= 4 and not SCRIPT_LANGS[lang].search(plain)


def validate(rows, han_allow=None, script_allow=None):
    han_allow = HAN_ALLOW if han_allow is None else set(han_allow)
    script_allow = SCRIPT_ALLOW if script_allow is None else set(script_allow)
    probs = []
    used_h = set()
    used_s = set()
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
            plain = re.sub(r'\{\d+\}', '', v.strip())
            if violation_b(plain, lg):
                pair = (lg, key)
                if pair in script_allow:
                    used_s.add(pair)
                else:
                    probs.append('缺少本土文字 [%s] key=%s => %s' % (lg, key[:28], v[:46]))
    for pair in sorted(han_allow - used_h):
        probs.append('过期 HAN 豁免（已不再违规，请从 HAN_ALLOW 移除）: [%s] %s' % (pair[0], pair[1][:30]))
    for pair in sorted(script_allow - used_s):
        probs.append('过期 SCRIPT 豁免（已不再违规，请从 SCRIPT_ALLOW 移除）: [%s] %s' % (pair[0], pair[1][:30]))
    stats = {
        'rows': len(rows), 'han_checked': han_checked, 'script_checked': script_checked,
        'han_legacy': len(used_h), 'script_legacy': len(used_s),
        'han_allow': len(han_allow), 'script_allow': len(script_allow),
    }
    return probs, stats


def selftest():
    clean = ('key-clean', {'en': 'Play now', 'ru': 'Играть сейчас', 'ar': 'العب الآن', 'hi': 'अभी खेलें',
                           'ko': '지금 플레이', 'ja': '今すぐプレイ', 'zh-Hant': '現在就玩', 'es': 'Juega ahora',
                           'de': 'Jetzt spielen', 'fr': 'Jouer maintenant'})
    cases = 0
    p, st = validate([clean], set(), set())
    if p or st['rows'] != 1 or st['han_checked'] != 8 or st['script_checked'] != 5:
        print('I18NLANG SELFTEST FAIL baseline', p[:3], st)
        return 1
    cases += 1

    def one(rows, allow_h=None, allow_s=None):
        return validate(rows, set() if allow_h is None else allow_h, set() if allow_s is None else allow_s)[0]

    # A 类：中文/假名残留
    if not one([('k1', {'ko': '3개 미만或 이동 불가로'})]): print('I18NLANG SELFTEST FAIL ko 或 未检出'); return 1
    cases += 1
    if not one([('k2', {'es': 'Tú 黑 · capturas {0} pares'})]): print('I18NLANG SELFTEST FAIL es 黑 未检出'); return 1
    cases += 1
    if one([('k3', {'ja': '今すぐプレイ', 'zh-Hant': '現在就玩'})]): print('I18NLANG SELFTEST FAIL ja/zh-Hant 误报'); return 1
    cases += 1
    # B 类：本土文字缺失
    if not one([('k4', {'ru': 'Already 21 — stand'})]): print('I18NLANG SELFTEST FAIL ru 英文 未检出'); return 1
    cases += 1
    if not one([('k5', {'ar': 'blocks your open three or four'})]): print('I18NLANG SELFTEST FAIL ar 英文 未检出'); return 1
    cases += 1
    if not one([('k6', {'hi': 'blocks your path'})]): print('I18NLANG SELFTEST FAIL hi 英文 未检出'); return 1
    cases += 1
    if not one([('k7', {'ko': '🎉 Clear!'})]): print('I18NLANG SELFTEST FAIL ko 英文 未检出'); return 1
    cases += 1
    if not one([('k8', {'ja': 'Hit or stand?'})]): print('I18NLANG SELFTEST FAIL ja 英文 未检出'); return 1
    cases += 1
    if one([('k9', {'ru': 'OK', 'ar': 'N/A', 'ko': '2048'})]): print('I18NLANG SELFTEST FAIL 短词/数字误报'); return 1
    cases += 1
    # 豁免：命中不报，并计 legacy；未命中→过期豁免
    p2, st2 = validate([('legacy-key-ko', {'ko': '周原'}), ('legacy-key-ru', {'ru': 'Already 21 — stand'})], han_allow={('ko', 'legacy-key-ko')}, script_allow={('ru', 'legacy-key-ru')})
    if p2 or st2['han_legacy'] != 1 or st2['script_legacy'] != 1:
        print('I18NLANG SELFTEST FAIL 豁免通过/计数', p2, st2)
        return 1
    cases += 1
    p3 = one([('fixed-key', {'ko': '지금 플레이'})], allow_h={('ko', 'fixed-key')}, allow_s=set())
    if not any('过期 HAN 豁免' in x for x in p3):
        print('I18NLANG SELFTEST FAIL 过期 HAN 豁免未报', p3)
        return 1
    cases += 1
    p4 = one([('fixed2', {'ru': 'Уже 21 — стоп'})], allow_h=set(), allow_s={('ru', 'fixed2')})
    if not any('过期 SCRIPT 豁免' in x for x in p4):
        print('I18NLANG SELFTEST FAIL 过期 SCRIPT 豁免未报', p4)
        return 1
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
        print('I18NLANG FAIL violations=%d rows=%d hanChecked=%d scriptChecked=%d hanLegacy=%d scriptLegacy=%d staleAllow=?' % (
            len(probs), st['rows'], st['han_checked'], st['script_checked'], st['han_legacy'], st['script_legacy']))
        for x in probs[:25]:
            print('  - ' + x)
        return 1
    print('I18NLANG PASS rows=%d hanChecked=%d hanLegacy=%d scriptChecked=%d scriptLegacy=%d violations=0 staleAllow=0' % (
        st['rows'], st['han_checked'], st['han_legacy'], st['script_checked'], st['script_legacy']))
    return 0


if __name__ == '__main__':
    sys.exit(main())
