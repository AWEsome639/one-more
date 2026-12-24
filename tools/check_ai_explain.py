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
    # RC600：玩家提示升级为真实分支/数值可解释（旧whyC4仅AI落子标签，不再作为达标证据）。
    ('GConnectFour.ets', 'whyC4Advice', 'C4ADVICETEST'),
    # RC601：纵衡棋提示改报真实双方合法落点数与静态评估前后，纠正总分升降→挤空间因果误归因。
    ('GDomineering.ets', 'whyDomiHint', 'DOMIHINTTEST'),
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
    # RC603：玩家提示升级为真实候选得分/送礼算式（旧whyDots短标签保留给AI状态文案，不再作为讲解达标证据）。
    ('GDotsBoxes.ets', 'whyDotsHint', 'DOTSHINTTEST'),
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
    # RC602：四款既有whyText讲解已实际调用且各有WHYTEST自测，补录既有门禁防回归；不改包。
    ('GAmazons.ets', 'whyText', 'AMZWHYTEST'),
    ('GBreakthrough.ets', 'whyText', 'BTWHYTEST'),
    ('GKonane.ets', 'whyText', 'KONWHYTEST'),
    ('GTafl.ets', 'whyText', 'TAFLWHYTEST'),
    # RC703：数独提示分层给出裸单/行/列/宫隐性唯一的具体理由，兜底猜测明确承认靠猜；固定盘面WHYTEST。
    ('GSudoku.ets', 'whySudoku', 'SUDOKUWHYTEST'),
    # RC707：终极井字棋提示与AI共用一步半战术评估；说明真实来自赢盘/防立即失盘/占中，纯固定盘面WHYTEST。
    ('GUltimateTTT.ets', 'whyUltimate', 'UTTTWHYTEST'),
    # RC712：记忆翻牌提示只用公开观察记忆 aiKnown，不再读背面真值；已知配对/未见探索理由与固定盘面MEMORYWHYTEST。
    ('GMemory.ets', 'whyMemory', 'MEMORYWHYTEST'),
]

# RC598：已有内联数值/胜负理由的离线建议，不强行改写其实现为 whyX/runWhyTest；
# 以只读源码回归断言锁定“算法分支 + 玩家可见解释 + 原生建议日志”三者同时存在。
# 这是附加护栏，不替代上方 NEED 的讲解函数/可复算自测要求。
ADVISORY_INLINE = [
    ('GBulls.ets', '提示：候选还有', [
        'const res: string[] = this.pickHint(diff);',
        'this.msg = TG(\'提示：候选还有\') + \' \' + String(this.cands.length)',
        'TG(\' 个。建议猜\') + \' \' + g',
        'TG(\'；最坏反馈也只会留下\') + \' \' + String(w)',
        "console.info('BULLS_HINT diff=' + String(diff) + ' candidates=' + String(this.cands.length) + ' guess=' + g + ' worst=' + String(w));",
    ]),
    ('GChomp.ets', '建议：', [
        'const wm: number[] = this.winningMove(this.len);',
        'const nx: number[] = this.take(this.len, wm[0], wm[1]);',
        "TG('这一手把对手逼到只能吃毒方块') : TG('这一手能保证获胜')",
        "TG('局面已是必败，选哪块都一样，别急着吃毒方块')",
        'const mv: number[][] = this.safeMoves(this.len);',
    ]),
    ('GGoFish.ets', '建议：问有没有', [
        'const cands: number[] = this.ranksInHand(this.handP);',
        'const c: number = this.countRank(this.handP, cands[i]);',
        'if (c > bc) { bc = c; best = cands[i]; }',
        "this.msg = TG('建议：问有没有') + ' ' + this.rankName(best) + TG('（你手里有') + ' ' + String(bc) + ' ' + TG('张）');",
    ]),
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
    adv_ok = 0
    adv_bad = []
    for name, prefix, tokens in ADVISORY_INLINE:
        path = os.path.join(GAMES, name)
        if not os.path.exists(path):
            adv_bad.append('%s 缺文件' % name)
            continue
        text = io.open(path, encoding='utf-8', errors='ignore').read()
        missing = []
        if prefix not in text:
            missing.append('缺可见解释前缀 ' + prefix)
        for token in tokens:
            if token not in text:
                missing.append('缺算法/显示/日志证据 ' + token[:55])
        if missing:
            adv_bad.append('%s：%s' % (name, '、'.join(missing)))
        else:
            adv_ok += 1
    print('ADVISORY_INLINE %d/%d 款内联建议理由（算法+显示+日志护栏）' % (adv_ok, len(ADVISORY_INLINE)))
    if adv_bad:
        for b in adv_bad:
            print('  ✗ ' + b)
        bad.extend(adv_bad)
    if bad:
        for b in bad:
            print('  ✗ ' + b)
        return 1
    print('✅ 讲解覆盖满足（讲解函数 + 自测标签）')
    return 0


if __name__ == '__main__':
    sys.exit(main())
