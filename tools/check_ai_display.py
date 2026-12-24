#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""闸门：AI 讲解必须真的能显示出来。

背景：五子棋曾把讲解写进不存在的 `msg` 字段，编译期才报错；
或写进了字段但界面从不读它 ⇒ 玩家看不到。

判据（每个讲解游戏）：
  · 源码里出现 `'AI：'`（讲解前缀）；
  · 且满足其一：存在 `msg` 状态字段 / 存在 `aiWhy` 状态字段 / 有 `statusText` 方法。
"""
import io
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GAMES = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games')

NEED = [
    ('GChess.ets', 'msg', 'AI：'),
    ('GXiangqi.ets', 'msg', 'AI：'),
    ('GShogi.ets', 'msg', 'AI：'),
    ('GJunqi.ets', 'msg', 'AI：'),
    ('GJunqi4.ets', 'msg', 'AI：'),
    ('GBlackjack.ets', 'msg', '建议：'),
    ('GVideoPoker.ets', 'msg', '建议：'),
    ('GGomoku.ets', 'aiWhy', 'AI：'),
    ('GReversi.ets', 'msg', 'AI：'),
    # RC600：提示推荐与真实搜索理由写入原msg持久显示（AI：旧标签保留，但不充当新提示显示证据）。
    ('GConnectFour.ets', 'msg', '思路：'),
    # RC601：纵衡棋真实计数/评分理由在原msg持久显示。
    ('GDomineering.ets', 'msg', '建议下高亮这一手'),
    ('GDraughts.ets', 'msg', 'AI：'),
    ('GGo9.ets', 'msg', 'AI：'),
    ('GHex.ets', 'msg', 'AI：'),
    ('GSantorini.ets', 'msg', 'AI：'),
    ('GOware.ets', 'msg', 'AI：'),
    ('GNineHoles.ets', 'msg', 'AI：'),
    ('GAlquerque.ets', 'msg', 'AI：'),
    ('GJungle.ets', 'msg', 'AI：'),
    ('GYGame.ets', 'msg', 'AI：'),
    ('GYavalath.ets', 'msg', 'AI：'),
    ('GOrderChaos.ets', 'msg', 'AI：'),
    ('GMorris.ets', 'msg', 'AI：'),
    ('GQuoridor.ets', 'msg', 'AI：'),
    ('GQuarto.ets', 'msg', 'AI：'),
    ('GPentago.ets', 'msg', 'AI：'),
    # RC603：点格棋原msg显示推荐坐标+真实候选得分/送礼算式及局限（旧AI：短标签不再作为显示达标证据）。
    ('GDotsBoxes.ets', 'msg', '这一画能补到'),
    ('GSim.ets', 'msg', 'AI：'),
    ('GBanqi.ets', 'msg', 'AI：'),
    ('GTripod.ets', 'msg', 'AI：'),
    ('GHaul.ets', 'msg', 'AI：'),
    ('GMuster.ets', 'msg', 'AI：'),
    ('GTidalFour.ets', 'msg', 'AI：'),
    ('GCheckers.ets', 'msg', 'AI：'),
    ('GChineseCheckers.ets', 'msg', 'AI：'),
    ('GLudo.ets', 'msg', 'AI：'),
    ('GBackgammon.ets', 'msg', 'AI：'),
    ('GBattleship.ets', 'msg', 'AI：'),
    ('GDominoes.ets', 'msg', 'AI：'),
    ('GNim.ets', 'msg', 'AI：'),
    ('GTicTacToe.ets', 'msg', 'AI：'),
    ('GMancala.ets', 'msg', 'AI：'),
    ('GThreeKingdoms.ets', 'msg', 'AI：'),
    ('GMastermind.ets', 'msg', 'AI：'),
    # RC594：2048 离线提示用 hintText 同时显示原方向建议与真实评估理由。
    ('G2048.ets', 'hintText', '思路：'),
    # RC595：Goofspiel 的出价建议在原 msg 内显示“建议本轮出N”+真实比例公式/取近理由。
    ('GGoofspiel.ets', 'msg', '思路：'),
    # RC596：Farkle 在原 msg 显示原门槛建议+下一掷精确爆点风险参考。
    ('GFarkle.ets', 'msg', '风险参考：'),
    # RC597：CrazyEights 在原 msg 显示原走牌建议+真实最多花色张数理由。
    ('GCrazyEights.ets', 'msg', '思路：'),
    # RC598：三款既有内联数值/胜负理由纳入显示门禁，不改其原文案或逻辑。
    ('GBulls.ets', 'msg', '提示：候选还有'),
    ('GChomp.ets', 'msg', '建议：'),
    ('GGoFish.ets', 'msg', '建议：问有没有'),
    # RC602：四款既有whyText讲解已写入可见msg，补录显示门禁防回归；不改应用/译文/包。
    ('GAmazons.ets', 'msg', '建议：'),
    ('GBreakthrough.ets', 'msg', '建议：'),
    ('GKonane.ets', 'msg', '建议：'),
    ('GTafl.ets', 'msg', '建议：'),
    # RC703：数独自绘状态行显示 hintMsg；先选格也必须让理由优先，不能被“已选中”盖住。
    ('GSudoku.ets', 'hintMsg', '第 {0} 行第 {1} 列只能填 {2}'),
    # RC707：终极井字棋既有 msg 状态行显示由纯评估产生的建议与理由。
    ('GUltimateTTT.ets', 'msg', '建议：'),
]

FIELD = re.compile(r'@State\s+(?:private\s+)?(msg|aiWhy|status|hintText|hintMsg)\b')


def main() -> int:
    bad = []
    for item in NEED:
        name, field = item[0], item[1]
        prefix = item[2] if len(item) > 2 else 'AI：'
        path = os.path.join(GAMES, name)
        if not os.path.exists(path):
            bad.append('%s 不存在' % name)
            continue
        text = io.open(path, encoding='utf-8', errors='ignore').read()
        issues = []
        if prefix not in text:
            issues.append('没有 %s 前缀' % prefix)
        has_msg = FIELD.search(text) is not None
        if field == 'aiWhy':
            if 'aiWhy' not in text or 'statusText' not in text:
                issues.append('缺 aiWhy/statusText 显示路径')
        else:
            if not has_msg:
                issues.append('缺 msg 状态字段')
        if issues:
            bad.append('%s：%s' % (name, '、'.join(issues)))
    if bad:
        print('AIDISPLAY FAIL %d 款' % len(bad))
        for b in bad:
            print('  ✗ ' + b)
        return 1
    print('AIDISPLAY PASS（%d 款讲解都有显示路径）' % len(NEED))
    return 0


if __name__ == '__main__':
    sys.exit(main())
