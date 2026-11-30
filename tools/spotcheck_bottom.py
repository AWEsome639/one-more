#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""发布前抽样：自动打开指定游戏、dump 一次、报最底部控件（配合 scan_bottom 的判定）。

依赖：已启动的模拟器/真机（默认 127.0.0.1:5555，分辨率 2560×1600 横屏）、
已安装当前 HAP、应用处于引导页之后的首页（隐私/欢迎已过）。

用法：
  python tools/spotcheck_bottom.py
  python tools/spotcheck_bottom.py --games "舒尔特,面积周长,猜词游戏,向量对齐,西蒙说,数楼"
  python tools/spotcheck_bottom.py --threshold 1580 --out spotcheck.tsv

判定：任何一款 y2 ≥ threshold（默认 1590）⇒ 打印 !! 并以退出码 1 结束。
"""
import argparse
import json
import os
import re
import subprocess
import sys
import time

TOOLCHAIN = r'C:\Program Files\Huawei\DevEco Studio\sdk\default\openharmony\toolchains\hdc.exe'
DEFAULT_GAMES = ['舒尔特', '面积周长', '猜词游戏', '向量对齐', '西蒙说', '数楼']

# 2560×1600 横屏首页的固定可点坐标（搜索图标 / 输入框 / 清除按钮）
SEARCH_ICON = (2284, 264)
SEARCH_INPUT = (1332, 435)
SEARCH_CLEAR = (2437, 435)
CARD_MIN_W = 300
BOUNDS = re.compile(r'\[(-?\d+),(-?\d+)\]\[(-?\d+),(-?\d+)\]')


def hdc_bin():
    if os.path.isfile(TOOLCHAIN):
        return TOOLCHAIN
    return 'hdc'


def sh(device, cmd, timeout=60):
    exe = [hdc_bin(), '-t', device]
    if cmd.startswith('file recv'):
        pass
    return subprocess.run(exe + ['shell', cmd], capture_output=True, text=True,
                          timeout=timeout, errors='replace')


def dump(device, local):
    sh(device, 'uitest dumpLayout -p /data/local/tmp/spot.json')
    subprocess.run([hdc_bin(), '-t', device, 'file', 'recv',
                    '/data/local/tmp/spot.json', local],
                   capture_output=True, text=True, timeout=60, errors='replace')


def click(device, x, y):
    sh(device, 'uitest uiInput click %d %d' % (x, y))
    time.sleep(0.4)


def input_text(device, x, y, text):
    click(device, x, y)
    sh(device, 'uitest uiInput inputText %d %d %s' % (x, y, text))


def dump_has_input(path):
    try:
        d = json.load(open(path, encoding='utf-8'))
    except Exception:
        return False
    found = [False]

    def walk(n):
        a = n.get('attributes', {}) or {}
        if a.get('type') in ('TextInput', 'Search'):
            found[0] = True
        for c in n.get('children', []) or []:
            walk(c)

    walk(d)
    return found[0]


def ensure_search(device, tmp):
    dump(device, tmp)
    if dump_has_input(tmp):
        return
    click(device, *SEARCH_ICON)
    time.sleep(1.0)


def find_card(path, name):
    d = json.load(open(path, encoding='utf-8'))
    best = None

    def walk(n):
        nonlocal best
        a = n.get('attributes', {}) or {}
        t = a.get('text', '') or ''
        b = a.get('bounds', '') or ''
        m = BOUNDS.match(b)
        if t and name in t and ',' in t and m:
            x1, y1, x2, y2 = map(int, m.groups())
            if x2 - x1 > CARD_MIN_W and y2 - y1 > 80:
                if best is None or y1 < best[1]:
                    best = ((x1 + x2) // 2, (y1 + y2) // 2)
        for c in n.get('children', []) or []:
            walk(c)

    walk(d)
    return best


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--device', default='127.0.0.1:5555')
    ap.add_argument('--games', default=','.join(DEFAULT_GAMES))
    ap.add_argument('--threshold', type=int, default=1590)
    ap.add_argument('--screen', type=int, default=1600)
    ap.add_argument('--out', default='')
    ap.add_argument('--tmp', default=os.path.join(os.environ.get('TEMP', '.'), 'spot_dump.json'))
    args = ap.parse_args()
    games = [g.strip() for g in args.games.split(',') if g.strip()]

    # 若应用不在前台，拉起
    subprocess.run([hdc_bin(), '-t', args.device, 'shell',
                    'aa start -b com.andrewoscar.onemore -a EntryAbility'],
                   capture_output=True, text=True, timeout=60, errors='replace')
    time.sleep(6)

    rows = []
    failed = []
    for g in games:
        ensure_search(args.device, args.tmp)
        input_text(args.device, *SEARCH_INPUT, g)
        time.sleep(1.8)
        dump(args.device, args.tmp)
        card = find_card(args.tmp, g)
        if not card:
            failed.append((g, 'search-no-card'))
            click(args.device, *SEARCH_CLEAR)
            time.sleep(0.8)
            continue
        click(args.device, *card)
        time.sleep(8)
        dump(args.device, args.tmp)
        try:
            d = json.load(open(args.tmp, encoding='utf-8'))
        except Exception as e:
            failed.append((g, 'dump-fail:%s' % e))
            continue
        out = []
        title = [None]

        def walk(n):
            a = n.get('attributes', {}) or {}
            t = a.get('text', '') or ''
            b = a.get('bounds', '') or ''
            m = BOUNDS.match(b)
            if t and m:
                x1, y1, x2, y2 = map(int, m.groups())
                if y1 > 300:
                    out.append((y2, t, b))
                sym = all(ch in '‹›?☆↻⌫⏎☀️🌙·—- ' for ch in t)
                if (title[0] is None and y1 < 400 and x1 < 900
                        and 2 <= len(t) <= 14 and not sym):
                    title[0] = t
            for c in n.get('children', []) or []:
                walk(c)

        walk(d)
        if out:
            out.sort(key=lambda r: r[0])
            y2, text, bounds = out[-1]
            rows.append((title[0] or g, y2, args.screen - y2, text[:40], bounds))
        else:
            failed.append((g, 'no-text'))
        # 返回搜索结果并清空
        sh(args.device, 'uitest uiInput keyEvent Back')
        time.sleep(2.5)
        click(args.device, *SEARCH_CLEAR)
        time.sleep(0.8)

    print('game\ty2\tmargin\ttext\tbounds')
    for title, y2, margin, text, bounds in sorted(rows, key=lambda r: -r[1]):
        flag = ' !!' if y2 >= args.threshold else ''
        print('%s\t%d\t%d\t%s\t%s%s' % (title, y2, margin, text, bounds, flag))
    for g, why in failed:
        print('SKIP\t-\t-\t%s\t%s' % (g, why))
    if args.out:
        with open(args.out, 'w', encoding='utf-8', newline='\n') as f:
            f.write('game\ty2\tmargin\ttext\tbounds\n')
            for title, y2, margin, text, bounds in sorted(rows, key=lambda r: -r[1]):
                f.write('%s\t%d\t%d\t%s\t%s\n' % (title, y2, margin, text, bounds))
        print('written', args.out)
    bad = [r for r in rows if r[1] >= args.threshold]
    if bad:
        print('FAIL: %d game(s) at/over threshold %d' % (len(bad), args.threshold))
        return 1
    print('OK: %d game(s) checked, none >= %d' % (len(rows), args.threshold))
    return 0


if __name__ == '__main__':
    sys.exit(main())
