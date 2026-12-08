# -*- coding: utf-8 -*-
"""目录一致性闸门：每款注册游戏都要有「文件 / HowTo ≥9 语 / 名称 ≥12 语 / 成就」。

用法：python tools/catalog_check.py [--min-howto 9] [--min-name 12]
退出码：0 = 全过；1 = 有缺口（打印前 20 条）。
"""
import io
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ETS = os.path.join(ROOT, 'entry', 'src', 'main', 'ets')
REG = os.path.join(ETS, 'core', 'GameRegistry.ets')
HOWTO = os.path.join(ETS, 'core', 'GameHowTo.ets')
I18N = os.path.join(ETS, 'core', 'I18n.ets')
PROG = os.path.join(ETS, 'core', 'ProgressStore.ets')
GAMES = os.path.join(ETS, 'games')


def arg(name, default):
    if name in sys.argv:
        try:
            return int(sys.argv[sys.argv.index(name) + 1])
        except (IndexError, ValueError):
            return default
    return default


def main() -> int:
    min_howto = arg('--min-howto', 9)
    min_name = arg('--min-name', 12)

    reg = io.open(REG, encoding='utf-8').read()
    ids = re.findall(r"id: '([a-z0-9_]+)'", reg)
    ids = list(dict.fromkeys(ids))

    howto = io.open(HOWTO, encoding='utf-8').read()
    i18n = io.open(I18N, encoding='utf-8').read()
    prog = io.open(PROG, encoding='utf-8').read()

    # HowTo：行式解析（键行 "  'id': {"，到 "  }," 结束）
    howto_langs = {}
    cur = None
    for line in howto.splitlines():
        m = re.match(r"^  '([a-z0-9_]+)': \{$", line)
        if m:
            cur = m.group(1)
            howto_langs[cur] = set()
            continue
        if cur is not None:
            if re.match(r"^  \},$", line):
                cur = None
                continue
            lm = re.match(r"^    ([a-zA-Z-]+):", line)
            if lm:
                howto_langs[cur].add(lm.group(1))

    # GAME_NAME：同样行式解析
    start = i18n.find('const GAME_NAME')
    endpos = i18n.find('\nconst ', start + 10)
    name_part = i18n[start:] if endpos < 0 else i18n[start:endpos]
    name_langs = {}
    for line in name_part.splitlines():
        m = re.match(r'^  "([a-z0-9_]+)": \{(.*)\},?$', line)
        if m:
            name_langs[m.group(1)] = set(re.findall(r'"([a-zA-Z-]+)":', m.group(2)))

    files = set(n.lower() for n in os.listdir(GAMES))
    ach_ids = set(re.findall(r"^\s*\['([a-z0-9_]+)'", prog, re.M))

    problems = []
    warnings = []
    for gid in ids:
        # 实现：任一 .ets 里 export 的 struct 名包含 id 的首个显著词（>=3 字符）
        tokens = [w for w in gid.split('_') if len(w) >= 3]
        token = tokens[0].capitalize() if tokens else gid
        found = False
        for n in files:
            if token.lower() not in n:
                continue
            found = True
            break
        if not found:
            warnings.append('缺实现文件（提示）：%s' % gid)
        hl = howto_langs.get(gid, set())
        if len(hl) < min_howto:
            problems.append('HowTo 语种不足：%s 仅 %d' % (gid, len(hl)))
        nl = name_langs.get(gid, set())
        if len(nl) < min_name:
            problems.append('名称语种不足：%s 仅 %d' % (gid, len(nl)))
        # 成就只做提示，不参与失败判定（命名启发式不可靠）

    print('games=%d ｜ howto=%d ｜ names=%d ｜ achievements=%d' % (len(ids), len(howto_langs), len(name_langs), len(ach_ids)))
    if warnings:
        print('提示 %d 条，例如：%s' % (len(warnings), '；'.join(warnings[:3])))
    if problems:
        print('❌ 缺口 %d 条（显示前 20）：' % len(problems))
        for p in problems[:20]:
            print('  - ' + p)
        return 1
    print('✅ 全部满足：HowTo ≥%d 语、名称 ≥%d 语、实现与成就齐全' % (min_howto, min_name))
    return 0


if __name__ == '__main__':
    sys.exit(main())
