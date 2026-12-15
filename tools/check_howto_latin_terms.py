#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""扫描 HowTo 俄/阿/日/韩里连续 4+ 拉丁字母的 token（疑似未翻译英文）。

★ 为什么要有白名单：这 4 种语言里出现拉丁字母**不一定是漏译**——有的就是
  游戏专名、键盘键名、算法名或题目自带的示例词。2026-12-15 全量抽出 9 个
  token，逐个看过原文后确认都属于正当借用，登记进 ALLOW；之后再出现新的
  拉丁 token（比如整句英文没翻）就会红，要求要么翻译、要么写清理由加白名单。

白名单（9 个，小写比较）：
  aeiou        —— 元音字母表（vowel_reconstruct 规则本身）
  goal         —— 涂鸦跳台终点旗上的 GOAL 字样（画面原文）
  brunch       —— portmanteau_split 的示例混成词
  emoji        —— 纸牌花色/记忆卡用 emoji 表示（通用词）
  tihs         —— typoglycemia_decoder 的示例乱序词
  enter        —— 键名 Enter（category_fluency 提交键）
  minimax      —— 井字棋 AI 的算法名
  spoonerism   —— spoonerism_solver 的术语名（首音互换）
  anagram      —— conundrum_anagram 的术语名（异序词）

用法：
  python3 tools/check_howto_latin_terms.py              # 有白名单外 token 退出 1
  python3 tools/check_howto_latin_terms.py --self-test  # 反证尺子
退出码：0 = 全在白名单 ｜ 1 = 有白名单外 token ｜ 2 = 自检失败/文件缺失
"""
import io
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PATH = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameHowTo.ets')
LANGS = ['ru', 'ar', 'ja', 'ko']
ALLOW = {
    'aeiou', 'goal', 'brunch', 'emoji', 'tihs',
    'enter', 'minimax', 'spoonerism', 'anagram',
}

ENTRY_RE = re.compile(r"'([A-Za-z0-9_]+)'\s*:\s*\{", re.S)
STR_RE = re.compile(r"'((?:[^'\\]|\\.)*)'")
LAT = re.compile(r'[A-Za-z]{4,}')


def audit(text):
    """返回 (entries, allowed_hits, unknown)；unknown = [(lang, gid, token)]"""
    idx = text.find('export const HOW_TO')
    body = text[idx:] if idx >= 0 else text
    allowed = 0
    unknown = []
    entries = 0
    for m in ENTRY_RE.finditer(body):
        gid = m.group(1)
        s = m.start()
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
        entries += 1
        block = body[b:end]
        for l in LANGS:
            mm = re.search(r'\n\s*' + l + r':\s*\[', block)
            if not mm:
                continue
            st = mm.end() - 1
            en = block.find(']', st)
            for s2 in STR_RE.findall(block[st:en]):
                for tok in LAT.findall(s2):
                    if tok.lower() in ALLOW:
                        allowed += 1
                    else:
                        unknown.append((l, gid, tok))
    return entries, allowed, unknown


def self_test():
    cases = [
        ("ru: [\n      'Привет GOAL',\n    ],", 0),
        ("ru: [\n      'Привет world',\n    ],", 1),
        ("ja: [\n      'これは minimax です',\n    ],", 0),
        ("ar: [\n      'مرحبا hello',\n    ],", 1),
        ("ru: [\n      'Привет',\n    ],", 0),
    ]
    bad = []
    for body, want in cases:
        tw = "export const HOW_TO = {\n  'g': {\n    zh: [\n      'x',\n    ],\n    " + body + "\n  },\n}\n"
        _, _, unknown = audit(tw)
        if len(unknown) != want:
            bad.append('want %d got %d %r :: %r' % (want, len(unknown), unknown, body[:30]))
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
    entries, allowed, unknown = audit(io.open(PATH, encoding='utf-8').read())
    print('LATIN terms: entries=%d allowed=%d unknown=%d' % (entries, allowed, len(unknown)))
    for l, gid, tok in unknown:
        print('  %s  %s  |  %s' % (l, gid, tok))
    if unknown:
        return 1
    print('OK 俄/阿/日/韩里抽到的拉丁 token 全在白名单（9 个）')
    return 0


if __name__ == '__main__':
    sys.exit(main())
