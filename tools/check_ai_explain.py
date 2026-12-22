#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""闸门：棋类 AI 必须能「解释为什么这一步」。

判据（缺一即失败）：
  · 源码里有 why 讲解函数（whyMove / whyXq / whyShogi / whyJunqi）；
  · 源码里有可复算自测日志（*WHYTEST）；
  · 自测在 aboutToAppear 里被调用。

当前覆盖：chess / xiangqi / shogi / junqi / junqi4 / blackjack；新增时把 (文件, 讲解函数名, 自测标签) 加进 NEED。
"""
import io
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GAMES = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games')

NEED = [
    ('GChess.ets', 'whyMove', 'CHESSWHYTEST'),
    ('GXiangqi.ets', 'whyXq', 'XQWHYTEST'),
    ('GShogi.ets', 'whyShogi', 'SHOGIWHYTEST'),
    ('GJunqi.ets', 'whyJunqi', 'JQWHYTEST'),
    ('GJunqi4.ets', 'whyJunqi4', 'J4WHYTEST'),
    ('GBlackjack.ets', 'whyBj', 'BJWHYTEST'),
    ('GVideoPoker.ets', 'whyVp', 'VPWHYTEST'),
    ('GGomoku.ets', 'whyGomoku', 'GOMOKUWHYTEST'),
    ('GReversi.ets', 'whyReversi', 'REVERSIWHYTEST'),
    ('GConnectFour.ets', 'whyC4', 'C4WHYTEST'),
    ('GDraughts.ets', 'whyDraughts', 'DRAUGHTWHYTEST'),
    ('GGo9.ets', 'whyGo9', 'GO9WHYTEST'),
    ('GHex.ets', 'whyHex', 'HEXWHYTEST'),
    ('GSantorini.ets', 'whySantorini', 'SANTORINIWHYTEST'),
    ('GOware.ets', 'whyOware', 'OWAREWHYTEST'),
    ('GNineHoles.ets', 'whyNineHoles', 'NINEWHYTEST'),
    ('GAlquerque.ets', 'whyAlquerque', 'ALQUERQUEWHYTEST'),
    ('GJungle.ets', 'whyJungle', 'JUNGLEWHYTEST'),
    ('GYGame.ets', 'whyY', 'YWHYTEST'),
    ('GYavalath.ets', 'whyYavalath', 'YAVALATHWHYTEST'),
    ('GOrderChaos.ets', 'whyOrderChaos', 'ORDERCHAOSWHYTEST'),
    ('GMorris.ets', 'whyMorris', 'MORRISWHYTEST'),
    ('GQuoridor.ets', 'whyQuoridor', 'QUORIDORWHYTEST'),
    ('GQuarto.ets', 'whyQuarto', 'QUARTOWHYTEST'),
    ('GPentago.ets', 'whyPentago', 'PENTAGOWHYTEST'),
    ('GDotsBoxes.ets', 'whyDots', 'DOTSWWHYTEST'),
    ('GSim.ets', 'whySim', 'SIMWHYTEST'),
    ('GBanqi.ets', 'whyBanqi', 'BANQIWHYTEST'),
    ('GTripod.ets', 'whyTripod', 'TRIPODWHYTEST'),
    ('GHaul.ets', 'whyHaul', 'HAULWHYTEST'),
    ('GMuster.ets', 'whyMuster', 'MUSTERWHYTEST'),
    ('GTidalFour.ets', 'whyTidal', 'TIDALWHYTEST'),
    ('GCheckers.ets', 'whyCheckers', 'CHECKERSWHYTEST'),
    ('GChineseCheckers.ets', 'whyCC', 'CCWHYTEST'),
    ('GLudo.ets', 'whyLudo', 'LUDOWHYTEST'),
    ('GBackgammon.ets', 'whyBackgammon', 'BGWHYTEST'),
    ('GBattleship.ets', 'whyBattleship', 'BSWHYTEST'),
    ('GDominoes.ets', 'whyDominoes', 'DOMINOESWHYTEST'),
    ('GNim.ets', 'whyNim', 'NIMWHYTEST'),
    ('GTicTacToe.ets', 'whyTicTacToe', 'TICTACTOEWHYTEST'),
    ('GMancala.ets', 'whyMancala', 'MANCALAWHYTEST'),
    ('GThreeKingdoms.ets', 'whyThree', 'TKHWHYTEST'),
    ('GBejeweled.ets', 'whyBejeweled', 'BEJEWELEDWHYTEST'),
    ('GMinesweeper.ets', 'whyMinesweeper', 'MINEWHYTEST'),
    ('GMastermind.ets', 'whyMastermind', 'MASTERMINDWHYTEST'),
    # RC594：单人2048的离线可解释提示（原方向循环+真实启发式/模型裁决指标，固定夹具自测；不改推荐原则）
    ('G2048.ets', 'why2048', 'WHY2048TEST'),
    # RC595：竞拍牌Goofspiel离线出价建议公开真实比例估算中间量、取整与平距规则（不改建议）。
    ('GGoofspiel.ets', 'whyGoof', 'GOOFWHYTEST'),
    # RC596：Farkle固定门槛建议附精确爆点概率风险参考，纯表与分支自测。
    ('GFarkle.ets', 'whyFarkle', 'FARKLEWHYTEST'),
    # RC597：CrazyEights建议解释最多非8花色张数、保留/指定花色与万能8策略。
    ('GCrazyEights.ets', 'whyEights', 'EIGHTSWHYTEST'),
]


def main() -> int:
    ok = 0
    bad = []
    for name, fn, tag in NEED:
        path = os.path.join(GAMES, name)
        if not os.path.exists(path):
            bad.append('%s 缺文件' % name)
            continue
        text = io.open(path, encoding='utf-8', errors='ignore').read()
        missing = []
        if fn not in text:
            missing.append('缺讲解函数 ' + fn)
        if tag not in text:
            missing.append('缺自测标签 ' + tag)
        if 'runWhyTest' not in text:
            missing.append('缺 runWhyTest 调用')
        # ★ 2026-12-11：只定义+测试还不够，必须真的被调用（防「死代码讲解」）
        if ('this.%s(' % fn) not in text:
            missing.append('讲解函数未被调用（死代码）')
        if missing:
            bad.append('%s：%s' % (name, '、'.join(missing)))
        else:
            ok += 1
    print('AICHECK %d/%d 款有可复算讲解/建议' % (ok, len(NEED)))
    if bad:
        for b in bad:
            print('  ✗ ' + b)
        return 1
    print('✅ 讲解覆盖满足（讲解函数 + 自测标签）')
    return 0


if __name__ == '__main__':
    sys.exit(main())
