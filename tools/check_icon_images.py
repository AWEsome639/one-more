#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""顶栏图标去 emoji 门禁（用户要求：每个 emoji 图标都换成豆包生成图）。

判据：
  1. 游戏顶栏的收藏/帮助/重开必须是 Image 资源，不许再用 Text('☆'/'?'/'↻')；
  2. 对应资源文件必须存在（ui_star/ui_help/ui_restart）；
  3. 若有人把 Text 字形加回来，直接 FAIL。
"""
import io
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ETS = os.path.join(ROOT, 'entry', 'src', 'main', 'ets')
MEDIA = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media')
fails = []

host = io.open(os.path.join(ETS, 'pages', 'GameHost.ets'), encoding='utf-8').read()
for res, label in (('ui_star', '收藏'), ('ui_help', '帮助'), ('ui_restart', '重开')):
    if ('app.media.%s' % res) not in host:
        fails.append('GameHost 未引用 %s（%s 图标）' % (res, label))
    if not os.path.exists(os.path.join(MEDIA, res + '.png')):
        fails.append('缺资源 %s.png' % res)

games = io.open(os.path.join(ETS, 'components', 'GamesTab.ets'), encoding='utf-8').read()
for res, label in (('ui_search', '搜索'), ('ui_moon', '深色'), ('ui_sun', '浅色'),
                   ('ui_gamepad', '全部筛选'), ('ui_star', '收藏筛选'), ('ui_clock', '玩过筛选')):
    if ('app.media.%s' % res) not in games:
        fails.append('GamesTab 未引用 %s（%s 图标）' % (res, label))
    if not os.path.exists(os.path.join(MEDIA, res + '.png')):
        fails.append('缺资源 %s.png' % res)
for glyph in ("Text('⌕')", "Text(this.dark ? '🌙' : '☀️')"):
    if glyph in games:
        fails.append('首页又用回了字形：%s' % glyph)

stats = io.open(os.path.join(ETS, 'components', 'StatsTab.ets'), encoding='utf-8').read()
for res, label in (('ui_flame', '连胜'), ('ui_calendar', '今日'), ('ui_target', '开局'),
                   ('ui_trophy', '通关'), ('ui_star', '收藏')):
    if ('app.media.%s' % res) not in stats:
        fails.append('StatsTab 未引用 %s（%s 图标）' % (res, label))
    if not os.path.exists(os.path.join(MEDIA, res + '.png')):
        fails.append('缺资源 %s.png' % res)

if 'achArt(' not in stats:
    fails.append('StatsTab 成就卡未用 achArt 位图')
if 'app.media.ui_lock' not in stats:
    fails.append('StatsTab 未引用 ui_lock（锁图标）')
if not os.path.exists(os.path.join(MEDIA, 'ui_lock.png')):
    fails.append('缺资源 ui_lock.png')

for glyph in ("? a[1] : '🔒'", "Text(TG('🏅 成就'))"):
    if glyph in stats:
        fails.append('成就墙又用回了字形：%s' % glyph)

banned = ["Text(this.fav ? '⭐' : '☆')", "Text('?')", "Text('↻')"]
for b in banned:
    if b in host:
        fails.append('顶栏又用回了字形：%s' % b)

print('ICONIMG ' + ('PASS' if not fails else 'FAIL'))
for f in fails:
    print('  ✗ ' + f)
sys.exit(0 if not fails else 1)
