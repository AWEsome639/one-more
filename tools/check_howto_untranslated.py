#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""规则页译文是否真的译了（不再把日文汉字误判成「没翻」）。

★ 旧判据的坑：对 9 种语言一律「含 CJK 汉字就算没翻」——日文 1193 条里有
  1191 条含汉字（汉字本身就是日文书写系统），旧报告 1191 条假阳性，脚本
  又恒退出 0，所以既没人看它、也不能接门禁。现在按语言分开判：

  - fr / de / es / it / pt / ru / ar：出现 CJK 汉字 → 没翻（真信号）；
  - ja：不含平假名/片假名 → 没翻（真日文必然有假名，纯汉字串就是漏译的
    中文原文；1193 条实测 0 条无假名）；
  - ko：谚文里夹汉字只在两处是有意的牌面/术语（麻将牌 萬/筒、三国棋「三方」），
    登记在 HANJA_ALLOW 里，其余位置出现汉字 → 没翻；
  - 任何语言与 zh 原文逐字相同 → 没翻（旧脚本的 same 统计保留）。

用法：
  python3 tools/check_howto_untranslated.py              # 有漏译退出 1
  python3 tools/check_howto_untranslated.py --self-test  # 反证尺子
退出码：0 = 无漏译 ｜ 1 = 有漏译 ｜ 2 = 自检失败/文件缺失
"""
import io
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PATH = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameHowTo.ets')
LANGS = ['fr', 'de', 'es', 'it', 'pt', 'ru', 'ja', 'ko', 'ar']
ENTRY_RE = re.compile(r"'([A-Za-z0-9_]+)'\s*:\s*\{", re.S)
STR_RE = re.compile(r"'((?:[^'\\]|\\.)*)'")
ZH_RE = re.compile(r'[\u4e00-\u9fff]')
KANA_RE = re.compile(r'[\u3040-\u30ff]')

# 韩文译文里有意的汉字（游戏 id, 片段）：牌面与棋种名，不是漏翻的中文
HANJA_ALLOW = {
    ('mahjong_solitaire', '萬'),
    ('mahjong_solitaire', '筒'),
    ('three_kingdoms', '三方'),
}


def verdict(lang, gid, s, zh_same):
    """返回违反的原因列表；空列表 = 合规。"""
    out = []
    if zh_same:
        out.append('same-as-zh')
    if lang == 'ja':
        if not KANA_RE.search(s):
            out.append('no-kana')
    elif lang == 'ko':
        rem = s
        for g, tok in HANJA_ALLOW:
            if g == gid:
                rem = rem.replace(tok, '')
        if ZH_RE.search(rem):
            out.append('hanja')
    else:
        if ZH_RE.search(s):
            out.append('cjk')
    return out


def audit(text):
    idx = text.find('export const HOW_TO')
    body = text[idx:] if idx >= 0 else text
    starts = [(m.group(1), m.start()) for m in ENTRY_RE.finditer(body)]
    stats = {l: {'n': 0, 'same': 0, 'bad': 0} for l in LANGS}
    examples = {l: [] for l in LANGS}
    entries = 0
    for gid, s in starts:
        b = body.find('{', s)
        depth = 0
        end = -1
        for j in range(b, len(body)):
            if body[j] == '{':
                depth += 1
            elif body[j] == '}':
                depth -= 1
                if depth == 0:
                    end = j
                    break
        if end < 0:
            continue
        block = body[b:end]

        def arr(lang):
            m = re.search(r'\n\s*' + lang + r':\s*\[', block)
            if not m:
                return []
            st = m.end() - 1
            en = block.find(']', st)
            return STR_RE.findall(block[st:en])

        zh = arr('zh')
        if not zh:
            continue
        entries += 1
        for l in LANGS:
            a = arr(l)
            stats[l]['n'] += len(a)
            for i, s2 in enumerate(a):
                same = (i < len(zh) and s2 == zh[i])
                if same:
                    stats[l]['same'] += 1
                why = verdict(l, gid, s2, same)
                if why:
                    stats[l]['bad'] += 1
                    if len(examples[l]) < 3:
                        examples[l].append((gid, why[0], s2[:48]))
    total_bad = sum(v['bad'] for v in stats.values())
    return entries, stats, examples, total_bad


def self_test():
    cases = [
        ('ja', 'g', '宝石を1つタップします', False, True),
        ('ja', 'g', '宝石', False, False),
        ('ko', 'mahjong_solitaire', '패(萬/筒 각각 1~4)', False, True),
        ('ko', 'x', '패(萬 각각 1~4)', False, False),
        ('ko', 'three_kingdoms', '三方 각각 아홉 개의 말', False, True),
        ('fr', 'g', 'Touchez une gemme', False, True),
        ('fr', 'g', '点击宝石', False, False),
        ('fr', 'g', '点击宝石', True, False),
        ('ru', 'g', 'Нажми на камень', False, True),
    ]
    bad = []
    for lang, gid, s, same, want_clean in cases:
        why = verdict(lang, gid, s, same)
        if (not why) != want_clean:
            bad.append('want clean=%s got %r :: %s %r' % (want_clean, why, lang, s[:30]))
    for b in bad:
        print('     ⚠️ ' + b)
    return (not bad), len(cases)


def main():
    if '--self-test' in sys.argv:
        ok, n = self_test()
        print('  %s（%d 条反证）' % ('✅ 通过' if ok else '❌ 失败', n))
        return 0 if ok else 2
    if not os.path.exists(PATH):
        print('  🔴 缺文件：%s' % PATH)
        return 2
    entries, stats, examples, total_bad = audit(io.open(PATH, encoding='utf-8').read())
    print('entries', entries)
    for l in LANGS:
        print(l, stats[l], 'examples', examples[l])
    if total_bad:
        print('FAIL 漏译/未译 %d 条' % total_bad)
        return 1
    print('OK 9 语均无漏译（ja 按假名判、ko 汉字白名单 3 处、其余按 CJK 汉字判）')
    return 0


if __name__ == '__main__':
    sys.exit(main())
