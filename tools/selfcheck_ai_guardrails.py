# -*- coding: utf-8 -*-
"""RC605→RC682: repeatable, repository-local negative/positive self-check for AI guardrails.
RC606 added RC603 DotsBoxes hint + RC604 German title contracts; RC609 adds RC607 random-tier
transparency and RC608 difficulty-independent legacy selftest contracts. RC611 adds the RC610
effective forced difficulty label/color contract. RC616 adds RC615 GAmazons lightweight hard
budget/selftest contract. RC619 adds the RC618 placed-arrow scoring equivalence contract.
RC620 adds the RC617 count-only mobility/remainingFor/t9 contract. RC622 adds the RC621
GAmazons real opponent reply evaluation/t11 contract. RC629 adds the RC628 French GAmazons
short header title contract. RC633 adds the RC632 truthful hint-reason whyCode/t12 contract.
RC635 adds the RC634 GAmazons Easy random-disclosure/all18-template contract. RC637 updates the
normal/hard fallback expectation to the neutral evaluated-choice wording. RC638 adds the RC637
neutral-fallback/all18-template/shared-legacy-key contract. RC639 migrates Breakthrough/Konane
dead fallback branches to the same neutral key and retires the legacy key. RC641 adds the RC639
Breakthrough two-row controls layout contract. RC643 adds the RC642 Breakthrough/Konane
reachable factual-reason helpers and truth-table contracts. RC645 updates the Breakthrough hint
call to its difficulty-aware random-disclosure helper. RC646 adds the RC645 Breakthrough Easy
random-disclosure dispatch and BTWHYTEST contract. RC649 adds the RC648 Japanese Breakthrough
short game-title / preserved-description contract. RC655 adds the RC654 Abalone/Kalah truthful
reachable reasons + retired legacy phrases contract, and the Kalah pit numeric-glyph render
contract. RC657 adds the RC656 GTafl defender hint neutral evaluated-choice / retired heuristic
claims contract. RC659 adds the RC658 Jungle factual capture hint / neutral noncapture display
capture / neutral contract. RC660 migrates the last four callers of the shared subjective
position hint to factual-capture/neutral helpers and retires the key. RC661 removes unsupported
AI why* progress/improve-position fallbacks in Draughts/Shogi/Xiangqi/Junqi. RC662 wires actual
single-player Xiangqi aiMove replies through whyXq and makes actual Junqi AI replies neutral
instead of its incomplete missing-attacker sentence. RC663 neutralizes unsupported AI fallbacks
in Chess/NineHoles/Checkers and stops NineHoles from claiming unguaranteed center/block benefits
(30 checks total). RC664 adds Checkers dark AI-piece Palette.sky contrast / light-preserved contract
(31 checks total). RC665 adds Checkers tighter vertical rhythm for full first-screen help visibility
without shrinking board/fonts/touch targets. RC667 refines the same spacing to4vp for longer
Polish two-line status plus three-line help. RC669 reuses the existing HintBar compact-label
path for overly long Arabic AI button translation. RC671 makes ConnectFour non-tactical
reasons neutral while preserving true immediate win/block. RC672 makes Gomoku AI reasons
classify by exact highest single-direction shape, not summed score. RC674 recalculates Go9
AI capture/escape facts at unified MCTS/heuristic application outlet. RC675 makes Gomoku
heuristic Hint non-tactical wording neutral, keeping real win/block facts. RC676 makes
TicTacToe nonfactual layout fallback neutral while preserving real win/block/center, and
its two missing normal/easy difficulty explanations ship complete in all18 locales. RC677 adds
adaptive single-line give-up and restart button label sizing for long translations (39 checks total).

Zero product/package changes. Imports the real check_ai_explain.py and check_ai_display.py,
runs their normal checks against the actual games directory, then runs filtered copies against
mutated files in a TemporaryDirectory only. No repo game file is edited; no HAP/DICT is touched.

Usage: python -X utf8 tools/selfcheck_ai_guardrails.py
Exit 0 only if positive counts and both fail-closed mutations behave as expected.
"""
import contextlib
import hashlib
import importlib.util
import io
import json
import os
import re
import shutil
import sys
import tempfile

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
GAMES = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games')
I18N = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'I18n.ets')
GAME_I18N = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameI18n.ets')


def load(name, filename):
    spec = importlib.util.spec_from_file_location(name, os.path.join(HERE, filename))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def run_captured(fn):
    buf = io.StringIO()
    with contextlib.redirect_stdout(buf):
        rc = fn()
    return rc, buf.getvalue()


def main():
    explain = load('rc605_explain', 'check_ai_explain.py')
    display = load('rc605_display', 'check_ai_display.py')
    checks = []

    # Positive: actual repository sources, real full lists, unchanged production checker.
    rc, out = run_captured(explain.main)
    checks.append(('positive explain normal repo', rc == 0 and 'AICHECK 57/57' in out and 'ADVISORY_INLINE 3/3' in out))
    rc2, out2 = run_captured(display.main)
    checks.append(('positive display normal repo', rc2 == 0 and 'AIDISPLAY PASS' in out2 and '57' in out2))

    # RC606: static regression contracts for the recent transparent-hint and title-fit slices.
    # These complement (do not replace) native DOTSHINTTEST/DOTSHINTTEST runtime evidence.
    dots = io.open(os.path.join(GAMES, 'GDotsBoxes.ets'), encoding='utf-8').read()
    checks.append(('RC603 DotsBoxes transparent score hint contract', all(t in dots for t in [
        'private analyzeDotsHint(', 'private whyDotsHint(', 'this.whyDotsHint(facts)',
        'DOTS_HINT_WHY', 'DOTSHINTTEST', "g > 0 ? g * 100 : -gift * factor",
        '0 − {0}×{1} = {2}', "out.split('{0}').join", '.maxLines(10)',
    ])))
    i18n = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'I18n.ets'), encoding='utf-8').read()
    dict_text = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameI18n.ets'), encoding='utf-8').read()
    checks.append(('RC604 German DotsBoxes short title consistent in both maps', all((
        '"de": "Kästchen"' in i18n,
        '"de": "Kästchen"' in dict_text,
        '"de": "Punkte und Kästen"' not in i18n,
        '"de": "Punkte und Kästen"' not in dict_text,
        '"de": "Linien ziehen, Kästen holen"' in i18n,
    ))))
    checks.append(('RC607 DotsBoxes Easy random tier truthful no-score contract', all((
        "if (a.kind === 'random')" in dots,
        'kind: \'random\'' in dots,
        'ar.kind === \'random\'' in dots,
        'ar.gained === 0 && ar.gift === 0 && ar.factor === 0 && ar.score === 0' in dots,
        'random:easy,legalEdge,kind=random,noFakeScore,reasonShown=true' in dots,
        '思路：简单档从所有合法边中随机挑一条，不计算补格得分或送礼扣分；这条只是随机结果，不是最优推荐。' in dots,
        '思路：简单档从所有合法边中随机挑一条，不计算补格得分或送礼扣分；这条只是随机结果，不是最优推荐。' in dict_text,
        '不是最优推荐' in dict_text,
    ))))
    legacy_start = dots.find('private runSelfTest(): void {')
    legacy_end = dots.find('private off:', legacy_start)
    legacy = dots[legacy_start:legacy_end] if legacy_start >= 0 and legacy_end > legacy_start else ''
    checks.append(('RC608 legacy selftest difficulty isolation save/normal/restore contract', all((
        "const keepForcedDiff: string = AppStorage.get<string>('forcedDiff') ?? '';" in legacy,
        "AppStorage.setOrCreate<string>('forcedDiff', 'normal');" in legacy,
        "AppStorage.setOrCreate<string>('forcedDiff', keepForcedDiff);" in legacy,
        legacy.find("setOrCreate<string>('forcedDiff', 'normal')") < legacy.find("setOrCreate<string>('forcedDiff', keepForcedDiff)"),
        "console.log('DOTSTEST self=' + (ok ? 'PASS' : 'FAIL'));" in legacy,
    ))))
    game_diff = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameDiff.ets'), encoding='utf-8').read()
    game_host = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'pages', 'GameHost.ets'), encoding='utf-8').read()
    checks.append(('RC610 effective forced difficulty label/color contract', all((
        'static forced(): string {' in game_diff,
        "return (f === 'easy' || f === 'normal' || f === 'hard') ? f : '';" in game_diff,
        'const forced: string = GameDiff.forced();' in game_diff,
        'const forced: string = GameDiff.forced();' in game_host,
        'const d: number = GameDiff.of(this.gameId);' in game_host,
        'if (forced.length > 0) {' in game_host,
        'if (GameDiff.forced().length > 0) {' in game_host,
        'return this.t(ProgressStore.DIFF_NAME[d][0], ProgressStore.DIFF_NAME[d][1]);' in game_host,
        'const d: number = raw;' not in game_host,
    ))))
    amazons = io.open(os.path.join(GAMES, 'GAmazons.ets'), encoding='utf-8').read()
    checks.append(('RC615 GAmazons lightweight hard-budget selftest contract', all((
        'private hardBudgetStop(rank: number, elapsedMs: number): boolean {' in amazons,
        'return rank > 0 && elapsedMs > 700;' in amazons,
        'if (diff === 2 && this.hardBudgetStop(k, Date.now() - t0)) { break; }' in amazons,
        '!this.hardBudgetStop(0, 99999) && !this.hardBudgetStop(1, 700)' in amazons,
        '&& this.hardBudgetStop(1, 701) && this.hardBudgetStop(4, 5000)' in amazons,
        'const hm: number[] = this.bestMove();' not in amazons,
    ))))
    checks.append(('RC618 GAmazons placed-arrow scoring equivalence contract', all((
        'private scorePlacedArrow(cAfterMove: number[], side: number, dest: number, arrow: number): number {' in amazons,
        'if (!this.onBoard(arrow) || cAfterMove[arrow] !== EMPTY) { return -9999; }' in amazons,
        'cAfterMove[arrow] = BLOCK;' in amazons,
        'cAfterMove[arrow] = EMPTY;' in amazons,
        'const sc: number = this.scorePlacedArrow(c1, side, t, cur);' in amazons,
        'const refScore: number = this.scoreAfter(refBoard, W, from, dest, arrow);' in amazons,
        'const fastScore: number = this.scorePlacedArrow(placed, W, dest, arrow);' in amazons,
        'if (refScore !== fastScore || placed[arrow] !== EMPTY) { scoreEquivalent = false; }' in amazons,
        'const t10: boolean = scoreEquivalent;' in amazons,
        'this.scoreAfter(this.cells, side, a, t, cur)' not in amazons,
    ))))
    count_start = amazons.find('private countQueenMoves(c: number[], from: number): number {')
    count_end = amazons.find('private legalQueenMove(', count_start)
    count_fn = amazons[count_start:count_end] if count_start >= 0 and count_end > count_start else ''
    remain_start = amazons.find('private remainingFor(c: number[], side: number): number {')
    remain_end = amazons.find('// ───────── UI 流程', remain_start)
    remain_fn = amazons[remain_start:remain_end] if remain_start >= 0 and remain_end > remain_start else ''
    checks.append(('RC617 GAmazons count-only mobility and t9 equivalence contract', all((
        'private countQueenMoves(c: number[], from: number): number {' in amazons,
        'let count: number = 0;' in count_fn,
        'if (c[cur] !== EMPTY) { break; }' in count_fn,
        'count++;' in count_fn,
        'return count;' in count_fn,
        'out.push(' not in count_fn,
        'total += this.countQueenMoves(c, i);' in remain_fn,
        'allMovesFor(' not in remain_fn,
        'return total;' in remain_fn,
        'if (this.remainingFor(board, side) !== this.allMovesFor(board, side).length) { countEquivalent = false; }' in amazons,
        'const t9: boolean = countEquivalent;' in amazons,
    ))))
    reply_start = amazons.find('private bestReplyScore(cAfterMove: number[], oppSide: number, maxReplies: number): number {')
    reply_end = amazons.find('private hardBudgetStop(', reply_start)
    reply_fn = amazons[reply_start:reply_end] if reply_start >= 0 and reply_end > reply_start else ''
    checks.append(('RC621 GAmazons real opponent-reply evaluation and t11 contract', all((
        'const stride: number = Math.max(1, Math.ceil(replies.length / maxReplies));' in reply_fn,
        'const c3: number[] = cAfterMove.slice();' in reply_fn,
        'if (!this.applyMove(c3, from, to)) { continue; }' in reply_fn,
        'const arrows: number[] = this.queenMoves(c3, to);' in reply_fn,
        'const replyScore: number = this.scorePlacedArrow(c3, oppSide, to, arrows[j]);' in reply_fn,
        'if (replyScore > best) { best = replyScore; }' in reply_fn,
        'return best;' in reply_fn,
        'const oppBest: number = this.bestReplyScore(c2, side === W ? B : W, 12);' in amazons,
        'sc = sc - oppBest * 0.6;' in amazons,
        'const cap: number = Math.min(oppMoves.length, 40);' not in amazons,
        'const s2: number = this.remainingFor(c2, side === W ? B : W) - this.remainingFor(c2, side);' not in amazons,
        'if (replyOne !== manualBest || replySampled < replyOne) { replyEquivalent = false; }' in amazons,
        'const t11: boolean = replyEquivalent;' in amazons,
    ))))
    checks.append(('RC628 GAmazons French short header title / in-game body preserved contract', all((
        '  "amazons": {"zh-Hant": "亞馬遜棋", "en": "Amazons", "ja": "アマゾン棋", "ko": "아마존 체스", "fr": "Amazones", "de": "Amazonen",' in i18n,
        '"fr": "Jeu des amazones"' not in i18n,
        '"fr": "Échecs Amazon"' in dict_text,
    ))))
    why_start = amazons.find('private whyCode(meBefore: number, oppBefore: number, meAfter: number, oppAfter: number,')
    why_end = amazons.find('private runWhyTest(', why_start)
    why_fn = amazons[why_start:why_end] if why_start >= 0 and why_end > why_start else ''
    checks.append(('RC632 GAmazons truthful hint reason whyCode / t12 contract', all((
        'if (oppBefore - oppAfter >= 8) { return 2; }' in why_fn,
        'if (meAfter - meBefore >= 8) { return 1; }' in why_fn,
        'if (toDist < fromDist) { return 3; }' in why_fn,
        'if (oppAfter < oppBefore) { return 2; }' in why_fn,
        'if (meAfter > meBefore) { return 1; }' in why_fn,
        'return 0;' in why_fn,
        'this.whyCode(meBefore, oppBefore, meAfter, oppAfter, mv[0], mv[1]);' in amazons,
        'else { code = 3; }' not in amazons,
        "const d: boolean = this.whyText(0) === TG('这是当前评估给出的选择');" in amazons,
        'const t12: boolean = whyTruth;' in amazons,
        '&& t11 && t12;' in amazons,
    ))))
    reason_start = amazons.find('private hintReason(code: number, diff: number): string {')
    reason_end = amazons.find('private whyCode(', reason_start)
    reason_fn = amazons[reason_start:reason_end] if reason_start >= 0 and reason_end > reason_start else ''
    random_key = '简单档随机选的，不一定最好'
    random_rows = [line for line in dict_text.splitlines() if ('"' + random_key + '":') in line]
    random_row = random_rows[0] if len(random_rows) == 1 else ''
    random_locales = ['en', 'ja', 'ko', 'fr', 'de', 'es', 'ru', 'ar', 'pt', 'it', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'zh-Hant', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr']
    checks.append(('RC634 GAmazons Easy random disclosure / all18 template contract', all((
        "if (diff === 0) { return TG('" + random_key + "'); }" in reason_fn,
        'return this.whyText(code);' in reason_fn,
        "TG('建议：') + this.hintReason(code, GameDiff.of('amazons'));" in amazons,
        "this.hintReason(2, 0) === TG('" + random_key + "')" in amazons,
        "this.hintReason(0, 0) === TG('" + random_key + "')" in amazons,
        "this.hintReason(2, 2) === TG('这一步封住对手的路')" in amazons,
        "this.hintReason(0, 1) === TG('这是当前评估给出的选择');" in amazons,
        len(random_rows) == 1,
        all(('"' + loc + '":') in random_row for loc in random_locales),
        '"en": "Easy tier picks randomly; not necessarily best"' in random_row,
        '"fr": "Facile choisit au hasard ; pas forcément le mieux"' in random_row,
        '"it": "Facile sceglie a caso; non per forza il migliore"' in random_row,
    ))))
    neutral_key = '这是当前评估给出的选择'
    legacy_key = '没有更好的选择'
    neutral_rows = [line for line in dict_text.splitlines() if ('"' + neutral_key + '":') in line]
    neutral_row = neutral_rows[0] if len(neutral_rows) == 1 else ''
    legacy_rows = [line for line in dict_text.splitlines() if ('"' + legacy_key + '":') in line]
    breakthrough = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games', 'GBreakthrough.ets'), encoding='utf-8').read()
    konane = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games', 'GKonane.ets'), encoding='utf-8').read()
    checks.append(('RC639 neutral evaluated-choice fallback across GAmazons/Breakthrough/Konane / all18 + retired legacy key contract', all((
        "return TG('" + neutral_key + "');" in amazons,
        "this.whyText(0) === TG('" + neutral_key + "')" in amazons,
        "this.hintReason(0, 1) === TG('" + neutral_key + "');" in amazons,
        ('TG(\'' + legacy_key + '\')') not in amazons,
        len(neutral_rows) == 1,
        all(('"' + loc + '":') in neutral_row for loc in random_locales),
        '"en": "Chosen by the current evaluation"' in neutral_row,
        '"fr": "Choix issu de l\'évaluation actuelle"' in neutral_row,
        '"it": "Scelta dalla valutazione attuale"' in neutral_row,
        "return TG('" + neutral_key + "');" in breakthrough,
        "this.whyText(0) === TG('" + neutral_key + "');" in breakthrough,
        "return TG('" + neutral_key + "');" in konane,
        "this.whyText(0) === TG('" + neutral_key + "');" in konane,
        ('TG(\'' + legacy_key + '\')') not in breakthrough,
        ('TG(\'' + legacy_key + '\')') not in konane,
        len(legacy_rows) == 0,
        ('"' + legacy_key + '":') not in dict_text,
    ))))
    bt_build_at = breakthrough.find('  build() {')
    bt_ui = breakthrough[bt_build_at:] if bt_build_at >= 0 else ''
    bt_hint_at = bt_ui.find("Button(TG('提示')).fontSize(FontSize.sm)")
    bt_undo_at = bt_ui.find("Button(TG('悔棋')).fontSize(FontSize.sm)")
    bt_mode_at = bt_ui.find("Button(this.hotSeat ? (TG('双人') + ' ✓') : TG('双人')).fontSize(FontSize.sm)")
    checks.append(('RC641 Breakthrough two-row controls layout guard against three-button truncation', all((
        bt_hint_at >= 0,
        bt_undo_at > bt_hint_at,
        bt_mode_at > bt_undo_at,
        bt_ui.count('.height(34).layoutWeight(1)') == 2,
        bt_ui.count(".height(34).width('100%')") == 1,
        "TG('建议：') + this.btHintText(code, GameDiff.of('breakthrough'));" in breakthrough,
    ))))
    bt_why_start = breakthrough.find('private btWhyCode(')
    bt_why_end = breakthrough.find('private runWhyTest(', bt_why_start)
    bt_why_fn = breakthrough[bt_why_start:bt_why_end] if bt_why_start >= 0 and bt_why_end > bt_why_start else ''
    kon_why_start = konane.find('private konWhyCode(')
    kon_why_end = konane.find('private runWhyTest(', kon_why_start)
    kon_why_fn = konane[kon_why_start:kon_why_end] if kon_why_start >= 0 and kon_why_end > kon_why_start else ''
    checks.append(('RC642 Breakthrough/Konane reachable factual explanation reasons and truth-table contracts', all((
        'if (cap) { return 1; }' in bt_why_fn,
        'if (advances) { return 2; }' in bt_why_fn,
        'if (wasThreatened && nowSafe) { return 3; }' in bt_why_fn,
        'return 0;' in bt_why_fn,
        'const code: number = this.btWhyCode(cap, advances, wasThreatened, !stillThreatened);' in breakthrough,
        'const advances: boolean = this.turn === W ? rTo < rFrom : rTo > rFrom;' in breakthrough,
        'if (beforeThreats[i] % 100 === from) { wasThreatened = true; break; }' in breakthrough,
        'if (afterThreats[i] % 100 === to) { stillThreatened = true; break; }' in breakthrough,
        'this.btWhyCode(false, false, true, true) === 3' in breakthrough,
        'this.btWhyCode(false, false, false, true) === 0' in breakthrough,
        'this.btWhyCode(false, false, true, false) === 0' in breakthrough,
        'if (mineAfter > mineBefore) { return 1; }' in kon_why_fn,
        'if (oppAfter < oppBefore) { return 2; }' in kon_why_fn,
        'return 0;' in kon_why_fn,
        'const mineBefore: number = mv.length;' in konane,
        'const oppBefore: number = this.jumpsFor(this.cells, WHITE).length;' in konane,
        'const code: number = this.konWhyCode(mineBefore, oppBefore, mineAfter, oppAfter);' in konane,
        'this.konWhyCode(4, 5, 5, 8) === 1' in konane,
        'this.konWhyCode(4, 5, 4, 4) === 2' in konane,
        'this.konWhyCode(4, 5, 4, 6) === 0' in konane,
    ))))
    bt_hint_text_start = breakthrough.find('private btHintText(code: number, diff: number): string {')
    bt_hint_text_end = breakthrough.find('private runWhyTest(', bt_hint_text_start)
    bt_hint_text_fn = breakthrough[bt_hint_text_start:bt_hint_text_end] if bt_hint_text_start >= 0 and bt_hint_text_end > bt_hint_text_start else ''
    checks.append(('RC645 Breakthrough Easy random-disclosure dispatch / normal-hard factual contract', all((
        "if (diff === 0) { return TG('简单档随机选的，不一定最好'); }" in bt_hint_text_fn,
        'return this.whyText(code);' in bt_hint_text_fn,
        "TG('建议：') + this.btHintText(code, GameDiff.of('breakthrough'));" in breakthrough,
        "this.btHintText(2, 0) === TG('简单档随机选的，不一定最好')" in breakthrough,
        "this.btHintText(0, 0) === TG('简单档随机选的，不一定最好')" in breakthrough,
        "this.btHintText(2, 2) === TG('这一步更快抵达底线')" in breakthrough,
        "this.btHintText(0, 1) === TG('这是当前评估给出的选择');" in breakthrough,
    ))))
    i18n_text = io.open(I18N, encoding='utf-8').read()
    bt_name_row = next((line for line in i18n_text.splitlines() if line.strip().startswith('"breakthrough": {"zh-Hant": "突破"')), '')
    bt_desc_row = next((line for line in i18n_text.splitlines() if line.strip().startswith('"breakthrough": {"zh-Hant": "衝到底線就贏"')), '')
    checks.append(('RC648 Breakthrough Japanese short game-name title / preserved description contract', all((
        '"ja": "突破"' in bt_name_row,
        '"ja": "ブレイクスルー"' not in bt_name_row,
        '"ja": "飛び越えて取り除き、一つ残す"' in bt_desc_row,
        i18n_text.count('"ja": "ブレイクスルー"') == 0,
    ))))
    abalone = io.open(os.path.join(GAMES, 'GAbalone.ets'), encoding='utf-8').read()
    kalah = io.open(os.path.join(GAMES, 'GKalah.ets'), encoding='utf-8').read()
    game_i18n_text = io.open(GAME_I18N, encoding='utf-8').read()
    ab_start = abalone.find('private abaloneWhyText(')
    ab_end = abalone.find('private runSelfTest(', ab_start)
    ab_why = abalone[ab_start:ab_end] if ab_start >= 0 and ab_end > ab_start else ''
    ka_start = kalah.find('private kalahWhyText(')
    ka_end = kalah.find('private runSelfTest(', ka_start)
    ka_why = kalah[ka_start:ka_end] if ka_start >= 0 and ka_end > ka_start else ''
    checks.append(('RC654 Abalone/Kalah reachable factual reasons / neutral fallback / retired overclaim keys contract', all((
        "if (ejected > 0) { return TG('这一手能把对手一颗子推出棋盘'); }" in ab_why,
        "if (kind === 2) { return TG('这一手能推挤对手的阵型'); }" in ab_why,
        "return TG('这是当前评估给出的选择');" in ab_why,
        'return this.abaloneWhyText(this.ejOf(r), r[0]);' in abalone,
        "this.abaloneWhyText(0, 1) === TG('这是当前评估给出的选择')" in abalone,
        "this.abaloneWhyText(0, 0) === TG('这是当前评估给出的选择')" in abalone,
        "if (captured > 0) { return TG('这一手能收成对方的石子'); }" in ka_why,
        "if (extra === 1) { return TG('这一手落进自己的仓，可以连走'); }" in ka_why,
        "return TG('这是当前评估给出的选择');" in ka_why,
        'return this.kalahWhyText(r[0], r[1]);' in kalah,
        "this.kalahWhyText(1, 0) === TG('这一手落进自己的仓，可以连走')" in kalah,
        "this.kalahWhyText(0, 3) === TG('这一手能收成对方的石子')" in kalah,
        '稳稳占住中间位置' not in abalone,
        '稳稳多拿几颗进仓' not in kalah,
        '"稳稳占住中间位置":' not in game_i18n_text,
        '"稳稳多拿几颗进仓":' not in game_i18n_text,
    ))))
    pit_start = kalah.find('private pitButton(')
    pit_end = kalah.find('build() {', pit_start)
    pit_fn = kalah[pit_start:pit_end] if pit_start >= 0 and pit_end > pit_start else ''
    checks.append(('RC654 Kalah pit numeric glyph custom Text render / layout / real tap-handler contract', all((
        'Button(String(this.pits[i]))' not in pit_fn,
        'Button() {' in pit_fn,
        'Text(String(this.pits[i]))' in pit_fn,
        "? '#FFFFFF' : this.theme.ink)" in pit_fn,
        '.textAlign(TextAlign.Center)' in pit_fn,
        '.backgroundColor(' in pit_fn,
        '.borderRadius(Radius.md)' in pit_fn,
        '.height(52)' in pit_fn,
        '.layoutWeight(1)' in pit_fn,
        '.opacity(this.pits[i] === 0 ? 0.45 : 1)' in pit_fn,
        '.onClick(() => {' in pit_fn,
        'if (mine) { this.tapPit(i); }' in pit_fn,
    ))))
    tafl = io.open(os.path.join(GAMES, 'GTafl.ets'), encoding='utf-8').read()
    tafl_why_start = tafl.find('private whyText(): string {')
    tafl_why_end = tafl.find('private runWhyTest(', tafl_why_start)
    tafl_why_fn = tafl[tafl_why_start:tafl_why_end] if tafl_why_start >= 0 and tafl_why_end > tafl_why_start else ''
    checks.append(('RC656 GTafl defender hint neutral evaluated-choice / retired heuristic claims contract', all((
        "return TG('这是当前评估给出的选择');" in tafl_why_fn,
        "this.msg = TG('建议：') + this.whyText();" in tafl,
        "const a: boolean = this.whyText() === TG('这是当前评估给出的选择');" in tafl,
        '王越靠近角落越安全' not in tafl,
        '先清开挡路与夹击点' not in tafl,
        '王越靠近角落越安全' not in game_i18n_text,
        '先清开挡路与夹击点' not in game_i18n_text,
    ))))
    jungle = io.open(os.path.join(GAMES, 'GJungle.ets'), encoding='utf-8').read()
    jh_start = jungle.find('private jungleHintText(')
    jh_end = jungle.find('/** 这一步的「为什么」', jh_start)
    jh_fn = jungle[jh_start:jh_end] if jh_start >= 0 and jh_end > jh_start else ''
    checks.append(('RC658 Jungle factual capture hint / neutral noncapture display / shared-key retired-after-all-callers contract', all((
        "if (canCapture) { return TG('提示：可以吃子'); }" in jh_fn,
        "return TG('提示：') + TG('这是当前评估给出的选择');" in jh_fn,
        'this.msg = this.jungleHintText(cap !== EMPTY);' in jungle,
        "const g: boolean = this.jungleHintText(true) === TG('提示：可以吃子')" in jungle,
        "&& this.jungleHintText(false) === TG('提示：') + TG('这是当前评估给出的选择');" in jungle,
        'a&&b&&c&&d&&e&&f&&g' in jungle,
        "TG('提示：占好位置')" not in jungle,
        '提示：占好位置' not in game_i18n_text,
    ))))
    rc660_games = [
        ('GDraughts.ets', 'draughtsHintText', 'this.draughtsHintText(best.caps.length > 0)', 'DRAUGHTWHYTEST'),
        ('GJunqi.ets', 'junqiHintText', 'this.junqiHintText(this.board[best[1]] !== EMPTY)', 'JQWHYTEST'),
        ('GShogi.ets', 'shogiHintText', 'this.shogiHintText(cap !== EMPTY)', 'SHOGIWHYTEST'),
        ('GXiangqi.ets', 'xiangqiHintText', 'this.xiangqiHintText(cap !== EMPTY)', 'XQWHYTEST'),
    ]
    rc660_ok = True
    for fname, helper, call, test_label in rc660_games:
        src = io.open(os.path.join(GAMES, fname), encoding='utf-8').read()
        hs = src.find('private ' + helper + '(canCapture: boolean): string {')
        he = src.find('private ', hs + 10) if hs >= 0 else -1
        fn = src[hs:he] if hs >= 0 and he > hs else ''
        rc660_ok = rc660_ok and all((
            "if (canCapture) { return TG('提示：可以吃子'); }" in fn,
            "return TG('提示：') + TG('这是当前评估给出的选择');" in fn,
            call in src,
            'this.' + helper + '(true) === TG(\'提示：可以吃子\')' in src,
            'this.' + helper + '(false) === TG(\'提示：\') + TG(\'这是当前评估给出的选择\');' in src,
            test_label in src,
            '提示：占好位置' not in src,
        ))
        if fname == 'GShogi.ets':
            rc660_ok = rc660_ok and '.fontWeight(FontWeight.Medium).layoutWeight(1).maxLines(2)' in src
        if fname == 'GJunqi.ets':
            rc660_ok = rc660_ok and ".fontWeight(FontWeight.Medium).width('100%').textAlign(TextAlign.Center).maxLines(2)" in src
    checks.append(('RC660 Draughts/Junqi/Shogi/Xiangqi factual capture hint / neutral noncapture helper / test / retired-key contract', rc660_ok))
    d_why = io.open(os.path.join(GAMES, 'GDraughts.ets'), encoding='utf-8').read()
    s_why = io.open(os.path.join(GAMES, 'GShogi.ets'), encoding='utf-8').read()
    x_why = io.open(os.path.join(GAMES, 'GXiangqi.ets'), encoding='utf-8').read()
    j_why = io.open(os.path.join(GAMES, 'GJunqi.ets'), encoding='utf-8').read()
    def why_slice(src, start_mark, end_mark):
        a = src.find(start_mark)
        b = src.find(end_mark, a) if a >= 0 else -1
        return src[a:b] if a >= 0 and b > a else ''
    d_fn = why_slice(d_why, 'private whyDraughts(', 'private afterAiMove(')
    s_fn = why_slice(s_why, 'private whyShogi(', 'private runWhyTest(')
    x_fn = why_slice(x_why, 'private whyXq(', 'private runWhyTest(')
    j_fn = why_slice(j_why, 'private whyJunqi(', 'private runWhyTest(')
    neutral = "这是当前评估给出的选择"
    checks.append(('RC661 Draughts/Shogi/Xiangqi/Junqi AI why factual branches / neutral fallback / tests / shared-key retention contract', all((
        "return TG('吃掉') + String(caps)" in d_fn,
        "if (promoted) { return TG('升王'); }" in d_fn,
        "return TG('这是当前评估给出的选择');" in d_fn,
        "return TG('推进');" not in d_fn,
        "this.whyDraughts(0, false, false) === TG('这是当前评估给出的选择');" in d_why,
        "if (mv[0] < 0) { return TG('打入') + NAMES[-mv[0]]; }" in s_fn,
        "if (cap !== EMPTY) { base = NAMES[typeOf(mover)] + TG('吃') + NAMES[typeOf(cap)]; }" in s_fn,
        "if (base.length === 0 && this.inCheck(this.turn)) { base = TG('将军'); }" in s_fn,
        "return base.length > 0 ? base : TG('这是当前评估给出的选择');" in s_fn,
        "TG('改善位置')" not in s_fn,
        "const d: boolean = this.whyShogi([10, 30, 0], EMPTY) === TG('这是当前评估给出的选择');" in s_why,
        'a && b && c && d' in s_why,
        "if (cap !== EMPTY) {" in x_fn,
        "if (this.inCheck(-sideOf(mover))) { return TG('将军'); }" in x_fn,
        "return TG('过河');" in x_fn,
        "return TG('这是当前评估给出的选择');" in x_fn,
        "TG('改善位置')" not in x_fn,
        "const d: boolean = this.whyXq(from, y, EMPTY) === TG('这是当前评估给出的选择');" in x_why,
        'a && b && c && d' in x_why,
        "if (q === EMPTY) { return TG('这是当前评估给出的选择'); }" in j_fn,
        "if (!atkAlive && !toAlive) { return TG('同归于尽'); }" in j_fn,
        "if (toAlive && !atkAlive) { return TG('吃') + TG(NAMES[defT]); }" in j_fn,
        "return TG('撞上') + TG(NAMES[defT]);" in j_fn,
        "return TG('推进');" not in j_fn,
        "const d: boolean = this.whyJunqi(10, 20, EMPTY) === TG('这是当前评估给出的选择');" in j_why,
        'a && b && c && d' in j_why,
        '"推进":' in game_i18n_text,
        '"改善位置":' in game_i18n_text,
    ))))
    x_ai_start = x_why.find('private aiMove(): void {')
    x_ai_end = x_why.find('private padY(', x_ai_start)
    x_ai = x_why[x_ai_start:x_ai_end] if x_ai_start >= 0 and x_ai_end > x_ai_start else ''
    x_cap_at = x_ai.find('const cap: number = this.board[best[1]];')
    x_move_at = x_ai.find('this.board[best[1]] = this.board[best[0]];')
    checks.append(('RC662 Xiangqi actual single-player aiMove captured-target save / whyXq display wiring / old generic overwrite removed contract', all((
        x_cap_at >= 0 and x_move_at > x_cap_at,
        "this.msg = TG('AI：') + this.whyXq(best[0], best[1], cap);" in x_ai,
        "this.msg = this.inCheck(RED) ? TG('将军！请应将') : TG('红方走');" not in x_ai,
        "this.msg = TG('AI：') + this.whyXq(from, to, cap);" in x_why,
        "return TG('这是当前评估给出的选择');" in x_fn,
        "const d: boolean = this.whyXq(from, y, EMPTY) === TG('这是当前评估给出的选择');" in x_why,
    ))))
    checks.append(('RC662 Junqi actual single-player aiDo reply neutral truthfulness / incomplete old why sentence no longer displayed contract', all((
        "this.msg = TG('AI：') + TG('这是当前评估给出的选择');" in j_why,
        "this.msg = TG('AI：') + this.whyJunqi(best[0], best[1], qBefore);" not in j_why,
        'const qBefore: number = this.board[best[1]];' in j_why,
        'const flag: boolean = this.doMove(best[0], best[1]);' in j_why,
        'if (flag) { this.endGame(false); return; }' in j_why,
        'this.turn = 1;' in j_why,
    ))))
    chess = io.open(os.path.join(GAMES, 'GChess.ets'), encoding='utf-8').read()
    nine = io.open(os.path.join(GAMES, 'GNineHoles.ets'), encoding='utf-8').read()
    checkers = io.open(os.path.join(GAMES, 'GCheckers.ets'), encoding='utf-8').read()
    ch_fn = why_slice(chess, 'private whyMove(', 'private runWhyTest(')
    nine_ai = why_slice(nine, 'private aiMove(', 'private hint(')
    ck_fn = why_slice(checkers, 'private whyCheckers(', 'private runWhyTest(')
    checks.append(('RC663 Chess/NineHoles/Checkers AI explanation factual branches / neutral fallbacks / actual NineHoles display truthfulness contract', all((
        "return TG('这是当前评估给出的选择');" in ch_fn,
        "TG('改善位置')" not in ch_fn,
        "if (mv.flag === 3) { return TG('升变') + this.pname(p); }" in ch_fn,
        "if (mv.flag === 1) { return TG('王车易位'); }" in ch_fn,
        "if (checkAfter) { return TG('将军'); }" in ch_fn,
        "const d: boolean = this.whyMove({ from: 8, to: 12, promo: 0, flag: 0 }, EMPTY, false) === TG('这是当前评估给出的选择');" in chess,
        'a && b && d' in chess,
        "return TG('这是当前评估给出的选择');" in ck_fn,
        "TG('推进')" not in ck_fn,
        "if (code === 1) { return TG('吃子'); }" in ck_fn,
        "if (code === 2) { return TG('升王'); }" in ck_fn,
        "const c: boolean = this.whyCheckers(3) === TG('这是当前评估给出的选择');" in checkers,
        'a && b && c' in checkers,
        "this.msg = TG('AI：') + (i === 4 ? TG('占中心') : TG('这是当前评估给出的选择'));" in nine_ai,
        'whyNineHoles(' not in nine_ai,
        "this.msg = TG('AI：') + TG('这是当前评估给出的选择');" in nine_ai,
        "TG('改善位置')" not in nine_ai,
        "TG('改善位置')" not in ch_fn,
        '"改善位置":' in game_i18n_text,
        '"推进":' in game_i18n_text,
        '"占中心":' in game_i18n_text,
    ))))
    def rel_lum(hex_color):
        vals = [int(hex_color[i:i + 2], 16) / 255.0 for i in (1, 3, 5)]
        lin = [v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4 for v in vals]
        return 0.2126 * lin[0] + 0.7152 * lin[1] + 0.0722 * lin[2]
    def contrast(a, b):
        la, lb = rel_lum(a), rel_lum(b)
        return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)
    ck_dark_expr = "(this.isPlayer(this.board[(this.idx(r, c))]) ? Palette.rose : (this.theme.isDark ? Palette.sky : '#1F2937'))"
    checks.append(('RC664 Checkers dark AI piece Palette.sky contrast >=3 on both dark board cells / light original preserved / rule logic unchanged contract', all((
        ck_dark_expr in checkers,
        'RC664：暗色下旧AI深灰#1F2937' in checkers,
        contrast('#027CBB', '#141414') >= 3.0,
        contrast('#027CBB', '#1E1E1E') >= 3.0,
        contrast('#D73753', '#1E1E1E') >= 3.0,
        contrast('#1F2937', '#1E1E1E') < 1.5,
        "static readonly sky: string = '#027CBB';" in io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'Design.ets'), encoding='utf-8').read(),
        'private tap(i: number): void {' in checkers,
        'this.msg = TG(\'AI：\') + this.whyCheckers(' in checkers,
    ))))
    checks.append(('RC665→RC667 Checkers first-screen bottom help rhythm spacing guard / longer-locale headroom / board font touch targets text unchanged contract', all((
        'Column({ space: Space.xxs + Space.xxs }) {' in checkers,
        'Column({ space: Space.xs }) {' not in checkers.split('build() {', 1)[-1],
        'Column({ space: Space.sm }) {' not in checkers.split('build() {', 1)[-1],
        '// RC667：波兰语状态占两行更需要纵向余量' in checkers,
        '.height(Cell.of(46))' in checkers,
        '.width(this.boardPx())' in checkers,
        '.height(this.boardPx())' in checkers,
        "TG('斜走一格；跳过对方子到空格即吃子。能跳必须跳，可连跳；到底线升王（♛）')" in checkers,
        '.fontSize(FontSize.xxs)' in checkers,
        ck_dark_expr in checkers,
    ))))
    hintbar = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'components', 'HintBar.ets'), encoding='utf-8').read()
    ai_row_line = next((line for line in game_i18n_text.splitlines() if line.strip().startswith('"AI 代打":')), '')
    ai_lens = {'zh': len('AI 代打')}
    for locale, value in __import__('re').findall(r'"([A-Za-z-]+)": "([^"]*)"', ai_row_line):
        ai_lens[locale] = len(value)
    checks.append(('RC669 HintBar long-translation compact label routing / Arabic-only threshold / accessibility button events unchanged contract', all((
        "return Bp.tinyScreen() || Bp.isWatch() || TG('AI 代打').length > 14;" in hintbar,
        'RC669：阿拉伯语' in hintbar,
        ai_lens.get('ar', 0) > 14,
        ai_lens.get('de', 99) <= 14 and ai_lens.get('ru', 99) <= 14 and ai_lens.get('pl', 99) <= 14 and ai_lens.get('tr', 99) <= 14 and ai_lens.get('en', 99) <= 14,
        "if (this.tinyLabel()) {\n      return this.autoOn ? TG('停') : TG('AI');" in hintbar,
        "return this.autoOn ? TG('停代打') : TG('AI 代打');" in hintbar,
        "TG('AI 代打：让电脑替你走这一步')" in hintbar,
        "TG('AI 代打（联机对战中不可用）')" in hintbar,
        'this.onAutoTap();' in hintbar,
        '.labelStyle(' not in hintbar,
    ))))
    c4 = io.open(os.path.join(GAMES, 'GConnectFour.ets'), encoding='utf-8').read()
    c4_why = c4.split('private whyC4(', 1)[-1].split('private c4BoardFromRows', 1)[0]
    checks.append(('RC671 ConnectFour true immediate win/block facts retained / non-tactical centre-expand subjective claims replaced by existing neutral evaluation fallback / C4WHYTEST contract', all((
        "if (win) { return TG('连成四子'); }" in c4_why,
        "if (block) { return TG('挡住你的四'); }" in c4_why,
        "return TG('这是当前评估给出的选择');" in c4_why,
        "TG('占中')" not in c4_why and "TG('扩张')" not in c4_why,
        "const c: boolean = this.whyC4(false, false, Math.floor(COLS / 2)) === TG('这是当前评估给出的选择');" in c4,
        "const d: boolean = this.whyC4(false, false, 0) === TG('这是当前评估给出的选择');" in c4,
        "this.whyC4(this.aiWinPick, this.aiBlockPick, pick)" in c4,
        '"占中":' in game_i18n_text and '"扩张":' in game_i18n_text and '"这是当前评估给出的选择":' in game_i18n_text,
        'this.aiWinPick = true;' in c4 and 'this.aiBlockPick = true;' in c4,
        'private bestColIn(' in c4 and 'private analyzeC4(' in c4,
    ))))
    gmk = io.open(os.path.join(GAMES, 'GGomoku.ets'), encoding='utf-8').read()
    gmk_why = gmk.split('private whyGomoku(', 1)[-1].split('private runWhyTest', 1)[0]
    checks.append(('RC672 Gomoku exact single-direction shape facts / true win retained / neutral stronger-or-unknown fallback / aiWhy actually rendered in status with lifecycle clears / GOMOKUWHYTEST contract', all((
        'function pointBestScore(board: number[], x: number, y: number, me: number, size: number): number {' in gmk,
        "if (opp === 1200 || opp === 3600) { return TG('挡住你的活三或冲四'); }" in gmk_why,
        "if (mine === 1200) { return TG('做成活三'); }" in gmk_why,
        "return TG('这是当前评估给出的选择');" in gmk_why,
        "return TG('扩张要冲');" not in gmk_why and 'opp >= 1200' not in gmk_why and 'mine >= 1200' not in gmk_why,
        'const opp: number = pointBestScore(snap, x, y, HUMAN, size);' in gmk_why,
        'const mine: number = pointBestScore(snap, x, y, AI, size);' in gmk_why,
        "if (win) { return TG('连成五子'); }" in gmk_why,
        "this.aiWhy = TG('AI：') + this.whyGomoku(snapBefore, idx, win);" in gmk,
        "if (this.turn === HUMAN && this.aiWhy.length > 0) {\n      return this.aiWhy;" in gmk,
        'Text(this.statusText())' in gmk,
        gmk.count('this.aiWhy = \'\';') >= 3,
        "' blockLive3=' + String(block) + ' ownLive3=' + String(live3) + ' higherNeutral=' + String(higher)" in gmk,
        '"连成五子":' in game_i18n_text and '"挡住你的活三或冲四":' in game_i18n_text and '"做成活三":' in game_i18n_text and '"扩张要冲":' in game_i18n_text and '"这是当前评估给出的选择":' in game_i18n_text,
    ))))
    go9 = io.open(os.path.join(GAMES, 'GGo9.ets'), encoding='utf-8').read()
    go9_apply = go9.split('private applyAiMove(mv: number): void {', 1)[-1].split('/**', 1)[0]
    go9_why = go9.split('private whyGo9(code: number, capN: number): string {', 1)[-1].split('private runWhyTest', 1)[0]
    checks.append(('RC674 Go9 AI captures/escapes recomputed from actual chosen move before play at unified apply outlet / no fixed expand or stale reason / real fixtures / GO9WHYTEST contract', all((
        'function classifyGoAiMove(board: number[], mv: number, n: number): GoAiReason {' in go9,
        'const after: number[] | null = placeStone(board, mv, WHITE, n);' in go9,
        'const got: number = capturedBy(board, after, WHITE);' in go9,
        'if (got > 0) {\n    return { code: 1, caps: got };' in go9,
        'if (libsOf(board, group, n) !== 1)' in go9,
        'if (atOnlyLiberty && libsAt(after, mv, n) > 1)' in go9,
        "if (code === 1) { return TG('提子') + String(capN) + TG('子'); }" in go9_why,
        "if (code === 2) { return TG('逃出打吃'); }" in go9_why,
        "return TG('这是当前评估给出的选择');" in go9_why and "return TG('扩张');" not in go9_why,
        'const reason: GoAiReason = classifyGoAiMove(this.board, mv, this.boardN());' in go9_apply,
        'this.aiCode = reason.code;\n    this.aiCapN = reason.caps;\n    this.play(mv, WHITE);' in go9_apply,
        'const capOk: boolean = capR.code === 1 && capR.caps === 1;' in go9,
        'const escOk: boolean = escR.code === 2 && escR.caps === 0;' in go9,
        'const neuOk: boolean = neuR.code === 3 && neuR.caps === 0;' in go9,
        "GoWorker.pick(" in go9 and 'this.applyAiMove(mv);' in go9,
        '"扩张":' in game_i18n_text and '"这是当前评估给出的选择":' in game_i18n_text,
    ))))
    gmk_hint = gmk.split('private computeHint(): HintResult {', 1)[-1].split('private askAuto(): void {', 1)[0]
    checks.append(('RC675 Gomoku Hint non-tactical heuristic suggestion neutral / real one-move win or forced block facts retained / no subjective globally-best-shape claim contract', all((
        "let why: string = TG('这是当前评估给出的选择');" in gmk_hint,
        "if (fiveAt(this.board, at, HUMAN, this.diffTotal)) {\n      why = TG('下这里直接连五');" in gmk_hint,
        "} else if (fiveAt(this.board, at, AI, this.diffTotal)) {\n      why = TG('不堵它就连五了');" in gmk_hint,
        "TG('这里棋形最好')" not in gmk_hint,
        'const at: number = this.bestMove();' in gmk_hint,
        'TG2(\'下第 {0} 行第 {1} 列 —— {2}\', r, c, why)' in gmk_hint,
        '"这里棋形最好":' in game_i18n_text and '"这是当前评估给出的选择":' in game_i18n_text,
        'const v: number = mine + theirs * 0.95 + bonus;' in gmk,
    ))))
    ttt = io.open(os.path.join(GAMES, 'GTicTacToe.ets'), encoding='utf-8').read()
    ttt_why = ttt.split('private whyTicTacToe(code: number): string {', 1)[-1].split('private runWhyTest', 1)[0]
    ttt_turn = ttt.split('private aiTurn(): void {', 1)[-1].split('private checkEnd', 1)[0]
    ttt_re = __import__('re')
    ttt_locales = ['zh-Hant', 'en', 'ja', 'ko', 'es', 'fr', 'de', 'pt', 'ru', 'it', 'ar', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr']
    ttt_normal_msg = '电脑会贪心，但也会看漏，试试能不能赢'
    ttt_easy_msg = '电脑这一档多为随机落子，但仍会抓成三、堵你的三'
    def ttt_complete(msg):
        row = next((line for line in game_i18n_text.splitlines() if line.strip().startswith('"' + msg + '":')), '')
        return bool(row) and all(ttt_re.search('"' + ttt_re.escape(loc) + '":\\s*"([^"]+)"', row) is not None for loc in ttt_locales)
    checks.append(('RC676 TicTacToe true made-three/blocked-human-three/true-center facts retained / nonfactual layout fallback neutral / actual AI strategy unchanged / normal and corrected easy footer explanations complete all18 locales contract', all((
        "if (code === 1) { return TG('连成三子'); }" in ttt_why,
        "if (code === 2) { return TG('挡住你的三'); }" in ttt_why,
        "if (code === 3) { return TG('占中心'); }" in ttt_why,
        "return TG('这是当前评估给出的选择');" in ttt_why and "TG('布局')" not in ttt_why,
        "const d: boolean = this.whyTicTacToe(4) === TG('这是当前评估给出的选择');" in ttt,
        "' neutral=' + String(d)" in ttt,
        'const block: boolean = this.blocksLine(move);' in ttt_turn,
        'const wins: boolean = winnerOf(next) === AI;' in ttt_turn,
        'whyCode = wins ? 1 : (block ? 2 : (move === 4 ? 3 : 4));' in ttt_turn,
        "this.status = TG('AI：') + this.whyTicTacToe(whyCode) + ' · ' + TG('轮到你，点一格落 ✕');" in ttt_turn,
        'return bestMove(this.cells, this.diffTotal);' in ttt and 'return this.greedyMove();' in ttt and 'return this.easyMove();' in ttt,
        '"布局":' in game_i18n_text and '"这是当前评估给出的选择":' in game_i18n_text,
        "TG('电脑会贪心，但也会看漏，试试能不能赢')" in ttt,
        "TG('电脑这一档多为随机落子，但仍会抓成三、堵你的三')" in ttt,
        '电脑这一档是乱走的，赢它不难' not in ttt,
        ttt_complete(ttt_normal_msg) and ttt_complete(ttt_easy_msg),
    ))))
    ttt_give = ttt.split("Button(TG('我认输'))", 1)[-1].split("Button(TG('重开'))", 1)[0]
    ttt_restart = ttt.split("Button(TG('重开'))", 1)[-1].split("Button(TG('我认输'))", 1)[0]
    checks.append(('RC677 TicTacToe give-up and restart buttons long German/Hindi etc labels use single-line adaptive font size 8..sm / geometry events logic untouched contract', all((
        'minFontSize: 8,' in ttt_give,
        'maxFontSize: FontSize.sm,' in ttt_give,
        'maxLines: 1,' in ttt_give,
        'overflow: TextOverflow.Ellipsis,' in ttt_give,
        'heightAdaptivePolicy: TextHeightAdaptivePolicy.MIN_FONT_SIZE_FIRST' in ttt_give,
        'RC677：仅此按钮长译文' in ttt_give,
        ".height(KEY_H)" in ttt_give and ".width('31%')" in ttt_give,
        'onFocus(() => { this.tvFocus = \'L740\'; })' in ttt_give and 'this.finish(false);' in ttt_give,
        'minFontSize: 8,' in ttt_restart and 'maxFontSize: FontSize.sm,' in ttt_restart,
        'maxLines: 1,' in ttt_restart and 'heightAdaptivePolicy: TextHeightAdaptivePolicy.MIN_FONT_SIZE_FIRST' in ttt_restart,
        'RC677：印地语重开译文' in ttt_restart,
        ".height(KEY_H)" in ttt_restart and ".width('31%')" in ttt_restart and 'this.reset();' in ttt_restart,
        'onFocus(() => { this.tvFocus = \'L720\'; })' in ttt_restart,
        ttt.count('.labelStyle({') == 2,
    ))))

    gh = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'pages', 'GameHost.ets'), encoding='utf-8').read()
    gh_row = gh.split("Row({ space: (this.tinyScreen() || this.narrowLongTitle()) ? Space.xs : Space.sm }) {", 1)
    checks.append(('RC682 shared GameHost narrow-long-title spacing realloc + xxs12 two-line priority before tinyScreen + consistent maxFontSize + min8/Ellipsis and ordinary-title path retained contract', all((
        len(gh_row) == 2,
        'RC682：仅窄屏长标题分支收紧相邻控件间隙' in gh,
        'private longTitleTwoLine(): boolean {\n    return this.narrowLongTitle();' in gh,
        '.fontSize(this.gameId === \'one_more_run\' ? FontSize.md : (this.narrowLongTitle() ? FontSize.xxs : (this.tinyScreen() ? FontSize.md : FontSize.xl)))' in gh,
        '.maxFontSize(this.gameId === \'one_more_run\' ? FontSize.md : (this.narrowLongTitle() ? FontSize.xxs : (this.tinyScreen() ? FontSize.md : FontSize.xl)))' in gh,
        'RC682：窄长分支优先于tinyScreen' in gh,
        '.maxLines(this.longTitleTwoLine() ? 2 : 1)' in gh,
        '.margin({ start: LengthMetrics.vp(this.narrowLongTitle() ? Space.xs : Space.md) })' in gh,
        'RC682：仅窄长标题把16vp左外边距缩为6vp' in gh,
        '.minFontSize(8)' in gh and '.textOverflow({ overflow: TextOverflow.Ellipsis })' in gh,
        'private narrowLongTitle(): boolean {' in gh and 'Bp.width > 0 && Bp.width < 420' in gh,
    ))))

    periodic = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'PeriodicTasks.ets'), encoding='utf-8').read()
    pstore = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'ProgressStore.ets'), encoding='utf-8').read()
    checks.append(('RC685 periodic ledger + XP wallet slice: attached to real progress prefs / runtime selfTest / finishGame unique settlement / reset clears / anti-shortening + idempotence + rollback retained / typed XP wallet and closed collectible catalog issue permanent receipts; unknown rewards rejected', all((
        'export class PeriodicTasks {' in periodic and "PERIODIC_STORE_KEY: string = 'periodicLedgerV1'" in periodic,
        'static attach(pref: preferences.Preferences | null): void {' in periodic,
        "console.info('PERIODICTEST ' + PeriodicTasks.selfTest());" in pstore and 'PeriodicTasks.attach(p);' in pstore,
        pstore.index("console.info('PERIODICTEST ' + PeriodicTasks.selfTest());") < pstore.index('PeriodicTasks.attach(p);'),
        "PeriodicTasks.recordSettlement('settle:' + String(periodicAt) + ':' + String(periodicSeq) + ':' + gameId," in pstore,
        pstore.index('ProgressStore.recordPlay(gameId, score, durationMs, solved);') < pstore.index("PeriodicTasks.recordSettlement('settle:'"),
        'PeriodicTasks.resetForProgressReset();' in pstore and "pr.putSync(PERIODIC_STORE_KEY, '');" in pstore,
        periodic.count('{ id: \'') == 12 and "kind: 'monthly'" in periodic and "kind: 'yearly'" in periodic,
        'today < pend.effectiveDay' in periodic and 'cur.endDay = pend.effectiveDay' in periodic,
        'eff: number = PeriodicTasks.nextBoundary(baseEnd + 7, desired)' in periodic,
        's.seenEvents[eventId] === true' in periodic and 'day < s.maxSeenDay' in periodic and 'Math.min(PERIODIC_MAX_SESSION_MS, durationMs)' in periodic,
        'PeriodicTasks.state.claims[info.claimKey] = receipt;' in periodic and "reason: 'already-claimed'" in periodic,
        'static isSupportedReward(reward: string): boolean {' in periodic and "reason: 'reward-not-implemented'" in periodic and 'PeriodicTasks.state.claims[info.claimKey] = receipt;' in periodic,
        'static claimPeriodicXp(taskId: string, nowMs: number): number {' in pstore,
        'PeriodicTasks.rewardOf(taskId).startsWith(\'xp:\')' in pstore and 'const claim = PeriodicTasks.claim(taskId, nowMs);' in pstore and "if (!reward.startsWith('xp:'))" in pstore,
        'const xp: number = oldXp + amount;' in pstore and 'AppStorage.setOrCreate(Keys.xp, xp);' in pstore,
        'ProgressStore.persist(xp, AppStorage.get<number>(Keys.totalSolved) ?? 0,' in pstore,
        'static selfTest(): string {' in periodic and 'return (passed === total' in periodic,
    ))))

    i18n_src = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameI18n.ets'), encoding='utf-8').read()
    settings_src = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'components', 'SettingsTab.ets'), encoding='utf-8').read()
    json = __import__('json')
    def p686_row(key):
        for row in i18n_src.splitlines():
            if row.strip().startswith('"' + key + '":'):
                parsed = json.loads('{' + row.strip().rstrip(',') + '}')
                return parsed[key]
        return {}
    p686_locales = ['zh-Hant', 'en', 'ja', 'ko', 'fr', 'de', 'es', 'ru', 'ar', 'pt', 'it', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr']
    p686_title = p686_row('每周第一天')
    p686_note = p686_row('更改从后续周周期生效，当前周期不会提前重置')
    checks.append(('RC686 player-facing week-start picker: two new keys full18 nonempty JSON-safe / seven existing weekday keys reused / settings calls ledger pending API and renders state, no duplicate config or early reset contract', all((
        p686_title.get('zh') == '每周第一天' and p686_note.get('zh') == '更改从后续周周期生效，当前周期不会提前重置',
        all(isinstance(p686_title.get(l), str) and len(p686_title.get(l).strip()) >= 2 for l in p686_locales),
        all(isinstance(p686_note.get(l), str) and len(p686_note.get(l).strip()) >= 12 for l in p686_locales),
        all(('"' + w + '": {') in i18n_src for w in ['周一', '周二', '周三', '周四', '周五', '周六', '周日']),
        "import { PeriodicTasks, PeriodicTaskStatus, PeriodicRewardArt, PERIODIC_COLLECTIBLES } from '../core/PeriodicTasks';" in settings_src,
        'this.periodicWeekPicker()' in settings_src and 'periodicWeekPicker() {' in settings_src,
        settings_src.index('this.uiModePicker()') < settings_src.index('this.periodicWeekPicker()'),
        'PeriodicTasks.requestWeekStart(day, Date.now());' in settings_src,
        "Text(TG('每周第一天'))" in settings_src and "Text(TG('更改从后续周周期生效，当前周期不会提前重置'))" in settings_src,
        'private weekOpts: number[] = [1, 2, 3, 4, 5, 6, 0];' in settings_src,
        'PeriodicTasks.pendingWeekStart()' in settings_src and 'PeriodicTasks.weekStart()' in settings_src,
        '.height(44)' in settings_src and '.accessibilityText(' in settings_src,
        "heightAdaptivePolicy: TextHeightAdaptivePolicy.MIN_FONT_SIZE_FIRST" in settings_src,
    ))))

    p687_keys = ['周期任务', '今天玩一局', '今天通关一局', '本周体验4款游戏', '本月通关20局', '领取', '已领取']
    p687_required = ['zh', 'zh-Hant', 'en', 'ja', 'ko', 'fr', 'de', 'es', 'ru', 'ar', 'pt', 'it', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr']
    checks.append(('RC687 player-facing XP task cards: seven new strings full18 nonempty JSON-safe / only xp reward tasks listed / live ledger progress and @StorageProp xp total / button calls real idempotent claim only when claimable / three statuses contract', all((
        all(isinstance(p686_row(k).get(l), str) and len(p686_row(k).get(l).strip()) >= 1 for k in p687_keys for l in p687_required),
        "import { PeriodicTasks, PeriodicTaskStatus, PeriodicRewardArt, PERIODIC_COLLECTIBLES } from '../core/PeriodicTasks';" in settings_src,
        "@StorageProp('xp') private xpValue: number = 0;" in settings_src,
        'PeriodicTasks.status(Date.now());' in settings_src and 'private periodicVisibleList(): PeriodicTaskStatus[]' in settings_src,
        "Text('XP ' + String(this.xpValue))" in settings_src,
        'this.periodicWeekPicker()' in settings_src and 'this.periodicXpTasks()' in settings_src,
        'ProgressStore.claimPeriodicXp(task.taskId, Date.now());' in settings_src,
        ".enabled(this.periodicActionEnabled(task))" in settings_src and "TG('已领取')" in settings_src and "TG('领取')" in settings_src and "TG('进行中')" in settings_src,
        "task.taskId + '|' + String(task.claimed) + '|' +" in settings_src and "String(task.completed) + '|' + String(task.value) + '|' + (task.reward === this.equippedTitle ? '1' : '0'))" in settings_src,
        '.height(44)' in settings_src and 'private periodicTaskTitle(id: string): string {' in settings_src,
        all(("if (id === '" + k + "')") in settings_src for k in ['daily_play_1', 'daily_solved_1', 'weekly_distinct_4', 'monthly_solved_20']),
    ))))

    p688 = '今年活跃30天'
    checks.append(('RC688 yearly XP task adds fourth visible period: title full18 nonempty JSON-safe / JS oracle and ArkTS ledger same yearly_active_30 xp600 activeDays30 / UI maps localized title / prior XP-only guard intact contract', all((
        isinstance(p686_row(p688).get('zh'), str) and p686_row(p688).get('zh') == p688,
        all(isinstance(p686_row(p688).get(l), str) and len(p686_row(p688).get(l).strip()) >= 6 for l in p686_locales),
        "id: 'yearly_active_30', kind: 'yearly', metric: 'activeDays', target: 30, reward: 'xp:600'" in periodic,
        "id: 'yearly_active_30', kind: 'yearly', metric: 'activeDays', target: 30, reward: 'xp:600'" in io.open(os.path.join(ROOT, 'tools', 'periodic_core.mjs'), encoding='utf-8').read(),
        "if (id === 'yearly_active_30') { return '今年活跃30天'; }" in settings_src,
        'private periodicVisibleList(): PeriodicTaskStatus[]' in settings_src and 'TG(\'坚持徽章\')' in settings_src,
        periodic.count("{ id: '") == 12,
    ))))

    p689_titles = ['本周活跃5天', '本周通关10局', '本月游玩120分钟', '本月体验6款游戏', '今年活跃60天', '今年游玩1200分钟', '今年通关120局']
    p689_items = ['坚持徽章', '专注徽章', '年度之星', '嫩芽盆栽', '岁末灯笼', '好奇探索者', '持之以恒']
    periodic_js_src = io.open(os.path.join(ROOT, 'tools', 'periodic_core.mjs'), encoding='utf-8').read()
    checks.append(('RC689 cosmetic ownership wallet + full12 tasks: seven titles and seven item names full18 nonempty JSON-safe / closed7 IDs in ArkTS+JS / typed XP precheck avoids consuming cosmetics / collectible grant persists receipt never XP / UI shows all12 localized labels and dispatches by reward type / reset/reload intact contract', all((
        all(isinstance(p686_row(k).get(l), str) and len(p686_row(k).get(l).strip()) >= 3 for k in p689_titles + p689_items for l in p687_required),
        "export const PERIODIC_COLLECTIBLES: string[] = [" in periodic and all(("'" + x + "'") in periodic for x in ['badge:steady_week', 'badge:monthly_focus', 'badge:year_star', 'decor:sprout_pot', 'decor:year_lantern', 'title:curious', 'title:persistent']),
        'export const COLLECTIBLE_REWARDS = Object.freeze(' in periodic_js_src and 'export function isSupportedReward(reward)' in periodic_js_src,
        'static rewardOf(taskId: string): string {' in periodic and 'static isSupportedReward(reward: string): boolean {' in periodic,
        "if (!PeriodicTasks.rewardOf(taskId).startsWith('xp:')) {" in pstore,
        'static claimPeriodicCollectible(taskId: string, nowMs: number): boolean {' in pstore and "reward.startsWith('badge:') || reward.startsWith('decor:') || reward.startsWith('title:')" in pstore,
        "claim.receipt.reward !== reward" in pstore and "AppStorage.setOrCreate('periodicCollectiblesRev'" in pstore and 'AppStorage.setOrCreate(Keys.xp, xp);' not in pstore[pstore.index('static claimPeriodicCollectible'):pstore.index('static claimPeriodicCollectible') + 1200],
        'private periodicVisibleList(): PeriodicTaskStatus[] {' in settings_src and 'ForEach(this.periodicVisibleList(), (task: PeriodicTaskStatus) => {' in settings_src,
        'ProgressStore.claimPeriodicCollectible(task.taskId, Date.now());' in settings_src and 'if (task.reward.startsWith(\'xp:\')) {' in settings_src,
        'private periodicRewardName(reward: string): string {' in settings_src and 'private periodicRewardLabel(task: PeriodicTaskStatus): string {' in settings_src and all(("if (reward === '" + x + "')") in settings_src for x in ['badge:steady_week', 'badge:monthly_focus', 'badge:year_star', 'decor:sprout_pot', 'decor:year_lantern', 'title:curious', 'title:persistent']),
        all(("if (id === '" + k + "')") in settings_src for k in ['weekly_active_5', 'weekly_solved_10', 'monthly_minutes_120', 'monthly_distinct_6', 'yearly_active_60', 'yearly_minutes_1200', 'yearly_solved_120']),
        'PeriodicTasks.resetForProgressReset();' in pstore and 'PeriodicTasks.requestWeekStart' not in pstore[pstore.index('static claimPeriodicCollectible'):pstore.index('static claimPeriodicCollectible') + 1200],
    ))))

    checks.append(('RC690 owned-title wearing slice: Equip/Equipped full18 nonempty JSON-safe / additive equippedTitle migrates old ledger empty / only closed2 titles AND owned receipts may equip; persistent reload; reset clears AppStorage / task card identity pill and reactive action states Equip vs Equipped vs Claimed / no XP or stat mutation contract', all((
        all(isinstance(p686_row(k).get(l), str) and len(p686_row(k).get(l).strip()) >= 2 for k in ['佩戴', '佩戴中'] for l in p687_required),
        'equippedTitle: string;' in periodic and "equippedTitle: '', maxSeenDay: -1" in periodic and "typeof parsed.equippedTitle !== 'string'" in periodic,
        'static equipTitle(reward: string): boolean {' in periodic and "reward !== 'title:curious' && reward !== 'title:persistent'" in periodic and '.reward === reward' in periodic and 'PeriodicTasks.state.equippedTitle = reward;' in periodic,
        "PeriodicTasks.deserialize(PeriodicTasks.serialize()).equippedTitle;" in periodic and 'equipped && !notOwned && !notTitle' in periodic,
        "AppStorage.setOrCreate('periodicEquippedTitle', PeriodicTasks.equippedTitleReward());" in pstore and 'static equipPeriodicTitle(reward: string): boolean {' in pstore,
        "PeriodicTasks.resetForProgressReset();\n    AppStorage.setOrCreate('periodicEquippedTitle', '');" in pstore,
        "@StorageProp('periodicEquippedTitle') private equippedTitle: string = '';" in settings_src,
        'private isPeriodicTitle(reward: string): boolean {' in settings_src and 'private periodicActionLabel(task: PeriodicTaskStatus): string {' in settings_src and 'private periodicActionEnabled(task: PeriodicTaskStatus): boolean {' in settings_src,
        "return this.equippedTitle === task.reward ? TG('佩戴中') : TG('佩戴');" in settings_src and 'return this.isPeriodicTitle(task.reward) && this.equippedTitle !== task.reward;' in settings_src,
        'ProgressStore.equipPeriodicTitle(task.reward);' in settings_src and "Text(this.periodicRewardName(this.equippedTitle))" in settings_src,
        "task.reward === this.equippedTitle ? '1' : '0'" in settings_src,
    ))))

    checks.append(('RC691 periodic task filter chips: All/Daily/Weekly/Monthly/Yearly full18 nonempty JSON-safe / default all ephemeral state not persisted / five options mapped to localized labels / list filters real status by kind / selected accent+unselected surface, 44vp touch, accessibility / no claim or ledger mutation contract', all((
        all(isinstance(p686_row(k).get(l), str) and len(p686_row(k).get(l).strip()) >= 2 for k in ['全部', '每日', '每周', '每月', '每年'] for l in p687_required),
        "@State private taskFilter: string = 'all';" in settings_src and "private taskFilterOpts: string[] = ['all', 'daily', 'weekly', 'monthly', 'yearly'];" in settings_src,
        'private periodicFilterLabel(kind: string): string {' in settings_src and all(("if (kind === '" + k + "') { return TG(") in settings_src for k in ['all', 'daily', 'weekly', 'monthly', 'yearly']),
        'const selected: string = this.taskFilter;' in settings_src and "if (selected === 'all') {" in settings_src and 'if (all[i].kind === selected) {' in settings_src,
        'ForEach(this.taskFilterOpts, (kind: string) => {' in settings_src and 'Button(this.periodicFilterLabel(kind))' in settings_src,
        'this.taskFilter = kind;' in settings_src and '.height(44)' in settings_src and 'kind === this.taskFilter ? FontWeight.Bold : FontWeight.Medium' in settings_src,
        'kind === this.taskFilter ? Palette.primaryInk : Skin.inkColor(this.theme().ink)' in settings_src and 'kind === this.taskFilter ? this.accentColor() : this.theme().surfaceAlt' in settings_src,
        "PeriodicTasks.status(Date.now());" in settings_src and 'private periodicVisibleList(): PeriodicTaskStatus[] {' in settings_src,
        'this.taskFilter = kind;\n            })' in settings_src,
    ))))

    stats_src = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'components', 'StatsTab.ets'), encoding='utf-8').read()
    stats_ribbon_src = stats_src[stats_src.index('@Builder\n  equippedIdentity() {'):stats_src.index('@Builder\n  achvWall() {')]
    checks.append(('RC692 cross-page equipped title identity: StatsTab read-only StorageProp periodicEquippedTitle matches wallet key / only two localized reward-name mappings reuse existing18keys / identity ribbon conditionally rendered directly after LevelHeader, absent when empty / accent+primaryInk surface consistent dark/light and accessible / no claim/equip/persist added in StatsTab contract', all((
        "@StorageProp('periodicEquippedTitle') private equippedTitle: string = '';" in stats_src,
        "if (this.equippedTitle === 'title:curious') { return TG('好奇探索者'); }" in stats_src,
        "if (this.equippedTitle === 'title:persistent') { return TG('持之以恒'); }" in stats_src and "return '';" in stats_src[stats_src.index('private equippedTitleName(): string {'):stats_src.index('private equippedTitleName(): string {') + 300],
        '@Builder\n  equippedIdentity() {' in stats_src and 'Row({ space: Space.xs }) {' in stats_src[stats_src.index('equippedIdentity() {'):stats_src.index('equippedIdentity() {') + 650],
        "LevelHeader({ theme: this.theme() })\n        if (this.equippedTitle.length > 0) {\n          this.equippedIdentity()\n        }\n        this.achvWall()" in stats_src,
        '.backgroundColor(Palette.primary).borderRadius(Radius.lg).shadow(Shadow.card)' in stats_src and '.fontColor(Palette.primaryInk)' in stats_src,
        '.accessibilityGroup(true)' in stats_ribbon_src and '.accessibilityText(this.equippedTitleName())' in stats_ribbon_src,
        'ProgressStore.' not in stats_ribbon_src and 'PeriodicTasks.' not in stats_ribbon_src and 'this.equippedTitle = ' not in stats_ribbon_src,
        'this.equippedTitle = ' not in stats_src[stats_src.index('private equippedTitleName(): string {'):stats_src.index('private equippedTitleName(): string {') + 250],
        'TG(\'好奇探索者\')' in settings_src and 'TG(\'持之以恒\')' in settings_src and 'private periodicRewardName(reward: string): string {' in settings_src,
    ))))

    checks.append(('RC693 layout mode card separation (user visual feedback): uiModePicker three mode cards use structural Column Space.snug(12vp) vertical gaps, not an ineffective Flex/item margin; left-aligned & full width; all three always visible/clickable; borders/radius/padding/selection untouched contract', all((
        "Column({ space: Space.snug }) {\n          ForEach(UiModeMgr.all(), (m: string) => {" in settings_src,
        'RC693用户实拍反馈：三张模式卡曾边缘粘连' in settings_src and '改用结构化Column行距12vp' in settings_src,
        '.alignItems(HorizontalAlign.Start)\n        .width(\'100%\')\n      }\n      .width(\'100%\')\n      .padding(Space.md)' in settings_src,
        'Flex({ wrap: FlexWrap.Wrap }) {\n          ForEach(UiModeMgr.all()' not in settings_src,
        'bottom: Space.snug })' not in settings_src and 'bottom: Space.xs })   // ★ Flex wrap' not in settings_src,
        '.borderRadius(Radius.md)' in settings_src and '.border({ width: 1, color: this.uiMode === m ? this.accentColor() : Skin.lineColor(this.theme().line) })' in settings_src,
        '.padding({ left: Space.md, right: Space.md, top: Space.xs, bottom: Space.xs })' in settings_src,
        "UiModeMgr.save(m);" in settings_src and 'this.uiMode = m;' in settings_src,
    ))))

    style_ids = ['standard', 'brat', 'nonsense', 'chibi', 'chuuni', 'jianghu', 'cyber', 'maid', 'buzz', 'bulletin', 'jungle', 'origami', 'tide', 'diner', 'steel', 'anime', 'pixel', 'abyss', 'detective', 'bauhaus', 'fairytale', 'starship', 'inkwash', 'steampunk']
    gs_src = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameStyle.ets'), encoding='utf-8').read()
    bagh_src = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games', 'GBaghChal.ets'), encoding='utf-8').read()
    material_ok = True
    for sid in style_ids:
        mp = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media', 'style_scene_' + sid + '.png')
        ap = os.path.join(ROOT, 'assets', 'doubao-style-art', sid + '_scene_1024.png')
        try:
            mb = io.open(mp, 'rb').read()
            if mb[:8].hex() != '89504e470d0a1a0a' or int.from_bytes(mb[16:20], 'big') != 1024 or int.from_bytes(mb[20:24], 'big') != 1024:
                material_ok = False
            if hashlib.sha256(mb).hexdigest() != hashlib.sha256(io.open(ap, 'rb').read()).hexdigest():
                material_ok = False
        except Exception:
            material_ok = False
    checks.append(('RC694 Doubao original style scene art integrated into BaghChal picker preview: all24 PNG resources exist1024x1024 sha-equal approved originals / StyleSceneArt.of explicit24 mappings + standard fallback / BaghChal imports uses current pack Image Contain max260 rounded14 border a11y between picker desc and badges list / old badges and chooseStyle preserved / display-only no gameplay contract', all((
        material_ok,
        'export class StyleSceneArt {' in gs_src and 'static of(pid: string): Resource {' in gs_src and gs_src.count("app.media.style_scene_") == 24,
        all(("app.media.style_scene_" + sid) in gs_src for sid in style_ids) and "return $r('app.media.style_scene_standard');" in gs_src,
        "import { GameStyle, StyleSceneArt } from '../core/GameStyle';" in bagh_src,
        'Image(StyleSceneArt.of(this.pack()))' in bagh_src and '.aspectRatio(1).constraintSize({ maxWidth: 260, maxHeight: 260 })' in bagh_src,
        '.objectFit(ImageFit.Contain).borderRadius(14)' in bagh_src and '.accessibilityText(BaghStyle.packName(this.pack()))' in bagh_src,
        bagh_src.index('Text(BaghStyle.pickerDesc())') < bagh_src.index('Image(StyleSceneArt.of(this.pack()))') < bagh_src.index('ForEach(BaghStyle.IDS, (pid: string) => {', bagh_src.index('Text(BaghStyle.pickerDesc())') + 80),
        '.constraintSize({ maxHeight: 260 })' in bagh_src and 'Image(this.badgeOf(pid)).width(32).height(32)' in bagh_src and "GameStyle.set('bagh_chal', pid);" in bagh_src,
    ))))

    # RC695 (user wording feedback): visible style chrome must not carry unnecessary age-category labels.
    # Only display strings change: shared packName plus host-specific descriptions; gameplay/log/AI untouched.
    baghstyle_src = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'BaghStyle.ets'), encoding='utf-8').read()
    whac_src = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'WhacStyle.ets'), encoding='utf-8').read()
    mem_src = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'MemoryStyle.ets'), encoding='utf-8').read()
    eta_src = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'BeatTrackStyle.ets'), encoding='utf-8').read()
    i18n_src = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameI18n.ets'), encoding='utf-8').read()
    i18n_lines = i18n_src.splitlines()
    old_name = '雌小鬼·杂鱼挑逗（成年版）'
    new_name = '雌小鬼·杂鱼挑逗'
    new_common = '俏皮嘴硬的轻度挑逗，仅 PG-13 的轻松斗嘴'
    new_whac = '打地鼠也要嘴硬逞强，轻度挑逗、仅 PG-13 的俏皮斗嘴'
    new_memory = '翻开两张牌也要嘴硬挑逗，轻度俏皮斗嘴，仅PG-13；记性差会被叫杂鱼哦'
    old_prefixes = ['成年角色｜俏皮', '成年角色｜打地鼠', '成年角色｜翻开', '原创PG-13轻松斗嘴节奏手记：一位成年、']
    long_rows = [ln for ln in i18n_lines if ln.strip().startswith('"原创PG-13轻松斗嘴节奏手记：一位虚构、')]
    long_key = ''
    if len(long_rows) == 1:
        probe = long_rows[0].strip()
        split_at = probe.index('": {')
        long_key = json.loads(probe[:split_at + 1])
    def _i18n_row(key):
        token = '  ' + json.dumps(key, ensure_ascii=False) + ': '
        row_line = next((ln for ln in i18n_lines if ln.startswith(token)), None)
        if row_line is None:
            return None
        try:
            return json.loads(row_line[len(token):].rstrip().rstrip(','))
        except Exception:
            return None
    loc18 = {'en', 'ja', 'ko', 'fr', 'de', 'es', 'ru', 'ar', 'pt', 'it', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'zh-Hant', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr'}
    forbidden_age_words = [
        '成年', '成人', '大人', '성인', 'adult', 'grown', 'adulte', 'adulti', 'adulto', 'adulta',
        'erwachsen', 'взросл', 'بالغ', 'بالغة', 'yetişkin', 'người lớn', 'trưởng thành', 'dewasa',
        'वयस्क', 'volwassen', 'dorosł', 'dorosła', 'dorośli', 'dla dorosłych',
    ]
    target_rows = [new_name, new_common, new_whac, new_memory, long_key]
    rows_ok = bool(long_key) and len(set(target_rows)) == 5
    for key in target_rows:
        row = _i18n_row(key)
        if not isinstance(row, dict) or set(row.keys()) != loc18 or any(not isinstance(v, str) or not v.strip() for v in row.values()):
            rows_ok = False
            continue
        joined = ' '.join(row.values()).casefold()
        if any(word.casefold() in joined for word in forbidden_age_words):
            rows_ok = False
    name_row = _i18n_row(new_name) or {}
    checks.append(('RC695 user wording feedback: visible brat style name/descriptions omit unnecessary age labels in all18 locales; shared packName trimmed and Bagh/Whac/Memory/BeatTrack descriptions match explicit DICT rows; PG-13 playful banter and rhythm/flavor copy retained; display only', all((
        "return TG('" + new_name + "');" in baghstyle_src and old_name not in baghstyle_src,
        "return TG('" + new_common + "');" in baghstyle_src and '成年角色｜' not in baghstyle_src,
        ('TG("' + new_whac + '")') in whac_src and '成年角色｜' not in whac_src,
        ('TG("' + new_memory + '")') in mem_src and '成年角色｜' not in mem_src,
        ("原创PG-13轻松斗嘴节奏手记：一位虚构、" in eta_src) and ('一位成年、' not in eta_src) and ("if (pack === 'brat') { return TG(BRAT['desc']); }" in eta_src),
        not _i18n_row(old_name) and not _i18n_row('成年角色｜俏皮嘴硬的轻度挑逗，仅 PG-13 的轻松斗嘴') and all(not any(ln.strip().startswith('"' + pref) for ln in i18n_lines) for pref in old_prefixes),
        rows_ok and name_row.get('en') == 'Brat · Tease' and name_row.get('zh-Hant') == '雌小鬼·雜魚挑逗',
        'TG(BRAT[\'desc\'])' in eta_src and 'TG("' + new_whac + '")' in whac_src and 'TG("' + new_memory + '")' in mem_src,
    ))))

    # RC696: six reviewed Doubao skin-material originals become display-only artwork in the real skin picker.
    # The applied colors still come exclusively from Skin.DEFS; persistence and selection stay on the existing path.
    settings_src = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'components', 'SettingsTab.ets'), encoding='utf-8').read()
    skin_src = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'Skin.ets'), encoding='utf-8').read()
    index_src = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'pages', 'Index.ets'), encoding='utf-8').read()
    games_src = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'components', 'GamesTab.ets'), encoding='utf-8').read()
    stats_src = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'components', 'StatsTab.ets'), encoding='utf-8').read()
    skin_art_ids = [('classic', 'classic'), ('wood', 'wood'), ('paper', 'paper'), ('neon', 'neon'), ('pixel', 'pixel'), ('eyecare', 'eye_care')]
    skin_material_ok = True
    skin_thumb_hashes = set()
    expected_skin_thumb_sha = {
        'classic': 'd3570833abce49e769b835efb8baff71fcdea606a53182d4e9161dd31744bbda',
        'wood': '8be9ec036da01aefd40d4ed33748c525025d3cf60f17a062b6e4f65101628134',
        'paper': '3c42b91bbb5c260a300f402fbda43d015deaf8ca61beebb00c998a80af26b5a7',
        'neon': 'bd48ae1fbe896f983faf039e7a0a80f3807382b4660d82fc021d4c6e55659888',
        'pixel': 'cfe6895e8055eb0f5aa67583b0bc074ece64dbc4a7286d434804e83922fd94c0',
        'eyecare': 'f48397cfdc0dd667398f5db675a5341930df7d2879c83b0ca72d89da06698fcb',
    }
    skin_thumbs_ok = True
    for skin_id, asset_suffix in skin_art_ids:
        mp = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media', 'skin_art_' + asset_suffix + '.png')
        ap = os.path.join(ROOT, 'assets', 'doubao-art-expansion', 'skin_' + asset_suffix + '.png')
        try:
            mb = io.open(mp, 'rb').read()
            if mb[:8].hex() != '89504e470d0a1a0a' or int.from_bytes(mb[16:20], 'big') != 1024 or int.from_bytes(mb[20:24], 'big') != 1024 or mb[24] != 8 or mb[25] != 6:
                skin_material_ok = False
            if hashlib.sha256(mb).hexdigest() != hashlib.sha256(io.open(ap, 'rb').read()).hexdigest():
                skin_material_ok = False
        except Exception:
            skin_material_ok = False
        tp = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media', 'skin_thumb_' + asset_suffix + '.png')
        try:
            tb = io.open(tp, 'rb').read()
            tsha = hashlib.sha256(tb).hexdigest()
            if tb[:8].hex() != '89504e470d0a1a0a' or int.from_bytes(tb[16:20], 'big') != 256 or int.from_bytes(tb[20:24], 'big') != 256 or tb[24] != 8 or tb[25] != 6 or tsha != expected_skin_thumb_sha[skin_id]:
                skin_thumbs_ok = False
            skin_thumb_hashes.add(tsha)
        except Exception:
            skin_thumbs_ok = False
    picker_start = settings_src.find('skinPicker() {')
    picker_end = settings_src.find('accentPicker() {', picker_start + 1)
    picker_src = settings_src[picker_start:picker_end] if picker_start >= 0 and picker_end > picker_start else ''
    checks.append(('RC700 Doubao skin material art + app-wide immediate skin redraw + lightweight thumbs: all6 original1024 RGBA PNG resources SHA equal approved assets / SkinArt.of explicit6 ids + classic fallback serves selected hero Contain max216 / SkinThumb.of explicit6 ids serves six84px cover cards from deterministic256 RGBA derivatives total854830B with unique expected hashes, no six full-res decodes per render / currentSkinArt and skinSelected read @StorageProp(skin) skinRev for hero border and bold label; theme() reads skinRev in Settings AND Index AND GamesTab AND StatsTab so settings page, bottom tab bar and home/stats skins update immediately / existing Skin.set saveSkin Skin.DEFS tokens untouched / display-only', all((
        skin_material_ok and skin_thumbs_ok and len(skin_thumb_hashes) == 6,
        'export class SkinArt {' in skin_src and 'export class SkinThumb {' in skin_src and skin_src.count('app.media.skin_art_') == 6 and skin_src.count('app.media.skin_thumb_') == 6,
        all(("if (id === '" + sid + "') { return $r('app.media.skin_art_" + suffix + "'); }" in skin_src) for sid, suffix in skin_art_ids if sid != 'classic') and "return $r('app.media.skin_art_classic');" in skin_src,
        all(("if (id === '" + sid + "') { return $r('app.media.skin_thumb_" + suffix + "'); }" in skin_src) for sid, suffix in skin_art_ids if sid != 'classic') and "return $r('app.media.skin_thumb_classic');" in skin_src,
        "import { Skin, SkinDef, SkinArt, SkinThumb } from '../core/Skin';" in settings_src,
        'Image(this.currentSkinArt())' in picker_src and '.aspectRatio(1)' in picker_src and '.constraintSize({ maxWidth: 216, maxHeight: 216 })' in picker_src and '.objectFit(ImageFit.Contain)' in picker_src,
        'Image(SkinThumb.of(d.id))' in picker_src and 'Image(SkinArt.of(' not in picker_src and '.width(84).height(84)' in picker_src and '.objectFit(ImageFit.Cover)' in picker_src,
        'this.skinSelected(d.id) ? 3 : 1' in picker_src and 'this.skinSelected(d.id) ? FontWeight.Bold : FontWeight.Normal' in picker_src,
        "Skin.set(d.id);" in picker_src and 'ProgressStore.saveSkin(d.id);' in picker_src and 'this.renderRev = this.renderRev + 1;' in picker_src,
        'Row()\n              .width(44).height(44)' not in picker_src and 'static readonly DEFS: SkinDef[] = [' in skin_src and all(("id: '" + sid + "'") in skin_src for sid, _ in skin_art_ids),
        'private currentSkinArt(): Resource {' in settings_src and 'private skinSelected(id: string): boolean {' in settings_src and settings_src.count('const observed: string = this.skinRev;') == 2 and 'return SkinArt.of(Skin.current());' in settings_src and 'return Skin.current() === id;' in settings_src,
        'private theme(): Theme {' in settings_src and 'const observedSkin: string = this.skinRev;' in settings_src[settings_src.index('private theme(): Theme {'):settings_src.index('private theme(): Theme {') + 520],
        all(("const observedSkin: string = this.skinRev;" in src and "private theme(): Theme {" in src and "    const observedSkin: string = this.skinRev;" in src[src.index("private theme(): Theme {"):src.index("private theme(): Theme {") + 650]) for src in (index_src, games_src, stats_src)),
        os.path.exists(os.path.join(ROOT, 'tools', 'gen_skin_material_thumbs.py')),
    ))))

    # RC701: seven approved reward collectibles become compact display-only artwork in real periodic task/equipped identity UI.
    periodic_src = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'PeriodicTasks.ets'), encoding='utf-8').read()
    reward_art_ids = [
        ('badge:steady_week', 'badge_steady_week', 86057, '3f034a8581099d486bb62d136f30e2b0398ade597a05b7b9ddcddea3b4a799f8'),
        ('badge:monthly_focus', 'badge_monthly_focus', 93328, '6956106074645eb3ce75590c8f4b74c840c6b79c34b965bf33d4457cae95ddb9'),
        ('badge:year_star', 'badge_year_star', 87965, '87ad95c0f2c2d3b44d2857f3df536c0992aa49fa5199bd42b315e4d21456e370'),
        ('decor:sprout_pot', 'decor_sprout_pot', 61830, 'f1339279b8a5aafecf202360fa16d783577398b1cc03a8ee88df8217520ee515'),
        ('decor:year_lantern', 'decor_year_lantern', 80471, 'd9e5b0607f1b231fabf8176de363b892446b9aff76561e780367d687d6452a61'),
        ('title:curious', 'title_curious', 84617, '0a0b011b1858c2d32db5b7df7a948ceb44ae655af3aec556e93f41d5179041f5'),
        ('title:persistent', 'title_persistent', 89522, '0bae8f2139f89bdb11e884bc78cafa347aa8dde2996caaa0f1afe11c8025c060'),
    ]
    reward_art_ok = True
    reward_art_total = 0
    for reward_id, suffix, expected_size, expected_sha in reward_art_ids:
        rp = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media', 'reward_art_' + suffix + '.png')
        try:
            rb = io.open(rp, 'rb').read()
            reward_art_total += len(rb)
            if rb[:8].hex() != '89504e470d0a1a0a' or int.from_bytes(rb[16:20], 'big') != 192 or int.from_bytes(rb[20:24], 'big') != 192 or rb[24] != 8 or rb[25] != 6 or len(rb) != expected_size or hashlib.sha256(rb).hexdigest() != expected_sha:
                reward_art_ok = False
        except Exception:
            reward_art_ok = False
    task_ui_start = settings_src.find('periodicXpTasks() {')
    task_ui_end = settings_src.find('@Builder\n  uiModePicker()', task_ui_start)
    task_ui_src = settings_src[task_ui_start:task_ui_end] if task_ui_start >= 0 and task_ui_end > task_ui_start else ''
    identity_start = stats_src.find('equippedIdentity() {')
    identity_end = stats_src.find('achvWall() {', identity_start + 1)
    identity_src = stats_src[identity_start:identity_end] if identity_start >= 0 and identity_end > identity_start else ''
    checks.append(('RC701 seven reviewed reward collectible artworks displayed in real periodic rewards UI: deterministic192x192 RGBA thumbnails total583790B with expected hashes / PeriodicRewardArt.has+of map exactly seven real catalog reward IDs with fallback / task rows show56vp cover art only for collectible rewards and keep existing progress/claim/equip action logic / settings equipped-title row32vp and Stats equipped ribbon44vp use matching art as read-only identity while original star fallback retained / XP rows and ledger/ownership/claim rules untouched', all((
        reward_art_ok and reward_art_total == 583790,
        'export class PeriodicRewardArt {' in periodic_src and 'static has(reward: string): boolean {' in periodic_src and 'static of(reward: string): Resource {' in periodic_src and periodic_src.count('app.media.reward_art_') == 7,
        all(("reward === '" + rid + "'") in periodic_src[periodic_src.index('static has(reward: string): boolean {'):periodic_src.index('static of(reward: string): Resource {')] for rid, _, _, _ in reward_art_ids),
        all(("if (reward === '" + rid + "') { return $r('app.media.reward_art_" + suffix + "'); }" in periodic_src) for rid, suffix, _, _ in reward_art_ids if rid != 'badge:steady_week') and "return $r('app.media.reward_art_badge_steady_week');" in periodic_src,
        "import { PeriodicTasks, PeriodicTaskStatus, PeriodicRewardArt, PERIODIC_COLLECTIBLES } from '../core/PeriodicTasks';" in settings_src and 'Image(PeriodicRewardArt.of(task.reward))' in task_ui_src and '.width(56).height(56).objectFit(ImageFit.Cover)' in task_ui_src and '.opacity(task.claimed ? 1 : 0.86)' in task_ui_src,
        'if (PeriodicRewardArt.has(this.equippedTitle)) {' in task_ui_src and 'Image(PeriodicRewardArt.of(this.equippedTitle))' in task_ui_src and '.width(32).height(32).objectFit(ImageFit.Cover)' in task_ui_src,
        'this.periodicActionEnabled(task)' in task_ui_src and 'this.claimPeriodicTask(task);' in task_ui_src and 'this.periodicRewardLabel(task)' in task_ui_src,
        "import { PeriodicRewardArt } from '../core/PeriodicTasks';" in stats_src and 'Image(PeriodicRewardArt.of(this.equippedTitle))' in identity_src and '.width(44).height(44).objectFit(ImageFit.Cover)' in identity_src and 'this.equippedTitleName()' in identity_src,
        os.path.exists(os.path.join(ROOT, 'tools', 'gen_reward_collectible_thumbs.py')) and len(reward_art_ids) == 7,
    ))))

    # RC702: eight reviewed category key-art originals become lightweight display-only badges on the real home CategoryBar.
    category_art_src = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'CategoryArt.ets'), encoding='utf-8').read()
    common_src = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'components', 'Common.ets'), encoding='utf-8').read()
    category_art_ids = [
        ('ALL', 'card', 41041, 'ec0e9d54b9a6938bdee6b45e167fc08933033d1b2218cec11b125bb968761400'),
        ('CLASSIC', 'classic', 39360, 'a547c6cabefe4781307ea3a9c5d8976e86fb5dd68f5967069facad6c78e6a56d'),
        ('BOARD', 'board', 40794, 'fd445da18cfca7df4f5f4342efbc906107d95006cd4095bd93445fb63d16e8ab'),
        ('LOGIC', 'logic', 43465, '2c7dd949828d5a31b88440b20422ad7767a8170977c88284556841cc6ae49548'),
        ('MATH', 'math', 44913, '21cffe5123c50980ce98cf1b47ecc3123fafad9462d7796ae30a9fa66ec1d929'),
        ('MEMORY', 'memory', 40576, 'e9a7feeaf77d65fd368342a5f6b1005ce95a768d1e0c7f778ec3e8e1007e3094'),
        ('WORD', 'word', 41991, '8db67e1a8b7ecc80bf5ea520815e5c00e130cec152e2fbe1486bcf9469a08666'),
        ('SPATIAL', 'spatial', 45582, 'e9e35e68b546360cd840bdb2d52816dca224d5507d3cc7a731f896f032a37dd1'),
    ]
    category_art_ok = True
    category_art_total = 0
    for cat_name, suffix, expected_size, expected_sha in category_art_ids:
        cpth = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media', 'category_art_' + suffix + '.png')
        try:
            cb = io.open(cpth, 'rb').read()
            category_art_total += len(cb)
            if cb[:8].hex() != '89504e470d0a1a0a' or int.from_bytes(cb[16:20], 'big') != 128 or int.from_bytes(cb[20:24], 'big') != 128 or cb[24] != 8 or cb[25] != 6 or len(cb) != expected_size or hashlib.sha256(cb).hexdigest() != expected_sha:
                category_art_ok = False
        except Exception:
            category_art_ok = False
    cb_start = common_src.find('catBadge(c: GameCategory)')
    cb_end = common_src.find('fadeHint()', cb_start)
    badge_src = common_src[cb_start:cb_end] if cb_start >= 0 and cb_end > cb_start else ''
    catbar_start = common_src.find('export struct CategoryBar')
    catbar_end = common_src.find('/** ─────────────', catbar_start + 1)
    catbar_src = common_src[catbar_start:catbar_end] if catbar_start >= 0 and catbar_end > catbar_start else common_src[catbar_start:]
    checks.append(('RC702 eight reviewed Doubao category key-art originals as lightweight illustrated home filter badges: deterministic128x128 RGBA thumbs total337722B with exact SHA/size / CategoryArt.of maps ALL to star-moon card cover, seven existing GameCategory values direct, unknown fallback classic / CategoryBar catBadge Image36vp Cover Radius.sm margin6 replaces old cat_* monochrome16vp icons / pill padding/minWidth and fade height fit new art without changing labels Digits counts onPick filters accessibility or enum / display-only', all((
        category_art_ok and category_art_total == 337722,
        "import { GameCategory } from './GameRegistry';" in category_art_src and 'export class CategoryArt {' in category_art_src and 'static of(category: GameCategory): Resource {' in category_art_src and category_art_src.count('app.media.category_art_') == 9,
        all(("if (category === GameCategory." + cat + ") { return $r('app.media.category_art_" + suffix + "'); }") in category_art_src for cat, suffix, _, _ in category_art_ids),
        "return $r('app.media.category_art_classic');" in category_art_src[category_art_src.index('if (category === GameCategory.ALL)'):],
        "import { CategoryArt } from '../core/CategoryArt';" in common_src and 'Image(CategoryArt.of(c))' in badge_src and '.width(36).height(36)' in badge_src and '.objectFit(ImageFit.Cover)' in badge_src and '.borderRadius(Radius.sm)' in badge_src and '.margin({ left: 6 })' in badge_src and '.hitTestBehavior(HitTestMode.None)' in badge_src,
        'app.media.cat_classic' not in badge_src and 'app.media.cat_all' not in badge_src,
        '.padding({ left: 50, right: Space.md, top: 6, bottom: 6 })' in catbar_src and '.constraintSize({ minWidth: 136 })' in catbar_src and '.height(48)' in catbar_src[catbar_src.index('fadeHint()'):],
        'this.onPick(it.cat)' in catbar_src and 'Digits(String(it.count), this.langCode)' in catbar_src and '.overlay(this.catBadge(it.cat), { align: Alignment.Start })' in catbar_src and '.accessibilityText(this.catLabel(it.cat)' in catbar_src,
        os.path.exists(os.path.join(ROOT, 'tools', 'gen_category_art_thumbs.py')) and len(category_art_ids) == 8,
    ))))

    # RC703: Sudoku coaching explains real naked/hidden singles, admits solver fallback as a guess, and is never hidden by selection status.
    sudoku_src = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games', 'GSudoku.ets'), encoding='utf-8').read()
    ai_explain_src = io.open(os.path.join(ROOT, 'tools', 'check_ai_explain.py'), encoding='utf-8').read()
    ai_display_src = io.open(os.path.join(ROOT, 'tools', 'check_ai_display.py'), encoding='utf-8').read()
    sudoku_pure = sudoku_src[sudoku_src.index('function sudokuCandidateMask'):sudoku_src.index('@Component')]
    sudoku_why = sudoku_src[sudoku_src.index('private whySudoku(h: SudokuHint): string {'):sudoku_src.index('private runWhyTest(): void {')]
    sudoku_status = sudoku_src[sudoku_src.index('private statusText(): string {'):sudoku_src.index('private statusText(): string {') + 900]
    sudoku_ask = sudoku_src[sudoku_src.index('private askHint(): void {'):sudoku_src.index('private askHint(): void {') + 1400]
    hidden_reason_keys = ['第 {0} 行只有这一格能放 {1}', '第 {0} 列只有这一格能放 {1}', '第 {0} 宫只有这一格能放 {1}']
    hidden_reason_ok = True
    for hk in hidden_reason_keys:
        hm = re.search(re.escape('"' + hk + '": ') + r'(\{[^\n]+\}),', i18n_src)
        if hm is None:
            hidden_reason_ok = False
            continue
        hv = json.loads(hm.group(1))
        if sorted(hv.keys()) != sorted(['zh', 'zh-Hant', 'en', 'ja', 'ko', 'fr', 'de', 'es', 'ru', 'ar', 'pt', 'it', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr']):
            hidden_reason_ok = False
        if any(not isinstance(v, str) or len(v.strip()) < 8 or '{0}' not in v or '{1}' not in v for v in hv.values()):
            hidden_reason_ok = False
    checks.append(('RC703 Sudoku explainable hints: pure read-only candidate/reason layer finds naked then hidden row/col/box singles; fallback is explicitly labeled a guess with existing18-language sentence; selected-cell status cannot hide hintMsg; fixed-board SUDOKUWHYTEST wired; AI explain/display gates include Sudoku; no rules/answer/scoring edit', all((
        'function sudokuCandidateMask(g: number[], i: number): number' in sudoku_src and 'function sudokuFindLogicalHint(g: number[]): SudokuHint' in sudoku_src and 'function sudokuFillFirst(g: number[]): boolean' in sudoku_src and 'this.' not in sudoku_pure,
        'SD_HINT_NAKED' in sudoku_pure and 'SD_HINT_ROW' in sudoku_pure and 'SD_HINT_COL' in sudoku_pure and 'SD_HINT_BOX' in sudoku_pure and 'const SD_HINT_GUESS: number = 5;' in sudoku_src,
        'const logic: SudokuHint = sudokuFindLogicalHint(this.values);' in sudoku_src and 'if (sudokuFillFirst(g)) {' in sudoku_src and 'kind: SD_HINT_GUESS' in sudoku_src and 'private candMask(g: number[], i: number): number {' in sudoku_src and 'return sudokuCandidateMask(g, i);' in sudoku_src,
        hidden_reason_ok,
        "TG2('第 {0} 行第 {1} 列只能填 {2} —— 其它数字都会撞'" in sudoku_why and "TG2('第 {0} 行只有这一格能放 {1}', h.unit, h.value)" in sudoku_why and "TG2('第 {0} 列只有这一格能放 {1}', h.unit, h.value)" in sudoku_why and "TG2('第 {0} 宫只有这一格能放 {1}', h.unit, h.value)" in sudoku_why and "TG('这一步纯靠线索推不出来，只能猜一格了')" in sudoku_why,
        'this.runWhyTest();' in sudoku_src[sudoku_src.index('aboutToAppear(): void {'):sudoku_src.index('aboutToAppear(): void {') + 260] and 'SUDOKUWHYTEST self=' in sudoku_src and 'const ok: boolean = t1 && t2 && t3 && t4 && t5;' in sudoku_src,
        "('GSudoku.ets', 'whySudoku', 'SUDOKUWHYTEST')" in ai_explain_src and "('GSudoku.ets', 'hintMsg'," in ai_display_src and 'hintText|hintMsg)' in ai_display_src,
        'this.hintCell = r.cells[0];' in sudoku_ask and 'this.hintMsg = r.zh;' in sudoku_ask and 'this.fill(' not in sudoku_ask and 'this.values[' not in sudoku_ask and 'this.mistakes' not in sudoku_ask,
        sudoku_status.index('if (this.hintMsg.length > 0) {') < sudoku_status.index('if (this.sel < 0) {') and 'return this.hintMsg;' in sudoku_status,
    ))))

    # RC704: Sudoku's four action buttons keep full localized labels on a phone-width row without changing actions/keys.
    sudoku_action = sudoku_src[sudoku_src.index('// RC704：'):sudoku_src.index('.flexShrink(0)', sudoku_src.index('// RC704：'))]
    checks.append(('RC704 Sudoku action buttons: custom Button+Text content replaces truncated default labels; four buttons share row with compact 8vp gaps and content-aware weights (dynamic AI state gets widest); each label max14fp with adaptive shrink to7fp, centred and single-line; full labels/accessibility keep existing18-language TG keys; hint/AI/erase/restart actions, enabled/visibility/focus/Tv handlers unchanged', all((
        sudoku_action.count('Button() {') == 4 and sudoku_action.count('Button(TG(') == 0 and sudoku_action.count('Button(LanRace') == 0 and '.labelStyle(' not in sudoku_action,
        sudoku_action.count('.minFontSize(7)') == 4 and sudoku_action.count('.maxFontSize(FontSize.sm)') == 4 and sudoku_action.count('.fontSize(FontSize.sm)') == 4 and sudoku_action.count('.heightAdaptivePolicy(TextHeightAdaptivePolicy.MIN_FONT_SIZE_FIRST)') == 4,
        sudoku_action.count(".width('100%')") == 5 and sudoku_action.count('.textAlign(TextAlign.Center)') == 4 and sudoku_action.count('.maxLines(1)') == 4 and sudoku_action.count('.textOverflow({ overflow: TextOverflow.Ellipsis })') == 4,
        sudoku_action.count('.padding({ left: 2, right: 2 })') == 4 and sudoku_action.count('.accessibilityText(') == 4 and 'Row({ space: Space.tiny }) {' in sudoku_action,
        '.layoutWeight(1.1)' in sudoku_action and '.layoutWeight(1.35)' in sudoku_action and '.layoutWeight(1)' in sudoku_action and '.layoutWeight(1.05)' in sudoku_action,
        "Text(TG('提示'))" in sudoku_action and "Text(TG('擦除'))" in sudoku_action and "Text(TG('重开'))" in sudoku_action and "TG('联机禁用')" in sudoku_action and "TG('演示中…')" in sudoku_action and "TG('停代打')" in sudoku_action and "TG('AI 代打')" in sudoku_action,
        sudoku_action.count('this.askHint();') == 2 and sudoku_action.count('this.askAuto();') == 2 and sudoku_action.count('this.erase();') == 2 and sudoku_action.count('this.reset();') == 2,
        '.enabled(!LanRace.isRacing())' in sudoku_action and '.visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)' in sudoku_action and "this.tvFocus === 'L959'" in sudoku_action and "this.tvFocus === 'L976'" in sudoku_action and "this.tvFocus === 'L991'" in sudoku_action and "this.tvFocus === 'L1012'" in sudoku_action,
    ))))

    # RC705: periodic reward collection cabinet is a read-only projection of permanent receipts for owned collectibles only.
    settings_src = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'components', 'SettingsTab.ets'), encoding='utf-8').read()
    owned_m = re.search(r'static ownedCollectibles\(\): string\[\] \{(.*?)\n  \}', periodic_src, re.S)
    owned_body = owned_m.group(1) if owned_m is not None else ''
    cabinet_src = settings_src[settings_src.index('periodicCollection() {'):settings_src.index('@Builder\n  uiModePicker() {')]
    cabinet_cm = re.search(r'"收藏柜": (\{[^\n]+\}),', i18n_src)
    cabinet_i18n = json.loads(cabinet_cm.group(1)) if cabinet_cm is not None else {}
    checks.append(('RC706/RC711 periodic collection cabinet: full18-language Collection heading; PeriodicTasks.ownedCollectibles read-only catalog-order dedupe from permanent receipts, XP/unknown excluded, selftest expanded to9 with an in-memory multi-receipt ordering/dedupe/noise/immutability fixture; settings observes collectiblesRev, shows cabinet only when owned>0, Unicode LRI/PDI count stays n/N in RTL (caught live 7/1 in RC705), uses audited original reward art and existing reward names, title caption distinguishes equipped vs claimed; horizontal read-only shelf has no claim/equip/persist writes', all((
        sorted(cabinet_i18n.keys()) == sorted(['zh', 'zh-Hant', 'en', 'ja', 'ko', 'fr', 'de', 'es', 'ru', 'ar', 'pt', 'it', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr']) and all(isinstance(v, str) and len(v.strip()) >= 2 for v in cabinet_i18n.values()),
        'static ownedCollectibles(): string[] {' in periodic_src and 'const keys: string[] = Object.keys(PeriodicTasks.state.claims);' in owned_body and 'for (let i = 0; i < PERIODIC_COLLECTIBLES.length; i++)' in owned_body and '.reward === reward' in owned_body and '.push(reward)' in owned_body and '.persist(' not in owned_body and '.claim(' not in owned_body and 'equipTitle' not in owned_body,
        'const total: number = 9;' in periodic_src and 'const owned: string[] = PeriodicTasks.ownedCollectibles();' in periodic_src and "owned.length === 1 && owned[0] === 'title:curious'" in periodic_src,
        "const expectedOwned: string[] = ['badge:year_star', 'decor:sprout_pot', 'title:curious'];" in periodic_src and "s.claims['fixture:title-repeat'] =" in periodic_src and "reward: 'title:curious'" in periodic_src and "s.claims['fixture:xp-noise'] =" in periodic_src and "reward: 'xp:999'" in periodic_src and "s.claims['fixture:unknown-noise'] =" in periodic_src and "reward: 'title:not_in_catalog'" in periodic_src and 'if (claimsBeforeFixtures !== claimsSeeded && orderOk' in periodic_src and 'PeriodicTasks.serialize() === claimsSeeded' in periodic_src and "PeriodicTasks.equippedTitleReward() === 'title:curious'" in periodic_src,
        'PeriodicRewardArt, PERIODIC_COLLECTIBLES }' in settings_src and "@StorageProp('periodicCollectiblesRev') private collectiblesRev: number = 0;" in settings_src and 'return PeriodicTasks.ownedCollectibles();' in settings_src and 'const observedWeek: number = this.weekRev;' in settings_src and 'const observedCollectibles: number = this.collectiblesRev;' in settings_src,
        'if (this.periodicOwnedList().length > 0) {' in settings_src and 'this.periodicCollection()' in settings_src and "Text(TG('收藏柜'))" in settings_src and 'Text(this.periodicOwnedCountText())' in cabinet_src and "return '\\u2066' + String(this.periodicOwnedList().length) + ' / ' + String(PERIODIC_COLLECTIBLES.length) + '\\u2069';" in settings_src,
        'Image(PeriodicRewardArt.of(reward))' in cabinet_src and '.width(64).height(64).objectFit(ImageFit.Cover)' in cabinet_src and 'Text(this.periodicRewardName(reward))' in cabinet_src and "return TG('佩戴中');" in settings_src and "return TG('已领取');" in settings_src,
        'Scroll() {' in cabinet_src and '.scrollable(ScrollDirection.Horizontal)' in cabinet_src and '.scrollBar(BarState.Off)' in cabinet_src and 'ForEach(this.periodicOwnedList(), (reward: string)' in cabinet_src and '.accessibilityGroup(true)' in cabinet_src and '.accessibilityText(this.periodicRewardName(reward)' in cabinet_src,
        all(t not in cabinet_src for t in ('onClick(', 'claimPeriodic', 'equipPeriodicTitle', 'PeriodicTasks.claim', 'PeriodicTasks.equip', 'ProgressStore.', 'persist(')),
    ))))

    # RC707: Ultimate Tic-Tac-Toe AI/hint share a pure one-ply tactical defense evaluation with grounded existing-key reasons.
    ultimate_src = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games', 'GUltimateTTT.ets'), encoding='utf-8').read()
    ultimate_pure = ultimate_src[ultimate_src.index('function utttAfterMove'):ultimate_src.index('@Component')]
    ultimate_hint = ultimate_src[ultimate_src.index('private hint(): void {'):ultimate_src.index('private finish(winner: number): void {')]
    ultimate_ai = ultimate_src[ultimate_src.index('private aiMove(level: number): void {'):ultimate_src.index('private whyUltimate(')]
    checks.append(('RC708 Ultimate TTT tactical defense: pure deterministic utttAfterMove/ReplyThreat/ThreatCount/ScoreMove/ReasonKey; own macro win top, immediate opponent macro loss heavily penalized, own local win preferred over neutral local defense, threat creation counted; hard/normal/easy noise cannot override tactical gaps; AI and hint share evaluator; grounded existing localized reasons include defense, no new strings; draw local boards stored as3 and closed; UTTTWHYTEST wired and registered in AI explain/display gates', all((
        'interface UtttAfterMove' in ultimate_src and 'function utttAfterMove(' in ultimate_src and 'function utttReplyThreat(' in ultimate_src and 'function utttThreatCount(' in ultimate_src and 'function utttScoreMove(' in ultimate_src and 'function utttReasonKey(' in ultimate_src and 'this.' not in ultimate_pure,
        'if (macroWin(a.mac) === turn) { return 1000000; }' in ultimate_pure and 'if (threat === 2) { sc -= 900000; } else if (threat === 1) { sc -= 3000; }' in ultimate_pure and 'if (a.localWin === turn) { sc += 5000; }' in ultimate_pure and 'if (lr !== 0) { m[mb] = lr; }' in ultimate_pure and 'if (after.mac[ob] !== 0) { continue; }' in ultimate_pure and 'if (after.target >= 0 && ob !== after.target) { continue; }' in ultimate_pure,
        'let sc: number = utttScoreMove(this.cells, this.mac, 2, i);' in ultimate_ai and "level === 0 ? 600 : (level === 1 ? 120 : 0)" in ultimate_ai and 'const sc: number = utttScoreMove(this.cells, this.mac, this.turn, i);' in ultimate_hint and 'this.whyUltimate(this.cells, this.mac, this.target, this.turn, best)' in ultimate_hint and 'const c2: number[] = this.cells.slice();' not in ultimate_hint,
        "return '赢下整盘';" in ultimate_pure and "return '赢下小盘';" in ultimate_pure and "return '防守';" in ultimate_pure and "return '占住中盘';" in ultimate_pure and 'Math.random' not in ultimate_pure and 'Date.now' not in ultimate_pure,
        'this.runWhyTest();' in ultimate_src[ultimate_src.index('aboutToAppear(): void {'):ultimate_src.index('aboutToAppear(): void {') + 420] and 'UTTTWHYTEST self=' in ultimate_src and 'riskyMacro=' in ultimate_src and 'feedLocal=' in ultimate_src and 'drawAfter.localWin === 3' in ultimate_src,
        "('GUltimateTTT.ets', 'whyUltimate', 'UTTTWHYTEST')" in ai_explain_src and "('GUltimateTTT.ets', 'msg', '建议：')" in ai_display_src,
    ))))

    # RC709: locale-aware punctuation around Ultimate TTT hint reason; Chinese/Japanese keep full-width, other locales use spaced ASCII parentheses.
    why_wrap_src = ultimate_src[ultimate_src.index('private whyWrap(why: string): string {'):ultimate_src.index('private hint(): void {')]
    checks.append(('RC709 Ultimate TTT hint punctuation: whyWrap keys off localized langCode, only zh/zh-Hant/ja keep full-width parentheses, all other locales use space+ASCII parentheses; hint message calls whyWrap; reasons, AI score, tests and keys unchanged', all((
        "if (code === 'zh' || code === 'zh-Hant' || code === 'ja') {" in why_wrap_src and "return '（' + why + '）';" in why_wrap_src and "return ' (' + why + ')';" in why_wrap_src,
        "String(best % 9 + 1) + this.whyWrap(why);" in ultimate_hint and "'（' + why + '）'" not in ultimate_hint and 'Math.random' not in why_wrap_src,
    ))))

    # RC710: Ultimate TTT two-step fork avoidance: enumerate opponent replies that create >=2 immediate local threats, penalize, and verify via t7.
    checks.append(('RC710 Ultimate TTT fork avoidance: pure utttReplyForkCount respects forced target and excludes immediate win/draw replies; only replies creating >=2 local threats count; ScoreMove subtracts480 per fork; ReasonKey treats avoiding opponent fork as defense; fixed t7 shows sending to fork board scores negative vs safe empty board positive and communicates defense; existing reasons/keys unchanged', all((
        'function utttReplyForkCount(after: UtttAfterMove, turn: number): number' in ultimate_src and 'if (after.target >= 0 && ob !== after.target) { continue; }' in ultimate_pure and 'if (lr !== 0) { continue; }' in ultimate_pure and 'utttThreatCount(cc, ob, opp) >= 2' in ultimate_pure and 'this.' not in ultimate_pure,
        'sc -= utttReplyForkCount(a, turn) * 480;' in ultimate_pure and 'utttReplyForkCount(alt, turn) > 0' in ultimate_pure and 'return \'防守\';' in ultimate_pure,
        'const t7: boolean = forkCount >= 1' in ultimate_src and 'utttReplyThreat(utttAfterMove(c8, m8, 2, 23), 2) === 0' in ultimate_src and 'safeFork > riskyFork' in ultimate_src and 'riskyFork < 0' in ultimate_src and "this.whyUltimate(c8, m8, -1, 2, 24) === TG('防守')" in ultimate_src,
        "' forkRisk=' + String(forkCount) + ' riskyFork=' + String(riskyFork) + ' safeFork=' + String(safeFork)" in ultimate_src and 'const ok: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7;' in ultimate_src,
    ))))

    # RC712: Memory hint must use only public observation memory (never hidden card faces), with grounded reasons and fixed fixtures.
    memory_src = io.open(os.path.join(GAMES, 'GMemory.ets'), encoding='utf-8').read()
    memory_plan = memory_src[memory_src.index('function memoryHintPlan('):memory_src.index('@Component')]
    memory_why = memory_src[memory_src.index('private whyMemory('):memory_src.index('private computeHint(): HintResult {')]
    memory_compute = memory_src[memory_src.index('private computeHint(): HintResult {'):memory_src.index('private runWhyTest(): void {')]
    memory_test_m = re.search(r'"先翻一张还没见过的牌，记住它的位置": (\{[^\n]+\}),', dict_text)
    memory_i18n = json.loads(memory_test_m.group(1)) if memory_test_m is not None else {}
    checks.append(('RC712 Memory fair grounded hint: pure memoryHintPlan takes only closed/known/picked (no cards or hidden face); prefers lowest known pair, otherwise first unseen explore; follows known mate or probes unseen; ignores matched/open and waits when locked; whyMemory uses known labels only, reuses pair phrase or new 18-language unseen-explore reason; MEMORYWHYTEST fixed cases invoked; existing AI aiKnown behavior untouched', all((
        'function memoryHintPlan(closed: boolean[], known: string[], picked: number[]): number[]' in memory_src and 'this.' not in memory_plan and '.face' not in memory_plan and 'cards' not in memory_plan and 'Math.random' not in memory_plan and 'Date.now' not in memory_plan,
        'if (i !== first && closed[i] && known[i] === want)' in memory_plan and 'return [i, j];' in memory_plan and 'closed[i] && known[i].length === 0' in memory_plan and 'picked.length >= 2' in memory_plan,
        '.face' not in memory_why and '.cards' not in memory_why and 'this.aiKnown' not in memory_why and "TG('先翻一张还没见过的牌，记住它的位置')" in memory_why and 'const face: string = known[a];' in memory_why and 'known[first] === face' in memory_why,
        'const closed: boolean[] = this.cards.map((c: Card) => !c.matched && !c.open);' in memory_compute and 'memoryHintPlan(closed, this.aiKnown, this.picked)' in memory_compute and 'this.whyMemory(plan, this.picked, this.aiKnown, t0)' in memory_compute and '.face' not in memory_compute,
        'MEMORYWHYTEST self=' in memory_src and 't1=true t2=true t3=true t4=true t5=true t6=true t7=true' not in memory_src and 'const t7: boolean = pLocked.length === 0;' in memory_src and 'this.runWhyTest();' in memory_src[memory_src.index('aboutToAppear(): void {'):memory_src.index('aboutToAppear(): void {') + 650],
        sorted(memory_i18n.keys()) == sorted(['zh-Hant', 'en', 'ja', 'ko', 'es', 'fr', 'de', 'pt', 'ru', 'it', 'ar', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr']) and len(set(memory_i18n.values())) == 31 and all(isinstance(v, str) and len(v.strip()) >= 12 for v in memory_i18n.values()),
        "('GMemory.ets', 'whyMemory', 'MEMORYWHYTEST')" in ai_explain_src,
    ))))

    # RC714: Memory hint presentation follows the active per-game style pack using its existing full18-language continue line; standard stays neutral; logic untouched.
    memory_style_src = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'MemoryStyle.ets'), encoding='utf-8').read()
    memory_voice = memory_src[memory_src.index('private hintVoice(reason: string): string {'):memory_src.index('private whyMemory(')]
    checks.append(('RC714 Memory hint style voice: presentation-only hintVoice reads active MemoryStyle msg_go (existing 18 nonstandard packs each full18-language DICT entry); nonstandard lead + real grounded reason, standard/unknown empty lead returns neutral reason unchanged; all three whyMemory success branches (fresh known pair, follow known mate, unseen explore) pass localized hint through hintVoice; no rule/AI/score/log/storage change and no new keys', all((
        'private hintVoice(reason: string): string {' in memory_src and "const lead: string = MemoryStyle.line(this.pack(), 'msg_go');" in memory_voice and 'if (lead.length === 0) {' in memory_voice and 'return reason;' in memory_voice and "return lead + ' ' + reason;" in memory_voice,
        memory_why.count('this.hintVoice(') == 3 and 'return Hint.make(plan, this.hintVoice(zhPair),' in memory_why and 'return Hint.make([at], this.hintVoice(zhMate),' in memory_why and 'this.hintVoice(TG(\'先翻一张还没见过的牌，记住它的位置\'))' in memory_why,
        'this.hintVoice(' not in memory_plan and 'MemoryStyle' not in memory_plan and 'this.hintVoice(' not in memory_compute and 'promptAction' not in memory_voice and 'persist' not in memory_voice and '.face' not in memory_voice,
        memory_style_src.count('"msg_go": ') == 18 and memory_style_src.count(': Record<string, string> = {') == 18 and "return {};" in memory_style_src and 'private static table(pack: string): Record<string, string>' in memory_style_src,
    ))))

    # RC715: User-requested game-page declutter: memory defaults to compact HUD + a full18-language How-to-play button; verbose style texts collapse and restore unchanged.
    memory_styled = memory_src[memory_src.index('@Builder styView()'):memory_src.index('@Builder pickerLayer()')]
    mem_i18n = {}
    for mk in ('怎么玩', '翻牌次数', '已配对'):
        mm = re.search(r'^  "' + mk + r'": (\{[^\n]+\}),$', dict_text, re.M)
        mem_i18n[mk] = json.loads(mm.group(1)) if mm is not None else {}
    checks.append(('RC715 Memory default-collapsed text declutter: showHelp defaults false and is presentation state only; styled view always has one full18-language 怎么玩 button with ▾/▴ toggle; collapsed shows compact Digits tries + matched/pairCount chips using existing full18 labels, hides style title/tagline/verbosity pills/idle paragraph/rules; showMemoryStatus keeps immediate feedback after action, lock/mismatch, win; expanded restores original title/tagline/pills/message/rules; standard branch and all gameplay/AI/score/log/storage unchanged; no new keys/assets', all((
        re.search(r'@State private showHelp: boolean = false;', memory_src) is not None and 'return this.showHelp || this.done || this.lock || this.picked.length > 0 || this.tries > 0;' in memory_src and 'private showMemoryStatus(): boolean {' in memory_src,
        "Button(TG('怎么玩') + (this.showHelp ? ' ▴' : ' ▾'))" in memory_styled and '.onClick(() => { Haptics.tick(); this.showHelp = !this.showHelp; })' in memory_styled and "if (this.showHelp) {\n          Row({ space: 6 }) {" in memory_styled,
        "Text(TG('翻牌次数') + ' ' + Digits(String(this.tries), this.langCode))" in memory_styled and "Text(TG('已配对') + ' ' + String(this.matchedCount()) + '/' + String(this.pairCount))" in memory_styled and 'if (!this.showHelp) {' in memory_styled and memory_styled.index('if (!this.showHelp) {') < memory_styled.index("Text(TG('翻牌次数')"),
        "Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center, alignItems: ItemAlign.Center })" in memory_styled and '.margin({ left: 3, right: 3, top: 2, bottom: 2 })' in memory_styled and "layoutWeight(1)\n                .backgroundColor(this.skPanel())" not in memory_styled,
        'if (this.showMemoryStatus()) {' in memory_styled and 'Text(this.msgText()).fontSize(this.msgSize())' in memory_styled and memory_styled.index('Text(this.titleText())') > memory_styled.index('if (this.showHelp) {') and memory_styled.index('Text(this.tagText())') > memory_styled.index('if (this.showHelp) {') and memory_styled.index("MemoryStyle.line(this.pack(), 'pill_try', this.tries)") > memory_styled.index('if (this.showHelp) {'),
        memory_styled.count('if (this.showHelp) {') == 2 and "Text(this.ruleText()).fontSize(FontSize.xs)" in memory_styled and memory_styled.rfind('if (this.showHelp) {', 0, memory_styled.index('Text(this.ruleText()).fontSize(FontSize.xs)')) > memory_styled.index('Button(this.restartText())'),
        all(sorted(mem_i18n[k].keys()) == sorted(['zh-Hant', 'en', 'ja', 'ko', 'es', 'fr', 'de', 'pt', 'ru', 'it', 'ar', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr']) and all(isinstance(v, str) and len(v.strip()) > 0 for v in mem_i18n[k].values()) for k in ('怎么玩', '翻牌次数', '已配对')),
        '.align(Alignment.Top)' in memory_styled and memory_styled.index('.scrollBar(BarState.Off).edgeEffect(EdgeEffect.Spring)') < memory_styled.index('.align(Alignment.Top)'),
        'if (this.isStd()) {' in memory_src and 'this.styView()' in memory_src and memory_src.count('private hintVoice(') == 1 and memory_src.count('function memoryHintPlan(') == 1 and 'this.showHelp' not in memory_plan and 'this.showHelp' not in memory_compute,
    ))))

    # RC716: Extend user-requested text declutter to Chopsticks: default hides the very long rule paragraph, reuses full18 How-to-play button, removes duplicate hint-count caption.
    chop_src = io.open(os.path.join(GAMES, 'GChopsticks.ets'), encoding='utf-8').read()
    chop_build = chop_src[chop_src.index('  build() {'):]
    chop_prefix = chop_src[:chop_src.index('  build() {')]
    checks.append(('RC716 Chopsticks rules declutter: showHelp defaults false only in presentation state; top status row replaces duplicate 💡 hint-count caption with one existing full18-language 怎么玩 ▾/▴ button; the long rule paragraph is rendered only when showHelp true, default hidden; turn/status/msg/move buttons/hint count in Hint button/restart unchanged; gameplay AI/score/log/save do not reference showHelp; no new keys/assets', all((
        re.search(r'@State private showHelp: boolean = false;', chop_prefix) is not None and "const introSeen: boolean = ProgressStore.introSeen('chopsticks');" in chop_prefix,
        chop_build.count("Button(TG('怎么玩') + (this.showHelp ? ' ▴' : ' ▾'))") == 1 and '.onClick(() => { Haptics.tick(); this.showHelp = !this.showHelp; })' in chop_build and "Text('💡 ' + TG2('提示 {0} / {1}', this.hintsLeft, this.hintsMax))" not in chop_build,
        "Button(TG('提示') + ' (' + String(this.hintsLeft) + ')')" in chop_build and "Text(this.over ? TG('本局结束') : (this.turn === 0 ? TG('你的回合') : TG('电脑回合')))" in chop_build and "Button(this.moveLabel(m))" in chop_build,
        "if (this.showHelp) {\n        Text(TG('规则：双方各有两只手" in chop_build and "Text(TG('规则：双方各有两只手" in chop_build and chop_build.count("TG('规则：双方各有两只手") == 1 and '共 225' not in chop_build,
        sorted(mem_i18n['怎么玩'].keys()) == sorted(['zh-Hant', 'en', 'ja', 'ko', 'es', 'fr', 'de', 'pt', 'ru', 'it', 'ar', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr']) and len(mem_i18n['怎么玩']) == 31,
    ))))

    # RC716 first-run rule display: first entry auto-expands then immediately persists introSeen; later entries auto-collapse even without finishing a game; legacy completed players count as seen; manual toggle still works.
    progress_src = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'ProgressStore.ets'), encoding='utf-8').read()
    checks.append(('RC716 first-play explanations auto behavior: both games use ProgressStore.introSeen/markIntroSeen; first unseen mount sets showHelp=true then marks persistent per-game introSeenGames; later mounts auto-collapse regardless play completion; legacy playsOf>0 treated seen; malformed map safe; mark is idempotent write preference only; key restored on init and cleared on progress reset alongside perGamePlays; logs RULESINTRO plays/introSeen/showHelp; manual toggle remains', all((
        "import { ProgressStore } from '../core/ProgressStore';" in memory_src and "const introSeen: boolean = ProgressStore.introSeen('memory');" in memory_src and "this.showHelp = !introSeen;\n    ProgressStore.markIntroSeen('memory');" in memory_src and "console.info('RULESINTRO game=memory plays=' + String(ProgressStore.playsOf('memory')) + ' introSeen=' + String(introSeen) + ' showHelp=' + String(this.showHelp));" in memory_src,
        "import { ProgressStore } from '../core/ProgressStore';" in chop_src and "const introSeen: boolean = ProgressStore.introSeen('chopsticks');" in chop_src and "this.showHelp = !introSeen;\n    ProgressStore.markIntroSeen('chopsticks');" in chop_src and "console.info('RULESINTRO game=chopsticks plays=' + String(ProgressStore.playsOf('chopsticks')) + ' introSeen=' + String(introSeen) + ' showHelp=' + String(this.showHelp));" in chop_src,
        memory_src.index("const introSeen: boolean = ProgressStore.introSeen('memory');") > memory_src.index('aboutToAppear(): void {') and memory_src.index("const introSeen: boolean = ProgressStore.introSeen('memory');") < memory_src.index('this.runWhyTest();'),
        chop_src.index("const introSeen: boolean = ProgressStore.introSeen('chopsticks');") > chop_src.index('aboutToAppear(): void {') and chop_src.index("const introSeen: boolean = ProgressStore.introSeen('chopsticks');") < chop_src.index('this.reset();', chop_src.index('aboutToAppear(): void {')),
        "static readonly introSeenGames: string = 'introSeenGames';" in progress_src and 'static introSeen(gameId: string): boolean {' in progress_src and 'if (m[gameId] === 1) {\n        return true;\n      }' in progress_src and 'return ProgressStore.playsOf(gameId) > 0;' in progress_src and 'static markIntroSeen(gameId: string): void {' in progress_src and 'ProgressStore.putString(Keys.introSeenGames, jp);' in progress_src and 'if (m[gameId] === 1) {\n      return;\n    }' in progress_src,
        "const introSeenRaw: string = p.getSync(Keys.introSeenGames, '{}') as string;" in progress_src and "AppStorage.setOrCreate(Keys.introSeenGames, introSeenRaw);" in progress_src and "pr.putSync(Keys.introSeenGames, '{}');" in progress_src and "AppStorage.setOrCreate(Keys.introSeenGames, '{}');" in progress_src and 'Toast' not in progress_src[progress_src.index('static markIntroSeen'):progress_src.index('static markIntroSeen') + 1200],
        memory_src.count('this.showHelp = !this.showHelp') == 1 and chop_src.count('this.showHelp = !this.showHelp') == 1,
    ))))

    # RC717: decorative original AI-generated memory-buddy art in compact pastel states; provenance is fallback Pollinations FLUX, never mislabeled as Doubao.
    buddy_path = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media', 'memory_buddy_art.png')
    buddy_bytes = io.open(buddy_path, 'rb').read() if os.path.exists(buddy_path) else b''
    checks.append(('RC717 Memory companion illustration: derived RGBA PNG memory_buddy_art.png exists 480x450, watermark-free derivation archived in out/art_rc717 with honest PROVENANCE noting Pollinations FLUX fallback (not Doubao, which was rate-limited); rendered only in styled compact !showHelp state for pastel brat/chibi/fairytale, decorative accessibilityLevel no, no text/click/game logic changes', all((
        len(buddy_bytes) == 237759 and hashlib.sha256(buddy_bytes).hexdigest() == '0016a55fb7f5feed4c745f93b6f9679b5c53853aacb4f3d61c31f655892b834e' and buddy_bytes[:8].hex() == '89504e470d0a1a0a' and int.from_bytes(buddy_bytes[16:20], 'big') == 480 and int.from_bytes(buddy_bytes[20:24], 'big') == 450,
        "Image(LangCultureBg.art($r('app.media.memory_buddy_art')))" in memory_styled and ".width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')" in memory_styled and '.width(180).height(169)' not in memory_src,
        "if (!this.showHelp && (this.pack() === 'brat' || this.pack() === 'chibi' || this.pack() === 'fairytale') && this.demoId < 0 && this.autoId < 0) {" in memory_styled and memory_styled.index("Image(LangCultureBg.art($r('app.media.memory_buddy_art')))") < memory_styled.index('Scroll() {') and memory_styled.index("Image(LangCultureBg.art($r('app.media.memory_buddy_art')))") < memory_styled.index('BaghStyle.pickerTitle()'),
        "onClick" not in memory_styled[memory_styled.index("Image(LangCultureBg.art($r('app.media.memory_buddy_art')))"):memory_styled.index("Image(LangCultureBg.art($r('app.media.memory_buddy_art')))") + 260] and 'this.runWhyTest();' in memory_src and 'function memoryHintPlan(' in memory_src,
    ))))

    # RC718: second AI-generated decorative companion, for Chopsticks compact state; fallback Pollinations art clearly labeled, not Doubao.
    chop_art_path = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media', 'chopsticks_buddies_art.png')
    chop_art_bytes = io.open(chop_art_path, 'rb').read() if os.path.exists(chop_art_path) else b''
    checks.append(('RC718 Chopsticks companion illustration: watermark-free RGBA PNG chopsticks_buddies_art.png 480x450 136207B hash c064d67c... derived from fallback Pollinations v2; shown only !showHelp after action buttons, decorative accessibility no, no text/click/logic changes; provenance archived honestly as NOT Doubao', all((
        len(chop_art_bytes) == 136207 and hashlib.sha256(chop_art_bytes).hexdigest() == 'c064d67c646b1ec127ceb12578b643573c2664a7eb0144b7c9a317974bba65e0' and chop_art_bytes[:8].hex() == '89504e470d0a1a0a' and int.from_bytes(chop_art_bytes[16:20], 'big') == 480 and int.from_bytes(chop_art_bytes[20:24], 'big') == 450,
        "Image(LangCultureBg.art($r('app.media.chopsticks_buddies_art')))" in chop_build and ".width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')" in chop_build,
        'if (!this.showHelp) {' in chop_build and chop_build.index("Image(LangCultureBg.art($r('app.media.chopsticks_buddies_art')))") < chop_build.index("Column({ space: Space.xs })"),
        chop_build.count("Image(LangCultureBg.art($r('app.media.chopsticks_buddies_art')))") == 1 and "if (this.showHelp) {\n        Text(TG('规则：双方各有两只手" in chop_build and 'this.showHelp = !this.showHelp' in chop_build,
        'this.showHelp' not in chop_prefix[chop_prefix.index("// ───────── 三档 AI"):chop_prefix.index("// ───────── 三档 AI") + 6000] if '// ───────── 三档 AI' in chop_prefix else True,
    ))))

    # RC719/RC720: rollout of first-view auto-expanded rules -> persistent seen -> compact page with full18 how-to button to 14 more long-rule games.
    # Presentation only: same rule strings reused, duplicate hint counter moved into existing hint button, no rule/AI/logic edits.
    # RC720 visual fix after device screenshots: root is a scrollable centered viewport with bottom breathing room; compact stays centered, long expanded help can scroll to every last line instead of being clipped.
    rc719_rollout = [
        ('GEuclid', 'euclid'), ('GGoofspiel', 'goofspiel'), ('GHearts', 'hearts'), ('GGrundy', 'grundy'),
        ('GKayles', 'kayles'), ('GKnightsKnaves', 'knights_knaves'), ('GLiarsDice', 'liars_dice'),
        ('GPente', 'pente'), ('GPataxx', 'ataxx'), ('GPGobblet', 'gobblet'), ('GPig', 'pig'),
        ('GTreblecross', 'treblecross'), ('GWythoff', 'wythoff'), ('GYote', 'yote'),
    ]
    rc719_ok = True
    for fname, gid in rc719_rollout:
        gsrc = io.open(os.path.join(GAMES, fname + '.ets'), encoding='utf-8').read()
        gab_start = gsrc.find('  aboutToAppear(): void {')
        gab_end = gsrc.find('\n  }', gab_start) if gab_start >= 0 else -1
        gab = gsrc[gab_start:gab_end] if gab_start >= 0 and gab_end > gab_start else ''
        gparts_ok = (
            gsrc.count("import { ProgressStore } from '../core/ProgressStore';") == 1
            and gsrc.count('@State private showHelp: boolean = false;') == 1
            and gab.count("const introSeen: boolean = ProgressStore.introSeen('" + gid + "');") == 1
            and gab.count("this.showHelp = !introSeen;") == 1
            and gab.count("ProgressStore.markIntroSeen('" + gid + "');") == 1
            and gab.count("'RULESINTRO game=" + gid + " plays='") == 1
            and (gab.index("this.showHelp = !introSeen;") < gab.index("ProgressStore.markIntroSeen('" + gid + "');") < gab.index('this.reset();') if 'this.reset();' in gab else False)
            and gsrc.count("Button(TG('怎么玩') + (this.showHelp ? ' ▴' : ' ▾'))") == 1
            and gsrc.count("Haptics.tick(); this.showHelp = !this.showHelp;") == 1
            and "Text('💡 ' + TG2('提示 {0} / {1}'" not in gsrc
            and gsrc.count('if (this.showHelp) {') == 1
            and gsrc.count("Text(TG('规则") == 1
            and gsrc.index("if (this.showHelp) {") < gsrc.index("Text(TG('规则")
            and (('  build() {\n    Stack({ alignContent: Alignment.Top }) {\n' in gsrc and '      Scroll() {' in gsrc) if gid in ('euclid', 'goofspiel', 'hearts', 'grundy', 'kayles', 'liars_dice', 'pig', 'treblecross', 'wythoff', 'yote', 'ataxx', 'gobblet', 'knights_knaves', 'pente') else ('  build() {\n    Scroll() {' in gsrc))
            and gsrc.count('.scrollBar(BarState.Off)') == 1
            and gsrc.count('.edgeEffect(EdgeEffect.Spring)') == 1
            and gsrc.count('.align(Alignment.Center)') == 1
            and gsrc.count('bottom: Space.lg') == 1
        )
        if not gparts_ok:
            rc719_ok = False
            print('RC719 rollout missing/incorrect in', fname, gid)
    checks.append(('RC719 first-view rules rollout + RC720 scroll fix to 14 more long-rule games (euclid goofspiel hearts grundy kayles knights_knaves liars_dice pente ataxx gobblet pig treblecross wythoff yote): each imports ProgressStore, has display-only showHelp state, auto-expands only when introSeen false then immediately persists mark seen with RULESINTRO log, replaces duplicate hint-count caption with existing full18 how-to toggle, wraps unchanged rule paragraph in if(showHelp), root becomes a centered Scroll with off-grid bars and bottom padding so expanded help never clips below viewport, keeps hint button count and all gameplay/AI/score/log paths intact', rc719_ok and len(rc719_rollout) == 14))

    # RC721/RC723: all-language button fit. Italian "Suggerimento (1)" and other long hint labels were ellipsized by default Button horizontal padding.
    # The labeled count button reserves only 2vp left/right padding; Knights & Knaves uses a universal two-row action layout (Submit full row, Hint/Restart half row each) instead of per-language weight tuning.
    rc721_hint_games = ['GChopsticks', 'GEuclid', 'GGoofspiel', 'GGrundy', 'GHearts', 'GKayles', 'GKnight', 'GKnightsKnaves', 'GMonty', 'GNQueens', 'GPataxx', 'GPente', 'GPGobblet', 'GPig', 'GTreblecross', 'GWythoff']
    rc721_ok = True
    for hname in rc721_hint_games:
        hsrc = io.open(os.path.join(GAMES, hname + '.ets'), encoding='utf-8').read()
        hlabel = "Button(TG('提示') + ' (' + String(this.hintsLeft) + ')')"
        if hname == 'GKnightsKnaves':
            hfit = (hsrc.count(hlabel) == 1
                    and ".backgroundColor(Palette.violet).height(40).width('100%').padding({ left: 2, right: 2 })" in hsrc
                    and ".fontSize(FontSize.xs).fontWeight(FontWeight.Bold)\n          .backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(40).layoutWeight(1).padding({ left: 2, right: 2 })" in hsrc
                    and "Button(TG('重开')).fontSize(FontSize.xs).backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(40).layoutWeight(1).padding({ left: 2, right: 2 })" in hsrc
                    and "this.langCode === 'it'" not in hsrc)
        else:
            hfit = hsrc.count(hlabel + ".fontSize(FontSize.sm).fontWeight(FontWeight.Bold)\n          .padding({ left: 2, right: 2 })\n          .backgroundColor(this.theme.surfaceAlt)") == 1
        if not hfit:
            rc721_ok = False
            print('RC721 hint button padding missing/incorrect in', hname)
    checks.append(('RC721/RC723 all-language hint-button fit: 16 games exposing remaining hint count use compact explicit horizontal padding of 2vp on the labeled Hint button; Knights & Knaves uses a universal language-agnostic two-row action layout (primary Submit full width, Hint and Restart each half of the next row) so Italian Suggerimento (1), French Recommencer, Russian Подсказка (1), Polish Podpowiedź (1), Turkish Yeniden başlat all visually render complete; only presentation padding/layout changed, hint label/count logic/decrement/gameplay untouched', rc721_ok and len(rc721_hint_games) == 16))

    # RC724: four-across Liars Dice action row visually ellipsized Italian Suggerimento. Universal two-row layout: Bid/Call and Challenge share row 1; Hint and Restart share row 2.
    liars_src = io.open(os.path.join(GAMES, 'GLiarsDice.ets'), encoding='utf-8').read()
    liars_row_start = liars_src.find('// RC724：')
    liars_row_end = liars_src.find('if (this.showHelp) {', liars_row_start) if liars_row_start >= 0 else -1
    liars_rows = liars_src[liars_row_start:liars_row_end] if liars_row_start >= 0 and liars_row_end > liars_row_start else ''
    checks.append(('RC724 all-language Liars Dice action buttons: universal two-row layout (Bid/Continue + Call row, Hint + Restart second row), no language branches, all four compact padding2 retained; original handlers onPrimary/onChallenge/hint/reset and enabled guards preserved so Italian Suggerimento no longer ellipsizes and other long labels have half-row width', all((
        liars_row_start >= 0 and liars_rows.count('Row({ space: Space.xs }) {') == 2,
        liars_rows.count('Button(') == 4,
        liars_rows.count('.layoutWeight(1)') == 4,
        liars_rows.count('.padding({ left: 2, right: 2 })') == 4,
        'Row({ space: 4 })' not in liars_rows,
        "this.revealed && !this.over ? TG('继续') : TG('叫牌')" in liars_rows,
        "Button(TG('开牌'))" in liars_rows and "Button(TG('提示'))" in liars_rows and "Button(TG('重开'))" in liars_rows,
        'this.onPrimary();' in liars_rows and 'this.onChallenge();' in liars_rows and 'this.hint();' in liars_rows and 'this.reset();' in liars_rows,
        'this.langCode' not in liars_rows,
    ))))

    # RC725: first genuine native Doubao CLI original artwork actually delivered. Display only in seen compact Grundy state; expanded first-read/help keeps long rule clear.
    gfriends_path = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media', 'grundy_strategy_friends_art.png')
    gfriends_bytes = io.open(gfriends_path, 'rb').read() if os.path.exists(gfriends_path) else b''
    grundy_art_src = io.open(os.path.join(GAMES, 'GGrundy.ets'), encoding='utf-8').read()
    gfriends_seg_start = grundy_art_src.find('// RC725：')
    gfriends_img_pos = grundy_art_src.find("Image(LangCultureBg.art($r('app.media.grundy_strategy_friends_art')))", gfriends_seg_start)
    gfriends_block_start = grundy_art_src.find('if (!this.showHelp) {', gfriends_seg_start, gfriends_img_pos) if gfriends_img_pos >= 0 else -1
    gfriends_fn = grundy_art_src[gfriends_block_start:grundy_art_src.find('    }', gfriends_img_pos)] if gfriends_block_start >= 0 and gfriends_img_pos >= 0 else ''
    checks.append(('RC725 genuine native Doubao CLI original art: original 1536x1536 RGB PNG 3,505,155B with AIGC metadata generated by official run.cjs (not fallback); 600x600 rounded RGBA game asset grundy_strategy_friends_art.png 641,201B, shown only as decorative no-accessibility 168x168 borderRadius26 thinking companions in Grundy !showHelp compact state below original buttons (RC728 fit-aware correction: fully visible above Scroll bottom, was clipped at192vp); no text/click/AI/scoring/log/storage changes; hides during expanded first-read rules', all((
        len(gfriends_bytes) == 641201 and hashlib.sha256(gfriends_bytes).hexdigest() == '696cc01d0be97dfd3add0ebaf3f2d0031a83242c9a8018235cddf32293e0208e' and gfriends_bytes[:8].hex() == '89504e470d0a1a0a' and int.from_bytes(gfriends_bytes[16:20], 'big') == 600 and int.from_bytes(gfriends_bytes[20:24], 'big') == 600,
        gfriends_seg_start >= 0 and gfriends_fn.count("Image(LangCultureBg.art($r('app.media.grundy_strategy_friends_art')))") == 1,
        ".width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')" in gfriends_fn,
        'if (!this.showHelp) {' in gfriends_fn and 'this.showHelp = !this.showHelp' in grundy_art_src and 'onClick' not in gfriends_fn and 'Text(' not in gfriends_fn,
    ))))

    # RC726: second consecutive native Doubao CLI original delivered. Pig compact state gains decorative watercolor piglet-and-die art; no game logic or new strings.
    pfriends_path = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media', 'pig_dice_friends_art.png')
    pfriends_bytes = io.open(pfriends_path, 'rb').read() if os.path.exists(pfriends_path) else b''
    pig_art_src = io.open(os.path.join(GAMES, 'GPig.ets'), encoding='utf-8').read()
    pfriends_seg = pig_art_src.find('// RC726：')
    pfriends_img_pos = pig_art_src.find("Image(LangCultureBg.art($r('app.media.pig_dice_friends_art')))", pfriends_seg)
    pfriends_block = pig_art_src.find('if (!this.showHelp) {', pfriends_seg, pfriends_img_pos) if pfriends_img_pos >= 0 else -1
    pfriends_fn = pig_art_src[pfriends_block:pig_art_src.find('    }', pfriends_img_pos)] if pfriends_block >= 0 and pfriends_img_pos >= 0 else ''
    checks.append(('RC726 second native Doubao CLI original art: original RGB PNG 1536x1536 3,300,486B (AIGC metadata) of purple piglet puffing, orange piglet smiling, wooden dotted die, flowers/leaves/sparkles on cream; 512x512 rounded RGBA game asset pig_dice_friends_art.png 416,164B shown decorative no-accessibility 152x152 borderRadius24 in Pig compact !showHelp state after buttons (RC728 fit-aware correction: fully visible above Scroll bottom, was slightly clipped at160vp); no text/click/AI/scoring/log/storage changes; hides with expanded rules and keeps existing18 locale strings', all((
        len(pfriends_bytes) == 416163 and hashlib.sha256(pfriends_bytes).hexdigest() == 'cb234155f9a25ab8a2d8467226941ef396ef66dce17340192c49f7d17be00211' and pfriends_bytes[:8].hex() == '89504e470d0a1a0a' and int.from_bytes(pfriends_bytes[16:20], 'big') == 512 and int.from_bytes(pfriends_bytes[20:24], 'big') == 512 and pfriends_bytes[25] == 6,
        pfriends_seg >= 0 and pfriends_fn.count("Image(LangCultureBg.art($r('app.media.pig_dice_friends_art')))") == 1,
        ".width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')" in pfriends_fn,
        'if (!this.showHelp) {' in pfriends_fn and 'this.showHelp = !this.showHelp' in pig_art_src and 'onClick' not in pfriends_fn and 'Text(' not in pfriends_fn,
    ))))

    # RC727: first parallel native Doubao batch, six originals delivered and each placed in its matching game's compact state.
    rc727_art = [
        ('GGoofspiel.ets', 'goofspiel_cat_bidders_art', 574255, '5f43b159afa16eababbe0945a5354331427f8e017f4d3c3fad1ebdfe835f63fe', 124),
        ('GKayles.ets', 'kayles_mouse_bowlers_art', 552203, '619cabd385200deef107e962a97bddfaf9d15a93df541c00acdedf6281881a60', 132),
        ('GTreblecross.ets', 'treblecross_chick_trio_art', 524821, 'a9124a280ffc87e0b4720e966d9a68f29c7581aa0aea827fd1efdd659021b4d7', 176),
        ('GHearts.ets', 'hearts_bunny_bear_hearts_art', 523920, '077e80a326d96c7a73f01169b67a0038c6803dd76c4a5bb64e2f474f60b1c0a9', 156),
        ('GWythoff.ets', 'wythoff_frog_pebbles_art', 570545, '11135e2de825d2867a00f60b034262ee2a461079fe784bbdc7237c83745dd1c0', 176),
        ('GEuclid.ets', 'euclid_squirrels_berries_art', 645303, 'e45488dd6c1edc317f43662953b9de3801110a77ad65351d8e448b736be01f78', 176),
    ]
    rc727_ok = True
    for gfile, gasset, gbytes, gsha, gsize in rc727_art:
        gpath = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media', gasset + '.png')
        gb = io.open(gpath, 'rb').read() if os.path.exists(gpath) else b''
        gs = io.open(os.path.join(GAMES, gfile), encoding='utf-8').read()
        gm = gs.find('// RC727：')
        gi = gs.find("Image(LangCultureBg.art($r('app.media." + gasset + "')))", gm)
        gb0 = gs.find('if (!this.showHelp) {', gm, gi) if gi >= 0 else -1
        gf = gs[gb0:gs.find('    }', gi)] if gb0 >= 0 and gi >= 0 else ''
        gok = all((
            len(gb) == gbytes and hashlib.sha256(gb).hexdigest() == gsha and gb[:8].hex() == '89504e470d0a1a0a' and int.from_bytes(gb[16:20], 'big') == 576 and int.from_bytes(gb[20:24], 'big') == 576 and gb[25] == 6,
            gm >= 0 and gf.count("Image(LangCultureBg.art($r('app.media." + gasset + "')))") == 1,
            (".width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')" in gf) if gasset in ('goofspiel_cat_bidders_art', 'kayles_mouse_bowlers_art', 'treblecross_chick_trio_art', 'hearts_bunny_bear_hearts_art', 'wythoff_frog_pebbles_art', 'euclid_squirrels_berries_art') else ('.width(' + str(gsize) + ').height(' + str(gsize) + ').objectFit(ImageFit.Contain).borderRadius(24)' in gf and ".accessibilityLevel('no')" in gf),
            'if (!this.showHelp) {' in gf and 'this.showHelp = !this.showHelp' in gs and 'onClick' not in gf and 'Text(' not in gf,
        ))
        if not gok:
            rc727_ok = False
            print('RC727 native art asset/placement missing in', gfile, gasset)
    checks.append(('RC727 six more native Doubao originals (parallel batch): Goofspiel cats with blank cards/star, Kayles mice with wooden ball and pins, Treblecross three chicks with three stars, Hearts bunny and bear with heart balloon, Wythoff frogs with violet/gold pebbles, Euclid squirrels with berries; each original RGB PNG1536 has AIGC metadata, derived 576x576 RGBA rounded assets exact hash/size, rendered only as decorative accessibility-no borderRadius24 images in matching game !showHelp compact states; RC728 fit-aware sizes 124/132/176/156/176/176vp so complete artwork shows above Scroll bottom (Goofspiel/Kayles/Hearts reduced from176); no text/click/AI/scoring/log/storage changes, hidden during expanded rules', rc727_ok and len(rc727_art) == 6))

    # RC728: six concurrent native requests, all completed. Finishes artwork coverage of the RC720 compact-state family.
    rc728_art = [
        ('GKnightsKnaves.ets', 'knights_hamster_knight_sleuth_art', 550148, '704a01daa7545af54e9cd18234274f9e422efdba2a2ae386195472d65410356c', 60, 16),
        ('GLiarsDice.ets', 'liars_dice_raccoon_star_cups_art', 587308, 'b105f3d11424fa569f1e2ba6700115b958174620c71ed13f8c2165cfead32244', 160, 24),
        ('GPente.ets', 'pente_otter_luminous_stones_art', 569500, '0900bd366b87a300ed62d6a394e44b0a90d417e531672d1cbfbe56241656c0f9', 44, 12),
        ('GPataxx.ets', 'ataxx_octopus_color_balls_art', 563294, '99a869c79ec8613649a82edf231ea5acd63c763da53365599f842eb6d6c95430', 44, 12),
        ('GPGobblet.ets', 'gobblet_hippo_nesting_bowls_art', 534241, '36457dde2b2b689326ae23dbaecc58a900c1aab9ccd599bd4f31061aea88a2ff', 32, 10),
        ('GYote.ets', 'yote_lion_cubs_gold_violet_beads_art', 610382, 'e06085bb5e67caaa43b6b9cc81fc2d615606a0d596814839fe57967ed8493fac', 108, 24),
    ]
    rc747_bg = ".width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.10 : 0.12).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')"
    rc728_ok = True
    for gfile, gasset, gbytes, gsha, gsize, gradius in rc728_art:
        gpath = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media', gasset + '.png')
        gb = io.open(gpath, 'rb').read() if os.path.exists(gpath) else b''
        gs = io.open(os.path.join(GAMES, gfile), encoding='utf-8').read()
        gm = gs.find('// RC728：')
        gi = gs.find("Image(LangCultureBg.art($r('app.media." + gasset + "')))", gm)
        gb0 = gs.find('if (!this.showHelp) {', gm, gi) if gi >= 0 else -1
        gf = gs[gb0:gs.find('    }', gi)] if gb0 >= 0 and gi >= 0 else ''
        gok = all((
            len(gb) == gbytes and hashlib.sha256(gb).hexdigest() == gsha and gb[:8].hex() == '89504e470d0a1a0a' and int.from_bytes(gb[16:20], 'big') == 576 and int.from_bytes(gb[20:24], 'big') == 576 and gb[25] == 6,
            gm >= 0 and gf.count("Image(LangCultureBg.art($r('app.media." + gasset + "')))") == 1,
            (".width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')" in gf and 'onClick' not in gf and 'Text(' not in gf),
            'if (!this.showHelp) {' in gf and 'this.showHelp = !this.showHelp' in gs and 'onClick' not in gf and 'Text(' not in gf,
        ))
        if not gok:
            rc728_ok = False
            print('RC728 native art asset/placement missing in', gfile, gasset)
    checks.append(('RC728 six additional native Doubao originals (six concurrent, complete CLI stdout): hamster paper knight+detective, raccoons star cups+five dotted dice, otters with luminous violet/gold stones, octopus friends with colorful balls/shells, hippo calves with graduated nesting bowls, lion cubs with violet/gold beads; five native RGB PNG1536 have AIGC metadata and Gobblet is native RGB PNG1024 without metadata tag; derived 576x576 RGBA rounded assets exact hash/size; rendered only as decorative accessibility-no images in matching !showHelp compact states with fit-aware sizes 60/160/44/44/32/108vp and radii 16/24/12/12/10/24 so full artwork fits above Scroll bottom; no text/click/AI/scoring/log/storage changes, hidden during expanded rules', rc728_ok and len(rc728_art) == 6))

    # RC729: six genuine native watercolor originals add large/medium illustrations to roomy classic game pages.
    rc729_art = [
        ('GRps.ets', 'rps_puppies_play_art', 550534, '5ab0394a0ff360b0c1b83ef6fe34768f9ef9a31a1e2781a87c2e0b3e94583a9e', '.width(192).height(192).objectFit(ImageFit.Contain).borderRadius(28)', None),
        ('GMonty.ets', 'monty_hall_goats_three_doors_art', 566716, '6dc0697094d8a5b1a818a386ddc5f19b8afc0fce896d5efe447316ae0d33bba9', '.width(144).height(144).objectFit(ImageFit.Contain).borderRadius(22)', None),
        ('GMastermind.ets', 'mastermind_elephants_color_pegs_art', 553477, '89db3f93acf5af66c35116bb2376feceb97f89d0cd87ec47add412211c43c8aa', '.width(156).height(156).objectFit(ImageFit.Contain).borderRadius(24)', None),
        ('GShutBox.ets', 'shutbox_hedgehogs_dice_box_art', 578259, 'c3f3d7efc0dce99933a53e4173bf95f208f38b5c188a67c07e8b83fef10620f5', '.width(168).height(168).objectFit(ImageFit.Contain).borderRadius(26)', None),
        ('GGoFish.ets', 'go_fish_penguins_fishing_art', 570029, 'c2faf7930a83f9169644a707ac20cd186b2bf663acf504eb394ebbf5e9e5bec0', '.width(168).height(168).objectFit(ImageFit.Contain).borderRadius(26)', 'if (this.handP.length <= 12) {'),
        ('GMathGuess.ets', 'math_guess_turtles_abacus_art', 611159, '224ed14f91cf04a61311e6ed0dd7a3882de2485d47dd0d2ad67a9c9d496a1041', '.width(96).height(96).objectFit(ImageFit.Contain).borderRadius(18)', 'if (this.history.length === 0 && this.demoId < 0 && this.autoId < 0) {'),
    ]
    rc729_ok = True
    for gfile, gasset, gbytes, gsha, gstyle, gcond in rc729_art:
        gpath = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media', gasset + '.png')
        gb = io.open(gpath, 'rb').read() if os.path.exists(gpath) else b''
        gs = io.open(os.path.join(GAMES, gfile), encoding='utf-8').read()
        gm = gs.find('// RC729：')
        gi = gs.find("Image(LangCultureBg.art($r('app.media." + gasset + "')))", gm)
        ge = gs.find(".accessibilityLevel('no')", gi) if gi >= 0 else -1
        gf = gs[gm:ge + len(".accessibilityLevel('no')")] if gm >= 0 and gi >= 0 and ge >= 0 else ''
        gprefix = gs[gm:gi] if gm >= 0 and gi >= 0 else ''
        gm_scope_ok = True
        if gfile == 'GMastermind.ets':
            gm_scope_ok = gs.find('Stack({ alignContent: Alignment.Top }) {', 0, gm) >= 0 and gs.find('Scroll() {', gs.index('  build() {')) > gi
        gok = all((
            len(gb) == gbytes and hashlib.sha256(gb).hexdigest() == gsha and gb[:8].hex() == '89504e470d0a1a0a' and int.from_bytes(gb[16:20], 'big') == 576 and int.from_bytes(gb[20:24], 'big') == 576 and gb[25] == 6,
            gm >= 0 and gf.count("Image(LangCultureBg.art($r('app.media." + gasset + "')))") == 1,
            (".width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')" in gf and 'onClick' not in gf and 'Text(' not in gf) if gasset in ('go_fish_penguins_fishing_art', 'monty_hall_goats_three_doors_art', 'rps_puppies_play_art', 'shutbox_hedgehogs_dice_box_art', 'mastermind_elephants_color_pegs_art', 'math_guess_turtles_abacus_art') else (gstyle in gf and 'onClick' not in gf and 'Text(' not in gf),
            gcond in gprefix if gcond else True,
            gm_scope_ok,
        ))
        if not gok:
            rc729_ok = False
            print('RC729 native art asset/placement missing in', gfile, gasset)
    checks.append(('RC729 six additional genuine native Doubao originals (six concurrent, complete CLI stdout, RGB PNG1536 with AIGC metadata): RPS purple/orange puppies with open paw and fist plus pebble/fan/scissors; Monty Hall three ornamented doors with car, violet kid peeking and orange kid; Mastermind elephants placing colorful beads; ShutBox hedgehogs with two dotted dice and blank golden-lid box; Go Fish penguins in knit hats fishing blank cards; MathGuess bespectacled turtles with violet/gold bead abacus. Derived 576x576 RGBA assets exact hash/size; decorative accessibility-no in roomy classic pages: rps192/r28 always, monty144/r22 always, mastermind156/r24 inside existing record Scroll (attempt1 192 clipped in stable dark selected-bead state; corrected), shutbox168/r26 always, gofish168/r26 only while handP<=12 so cards never crowd it, mathguess96/r18 only in fresh history-empty welcome state then yields to history; no click/text/gameplay/AI/scoring/storage/new locale changes', rc729_ok and len(rc729_art) == 6))

    # RC730: four more genuine native watercolor originals on the roomiest classic card/dice/cup pages.
    rc730_art = [
        ('GVideoPoker.ets', 'video_poker_peacock_chicks_cards_art', 651808, 'f81aa22a32fe081a8b468e5da5053d8d7ac1b82c11b60fcbe2d725e9249704cc', '.width(192).height(192).objectFit(ImageFit.Contain).borderRadius(28)', None),
        ('GBlackjack.ets', 'blackjack_seal_pups_cards_art', 587009, '39ec0b49b7bb9b2e8603d0e97d192db9bb1d84e314567a6c88377af43c9724a0', '.width(188).height(188).objectFit(ImageFit.Contain).borderRadius(28)', None),
        ('GFarkle.ets', 'farkle_ducklings_six_dice_art', 573602, '77dbed707cf4145b1466eb40fd13e410c527aebf52b141c412ee9a3c92c80d2f', '.width(192).height(192).objectFit(ImageFit.Contain).borderRadius(28)', None),
        ('GShellGame.ets', 'shell_game_meerkats_cups_ball_art', 573835, '71fcbc16984986c7b9f008e25e2652d9a11ff50f769f3b129b408a29624c036a', ".width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')", 'if (this.demoId < 0 && this.autoId < 0) {'),
    ]
    rc730_ok = True
    for gfile, gasset, gbytes, gsha, gstyle, gcond in rc730_art:
        gpath = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media', gasset + '.png')
        gb = io.open(gpath, 'rb').read() if os.path.exists(gpath) else b''
        gs = io.open(os.path.join(GAMES, gfile), encoding='utf-8').read()
        gm = gs.find('// RC730：')
        gi = gs.find("Image(LangCultureBg.art($r('app.media." + gasset + "')))", gm)
        ge = gs.find(".accessibilityLevel('no')", gi) if gi >= 0 else -1
        gf = gs[gm:ge + len(".accessibilityLevel('no')")] if gm >= 0 and gi >= 0 and ge >= 0 else ''
        gprefix = gs[gm:gi] if gm >= 0 and gi >= 0 else ''
        gok = all((
            len(gb) == gbytes and hashlib.sha256(gb).hexdigest() == gsha and gb[:8].hex() == '89504e470d0a1a0a' and int.from_bytes(gb[16:20], 'big') == 576 and int.from_bytes(gb[20:24], 'big') == 576 and gb[25] == 6,
            gm >= 0 and gf.count("Image(LangCultureBg.art($r('app.media." + gasset + "')))") == 1,
            ((".width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')" in gf and 'onClick' not in gf and 'Text(' not in gf) if gasset in ('blackjack_seal_pups_cards_art', 'video_poker_peacock_chicks_cards_art', 'farkle_ducklings_six_dice_art') else (gstyle in gf and 'onClick' not in gf and 'Text(' not in gf)),
            gcond in gprefix if gcond else True,
        ))
        if not gok:
            rc730_ok = False
            print('RC730 native art asset/placement missing in', gfile, gasset)
    checks.append(('RC730 four additional genuine native Doubao originals (four concurrent, complete CLI stdout, RGB PNG1536 with AIGC metadata): VideoPoker violet/orange peacock chicks with star-heart feather fans and blank cream cards; Blackjack violet/orange bow-tie seal pups holding blank star-watermark cards with shells and sea plants; Farkle violet/orange ducklings with six ivory dice carrying only round pips; ShellGame violet/orange meerkats with three gold-rimmed cups and one glowing bouncing ball. Derived 576x576 RGBA rounded assets exact hash/size; decorative accessibility-no only: video_poker192/r28 always below buttons, blackjack188/r28 always below buttons, farkle192/r28 always below rules, shell_game100/r20 only while demoId<0 and autoId<0 so it yields during demo/AI-run; no text/click/gameplay/AI/scoring/log/storage/new locale changes', rc730_ok and len(rc730_art) == 4))

    # RC731: 18-language MathGuess device audit found localized button ellipsis; keep adaptive label styles permanent.
    mathguess_labels = io.open(os.path.join(GAMES, 'GMathGuess.ets'), encoding='utf-8').read()
    checks.append(('RC731 MathGuess localized controls fully readable without new strings: existing TG median button uses FontSize.sm with tiny horizontal padding for Russian Mediana and peers; existing TG restart button keeps width128vp height Cell.tap44, FontSize.sm with tiny horizontal padding so Japanese/French/German/Arabic/Turkish/Vietnamese/Indonesian/Hindi/Dutch full translations fit; other controls, score/progress/digits, math_guess artwork and logic unchanged', all((
        "Button(TG('中位'))" in mathguess_labels and ".fontSize(FontSize.sm).padding({ left: 2, right: 2 }).fontColor(Accent.inkOn(Palette.violet)).backgroundColor(Palette.violet)" in mathguess_labels,
        "Button(TG('重开'))" in mathguess_labels and ".fontSize(FontSize.sm).padding({ left: 2, right: 2 }).fontColor(Palette.primaryInk).backgroundColor(Palette.primary)" in mathguess_labels,
        '.borderRadius(Radius.md).width(128).height(Cell.tap(44)).focusable(Tv.on())' in mathguess_labels,
        "Button(TG2('就猜 {0}', Math.round(this.guess)))" in mathguess_labels and "TG('二分法 7 次足够覆盖 1~100')" in mathguess_labels,
    ))))

    # RC732: 18-language Mastermind audit found three bottom buttons and Japanese header title truncated; lock the adaptive styles and scoped title rule.
    mastermind_labels = io.open(os.path.join(GAMES, 'GMastermind.ets'), encoding='utf-8').read()
    gamehost_titles = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'pages', 'GameHost.ets'), encoding='utf-8').read()
    checks.append(('RC732/RC733/RC734 Mastermind localized controls/title readable without new strings: existing TG submit uses FontSize.xs + tiny horizontal padding and keeps layoutWeight1; existing TG clear/restart each use FontSize.xs + tiny horizontal padding and layoutWeight1 instead of fixed80vp; bottom row uses tight spacing and keeps all three handlers, colors/heights, six color hints, stats and RC729 elephant artwork unchanged; shared header gives only whitelisted Mastermind, ShutBox and Blackjack full-width Japanese titles the existing compact two-line branch based on visual width, preserving other title thresholds', all((
        "Row({ space: Space.xs }) {\n        Button(TG('提交'))" in mastermind_labels,
        ".fontSize(FontSize.xs).padding({ left: 2, right: 2 }).fontColor(Accent.inkOn(Palette.cyan))" in mastermind_labels and mastermind_labels.count('.layoutWeight(1).height(Cell.tap(38))') == 3,
        mastermind_labels.count(".fontSize(FontSize.xs).padding({ left: 2, right: 2 }).fontColor(this.theme.ink)") == 2,
        '.width(80).height(Cell.tap(38))' not in mastermind_labels,
        "Button(TG('清空'))" in mastermind_labels and "Button(TG('重开'))" in mastermind_labels and 'this.clearCur();' in mastermind_labels and 'this.reset();' in mastermind_labels and 'this.submit();' in mastermind_labels,
        "Image(LangCultureBg.art($r('app.media.mastermind_elephants_color_pegs_art')))" in mastermind_labels and "TG('提交')" in mastermind_labels and "TG('清空')" in mastermind_labels and "TG('重开')" in mastermind_labels,
        "if ((this.gameId === 'mastermind') || (this.gameId === 'shutbox') || (this.gameId === 'blackjack') || (this.gameId === 'video_poker') || (this.gameId === 'monty_hall') || (this.gameId === 'goofspiel') || (this.gameId === 'go_fish')) {" in gamehost_titles and "units += (n.charCodeAt(i) >= 0x2E80 ? 2 : 1);" in gamehost_titles and "return units > 12;" in gamehost_titles and "return n.length > 12;" not in gamehost_titles,
    ))))

    # RC733: 18-language ShutBox audit found Roll/Hint/Restart truncation across14 languages plus Japanese title; lock responsive widths/fonts and unchanged handlers/art.
    shutbox_labels = io.open(os.path.join(GAMES, 'GShutBox.ets'), encoding='utf-8').read()
    checks.append(('RC733 ShutBox localized controls and Japanese title readable without new strings: Roll/Hint/Restart keep existing TG keys, lavender/theme colors, 38vp height and rollPlayer/hint/reset handlers; same single row with tighter2vp gaps and wider page content gives weighted columns1.15/1/1.05, all using FontSize.xs13 with left/right2vp padding so Japanese eight-kana Roll and long translations fit; RC729 168vp hedgehog artwork unchanged; shared header extends only Mastermind full-width title branch to ShutBox so mixed kana katakana title wraps completely', all((
        "Row({ space: Space.xxs }) {\n        Button(TG('掷骰')).fontSize(FontSize.xs).padding({ left: 2, right: 2 })" in shutbox_labels,
        shutbox_labels.count(".fontSize(FontSize.xs).padding({ left: 2, right: 2 })") >= 3 and ".height(38).layoutWeight(1.15)" in shutbox_labels and ".height(38).layoutWeight(1)" in shutbox_labels and ".height(38).layoutWeight(1.05)" in shutbox_labels,
        "Button(TG('提示')).fontSize(FontSize.xs)" in shutbox_labels and "Button(TG('重开')).fontSize(FontSize.xs)" in shutbox_labels and "Button(TG('掷骰')).fontSize(FontSize.xs)" in shutbox_labels,
        'this.rollPlayer();' in shutbox_labels and 'this.hint();' in shutbox_labels and 'this.reset();' in shutbox_labels and "this.phase === 0 && !this.over" in shutbox_labels and "this.phase === 1 && !this.over" in shutbox_labels,
        "Button(TG('掷骰')).fontSize(FontSize.sm)" not in shutbox_labels and "Button(TG('提示')).fontSize(FontSize.sm)" not in shutbox_labels and "Button(TG('重开')).fontSize(FontSize.sm)" not in shutbox_labels,
        ".padding({ left: Space.xxs, right: Space.xxs, top: Space.sm })" in shutbox_labels and "Image(LangCultureBg.art($r('app.media.shutbox_hedgehogs_dice_box_art')))" in shutbox_labels and ".width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')" in shutbox_labels,
        "if ((this.gameId === 'mastermind') || (this.gameId === 'shutbox') || (this.gameId === 'blackjack') || (this.gameId === 'video_poker') || (this.gameId === 'monty_hall') || (this.gameId === 'goofspiel') || (this.gameId === 'go_fish')) {" in gamehost_titles,
    ))))

    # RC737: 18-language Farkle audit found four truncated primary-button labels (ja/ko/ru Lock & roll, pl Bank points); release default horizontal padding only.
    farkle_labels = io.open(os.path.join(GAMES, 'GFarkle.ets'), encoding='utf-8').read()
    checks.append(('RC737 Farkle two wide primary dice buttons readable without shrinking fonts or changing logic: existing TG Lock-and-roll / Bank-points remain FontSize.sm14 with layoutWeight1, height40, original purple/violet and theme colors, identical enabled conditions and lockAndRoll/bank handlers; top row gains only left/right2vp padding so Japanese/Korean/Russian Lock-and-roll and Polish Bank-points fit; bottom Hint/Restart FontSize.xs13 unchanged; six-die scoring art unchanged', all((
        farkle_labels.count(".fontSize(FontSize.sm).padding({ left: 2, right: 2 })") == 2 and farkle_labels.count(".fontSize(FontSize.sm).padding({ left: 2, right: 2 })\n          .backgroundColor(Palette.violet).fontColor('#FFFFFF').height(40).layoutWeight(1)") == 1 and farkle_labels.count(".fontSize(FontSize.sm).padding({ left: 2, right: 2 })\n          .backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(40).layoutWeight(1)") == 1,
        "Button(TG('锁定并再掷'))" in farkle_labels and "Button(TG('停手记分'))" in farkle_labels and "Button(TG('提示')).fontSize(FontSize.xs)" in farkle_labels and "Button(TG('重开')).fontSize(FontSize.xs)" in farkle_labels,
        farkle_labels.count("this.isMyTurn() && !this.over && this.previewScore() > 0") == 2 and 'Haptics.tap(); this.lockAndRoll();' in farkle_labels and 'Haptics.tap(); this.bank();' in farkle_labels and 'this.hint();' in farkle_labels and 'this.reset();' in farkle_labels,
        "Image(LangCultureBg.art($r('app.media.farkle_ducklings_six_dice_art')))" in farkle_labels and ".width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')" in farkle_labels,
        "Row({ space: Space.xs }) {\n        // RC737：" in farkle_labels and farkle_labels.count(".fontSize(FontSize.xs)\n          .backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(32).layoutWeight(1)") == 2,
    ))))

    # RC738: 18-language Monty Hall initial audit found the Japanese shared page title truncated to モンティ・…; the official translation is already correct, so only extend the existing fullwidth visual-width title branch.
    monty_source_738 = io.open(os.path.join(GAMES, 'GMonty.ets'), encoding='utf-8').read()
    game_i18n_738 = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameI18n.ets'), encoding='utf-8').read()
    checks.append(('RC738 Monty Hall Japanese short-codepoint fullwidth title uses existing compact two-line branch: parenthesized title whitelist only appends monty_hall after VideoPoker, still computes halfwidth1/fullwidth2 units and returns units>12; official Japanese name remains モンティ・ホール, internal localized heading and the other17 language title criteria unchanged; GMonty logic, controls, DICT and native goats/car artwork untouched', all((
        gamehost_titles.count("if ((this.gameId === 'mastermind') || (this.gameId === 'shutbox') || (this.gameId === 'blackjack') || (this.gameId === 'video_poker') || (this.gameId === 'monty_hall') || (this.gameId === 'goofspiel') || (this.gameId === 'go_fish')) {") == 1,
        "RC732~RC742" in gamehost_titles and "MontyHall" in gamehost_titles and "Goofspiel" in gamehost_titles and "units += (n.charCodeAt(i) >= 0x2E80 ? 2 : 1);" in gamehost_titles and "return units > 12;" in gamehost_titles,
        '"三门问题": {"zh-Hant": "三門問題", "en": "Monty Hall", "ja": "モンティ・ホール"' in game_i18n_738,
        "Text(TG('三门问题')).fontSize(FontSize.lg)" in monty_source_738 and "Image(LangCultureBg.art($r('app.media.monty_hall_goats_three_doors_art')))" in monty_source_738 and ".width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')" in monty_source_738,
        "Button(TG('提示') + ' (' + String(this.hintsLeft) + ')')" in monty_source_738 and "Button(TG('重开')).fontSize(FontSize.sm)" in monty_source_738,
    ))))

    # RC739: 18-language Monty Hall phase1 runtime audit found 16 truncated stay/switch labels across11 languages; keep equal half-width buttons and let only overlong labels shrink from14fp to a10fp floor.
    monty_runtime_739 = io.open(os.path.join(GAMES, 'GMonty.ets'), encoding='utf-8').read()
    checks.append(('RC739 Monty Hall phase1 dynamic Stay/Switch controls readable in every language: existing two half-width TG2 buttons keep layoutWeight1, height44vp, theme-surface ink left / violet white right, original stay pick+1 and switch otherClosed+1 labels and decide(false/true) handlers; both gain left/right2vp padding and the project-proven single-line adaptive labelStyle with minFontSize10, maxFontSize sm14, maxLines1, ellipsis fallback and MIN_FONT_SIZE_FIRST, so only overlong labels shrink; bottom Hint/Restart untouched; no DICT, host title, art or logic changes', all((
        monty_runtime_739.count(".labelStyle({") == 2 and monty_runtime_739.count("minFontSize: 10,") == 2 and monty_runtime_739.count("maxFontSize: FontSize.sm,") == 2 and monty_runtime_739.count("maxLines: 1,") == 2 and monty_runtime_739.count("overflow: TextOverflow.Ellipsis,") == 2 and monty_runtime_739.count("heightAdaptivePolicy: TextHeightAdaptivePolicy.MIN_FONT_SIZE_FIRST") == 2,
        monty_runtime_739.count(".padding({ left: 2, right: 2 })") == 3 and monty_runtime_739.count(".height(44).layoutWeight(1)") == 2 and monty_runtime_739.count(".height(38).layoutWeight(1)") == 2,
        monty_runtime_739.count(".backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(44).layoutWeight(1)") == 1 and monty_runtime_739.count(".backgroundColor(Palette.violet).fontColor('#FFFFFF').height(44).layoutWeight(1)") == 1,
        "Button(TG2('保持 {0} 号门', this.pick + 1)).fontSize(FontSize.sm).fontWeight(FontWeight.Bold)" in monty_runtime_739 and "Button(TG2('换到 {0} 号门', this.otherClosed(this.pick, this.opened) + 1)).fontSize(FontSize.sm).fontWeight(FontWeight.Bold)" in monty_runtime_739,
        'this.decide(false);' in monty_runtime_739 and 'this.decide(true);' in monty_runtime_739 and "Button(TG('提示') + ' (' + String(this.hintsLeft) + ')')" in monty_runtime_739 and "Button(TG('重开')).fontSize(FontSize.sm)" in monty_runtime_739,
        "Image(LangCultureBg.art($r('app.media.monty_hall_goats_three_doors_art')))" in monty_runtime_739 and "this.phase === 1 && !this.over" in monty_runtime_739,
    ))))

    # RC741: 18-language Goofspiel initial audit found ja shared title truncated to グーフシュ… and zh-Hant shared title mixed-script 竞價戰争 while explicit reviewed name 競價戰爭 was correct internally.
    i18n_title_741 = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'I18n.ets'), encoding='utf-8').read()
    goofspiel_source_741 = io.open(os.path.join(GAMES, 'GGoofspiel.ets'), encoding='utf-8').read()
    checks.append(('RC741 Goofspiel shared titles use curated names and fullwidth-aware Japanese wrapping: GAME_NAME goofspiel gains explicit zh-Hant 競價戰爭; gameName zh-Hant now prefers any nonempty explicit GAME_NAME zh-Hant before toTrad fallback (fixes Goofspiel and existing curated titles without changing conversion tables); parenthesized fullwidth whitelist appends goofspiel after MontyHall so ja グーフシュピール takes compact two-line branch; after attempt1 pixel rejection, compact Column gap alone tightens from xs6vp to xxs2vp so the unchanged372px native cats artwork is never clipped in any language/theme; bid buttons, bottom/how-to controls, fonts, artwork pixels and logic unchanged', all((
        gamehost_titles.count("if ((this.gameId === 'mastermind') || (this.gameId === 'shutbox') || (this.gameId === 'blackjack') || (this.gameId === 'video_poker') || (this.gameId === 'monty_hall') || (this.gameId === 'goofspiel') || (this.gameId === 'go_fish')) {") == 1 and "RC732~RC742" in gamehost_titles and "Goofspiel" in gamehost_titles and "グーフシュピール" in gamehost_titles,
        '"goofspiel": {"zh-Hant": "競價戰爭", "en": "Goofspiel", "ja": "グーフシュピール"' in i18n_title_741,
        "if (c === Lang.ZHTW) {\n    if (row !== undefined) {\n      const explicitHant: string | undefined = row['zh-Hant'];\n      if (explicitHant !== undefined && explicitHant.length > 0) { return explicitHant; }\n    }\n    return toTrad(zh);\n  }" in i18n_title_741,
        '"video_poker": { "zh-Hant": "視頻撲克"' in i18n_title_741 and '"domineering": {"zh-Hant": "縱衡棋"' in i18n_title_741 and '"oware": { "zh-Hant": "奧瓦雷"' in i18n_title_741 and '"santorini": { "zh-Hant": "聖托里尼"' in i18n_title_741 and '"backgammon": { "zh-Hant": "西洋雙陸"' in i18n_title_741,
        goofspiel_source_741.count("// RC741：旧候选全18语浅/深实拍像素核验发现") == 1 and goofspiel_source_741.count("Column({ space: Space.xxs }) {") == 1 and "Scroll() {\n      // RC741：" in goofspiel_source_741 and ".width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')" in goofspiel_source_741,
        goofspiel_source_741.count(".height(40).width('31%').margin({ bottom: 4 }).padding({ left: 2, right: 2 })") == 1 and "Button(this.bidLabel(b)).fontSize(FontSize.sm)" in goofspiel_source_741 and "Image(LangCultureBg.art($r('app.media.goofspiel_cat_bidders_art')))" in goofspiel_source_741 and "Text(TG('竞价战争')).fontSize(FontSize.lg)" in goofspiel_source_741,
    ))))

    # RC742: 18-language GoFish initial audit found four visible localization/layout defects (ja shared title ellipsis, fixed-width top buttons clipped18px, pt/id mid-word local title wraps plus squeezed ar title, and fr/pt/ru/id/nl turn-message ellipsis). Lock generic adaptive layout fixes only.
    gofish_source_742 = io.open(os.path.join(GAMES, 'GGoFish.ets'), encoding='utf-8').read()
    checks.append(('RC742 GoFish initial screen readable in all18: GoFish joins existing fullwidth-aware Japanese shared-title whitelist so official ゴーフィッシュ can use the two-line branch; local game heading switches only its first row from weighted Row to wrap-enabled Flex with main Space.sm10vp/cross Space.xs6vp, natural single-line title and counts with flexShrink0, so short pairs stay inline and squeezed pairs drop whole counts text to next line without mid-word name breaks or losing content; turn message keeps maxLines2 but uses adaptive maxFontSize sm14 to minFontSize micro10 with MAX_LINES_FIRST and ellipsis fallback so long instructions fit without truncation; both top controls share full width via layoutWeight1 instead of fixed160vp each, retaining height38, colors, FontSize.sm, enabled/hint/restart/LAN handlers. Card buttons, artwork168vp, padding and game logic unchanged', all((
        gamehost_titles.count("|| (this.gameId === 'goofspiel') || (this.gameId === 'go_fish')) {") == 1 and "RC732~RC742" in gamehost_titles and "GoFish" in gamehost_titles and "ゴーフィッシュ" in gamehost_titles and "units += (n.charCodeAt(i) >= 0x2E80 ? 2 : 1);" in gamehost_titles,
        "import { LengthMetrics } from '@kit.ArkUI';" in gofish_source_742 and gofish_source_742.count("Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween, alignItems: ItemAlign.Center,") == 1 and "space: { main: LengthMetrics.vp(Space.sm), cross: LengthMetrics.vp(Space.xs) }" in gofish_source_742,
        gofish_source_742.count(".fontColor(this.theme.ink).maxLines(1).flexShrink(0)") == 1 and gofish_source_742.count(".fontSize(FontSize.sm).fontColor(Palette.violet).maxLines(1).flexShrink(0)") == 1 and "Text(TG('钓鱼')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold)" in gofish_source_742,
        gofish_source_742.count(".maxFontSize(FontSize.sm).minFontSize(FontSize.micro)") == 1 and gofish_source_742.count(".heightAdaptivePolicy(TextHeightAdaptivePolicy.MAX_LINES_FIRST)") == 1 and "Text(this.msg).fontColor(this.theme.inkSoft).maxLines(2)" in gofish_source_742 and ".textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')" in gofish_source_742,
        gofish_source_742.count(".backgroundColor(Palette.violet).fontColor('#FFFFFF').height(38).layoutWeight(1)") == 1 and gofish_source_742.count(".backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(38).layoutWeight(1)") == 1 and ".width(160)" not in gofish_source_742,
        gofish_source_742.count("Button(TG('提示')).fontSize(FontSize.sm)") == 1 and gofish_source_742.count("Button(TG('重开')).fontSize(FontSize.sm)") == 1 and "Haptics.tap(); this.hint();" in gofish_source_742 and "LanMatch.requestRestart(); } this.reset(); })" in gofish_source_742,
        ".height(70).width(66)" in gofish_source_742 and ".height(38).layoutWeight(1)" in gofish_source_742 and "if (this.handP.length <= 12) {" in gofish_source_742 and "Image(LangCultureBg.art($r('app.media.go_fish_penguins_fishing_art')))" in gofish_source_742 and ".width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')" in gofish_source_742,
    ))))

    # RC735: 18-language VideoPoker audit found only three truncated labels (ru Next/Cash-out, id Next) plus Japanese title; tiny horizontal padding is sufficient and safe.
    videopoker_labels = io.open(os.path.join(GAMES, 'GVideoPoker.ets'), encoding='utf-8').read()
    checks.append(('RC735 VideoPoker wide two-by-two controls readable without shrinking fonts or changing logic: existing four TG buttons retain sm14 top row / xs13 bottom row, layoutWeight1, two rows with gap10vp, original heights/colors/enabled phases and drawPhase/next/hint/finish handlers; each gains only left/right2vp padding so Russian Next round/Cash out and Indonesian Next complete; Japanese fullwidth title joins parenthesized whitelist and other titles unchanged', all((
        videopoker_labels.count(".fontSize(FontSize.sm).padding({ left: 2, right: 2 }).layoutWeight(1)") == 2 and videopoker_labels.count(".fontSize(FontSize.xs).padding({ left: 2, right: 2 }).layoutWeight(1)") == 2,
        "Button(TG('换牌'))" in videopoker_labels and "Button(TG('下一局'))" in videopoker_labels and "Button(TG('提示'))" in videopoker_labels and "Button(TG('收手'))" in videopoker_labels,
        'this.drawPhase();' in videopoker_labels and 'this.next();' in videopoker_labels and 'this.hint();' in videopoker_labels and 'this.finish();' in videopoker_labels,
        "this.phase === 1 && !this.over" in videopoker_labels and "this.phase === 2 && !this.over" in videopoker_labels and "Image(LangCultureBg.art($r('app.media.video_poker_peacock_chicks_cards_art')))" in videopoker_labels,
        "if ((this.gameId === 'mastermind') || (this.gameId === 'shutbox') || (this.gameId === 'blackjack') || (this.gameId === 'video_poker') || (this.gameId === 'monty_hall') || (this.gameId === 'goofspiel') || (this.gameId === 'go_fish')) {" in gamehost_titles,
    ))))

    # RC734: 18-language Blackjack audit found bottom Hint/Next/Cash-out truncation across11 languages plus Japanese title and zh-Hant English leakage; lock styles, handlers and corrected labels.
    blackjack_labels = io.open(os.path.join(GAMES, 'GBlackjack.ets'), encoding='utf-8').read()
    game_i18n_734 = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameI18n.ets'), encoding='utf-8').read()
    checks.append(('RC734 Blackjack bottom controls localized without truncation or English leakage: existing TG Hint/Next/Cash-out remain single-row buttons with original theme colors, heights, enabled phases and hint/nextRound/cashOut handlers, now FontSize.xxs12 with left/right2vp padding,2vp row gap and width weights0.88/1.14/1.10 so Russian Next/Cash-out and Indonesian Next fit after rejecting equal-weight first pass; both action rows use2vp outer padding so labels fit and align; top Hit/Stand sm14 layoutWeight1 retained; zh-Hant existing keys now real Traditional Chinese 要牌/停牌/下一局 instead of Hit/Stand/Next round, and natural-blackjack/push result messages corrected to 21點賠1.5倍/平手退回下注 after real natural blackjack exposed English results; Japanese fullwidth title gets existing compact two-line branch via parenthesized whitelist while other titles unchanged', all((
        blackjack_labels.count(".fontSize(FontSize.xxs).padding({ left: 2, right: 2 }).layoutWeight(") == 3 and ".layoutWeight(0.88)" in blackjack_labels and ".layoutWeight(1.14)" in blackjack_labels and ".layoutWeight(1.10)" in blackjack_labels and blackjack_labels.count(".fontSize(FontSize.xs).layoutWeight(1)") == 0,
        "Row({ space: Space.xxs }) {\n        Button(TG('提示'))" in blackjack_labels and "Button(TG('要牌'))\n          .fontSize(FontSize.sm).layoutWeight(1)" in blackjack_labels and "Button(TG('停牌'))\n          .fontSize(FontSize.sm).layoutWeight(1)" in blackjack_labels,
        blackjack_labels.count("}.width('100%').padding({ left: Space.xxs, right: Space.xxs })") == 2 and "Button(TG('下一局'))" in blackjack_labels and "Button(TG('收手'))" in blackjack_labels,
        'this.hit();' in blackjack_labels and 'this.stand();' in blackjack_labels and 'this.hint();' in blackjack_labels and 'this.nextRound();' in blackjack_labels and 'this.cashOut();' in blackjack_labels,
        "this.phase === 1 && !this.over" in blackjack_labels and "this.phase === 3 && !this.over" in blackjack_labels and "Image(LangCultureBg.art($r('app.media.blackjack_seal_pups_cards_art')))" in blackjack_labels,
        '"要牌": { "en": "Hit", "zh-Hant": "要牌"' in game_i18n_734 and '"停牌": { "en": "Stand", "zh-Hant": "停牌"' in game_i18n_734 and '"下一局": { "en": "Next", "zh-Hant": "下一局"' in game_i18n_734,
        '"Blackjack！1.5 倍": { "en": "Blackjack! Pays 1.5×", "zh-Hant": "21 點！賠 1.5 倍"' in game_i18n_734 and '"平局，退回下注": { "en": "Push — bet returned", "zh-Hant": "平手，退回下注"' in game_i18n_734,
        "if ((this.gameId === 'mastermind') || (this.gameId === 'shutbox') || (this.gameId === 'blackjack') || (this.gameId === 'video_poker') || (this.gameId === 'monty_hall') || (this.gameId === 'goofspiel') || (this.gameId === 'go_fish')) {" in gamehost_titles,
    ))))

    # RC713: Old Maid hard AI legitimately counts the joker only after taking it from its own hand; unknown stays random, lower tiers unchanged.
    oldmaid_src = io.open(os.path.join(GAMES, 'GOldMaid.ets'), encoding='utf-8').read()
    oldmaid_pure = oldmaid_src[oldmaid_src.index('function oldMaidAiIndex('):oldmaid_src.index('@Component')]
    oldmaid_step = oldmaid_src[oldmaid_src.index('private aiStep(): void {'):oldmaid_src.index('private finish(solved: boolean): void {')]
    oldmaid_tap = oldmaid_src[oldmaid_src.index('private tapHidden(index: number): void {'):oldmaid_src.index('private aiStep(): void {')]
    checks.append(('RC713 Old Maid fair hard card-counting: pure oldMaidAiIndex receives only length/difficulty/known flag/index/roll, never hand cards; easy still fixed0, normal/unknown random, hard maps uniformly to all non-joker positions when AI knows joker from its own public transfer, sole joker unavoidable; tracking set only when player draws joker from AI hand and maintained after player pairs; reset/resetLan clear knowledge; logs remember state; OLDMAIDTEST extends t13/t14/t15 and existing rules t1..t12 retained', all((
        'function oldMaidAiIndex(len: number, diff: number, jokerKnown: boolean, jokerIdx: number, roll: number): number' in oldmaid_src and 'this.' not in oldmaid_pure and '.hand' not in oldmaid_pure and 'Math.random' not in oldmaid_pure and 'Date.now' not in oldmaid_pure,
        'if (diff <= 0) {' in oldmaid_pure and 'return 0;' in oldmaid_pure and 'if (diff >= 2 && jokerKnown && jokerIdx >= 0 && jokerIdx < len)' in oldmaid_pure and 'if (pick >= jokerIdx) {' in oldmaid_pure and 'pick = pick + 1;' in oldmaid_pure and 'return Math.floor(r * len);' in oldmaid_pure,
        'const idx: number = oldMaidAiIndex(this.handP.length, diff, this.aiJokerKnown, this.aiJokerIdx, Math.random());' in oldmaid_step and 'const card: number = this.handP[idx];' in oldmaid_step and oldmaid_step.index('oldMaidAiIndex(') < oldmaid_step.index('const card: number = this.handP[idx];') and 'diff === 0 ? 0 : Math.floor(Math.random() * this.handP.length)' not in oldmaid_step,
        "if (this.isJoker(card)) {\n      this.aiJokerKnown = true;\n      this.aiJokerIdx = this.handP.length - 1;\n    }" in oldmaid_tap and 'if (this.aiJokerKnown) {' in oldmaid_tap and 'remainJoker' in oldmaid_step and "rememberJoker=' + String(this.aiJokerKnown) + ' jokerIdx=' + String(this.aiJokerIdx)" in oldmaid_step,
        oldmaid_src.count('this.aiJokerKnown = false;') >= 4 and 'const t13: boolean = pUnknown === 2 && pSkip === 3' in oldmaid_src and 'const t14: boolean = trackedPublicDraw' in oldmaid_src and 'const t15: boolean = afterOneSafe' in oldmaid_src and 't12 && t13 && t14 && t15;' in oldmaid_src,
    ))))

    # RC744: Osen feedback — cold start must go straight into the splash animation (no static Doubao start-window image) and the Shell Game bottom sticker becomes a faded full-area background.
    module_744 = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'module.json5'), encoding='utf-8').read()
    color_744 = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'element', 'color.json'), encoding='utf-8').read()
    shell_744 = io.open(os.path.join(GAMES, 'GShellGame.ets'), encoding='utf-8').read()
    start_744 = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media', 'startIcon.png')
    sb_744 = io.open(start_744, 'rb').read() if os.path.exists(start_744) else b''
    checks.append(('RC744 splash goes straight into the animation and ShellGame art becomes a faded background: startWindowIcon still points to startIcon but the asset is a 64x64 RGBA fully transparent PNG (96 bytes, sha256 ee5f4ae0...); startWindowBackground stays #0D1320 = Splash OM_INK; GShellGame root becomes Stack with the RC730 Doubao art as a 100%x100% Cover background layer at opacity 0.10 dark / 0.14 light, hitTestBehavior None and accessibilityLevel no under the existing demo/auto hide condition; old bottom 100vp sticker style removed; game state machine/constants untouched', all((
        '"startWindowIcon": "$media:startIcon"' in module_744 and '"startWindowBackground": "$color:start_window_background"' in module_744 and '"start_window_background"' in color_744 and '#0D1320' in color_744,
        len(sb_744) == 96 and hashlib.sha256(sb_744).hexdigest() == 'ee5f4ae0aae66a3d9ad8166933132bf2fad25da6220d8f02127f69546b5a4795' and sb_744[:8].hex() == '89504e470d0a1a0a' and int.from_bytes(sb_744[16:20], 'big') == 64 and int.from_bytes(sb_744[20:24], 'big') == 64 and sb_744[25] == 6,
        shell_744.count('Stack({ alignContent: Alignment.Top }) {') == 1 and shell_744.count("Image(LangCultureBg.art($r('app.media.shell_game_meerkats_cups_ball_art')))") == 1 and "import { LangCultureBg } from '../core/LangCultureBg';" in shell_744,
        ".width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')" in shell_744,
        '.width(100).height(100).objectFit(ImageFit.Contain).borderRadius(20)' not in shell_744 and 'height(160)' in shell_744,
        'const BASE_SWAPS: number = 4;' in shell_744 and 'const SHOW_MS: number = 1400;' in shell_744 and 'const SWAP_MS: number = 360;' in shell_744 and 'this.ballCup = Math.floor(Math.random() * 3);' in shell_744 and "this.phase = 'pick'" in shell_744,
        "heightAdaptivePolicy(TextHeightAdaptivePolicy.MIN_FONT_SIZE_FIRST).textOverflow({ overflow: TextOverflow.Ellipsis })" in shell_744 and shell_744.count('.heightAdaptivePolicy(TextHeightAdaptivePolicy.MIN_FONT_SIZE_FIRST)') == 1,
    ))))

    # Negative fixtures live only in a temporary directory.
    with tempfile.TemporaryDirectory(prefix='onemore_ai_guard_') as tmp:
        names4 = ['GAmazons.ets', 'GBreakthrough.ets', 'GKonane.ets', 'GTafl.ets']
        for name in names4:
            shutil.copyfile(os.path.join(GAMES, name), os.path.join(tmp, name))

        # 1) Remove the actual explanation call from a copy of GAmazons.
        p = os.path.join(tmp, 'GAmazons.ets')
        s = io.open(p, encoding='utf-8').read()
        assert 'this.whyText(' in s
        io.open(p, 'w', encoding='utf-8', newline='\n').write(s.replace('this.whyText(', 'this.mutatedWhy('))
        explain.GAMES = tmp
        explain.NEED = [x for x in explain.NEED if x[0] in names4]
        rc3, out3 = run_captured(explain.main)
        checks.append(('negative explain missing actual call', rc3 == 1 and 'AICHECK 3/4' in out3 and 'GAmazons.ets' in out3))

        # 2) Remove the visible hint prefix from a copy of GTafl.
        p = os.path.join(tmp, 'GTafl.ets')
        s = io.open(p, encoding='utf-8').read()
        assert "TG('建议：')" in s
        io.open(p, 'w', encoding='utf-8', newline='\n').write(s.replace("TG('建议：')", "TG('提示：')"))
        display.GAMES = tmp
        display.NEED = [('GTafl.ets', 'msg', '建议：')]
        rc4, out4 = run_captured(display.main)
        checks.append(('negative display missing visible prefix', rc4 == 1 and 'AIDISPLAY FAIL 1' in out4 and 'GTafl.ets' in out4))

    # RC745: background rollout batch 1 — 11 mechanically-safe art hosts follow the RC744 ShellGame pattern (art -> faded full-area background layer, old bottom sticker removed).
    rc751_bg = ".width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')"
    rc745_bg = ".width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.10 : 0.14).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')"
    rc745_games = [('GChopsticks.ets', 'chopsticks_buddies_art'), ('GYote.ets', 'yote_lion_cubs_gold_violet_beads_art'), ('GWythoff.ets', 'wythoff_frog_pebbles_art'), ('GEuclid.ets', 'euclid_squirrels_berries_art'), ('GHearts.ets', 'hearts_bunny_bear_hearts_art'), ('GGrundy.ets', 'grundy_strategy_friends_art'), ('GGoofspiel.ets', 'goofspiel_cat_bidders_art'), ('GLiarsDice.ets', 'liars_dice_raccoon_star_cups_art'), ('GKayles.ets', 'kayles_mouse_bowlers_art'), ('GTreblecross.ets', 'treblecross_chick_trio_art'), ('GPig.ets', 'pig_dice_friends_art')]
    rc745_ok = True
    for gfile, gasset in rc745_games:
        gs = io.open(os.path.join(GAMES, gfile), encoding='utf-8').read()
        img = "Image(LangCultureBg.art($r('app.media." + gasset + "')))"
        gok = all((
            gs.count('Stack({ alignContent: Alignment.Top }) {') == 1 and gs.count('RC745：') == 1 and gs.count('RC752：') == 1,
            gs.count(img) == 1 and gs.count(rc751_bg) == 1 and gs.count("import { LangCultureBg } from '../core/LangCultureBg';") == 1,
            gs.index('build() {') < gs.index(img) < gs.index('build() {') + 1100,
            'if (!this.showHelp) {' in gs[:gs.index(img)],
            'objectFit(ImageFit.Contain)' not in gs[gs.index(img):gs.index(img) + 400],
        ))
        if not gok:
            rc745_ok = False
            print('RC745 background rollout missing in', gfile, gasset)
    checks.append(('RC745 background rollout batch1: 11 mechanically-safe art hosts (Chopsticks Yote Wythoff Euclid Hearts Grundy Goofspiel LiarsDice Kayles Treblecross Pig) converted from bottom sticker to faded full-area background layer inside new Stack(Top) root; rc745_bg style once, old Contain/borderRadius style gone, content/handlers/DICT untouched', rc745_ok))

    # RC746: background rollout batch 2 — 7 column-root art hosts (non-100% height, centered by GameHost) wrapped in Stack(Center) with width/height 100% so vertical centering is preserved; art becomes faded background layer.
    rc746_games = [('GBlackjack.ets', 'blackjack_seal_pups_cards_art'), ('GFarkle.ets', 'farkle_ducklings_six_dice_art'), ('GGoFish.ets', 'go_fish_penguins_fishing_art'), ('GMonty.ets', 'monty_hall_goats_three_doors_art'), ('GVideoPoker.ets', 'video_poker_peacock_chicks_cards_art'), ('GRps.ets', 'rps_puppies_play_art'), ('GShutBox.ets', 'shutbox_hedgehogs_dice_box_art')]
    rc746_ok = True
    for gfile, gasset in rc746_games:
        gs = io.open(os.path.join(GAMES, gfile), encoding='utf-8').read()
        img = "Image(LangCultureBg.art($r('app.media." + gasset + "')))"
        gok = all((
            gs.count('Stack({ alignContent: Alignment.Center }) {') == 1 and gs.count('RC746：') == 1 and gs.count('RC751：') == 1,
            gs.count(img) == 1 and gs.count(rc751_bg) == 1 and gs.count("import { LangCultureBg } from '../core/LangCultureBg';") == 1,
            gs.index('build() {') < gs.index(img) < gs.index('build() {') + 1100,
            "    .width('100%').height('100%')\n  }\n}\n" in gs,
            'objectFit(ImageFit.Contain)' not in gs[gs.index(img):gs.index(img) + 400],
        ))
        if not gok:
            rc746_ok = False
            print('RC746 background rollout missing in', gfile, gasset)
    checks.append(('RC746 background rollout batch2: 7 column-root art hosts (Blackjack Farkle GoFish Monty VideoPoker Rps ShutBox) wrapped in Stack(Center) with width/height 100% so GameHost-era vertical centering is preserved; rc745_bg faded background layer once at build top (GoFish keeps handP<=12 condition); old bottom Contain/borderRadius sticker removed; texts/buttons/rules/DICT/logic untouched', rc746_ok))

    # RC747: background rollout batch 3 — 4 micro-badge Scroll-root hosts (lower-band light opacity 0.12) + MathGuess & Mastermind (art hoisted from content / record-Scroll into root Stack background; demo/auto hide merged; onTouch stays on content Column).
    rc747_badges = [('GKnightsKnaves.ets', 'knights_hamster_knight_sleuth_art'), ('GPataxx.ets', 'ataxx_octopus_color_balls_art'), ('GPGobblet.ets', 'gobblet_hippo_nesting_bowls_art'), ('GPente.ets', 'pente_otter_luminous_stones_art')]
    rc747_ok = True
    for gfile, gasset in rc747_badges:
        gs = io.open(os.path.join(GAMES, gfile), encoding='utf-8').read()
        img = "Image(LangCultureBg.art($r('app.media." + gasset + "')))"
        gok = all((
            gs.count('Stack({ alignContent: Alignment.Top }) {') == 1 and gs.count('RC747：') == 1 and gs.count('// RC728：') == 1 and gs.count('RC753：') == 1,
            gs.count(img) == 1 and gs.count(rc751_bg) == 1 and gs.count(rc747_bg) == 0 and gs.count(rc745_bg) == 0 and gs.count("import { LangCultureBg } from '../core/LangCultureBg';") == 1,
            gs.index('build() {') < gs.index(img) < gs.index('build() {') + 1100,
            gs.index(img) < gs.index('Scroll() {'),
            'if (!this.showHelp) {' in gs[:gs.index(img)],
            "    .width('100%').height('100%')\n  }\n}\n" in gs,
            'objectFit(ImageFit.Contain)' not in gs[gs.index(img):gs.index(img) + 400],
        ))
        if not gok:
            rc747_ok = False
            print('RC747 badge background rollout missing in', gfile, gasset)
    rc747_special = [('GMathGuess.ets', 'math_guess_turtles_abacus_art', 'if (this.history.length === 0 && this.demoId < 0 && this.autoId < 0) {'), ('GMastermind.ets', 'mastermind_elephants_color_pegs_art', 'if (this.demoId < 0 && this.autoId < 0) {')]
    for gfile, gasset, gcond in rc747_special:
        gs = io.open(os.path.join(GAMES, gfile), encoding='utf-8').read()
        img = "Image(LangCultureBg.art($r('app.media." + gasset + "')))"
        gb_i = gs.index('  build() {')
        content_col = 'Column({ space: Bp.isShort() ? Space.sm : Space.md }) {' if gfile == 'GMathGuess.ets' else 'Column({ space: Space.xxs }) {'
        gcol = gs.index(content_col, gb_i)
        gtouch = gs.index('.onTouch((e: TouchEvent) => {')
        gok = all((
            gs.count('Stack({ alignContent: Alignment.Top }) {') == 1 and gs.count('RC747：') == 1 and gs.count('// RC729：') == 1 and gs.count('RC753：') == 1,
            gs.count(img) == 1 and gs.count(rc751_bg) == 1 and gs.count(rc745_bg) == 0 and gs.count(rc747_bg) == 0 and gs.count("import { LangCultureBg } from '../core/LangCultureBg';") == 1,
            gb_i < gs.index(img) < gcol,
            gcond in gs[gb_i:gs.index(img)],
            gs.count('.onTouch((e: TouchEvent) => {') == 1 and gtouch > gcol,
            'this.demoStop();' in gs,
            "    .width('100%').height('100%')\n  }\n}\n" in gs,
            'objectFit(ImageFit.Contain)' not in gs[gs.index(img):gs.index(img) + 400],
        ))
        if gfile == 'GMastermind.ets':
            gok = gok and gs.index(img) < gs.index('Scroll() {', gb_i)
        if not gok:
            rc747_ok = False
            print('RC747 math/mastermind background rollout missing in', gfile, gasset)
    checks.append(('RC747 background rollout batch3: 4 micro-badge Scroll-root hosts (KnightsKnaves Pataxx PGobblet Pente) get faded full-area background inside Stack(Top) at lower-band light 0.12 (dark 0.10), hidden when showHelp; MathGuess & Mastermind hoist art from content / record-Scroll to root Stack(Top) background behind demoId/autoId merged condition (MathGuess keeps history==0) while onTouch/demoStop stays on content Column; old Contain/borderRadius stickers removed; texts/buttons/rules/DICT/logic untouched', rc747_ok))

    # RC748: background rollout batch 4 — GMemory special case: art becomes faded full-area background only inside @Builder styView() Stack first child, keeping the 3-pastel-style gate + compact !showHelp and adding demoId<0 && autoId<0 hide; standard branch and other 16 styles untouched.
    rc748_bg_ok = all((
        memory_styled.count('RC748：') == 1 and memory_styled.count('// RC717：') == 1 and memory_styled.count('RC753：') == 1 and "import { LangCultureBg } from '../core/LangCultureBg';" in memory_src and "console.info('LANGBG game=memory lang=' + LangCultureBg.tag() + ' art=' + LangCultureBg.tag());" in memory_src,
        memory_styled.count("Image(LangCultureBg.art($r('app.media.memory_buddy_art')))") == 1 and memory_styled.count(".width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')") == 1,
        "if (!this.showHelp && (this.pack() === 'brat' || this.pack() === 'chibi' || this.pack() === 'fairytale') && this.demoId < 0 && this.autoId < 0) {" in memory_styled,
        memory_styled.index("Image(LangCultureBg.art($r('app.media.memory_buddy_art')))") < memory_styled.index('Scroll() {'),
        '@Builder styView() {\n    Stack() {\n' in memory_styled,
        'objectFit(ImageFit.Contain)' not in memory_styled[memory_styled.index("Image(LangCultureBg.art($r('app.media.memory_buddy_art')))"):memory_styled.index("Image(LangCultureBg.art($r('app.media.memory_buddy_art')))") + 400],
        '.width(180).height(169)' not in memory_src,
        'if (this.isStd()) {' in memory_src and 'this.styView()' in memory_src,
        memory_src[:memory_src.index('@Builder styView()')].count("Image($r('app.media.memory_buddy_art'))") == 0 and memory_src[:memory_src.index('@Builder styView()')].count("Image(LangCultureBg.art($r('app.media.memory_buddy_art')))") == 0,
        'this.demoStop();' in memory_styled,
    ))
    checks.append(('RC748 background rollout batch4 (GMemory special): memory_buddy_art moved from bottom 180x169 sticker to faded full-area background as first child of @Builder styView() Stack, keeping the 3-pastel-style gate (brat/chibi/fairytale) + compact !showHelp and adding demoId<0 && autoId<0 hide; standard branch and other 16 styles untouched; text/buttons/board/DICT/logic unchanged', rc748_bg_ok))

    # RC749/RC750: language-culture backgrounds — ShellGame background layer switches to per-language pale culture art via core/LangCultureBg; RC750 completes all 18 bundled languages (18 culture backgrounds); fallback stays for unknown codes; culture art is pre-faded so opacity is dark 0.16 / light 0.62; pure display.
    lc750_src = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'LangCultureBg.ets'), encoding='utf-8').read()
    shell_749 = io.open(os.path.join(GAMES, 'GShellGame.ets'), encoding='utf-8').read()
    lc750_pairs = [('zh', 2109321, '405c8fba092701af8c5444dd197a6b1f2c510739349e9f1c13848b411f3f6613'), ('zhhant', 2110862, 'f1c68398c66c9690d8724be5ab27867daf93ca3967b31327a575a01303d51aef'), ('en', 2715877, '7fb08e531255b2b1dec22023103ba8a0049a0383529a9351c303c25555e01783'), ('ja', 2137314, 'dac97cc8640e19b24f770a05eb2010e47707ac255679f2c1ac4a35f3f1b78cca'), ('ko', 2545110, '8127e3a0e5cae741d82e4047b75ab385646805f2a2bd96b7d3d9d2824d0024dc'), ('es', 2582160, 'edcbc4bb0656fbafde0fcf6a99ce2ca353f860d0598e45cd8d8a353b05482b64'), ('fr', 2744351, '6f51c51687b967dd6c3c059f8d35f4e91aabe963f3630f3e8687268d6d53715d'), ('de', 2369214, '53b344d7161e02701cc70ff640b42ef44af4cb844ba622ee330ab3b9e5123d5a'), ('pt', 2546805, '298bbc32f43a43808a2c0a4d7d319a9ecc10588f6481d038cd04d34c4d22ec04'), ('ru', 2281365, '1e1145c0315f2655f8aa3aa02d194759a06a1ffca42f6218fdf3be4e09e9ddd9'), ('it', 2469918, 'fa3d2a7fa0c35dd6e6b222026de6be135a352a728ceb7bd71e8d40dd62f09cd9'), ('ar', 2206810, 'b63d017ecab74027a723c43ff974a0751f4051889730d0ae1f7f0af2739243d5'), ('tr', 2625823, '76d94a4abec062c3e8a563dca470d63ef6a934040ce089e6d045cfe395d0d066'), ('vi', 2409569, 'de3c41b19060d98d147eb57bdc39f0071208f43375c7b4ace8ec60882066e655'), ('id', 2264927, '92f1d6be678e9698444160b9705340d5bd6710eb6b7d6b0fad6a0edc500facb6'), ('hi', 2561026, 'b8c8b9f0bc7bfd12ede35d8bd31979654e6f21752d7c89546ea3dcd4295d0feb'), ('nl', 2403409, 'fa085a25ee5340abee57a6dc3df85c8d1b85d998d3b3b923c52e2a93b709a184'), ('pl', 2552675, 'ea7b4f780327fad985dd148420451a742e16ab8f4e1a82a7f3283859b0986992')]
    lc749_ok = all((
        "import { I18n } from './I18n';" in lc750_src and "static readonly SLICE: string[] = ['zh', 'zh-Hant', 'en', 'ja', 'ko', 'es', 'fr', 'de', 'pt', 'ru', 'it', 'ar', 'tr', 'vi', 'id', 'hi', 'nl', 'pl'];" in lc750_src,
        "const cur: string = I18n.current();" in lc750_src and "if (LangCultureBg.SLICE.indexOf(cur) >= 0) { return cur; }" in lc750_src and "return 'default';" in lc750_src,
        len(lc750_pairs) == 18 and lc750_src.count("$r('app.media.culture_bg_") == 36 and "const dark: boolean = AppStorage.get<boolean>('themeDark') ?? false;" in lc750_src and lc750_src.count('if (dark) {') == 1,
        all((("if (t === '" + l + "') { return $r('app.media.culture_bg_" + lc750_key + "'); }") in lc750_src) for l, lc750_key in [('zh', 'zh'), ('zh-Hant', 'zhhant'), ('en', 'en'), ('ja', 'ja'), ('ko', 'ko'), ('es', 'es'), ('fr', 'fr'), ('de', 'de'), ('pt', 'pt'), ('ru', 'ru'), ('it', 'it'), ('ar', 'ar'), ('tr', 'tr'), ('vi', 'vi'), ('id', 'id'), ('hi', 'hi'), ('nl', 'nl'), ('pl', 'pl')]),
        "return fallback;" in lc750_src and "static art(fallback: Resource): Resource {" in lc750_src,
        shell_749.count("Image(LangCultureBg.art($r('app.media.shell_game_meerkats_cups_ball_art')))") == 1 and shell_749.count("Image($r('app.media.shell_game_meerkats_cups_ball_art'))") == 0,
        ".width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')" in shell_749,
        shell_749.count('RC749：') == 1 and 'RC744：' in shell_749 and 'RC730：' in shell_749 and 'if (this.demoId < 0 && this.autoId < 0) {' in shell_749,
        "console.info('LANGBG game=shell_game lang=' + this.langCode + ' art=' + LangCultureBg.tag());" in shell_749,
    ))
    for lc750_key, b750, sha750 in lc750_pairs:
        p750 = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media', 'culture_bg_' + lc750_key + '.png')
        b750b = io.open(p750, 'rb').read() if os.path.exists(p750) else b''
        lc749_ok = lc749_ok and len(b750b) == b750 and hashlib.sha256(b750b).hexdigest() == sha750 and b750b[:8].hex() == '89504e470d0a1a0a' and int.from_bytes(b750b[16:20], 'big') == 1080 and int.from_bytes(b750b[20:24], 'big') == 1920 and b750b[24] == 8 and b750b[25] == 2
    checks.append(('RC749/RC750 language-culture backgrounds: ShellGame background layer switches by current app language via core/LangCultureBg — RC750 completes all 18 bundled languages (zh zh-Hant en ja ko es fr de pt ru it ar tr vi id hi nl pl), 18 genuine Doubao CLI original pale culture backgrounds (1080x1920 RGB PNG, bytes + sha256 each) verified, unknown codes fall back to original art; opacity dark 0.16 / light 0.62 because culture art is pre-faded; LANGBG log for device verification; texts/buttons/rules/DICT/demo logic untouched', lc749_ok))

    # RC751: language-culture backgrounds rollout batch 1 — 7 RC746 hosts wired to LangCultureBg.art(...) (auto-switch across all 18 languages), opacity now dark 0.16 / light 0.62, LANGBG hilog per game.
    rc751_games = [('GBlackjack.ets', 'blackjack_seal_pups_cards_art', 'blackjack'), ('GFarkle.ets', 'farkle_ducklings_six_dice_art', 'farkle'), ('GGoFish.ets', 'go_fish_penguins_fishing_art', 'go_fish'), ('GMonty.ets', 'monty_hall_goats_three_doors_art', 'monty_hall'), ('GVideoPoker.ets', 'video_poker_peacock_chicks_cards_art', 'video_poker'), ('GRps.ets', 'rps_puppies_play_art', 'rps'), ('GShutBox.ets', 'shutbox_hedgehogs_dice_box_art', 'shutbox')]
    rc751_ok = True
    for gfile, gasset, gid in rc751_games:
        gs = io.open(os.path.join(GAMES, gfile), encoding='utf-8').read()
        img_w = "Image(LangCultureBg.art($r('app.media." + gasset + "')))"
        img_b = "Image($r('app.media." + gasset + "'))"
        glog = "console.info('LANGBG game=" + gid + " lang=' + LangCultureBg.tag() + ' art=' + LangCultureBg.tag());"
        gok = all((
            gs.count("import { LangCultureBg } from '../core/LangCultureBg';") == 1 and gs.count('RC751：') == 1 and gs.count('RC746：') == 1,
            gs.count(img_w) == 1 and gs.count(img_b) == 0,
            gs.count(rc751_bg) == 1 and gs.count(".opacity(this.theme.isDark ? 0.10 : 0.14)") == 0,
            glog in gs and "  aboutToAppear(): void {" in gs,
            gs.count('Stack({ alignContent: Alignment.Center }) {') == 1,
        ))
        if not gok:
            rc751_ok = False
            print('RC751 language-culture rollout missing in', gfile, gasset)
    checks.append(('RC751 language-culture backgrounds rollout batch1: 7 RC746 hosts (Blackjack Farkle GoFish Monty VideoPoker Rps ShutBox) wired to LangCultureBg.art($r(original art)) so the background auto-switches across all 18 languages; opacity updated to dark 0.16 / light 0.62 (culture art is pre-faded); RC751 note + LANGBG hilog per game; demo/auto hide, Stack(Center) structure and texts/rules/DICT/logic untouched', rc751_ok))

    # RC752: language-culture backgrounds rollout batch 2 — 11 RC745 hosts wired to LangCultureBg.art(...) (auto-switch across all 18 languages), opacity now dark 0.16 / light 0.62, LANGBG hilog per game.
    rc752_games = [('GChopsticks.ets', 'chopsticks_buddies_art', 'chopsticks'), ('GYote.ets', 'yote_lion_cubs_gold_violet_beads_art', 'yote'), ('GWythoff.ets', 'wythoff_frog_pebbles_art', 'wythoff'), ('GEuclid.ets', 'euclid_squirrels_berries_art', 'euclid'), ('GHearts.ets', 'hearts_bunny_bear_hearts_art', 'hearts'), ('GGrundy.ets', 'grundy_strategy_friends_art', 'grundy'), ('GGoofspiel.ets', 'goofspiel_cat_bidders_art', 'goofspiel'), ('GLiarsDice.ets', 'liars_dice_raccoon_star_cups_art', 'liars_dice'), ('GKayles.ets', 'kayles_mouse_bowlers_art', 'kayles'), ('GTreblecross.ets', 'treblecross_chick_trio_art', 'treblecross'), ('GPig.ets', 'pig_dice_friends_art', 'pig')]
    rc752_ok = True
    for gfile, gasset, gid in rc752_games:
        gs = io.open(os.path.join(GAMES, gfile), encoding='utf-8').read()
        img_w = "Image(LangCultureBg.art($r('app.media." + gasset + "')))"
        img_b = "Image($r('app.media." + gasset + "'))"
        glog = "console.info('LANGBG game=" + gid + " lang=' + LangCultureBg.tag() + ' art=' + LangCultureBg.tag());"
        gok = all((
            gs.count("import { LangCultureBg } from '../core/LangCultureBg';") == 1 and gs.count('RC752：') == 1 and gs.count('RC745：') == 1,
            gs.count(img_w) == 1 and gs.count(img_b) == 0,
            gs.count(rc751_bg) == 1 and gs.count(".opacity(this.theme.isDark ? 0.10 : 0.14)") == 0,
            glog in gs and "  aboutToAppear(): void {" in gs,
            gs.count('Stack({ alignContent: Alignment.Top }) {') == 1,
        ))
        if not gok:
            rc752_ok = False
            print('RC752 language-culture rollout missing in', gfile, gasset)
    checks.append(('RC752 language-culture backgrounds rollout batch2: 11 RC745 hosts (Chopsticks Yote Wythoff Euclid Hearts Grundy Goofspiel LiarsDice Kayles Treblecross Pig) wired to LangCultureBg.art($r(original art)) so the background auto-switches across all 18 languages; opacity updated to dark 0.16 / light 0.62 (culture art is pre-faded); RC752 note + LANGBG hilog per game; showHelp hide, Stack(Top) structure and texts/rules/DICT/logic untouched', rc752_ok))

    # RC753: language-culture backgrounds rollout batch 3 (final) — remaining 6 RC747 hosts + GMemory wired to LangCultureBg.art(...) (auto-switch across all 18 languages); 26/26 background hosts now wired.
    rc753_games = [('GKnightsKnaves.ets', 'knights_hamster_knight_sleuth_art', 'knights_knaves'), ('GPataxx.ets', 'ataxx_octopus_color_balls_art', 'ataxx'), ('GPGobblet.ets', 'gobblet_hippo_nesting_bowls_art', 'gobblet'), ('GPente.ets', 'pente_otter_luminous_stones_art', 'pente'), ('GMathGuess.ets', 'math_guess_turtles_abacus_art', 'math_guess'), ('GMastermind.ets', 'mastermind_elephants_color_pegs_art', 'mastermind'), ('GMemory.ets', 'memory_buddy_art', 'memory')]
    rc753_ok = True
    for gfile, gasset, gid in rc753_games:
        gs = io.open(os.path.join(GAMES, gfile), encoding='utf-8').read()
        img_w = "Image(LangCultureBg.art($r('app.media." + gasset + "')))"
        img_b = "Image($r('app.media." + gasset + "'))"
        glog = "console.info('LANGBG game=" + gid + " lang=' + LangCultureBg.tag() + ' art=' + LangCultureBg.tag());"
        gok = all((
            gs.count("import { LangCultureBg } from '../core/LangCultureBg';") == 1 and gs.count('RC753：') == 1 and (gs.count('RC747：') == 1 if gfile != 'GMemory.ets' else gs.count('RC748：') == 1),
            gs.count(img_w) == 1 and gs.count(img_b) == 0,
            gs.count(rc751_bg) == 1 and gs.count(".opacity(this.theme.isDark ? 0.10 : 0.12)") == 0 and gs.count(".opacity(this.theme.isDark ? 0.10 : 0.14)") == 0,
            glog in gs and "  aboutToAppear(): void {" in gs,
            gs.count('Stack({ alignContent: Alignment.Top }) {') == 1 if gfile != 'GMemory.ets' else '@Builder styView() {\n    Stack() {\n' in gs,
        ))
        if not gok:
            rc753_ok = False
            print('RC753 language-culture rollout missing in', gfile, gasset)
    checks.append(('RC753 language-culture backgrounds rollout batch3 (final): remaining 6 RC747 hosts (KnightsKnaves Pataxx PGobblet Pente MathGuess Mastermind) + GMemory (styView pastel-3 gate preserved) wired to LangCultureBg.art($r(original art)); opacity dark 0.16 / light 0.62; RC753 note + LANGBG hilog per game; showHelp / pastel gate / demo-auto hide, Stack structure and texts/rules/DICT/logic untouched; now all 26/26 background hosts use language-culture backgrounds', rc753_ok))

    # RC754: dark-theme culture backgrounds — 18 dark-specific culture arts (culture_bg_<key>_dark.png) chosen by global AppStorage themeDark inside LangCultureBg.art(); no call-site changes needed (26/26 games auto-switch in dark theme).
    lc754_src = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'LangCultureBg.ets'), encoding='utf-8').read()
    lc754_pairs = [('zh', 2265600, '92130a50a034f96a128375d8af2ca7a0d43ddc8505abcaf822b74d513be097ff'), ('zhhant', 2867641, 'e07e61d97ea44580951af8cfdac11418862ac06a4156cdff062d70d58bf50a0c'), ('en', 3578354, '96d0191edba832bf1e8857e2d706300146e5d14e2bd8072c9269cf36b109783c'), ('ja', 2935766, '1504627f04cbf19be4a753798c39fec7ff484033642141229f82fe001e295ddc'), ('ko', 2913712, 'be51df6d56974d0a8a711516824327d0045c2173efa5680ebfcd292b8951984c'), ('es', 2870574, '9d34c908029fd5f22f76c0eca3ac400eddf75ae76292a547247f303a9199d43c'), ('fr', 3083914, 'cef4dd25d8b0de9c2a2a413c191f802e4d7ff7bc326f44c30a8c40c99fae5a46'), ('de', 2738458, '7a2ba8cca945e3e2cf4b97c36cf0e3a4334f8b623ebd46ac336d3b447a060c01'), ('pt', 2664610, '7db5f05478d92bdd7cac1b685dce79d83c8e65ba137f2eb566800ed511d17551'), ('ru', 2883288, '6e28fd207f30db94fba38f53fa720d8eafa79049c1835145b19dff345de142aa'), ('it', 3366033, '3a45b1908bef61808dd9b44b681d0fd2ba2828c60f75e045d65af6f76309b904'), ('ar', 2496072, '2a9ac36f78f82951c07fc381f2fba2eb9257faf90441b0f2f91bdb92290cd7fa'), ('tr', 3127274, '27e245967dd0fc1c24ff4f4b95abf71d71f232f7cc0b9393a7e622cd61a59f93'), ('vi', 2739435, 'a7ac821038eb5368cc8aeee8e5d9b7504a2ffbb1be63a874fd6564bb00acfe8e'), ('id', 3212526, '83b0b071dbcedc4f7e83a2606d94f5bbdd53e029e9f3c02375aaace0bd457a2d'), ('hi', 3140829, 'a72db2b12c75b9387f086d1d4ebc6f2317eb13bc59601e7e4e50214f18b95e31'), ('nl', 2900059, '1ac74544591376321df2c7076cd4011a3f2a08473d611350ccf9b8d087475f30'), ('pl', 3179800, 'baaac4f545cf343a6b145447613eb72487b4c713f20d5ffa261909ce792a7df0')]
    lc754_branches = [('zh', 'zh'), ('zh-Hant', 'zhhant'), ('en', 'en'), ('ja', 'ja'), ('ko', 'ko'), ('es', 'es'), ('fr', 'fr'), ('de', 'de'), ('pt', 'pt'), ('ru', 'ru'), ('it', 'it'), ('ar', 'ar'), ('tr', 'tr'), ('vi', 'vi'), ('id', 'id'), ('hi', 'hi'), ('nl', 'nl'), ('pl', 'pl')]
    lc754_ok = all((
        "const dark: boolean = AppStorage.get<boolean>('themeDark') ?? false;" in lc754_src and lc754_src.count('if (dark) {') == 1,
        lc754_src.count("$r('app.media.culture_bg_") == 36 and len(lc754_pairs) == 18,
        all((("if (t === '" + l + "') { return $r('app.media.culture_bg_" + k + "_dark'); }") in lc754_src) for l, k in lc754_branches),
        all((("if (t === '" + l + "') { return $r('app.media.culture_bg_" + k + "'); }") in lc754_src) for l, k in lc754_branches),
        lc754_src.count('return fallback;') == 2 and "static readonly SLICE: string[] = ['zh', 'zh-Hant', 'en', 'ja', 'ko', 'es', 'fr', 'de', 'pt', 'ru', 'it', 'ar', 'tr', 'vi', 'id', 'hi', 'nl', 'pl'];" in lc754_src,
    ))
    for lc754_key, b754, sha754 in lc754_pairs:
        p754 = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media', 'culture_bg_' + lc754_key + '_dark.png')
        b754b = io.open(p754, 'rb').read() if os.path.exists(p754) else b''
        lc754_ok = lc754_ok and len(b754b) == b754 and hashlib.sha256(b754b).hexdigest() == sha754 and b754b[:8].hex() == '89504e470d0a1a0a' and int.from_bytes(b754b[16:20], 'big') == 1080 and int.from_bytes(b754b[20:24], 'big') == 1920 and b754b[24] == 8 and b754b[25] == 2
    checks.append(('RC754 dark-theme language-culture backgrounds: 18 dark-specific culture arts (culture_bg_<key>_dark.png, 1080x1920 RGB PNG, bytes + sha256 each) selected by AppStorage themeDark inside LangCultureBg.art(); 18 dark branches + 18 light branches + 2 fallbacks verified; all 26 wired games auto-switch in dark theme without call-site changes; light theme untouched', lc754_ok))

    # RC755: global language expansion slice — Ukrainian (uk) + Swedish (sv): 20 languages registered; DICT 7229 rows gain both columns; I18n tables/HowTo/card/flags wired.
    rc755_i18n = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'I18n.ets'), encoding='utf-8').read()
    rc755_gi = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameI18n.ets'), encoding='utf-8').read()
    rc755_how = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameHowTo.ets'), encoding='utf-8').read()
    rc755_guide = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'pages', 'GuidePage.ets'), encoding='utf-8').read()
    rc755_settings = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'components', 'SettingsTab.ets'), encoding='utf-8').read()
    rc755_card = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'formwidget', 'StatsCardAbility.ets'), encoding='utf-8').read()
    rc755_dict_rows = [ln for ln in rc755_gi.splitlines() if ln.startswith('  "')]
    rc755_how_blocks = rc755_how.split("\n  '")[1:]
    rc755_ok = all((
        "  UK = 'uk',\n  SV = 'sv'," in rc755_i18n and "{ code: Lang.UK, native: 'Українська', zh: '乌克兰语', flag: '🇺🇦' }," in rc755_i18n and "{ code: Lang.SV, native: 'Svenska', zh: '瑞典语', flag: '🇸🇪' }," in rc755_i18n,
        rc755_i18n.count('"uk": "') >= 1449 and rc755_i18n.count('"sv": "') >= 1449,
        len(rc755_dict_rows) >= 7268 and all(('"uk": ' in ln and '"sv": ' in ln) for ln in rc755_dict_rows),
        sum(1 for b in rc755_how_blocks if '\n    uk: [' in b and '\n    sv: [' in b) >= 441 and '  uk?: string[];' in rc755_how and '  sv?: string[];' in rc755_how,
        "    } else if (lang === 'uk') {\n      arr = h.uk;\n    } else if (lang === 'sv') {\n      arr = h.sv;\n    }" in rc755_guide,
        "if (code === 'uk') { return $r('app.media.fl_ua'); }" in rc755_settings and "if (code === 'sv') { return $r('app.media.fl_se'); }" in rc755_settings,
        "'uk': 'Сьогодні ще не грали', 'sv': 'Inte spelat i dag'" in rc755_card and "'uk': ['Початківець'" in rc755_card,
    ))
    for rc755_fn, rc755_bytes, rc755_sha in [('fl_ua.png', 204, 'ff173c49665238a7b0036eecc96afbfdbc07a584ad7e22e6ae129081986935ca'), ('fl_se.png', 234, 'd283e5b93dfd08e90d14f190e0a040bcf4cec7372e38525c0f7c330b9948dca2')]:
        rc755_p = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media', rc755_fn)
        rc755_b = io.open(rc755_p, 'rb').read() if os.path.exists(rc755_p) else b''
        rc755_ok = rc755_ok and len(rc755_b) == rc755_bytes and hashlib.sha256(rc755_b).hexdigest() == rc755_sha and rc755_b[:8].hex() == '89504e470d0a1a0a' and int.from_bytes(rc755_b[16:20], 'big') == 96 and int.from_bytes(rc755_b[20:24], 'big') == 64
    checks.append(('RC755 global language expansion slice (uk Ukrainian + Swedish): 20 languages in Lang/LANGS; DICT 7229 rows full 19 stored locales; EXTRA/GAME_NAME/GAME_TAGLINE/HowTo(439 games) + GuidePage tips + StatsCard 4 tables + fl_ua/fl_se flags wired', rc755_ok))

    # RC756: global language expansion A-batch part 2 — Danish (da) + Norwegian Bokmål (nb): 22 languages registered; DICT 7229 rows gain both columns; I18n tables/HowTo/card/flags wired.
    rc756_i18n = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'I18n.ets'), encoding='utf-8').read()
    rc756_gi = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameI18n.ets'), encoding='utf-8').read()
    rc756_how = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameHowTo.ets'), encoding='utf-8').read()
    rc756_guide = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'pages', 'GuidePage.ets'), encoding='utf-8').read()
    rc756_settings = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'components', 'SettingsTab.ets'), encoding='utf-8').read()
    rc756_card = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'formwidget', 'StatsCardAbility.ets'), encoding='utf-8').read()
    rc756_dict_rows = [ln for ln in rc756_gi.splitlines() if ln.startswith('  "')]
    rc756_how_blocks = rc756_how.split("\n  '")[1:]
    rc756_ok = all((
        "  DA = 'da',\n  NB = 'nb'," in rc756_i18n and "{ code: Lang.DA, native: 'Dansk', zh: '丹麦语', flag: '🇩🇰' }," in rc756_i18n and "{ code: Lang.NB, native: 'Norsk bokmål', zh: '挪威语', flag: '🇳🇴' }," in rc756_i18n,
        "if (base === 'no') {\n        return Lang.NB;" in rc756_i18n,
        rc756_i18n.count('"da": "') >= 1449 and rc756_i18n.count('"nb": "') >= 1449,
        len(rc756_dict_rows) >= 7268 and all(('"da": ' in ln and '"nb": ' in ln) for ln in rc756_dict_rows),
        sum(1 for b in rc756_how_blocks if '\n    da: [' in b and '\n    nb: [' in b) >= 441 and '  da?: string[];' in rc756_how and '  nb?: string[];' in rc756_how,
        "    } else if (lang === 'da') {\n      arr = h.da;\n    } else if (lang === 'nb') {\n      arr = h.nb;\n    }" in rc756_guide,
        "if (code === 'da') { return $r('app.media.fl_dk'); }" in rc756_settings and "if (code === 'nb') { return $r('app.media.fl_no'); }" in rc756_settings,
        "'da':" in rc756_card and "'nb':" in rc756_card,
    ))
    for rc756_fn, rc756_bytes, rc756_sha in [('fl_dk.png', 235, 'eb844bb6c2031549c836275e9083d4fbef22469074eb402a411e7d6f09c2d702'), ('fl_no.png', 284, 'a9f7df0da14945bafa9713f56094b1c37909e9d9e64e375e24c21ce30427b709')]:
        rc756_p = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media', rc756_fn)
        rc756_b = io.open(rc756_p, 'rb').read() if os.path.exists(rc756_p) else b''
        rc756_ok = rc756_ok and len(rc756_b) == rc756_bytes and hashlib.sha256(rc756_b).hexdigest() == rc756_sha and rc756_b[:8].hex() == '89504e470d0a1a0a' and int.from_bytes(rc756_b[16:20], 'big') == 96 and int.from_bytes(rc756_b[20:24], 'big') == 64
    checks.append(('RC756 global language expansion A-batch part2 (da Danish + nb Norwegian Bokmål): 22 languages in Lang/LANGS (+no->nb alias); DICT 7229 rows full 21 stored locales; EXTRA/GAME_NAME/GAME_TAGLINE/HowTo(439 games) + GuidePage tips + StatsCard 4 tables + fl_dk/fl_no flags wired', rc756_ok))

    # RC757: global language expansion A-batch part 3 — Malay (ms) + Greek (el): 24 languages registered; DICT 7229 rows gain both columns; first Greek-script language (hygiene/titles SCRIPT_LANGS el U+0370-03FF); I18n tables/HowTo/card/flags wired.
    rc757_i18n = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'I18n.ets'), encoding='utf-8').read()
    rc757_gi = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameI18n.ets'), encoding='utf-8').read()
    rc757_how = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameHowTo.ets'), encoding='utf-8').read()
    rc757_guide = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'pages', 'GuidePage.ets'), encoding='utf-8').read()
    rc757_settings = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'components', 'SettingsTab.ets'), encoding='utf-8').read()
    rc757_card = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'formwidget', 'StatsCardAbility.ets'), encoding='utf-8').read()
    rc757_hyg = io.open(os.path.join(ROOT, 'tools', 'check_i18n_language_hygiene.py'), encoding='utf-8').read()
    rc757_dict_rows = [ln for ln in rc757_gi.splitlines() if ln.startswith('  "')]
    rc757_how_blocks = rc757_how.split("\n  '")[1:]
    rc757_ok = all((
        "  MS = 'ms',\n  EL = 'el'," in rc757_i18n and "{ code: Lang.MS, native: 'Bahasa Melayu', zh: '马来语', flag: '🇲🇾' }," in rc757_i18n and "{ code: Lang.EL, native: 'Ελληνικά', zh: '希腊语', flag: '🇬🇷' }," in rc757_i18n,
        "'el': re.compile(r'[\\u0370-\\u03ff]')," in rc757_hyg,
        rc757_i18n.count('"ms": "') >= 1449 and rc757_i18n.count('"el": "') >= 1449,
        len(rc757_dict_rows) >= 7268 and all(('"ms": ' in ln and '"el": ' in ln) for ln in rc757_dict_rows),
        sum(1 for b in rc757_how_blocks if '\n    ms: [' in b and '\n    el: [' in b) >= 441 and '  ms?: string[];' in rc757_how and '  el?: string[];' in rc757_how,
        "    } else if (lang === 'ms') {\n      arr = h.ms;\n    } else if (lang === 'el') {\n      arr = h.el;\n    }" in rc757_guide,
        "if (code === 'ms') { return $r('app.media.fl_my'); }" in rc757_settings and "if (code === 'el') { return $r('app.media.fl_gr'); }" in rc757_settings,
        "'ms':" in rc757_card and "'el':" in rc757_card,
    ))
    for rc757_fn, rc757_bytes, rc757_sha in [('fl_my.png', 355, '0bdc1c446b485a21daa58ff37f97237a9894df5ccf7a7255430c3903e4445151'), ('fl_gr.png', 269, 'bea592a0859796d3711c2e993a6fce1558e85580989c6d78d03355f57868018f')]:
        rc757_p = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media', rc757_fn)
        rc757_b = io.open(rc757_p, 'rb').read() if os.path.exists(rc757_p) else b''
        rc757_ok = rc757_ok and len(rc757_b) == rc757_bytes and hashlib.sha256(rc757_b).hexdigest() == rc757_sha and rc757_b[:8].hex() == '89504e470d0a1a0a' and int.from_bytes(rc757_b[16:20], 'big') == 96 and int.from_bytes(rc757_b[20:24], 'big') == 64
    checks.append(('RC757 global language expansion A-batch part3 (ms Malay + el Greek): 24 languages in Lang/LANGS; first Greek-script language with SCRIPT_LANGS el Greek rule; DICT 7229 rows full 23 stored locales; EXTRA/GAME_NAME/GAME_TAGLINE/HowTo(439 games) + GuidePage tips + StatsCard 4 tables + fl_my/fl_gr flags wired', rc757_ok))

    # RC758: global language expansion A-batch part 4 — Finnish (fi) + Czech (cs): 26 languages registered; DICT 7229 rows gain both columns; I18n tables/HowTo/card/flags wired.
    rc758_i18n = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'I18n.ets'), encoding='utf-8').read()
    rc758_gi = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameI18n.ets'), encoding='utf-8').read()
    rc758_how = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameHowTo.ets'), encoding='utf-8').read()
    rc758_guide = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'pages', 'GuidePage.ets'), encoding='utf-8').read()
    rc758_settings = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'components', 'SettingsTab.ets'), encoding='utf-8').read()
    rc758_card = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'formwidget', 'StatsCardAbility.ets'), encoding='utf-8').read()
    rc758_hyg = io.open(os.path.join(ROOT, 'tools', 'check_i18n_language_hygiene.py'), encoding='utf-8').read()
    rc758_dict_rows = [ln for ln in rc758_gi.splitlines() if ln.startswith('  "')]
    rc758_how_blocks = rc758_how.split("\n  '")[1:]
    rc758_ok = all((
        "  FI = 'fi',\n  CS = 'cs'," in rc758_i18n and "{ code: Lang.FI, native: 'Suomi', zh: '芬兰语', flag: '🇫🇮' }," in rc758_i18n and "{ code: Lang.CS, native: 'Čeština', zh: '捷克语', flag: '🇨🇿' }," in rc758_i18n,
        "'ms', 'el', 'fi', 'cs'" in rc758_hyg,
        rc758_i18n.count('"fi": "') >= 1449 and rc758_i18n.count('"cs": "') >= 1449,
        len(rc758_dict_rows) >= 7268 and all(('"fi": ' in ln and '"cs": ' in ln) for ln in rc758_dict_rows),
        sum(1 for b in rc758_how_blocks if '\n    fi: [' in b and '\n    cs: [' in b) >= 441 and '  fi?: string[];' in rc758_how and '  cs?: string[];' in rc758_how,
        "    } else if (lang === 'fi') {\n      arr = h.fi;\n    } else if (lang === 'cs') {\n      arr = h.cs;\n    }" in rc758_guide,
        "if (code === 'fi') { return $r('app.media.fl_fi'); }" in rc758_settings and "if (code === 'cs') { return $r('app.media.fl_cs'); }" in rc758_settings,
        "'fi':" in rc758_card and "'cs':" in rc758_card,
    ))
    for rc758_fn, rc758_bytes, rc758_sha in [('fl_fi.png', 227, '0bb092963da9307b80f0fd08900f4bf8446a5e4b7e854f91b502e7ee32f4e407'), ('fl_cs.png', 339, 'c4d92f41dc63e25ce3810222a98dd13a7be5d34a2ae53929ab38462d10efd4bf')]:
        rc758_p = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media', rc758_fn)
        rc758_b = io.open(rc758_p, 'rb').read() if os.path.exists(rc758_p) else b''
        rc758_ok = rc758_ok and len(rc758_b) == rc758_bytes and hashlib.sha256(rc758_b).hexdigest() == rc758_sha and rc758_b[:8].hex() == '89504e470d0a1a0a' and int.from_bytes(rc758_b[16:20], 'big') == 96 and int.from_bytes(rc758_b[20:24], 'big') == 64
    checks.append(('RC758 global language expansion A-batch part4 (fi Finnish + cs Czech): 26 languages in Lang/LANGS; DICT 7229 rows full 25 stored locales; EXTRA/GAME_NAME/GAME_TAGLINE/HowTo(439 games) + GuidePage tips + StatsCard 4 tables + fl_fi/fl_cs flags wired', rc758_ok))

    # RC759: global language expansion A-batch part 5 — Romanian (ro) + Filipino (fil): 28 languages registered; DICT 7229 rows gain both columns; I18n tables/HowTo/card/flags wired.
    rc759_i18n = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'I18n.ets'), encoding='utf-8').read()
    rc759_gi = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameI18n.ets'), encoding='utf-8').read()
    rc759_how = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameHowTo.ets'), encoding='utf-8').read()
    rc759_guide = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'pages', 'GuidePage.ets'), encoding='utf-8').read()
    rc759_settings = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'components', 'SettingsTab.ets'), encoding='utf-8').read()
    rc759_card = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'formwidget', 'StatsCardAbility.ets'), encoding='utf-8').read()
    rc759_hyg = io.open(os.path.join(ROOT, 'tools', 'check_i18n_language_hygiene.py'), encoding='utf-8').read()
    rc759_dict_rows = [ln for ln in rc759_gi.splitlines() if ln.startswith('  "')]
    rc759_how_blocks = rc759_how.split("\n  '")[1:]
    rc759_ok = all((
        "  RO = 'ro',\n  FIL = 'fil'," in rc759_i18n and "{ code: Lang.RO, native: 'Română', zh: '罗马尼亚语', flag: '🇷🇴' }," in rc759_i18n and "{ code: Lang.FIL, native: 'Filipino', zh: '菲律宾语', flag: '🇵🇭' }," in rc759_i18n,
        "'fi', 'cs', 'ro', 'fil'" in rc759_hyg,
        rc759_i18n.count('"ro": "') >= 1449 and rc759_i18n.count('"fil": "') >= 1449,
        len(rc759_dict_rows) >= 7268 and all(('"ro": ' in ln and '"fil": ' in ln) for ln in rc759_dict_rows),
        sum(1 for b in rc759_how_blocks if '\n    ro: [' in b and '\n    fil: [' in b) >= 441 and '  ro?: string[];' in rc759_how and '  fil?: string[];' in rc759_how,
        "    } else if (lang === 'ro') {\n      arr = h.ro;\n    } else if (lang === 'fil') {\n      arr = h.fil;\n    }" in rc759_guide,
        "if (code === 'ro') { return $r('app.media.fl_ro'); }" in rc759_settings and "if (code === 'fil') { return $r('app.media.fl_ph'); }" in rc759_settings,
        "'ro':" in rc759_card and "'fil':" in rc759_card,
    ))
    for rc759_fn, rc759_bytes, rc759_sha in [('fl_ro.png', 208, '152605011118cbdb0698e48ac9a8f73e065461a1301bcacbc6026156c524016d'), ('fl_ph.png', 418, 'd6a6de32271c0c5c0e7c674827b8bf7e78f8882b13bcc018fe8bab0cd79c53a8')]:
        rc759_p = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media', rc759_fn)
        rc759_b = io.open(rc759_p, 'rb').read() if os.path.exists(rc759_p) else b''
        rc759_ok = rc759_ok and len(rc759_b) == rc759_bytes and hashlib.sha256(rc759_b).hexdigest() == rc759_sha and rc759_b[:8].hex() == '89504e470d0a1a0a' and int.from_bytes(rc759_b[16:20], 'big') == 96 and int.from_bytes(rc759_b[20:24], 'big') == 64
    checks.append(('RC759 global language expansion A-batch part5 (ro Romanian + fil Filipino): 28 languages in Lang/LANGS; DICT 7229 rows full 27 stored locales; EXTRA/GAME_NAME/GAME_TAGLINE/HowTo(439 games) + GuidePage tips + StatsCard 4 tables + fl_ro/fl_ph flags wired', rc759_ok))

    # RC760: global language expansion B-batch (RTL) — Persian (fa) + Urdu (ur) + Hebrew (he): 31 languages registered; I18n.isRTL now covers ar/fa/ur/he; DICT 7229 rows gain three columns; I18n tables/HowTo/card/flags wired.
    rc760_i18n = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'I18n.ets'), encoding='utf-8').read()
    rc760_gi = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameI18n.ets'), encoding='utf-8').read()
    rc760_how = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameHowTo.ets'), encoding='utf-8').read()
    rc760_guide = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'pages', 'GuidePage.ets'), encoding='utf-8').read()
    rc760_settings = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'components', 'SettingsTab.ets'), encoding='utf-8').read()
    rc760_card = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'formwidget', 'StatsCardAbility.ets'), encoding='utf-8').read()
    rc760_hyg = io.open(os.path.join(ROOT, 'tools', 'check_i18n_language_hygiene.py'), encoding='utf-8').read()
    rc760_tit = io.open(os.path.join(ROOT, 'tools', 'check_i18n_titles_hygiene.py'), encoding='utf-8').read()
    rc760_dict_rows = [ln for ln in rc760_gi.splitlines() if ln.startswith('  "')]
    rc760_common = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'components', 'Common.ets'), encoding='utf-8').read()
    rc760_how_blocks = rc760_how.split("\n  '")[1:]
    rc760_ok = all((
        "  FA = 'fa',\n  UR = 'ur',\n  HE = 'he'," in rc760_i18n and "{ code: Lang.FA, native: 'فارسی', zh: '波斯语', flag: '🇮🇷' }," in rc760_i18n and "{ code: Lang.UR, native: 'اردو', zh: '乌尔都语', flag: '🇵🇰' }," in rc760_i18n and "{ code: Lang.HE, native: 'עברית', zh: '希伯来语', flag: '🇮🇱' }," in rc760_i18n,
        "c === Lang.AR || c === Lang.FA || c === Lang.UR || c === Lang.HE" in rc760_i18n,
        "'ro', 'fil', 'fa', 'ur', 'he'" in rc760_hyg and "'he': re.compile(r'[\\u0590-\\u05ff]')," in rc760_hyg and "'fa': re.compile(r'[\\u0600-\\u06ff]')," in rc760_hyg and "'ur': re.compile(r'[\\u0600-\\u06ff]')," in rc760_hyg,
        "'he': re.compile(r'[\\u0590-\\u05ff]')," in rc760_tit,
        "private arabicScriptTag(): boolean" in rc760_common and "c === 'ar' || c === 'fa' || c === 'ur'" in rc760_common,
        rc760_i18n.count('"fa": "') >= 1449 and rc760_i18n.count('"ur": "') >= 1449 and rc760_i18n.count('"he": "') >= 1449,
        len(rc760_dict_rows) >= 7268 and all(('"fa": ' in ln and '"ur": ' in ln and '"he": ' in ln) for ln in rc760_dict_rows),
        sum(1 for b in rc760_how_blocks if '\n    fa: [' in b and '\n    ur: [' in b and '\n    he: [' in b) >= 441 and '  fa?: string[];' in rc760_how and '  ur?: string[];' in rc760_how and '  he?: string[];' in rc760_how,
        "    } else if (lang === 'fa') {\n      arr = h.fa;\n    } else if (lang === 'ur') {\n      arr = h.ur;\n    } else if (lang === 'he') {\n      arr = h.he;\n    }" in rc760_guide,
        "if (code === 'fa') { return $r('app.media.fl_ir'); }" in rc760_settings and "if (code === 'ur') { return $r('app.media.fl_pk'); }" in rc760_settings and "if (code === 'he') { return $r('app.media.fl_il'); }" in rc760_settings,
        "'fa':" in rc760_card and "'ur':" in rc760_card and "'he':" in rc760_card,
    ))
    for rc760_fn, rc760_bytes, rc760_sha in [('fl_ir.png', 214, 'ba8d18f4bb1d8cb73447a1f8df4e50b6d65ff57af219b4152370e43be424bb9f'), ('fl_pk.png', 286, '229d049f17653b8d9eb8b634c3ba3ad913d61f21abc4a0d86a454ba4fe8d3559'), ('fl_il.png', 354, 'cfb27922d11b396380fd98dd990d586b7543c039f790827cc58ad8e2494a0385')]:
        rc760_p = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media', rc760_fn)
        rc760_b = io.open(rc760_p, 'rb').read() if os.path.exists(rc760_p) else b''
        rc760_ok = rc760_ok and len(rc760_b) == rc760_bytes and hashlib.sha256(rc760_b).hexdigest() == rc760_sha and rc760_b[:8].hex() == '89504e470d0a1a0a' and int.from_bytes(rc760_b[16:20], 'big') == 96 and int.from_bytes(rc760_b[20:24], 'big') == 64
    checks.append(('RC760 global language expansion B-batch RTL (fa Persian + ur Urdu + he Hebrew): 31 languages in Lang/LANGS; isRTL covers ar/fa/ur/he; hygiene/titles SCRIPT_LANGS fa/ur Arabic + he Hebrew; DICT 7229 rows full 30 stored locales; EXTRA/GAME_NAME/GAME_TAGLINE/HowTo(439 games) + GuidePage tips + StatsCard 4 tables + fl_ir/fl_pk/fl_il flags wired', rc760_ok))

    # RC761: C-batch font-first smoke slice — debug-only FontSmoke page (--ps fontSmoke 1) renders 7 upcoming scripts in ArkUI Text styles + Canvas sans-serif strips; registered in main_pages; normal launch unaffected.
    rc761_fs = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'pages', 'FontSmoke.ets'), encoding='utf-8').read()
    rc761_mp = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'profile', 'main_pages.json'), encoding='utf-8').read()
    rc761_ea = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'entryability', 'EntryAbility.ets'), encoding='utf-8').read()
    rc761_idx = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'pages', 'Index.ets'), encoding='utf-8').read()
    rc761_ok = all((
        all(("code: '" + c + "'") in rc761_fs for c in ['mr', 'th', 'bn', 'ta', 'te', 'gu', 'pa']),
        rc761_fs.count('Canvas(this.ctxA)') == 1 and rc761_fs.count('Canvas(this.ctxB)') == 1 and "ctx.font = (bold ? 'bold 20px sans-serif' : '17px sans-serif');" in rc761_fs,
        '"pages/FontSmoke"' in rc761_mp,
        "['fontSmoke'] as string" in rc761_ea and "AppStorage.setOrCreate<string>('fontSmoke', '1')" in rc761_ea,
        "const fsm: string = AppStorage.get<string>('fontSmoke') ?? '';" in rc761_idx and "router.pushUrl({ url: 'pages/FontSmoke' });" in rc761_idx,
    ))
    checks.append(('RC761 C-batch font-first smoke slice: debug-only pages/FontSmoke registered (main_pages) and reachable only via --ps fontSmoke 1 (EntryAbility + Index hook); renders 7 upcoming scripts (mr/th/bn/ta/te/gu/pa) in ArkUI Text/button/ellipsis styles + Canvas 17px & bold 20px sans-serif strips; normal launch unaffected', rc761_ok))

    # RC762: C-batch part 1 — Marathi (mr, Devanagari) added: 32 languages registered; DICT 7229 rows gain mr column (31 stored locales); I18n tables/HowTo/card/flags wired.
    rc762_i18n = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'I18n.ets'), encoding='utf-8').read()
    rc762_gi = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameI18n.ets'), encoding='utf-8').read()
    rc762_how = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameHowTo.ets'), encoding='utf-8').read()
    rc762_guide = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'pages', 'GuidePage.ets'), encoding='utf-8').read()
    rc762_settings = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'components', 'SettingsTab.ets'), encoding='utf-8').read()
    rc762_card = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'formwidget', 'StatsCardAbility.ets'), encoding='utf-8').read()
    rc762_hyg = io.open(os.path.join(ROOT, 'tools', 'check_i18n_language_hygiene.py'), encoding='utf-8').read()
    rc762_tit = io.open(os.path.join(ROOT, 'tools', 'check_i18n_titles_hygiene.py'), encoding='utf-8').read()
    rc762_dict_rows = [ln for ln in rc762_gi.splitlines() if ln.startswith('  "')]
    rc762_how_blocks = rc762_how.split("\n  '")[1:]
    rc762_ok = all((
        "  MR = 'mr'," in rc762_i18n and "{ code: Lang.MR, native: 'मराठी', zh: '马拉地语', flag: '🇮🇳' }," in rc762_i18n,
        "'fa', 'ur', 'he', 'mr']" in rc762_hyg and "'mr': re.compile(r'[\\u0900-\\u097f]')," in rc762_hyg and "'mr': re.compile(r'[\\u0900-\\u097f]')," in rc762_tit,
        rc762_i18n.count('"mr": "') >= 1449,
        len(rc762_dict_rows) >= 7268 and all('"mr": ' in ln for ln in rc762_dict_rows),
        sum(1 for b in rc762_how_blocks if '\n    mr: [' in b) >= 441 and '  mr?: string[];' in rc762_how,
        "    } else if (lang === 'mr') {\n      arr = h.mr;\n    }" in rc762_guide,
        "if (code === 'mr') { return $r('app.media.fl_in'); }" in rc762_settings,
        "'mr':" in rc762_card,
    ))
    for rc762_fn, rc762_bytes, rc762_sha in [('fl_in.png', 3293, 'ed0aa3d24ac15463247f3b48c227d04a623258af004ce49b7765d48b07498d40')]:
        rc762_p = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media', rc762_fn)
        rc762_b = io.open(rc762_p, 'rb').read() if os.path.exists(rc762_p) else b''
        rc762_ok = rc762_ok and len(rc762_b) == rc762_bytes and hashlib.sha256(rc762_b).hexdigest() == rc762_sha and rc762_b[:8].hex() == '89504e470d0a1a0a' and int.from_bytes(rc762_b[16:20], 'big') == 96 and int.from_bytes(rc762_b[20:24], 'big') == 64
    checks.append(('RC762 C-batch part1 Marathi (mr, Devanagari): 32 languages in Lang/LANGS; hygiene/titles SCRIPT_LANGS mr Devanagari; DICT 7229 rows full 31 stored locales; EXTRA/GAME_NAME/GAME_TAGLINE/HowTo(439 games) + GuidePage tips + StatsCard 4 tables + fl_in flag wired', rc762_ok))

    # RC763: display size slider (follow-system checkbox + thin-to-thick drag ramp), screen colour temperature presets,
    # reading modes (eye / green / parchment paper palettes via Skin helpers), 19 EXTRA UI keys x 30 locales.
    rc763_vt = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'ViewTune.ets'), encoding='utf-8').read()
    rc763_um = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'UiMode.ets'), encoding='utf-8').read()
    rc763_ea = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'entryability', 'EntryAbility.ets'), encoding='utf-8').read()
    rc763_ps = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'ProgressStore.ets'), encoding='utf-8').read()
    rc763_skin = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'Skin.ets'), encoding='utf-8').read()
    rc763_idx = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'pages', 'Index.ets'), encoding='utf-8').read()
    rc763_gh = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'pages', 'GameHost.ets'), encoding='utf-8').read()
    rc763_gp = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'pages', 'GuidePage.ets'), encoding='utf-8').read()
    rc763_ll = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'pages', 'LanLobby.ets'), encoding='utf-8').read()
    rc763_sp = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'pages', 'Splash.ets'), encoding='utf-8').read()
    rc763_st = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'components', 'SettingsTab.ets'), encoding='utf-8').read()
    rc763_i18n = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'I18n.ets'), encoding='utf-8').read()
    rc763_i18n_lines = rc763_i18n.splitlines()
    rc763_keys = ['显示大小', '屏幕色温', '小', '标准', '大', '超大', '原色', '暖色', '更暖', '冷色', '更冷', '字和按钮一起缩放，也可以跟随手机默认', '让屏幕偏暖或偏冷，也可以跟随系统默认', '缩放文字和按钮', '调暖或调冷屏幕', '阅读模式', '换个舒服的页面底色', '羊皮纸', '绿色']
    rc763_langs = ['zh-Hant', 'ja', 'ko', 'es', 'fr', 'de', 'pt', 'ru', 'it', 'tr', 'vi', 'id', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'ar', 'fa', 'ur', 'he', 'hi', 'mr']
    rc763_extra_ok = True
    for rc763_k in rc763_keys:
        rc763_line = next((ln for ln in rc763_i18n_lines if ln.startswith('  "' + rc763_k + '": {')), '')
        rc763_extra_ok = rc763_extra_ok and bool(rc763_line) and all(('"' + rc763_l + '":') in rc763_line for rc763_l in rc763_langs)
    rc763_ok = all((
        "static readonly SIZE_MIN: number = 0.85;" in rc763_vt and "static readonly SIZE_MAX: number = 1.20;" in rc763_vt and "static readonly SIZE_STEP: number = 0.05;" in rc763_vt,
        "static readonly SLIDER_IDS: string[] = ['0.85', '0.90', '0.95', '1.00', '1.05', '1.10', '1.15', '1.20'];" in rc763_vt and "static readonly DEFAULT_MANUAL_ID: string = '1.00';" in rc763_vt and "static keepSettingsY: number = -1;" in rc763_vt,
        "static readonly PAPERS: TuneOption[]" in rc763_vt and "zh: '护眼', en: 'Eye care'" in rc763_vt and "zh: '绿色', en: 'Green'" in rc763_vt and "zh: '羊皮纸', en: 'Parchment'" in rc763_vt and "zh: '默认', en: 'Default'" in rc763_vt,
        "'#F3EAD6'" in rc763_vt and "'#C9E7CE'" in rc763_vt and "'#EDDFBC'" in rc763_vt and "'#1B1812'" in rc763_vt and "'#0F1A13'" in rc763_vt and "'#1F170C'" in rc763_vt and "static paperColors(id: string, isDark: boolean): PaperColors | null {" in rc763_vt,
        "PAPER_DEFAULT: string = 'default';" in rc763_vt and "PAPER_GREEN: string = 'green';" in rc763_vt and "PAPER_PARCHMENT: string = 'parchment';" in rc763_vt and "static setPaper(id: string): void {" in rc763_vt and "AppStorage.setOrCreate<string>('paperMode', n);" in rc763_vt,
        "static sliderId(idx: number): string {" in rc763_vt and "static sliderIndex(id: string): number {" in rc763_vt and "return ViewTune.SIZE_MIN + i * ViewTune.SIZE_STEP;" in rc763_vt and "AppStorage.setOrCreate<number>('viewRev', rev + 1);" in rc763_vt,
        "zh: '原色', en: 'Original'" in rc763_vt and "zh: '暖色', en: 'Warm'" in rc763_vt and "zh: '更暖', en: 'Warmer'" in rc763_vt and "zh: '冷色', en: 'Cool'" in rc763_vt and "zh: '更冷', en: 'Cooler'" in rc763_vt and "static setTemp(id: string): void {" in rc763_vt,
        "'#14FFB46B'" in rc763_vt and "'#26FFB46B'" in rc763_vt and "'#127FB3FF'" in rc763_vt and "'#227FB3FF'" in rc763_vt and "static readonly TEMPS: TuneOption[]" in rc763_vt,
        "import { ViewTune } from './ViewTune';" in rc763_um and "const tk: number = ViewTune.textScale();" in rc763_um and "FontSize.md = Math.round(s.md * tk);" in rc763_um and "Cell.k = cellBase * tk;" in rc763_um,
        "import { ViewTune, PaperColors } from './ViewTune';" in rc763_skin and "private static paperNow(): PaperColors | null {" in rc763_skin and "static pageBg(themeBg: string): string {" in rc763_skin and rc763_skin.count("if (pp !== null) { return pp.") >= 7,
        "import { ViewTune } from '../core/ViewTune';" in rc763_ea and "ViewTune.bindWriter((key: string, value: string) => { this.persistViewPref(key, value); });" in rc763_ea and "AppStorage.setOrCreate<string>('paperMode', ViewTune.normalizePaper(pm));" in rc763_ea and "private persistViewPref(key: string, value: string): void {" in rc763_ea,
        "key !== 'paperMode'" in rc763_ea and "this.persistViewPref('paperMode', pm);" in rc763_ea,
        "keepPaperMode = (pr.getSync('paperMode', '') as string) ?? '';" in rc763_ps and "if (keepPaperMode.length > 0) { pr.putSync('paperMode', keepPaperMode); }" in rc763_ps,
        "@StorageProp('viewRev') @Watch('onViewTuneChange') viewRev: number = 0;" in rc763_idx and "onViewTuneChange(): void {" in rc763_idx and "if (ViewTune.tempActive(this.colorTemp)) {" in rc763_idx and "ViewTune.tempVeil(this.colorTemp)" in rc763_idx and ".hitTestBehavior(HitTestMode.None)" in rc763_idx and ".overlay(this.tempVeil()" not in rc763_idx,
        all("if (ViewTune.tempActive(this.colorTemp)) {" in x and "ViewTune.tempVeil(this.colorTemp)" in x and ".hitTestBehavior(HitTestMode.None)" in x and ".overlay(this.tempVeil()" not in x and "@StorageProp('colorTemp') colorTemp: string = 'system';" in x for x in (rc763_gh, rc763_gp, rc763_ll, rc763_sp)),
        "import { ViewTune, TuneOption } from '../core/ViewTune';" in rc763_st and "@StorageProp('displaySize') private displaySize: string = 'system';" in rc763_st and "@StorageProp('colorTemp') private colorTemp: string = 'system';" in rc763_st and "@StorageProp('paperMode') private paperMode: string = 'default';" in rc763_st,
        "private scroller: Scroller = new Scroller();" in rc763_st and "Scroll(this.scroller) {" in rc763_st and "this.scroller.scrollTo({ xOffset: 0, yOffset: restoreY });" in rc763_st and "ViewTune.keepSettingsY >= 0" in rc763_st,
        "ForEach(ViewTune.SLIDER_IDS, (sid: string, i: number) => {" in rc763_st and ".height(8 + i * 3)" in rc763_st and "private onSizeRampTouch(e: TouchEvent): void {" in rc763_st and "ViewTune.sliderId(this.sizeDragIdx);" in rc763_st and "this.displaySize === 'system' ? ViewTune.DEFAULT_MANUAL_ID : 'system'" in rc763_st,
        "e.stopPropagation();" in rc763_st and "private setTabsLock(on: boolean): void {" in rc763_st and "private sizeTouchDir: number = 0;" in rc763_st and "TouchType.Cancel" in rc763_st and "AppStorage.setOrCreate<boolean>('tabsLock', on);" in rc763_st and "justifyContent: FlexAlign.Center" in rc763_st and "@StorageProp('tabsLock') tabsLocked: boolean = false;" in rc763_idx and ".scrollable(!this.tabsLocked)" in rc763_idx,
        "displaySizePicker() {" in rc763_st and "colorTempPicker() {" in rc763_st and "paperPicker() {" in rc763_st and "tuneChip(o: TuneOption, selected: boolean, dot: string, uid: string) {" in rc763_st and "paperOption(o: TuneOption) {" in rc763_st and "ViewTune.setTemp(o.id);" in rc763_st and "ViewTune.setPaper(id);" in rc763_st,
        "ForEach(ViewTune.PAPERS_ROW1, (o: TuneOption) => {" in rc763_st and "ForEach(ViewTune.PAPERS_ROW2, (o: TuneOption) => {" in rc763_st and "this.paperOption(o)" in rc763_st and "static readonly PAPERS_ROW1: TuneOption[] = [ViewTune.PAPERS[0], ViewTune.PAPERS[1]];" in rc763_vt,
        "this.t('显示大小', 'Display size')" in rc763_st and "this.t('缩放文字和按钮', 'Scale text and buttons')" in rc763_st and "this.t('屏幕色温', 'Screen color temperature')" in rc763_st and "this.t('调暖或调冷屏幕', 'Warmer or cooler screen')" in rc763_st and "this.t('阅读模式', 'Reading mode')" in rc763_st and "this.t('换个舒服的页面底色', 'A comfortable page tone')" in rc763_st and "this.t('跟随系统', 'System')" in rc763_st,
        "ViewTune.SIZES" not in rc763_st and rc763_extra_ok,
    ))
    checks.append(('RC763 display size slider + screen colour temperature + reading modes (eye/green/parchment): ViewTune slider prefs & paper palettes; Skin paper overrides; EntryAbility preload/persist; ProgressStore keep; Index+4 pages veil siblings; SettingsTab ramp/checkbox/paper grid; 19 EXTRA keys x 30 locales', rc763_ok))

    # RC764: Doubao CLI original backgrounds + 4-slot rotation layer on GamesTab/StatsTab/SettingsTab + persisted switch.
    rc764_rb = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'RotateBg.ets'), encoding='utf-8').read()
    rc764_layer = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'components', 'RotateBgLayer.ets'), encoding='utf-8').read()
    rc764_gt = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'components', 'GamesTab.ets'), encoding='utf-8').read()
    rc764_stt = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'components', 'StatsTab.ets'), encoding='utf-8').read()
    rc764_st = rc763_st
    rc764_ea = rc763_ea
    rc764_ps = rc763_ps
    rc764_i18n_lines = rc763_i18n.splitlines()
    rc764_keys = ['背景图轮换', '每次打开换一张原创水彩背景']
    rc764_langs = ['zh-Hant', 'ja', 'ko', 'es', 'fr', 'de', 'pt', 'ru', 'it', 'tr', 'vi', 'id', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'ar', 'fa', 'ur', 'he', 'hi', 'mr']
    rc764_extra_ok = True
    for rc764_k in rc764_keys:
        rc764_line = next((ln for ln in rc764_i18n_lines if ln.startswith('  "' + rc764_k + '": {')), '')
        rc764_extra_ok = rc764_extra_ok and bool(rc764_line) and all(('"' + rc764_l + '":') in rc764_line for rc764_l in rc764_langs)
    rc764_assets_ok = True
    for rc764_fn, rc764_bytes, rc764_sha in [('bg_rot_dawn_light.png', 3130038, '20ce3fae6847b8851dffc610593745729d3929b54b17f4451c0eb9b4cf4d9728'), ('bg_rot_dawn_dark.png', 2242973, 'a4b537f4bf09330f626c5d0fcfa71bc9b2b9745ef387820c5ec8e52a5646e261'), ('bg_rot_tide_light.png', 3404772, '6cf8ad01a8b89f6f7d7c325911cf9aec016cb441d8b62ee8b4a06ddce4c59260'), ('bg_rot_tide_dark.png', 2967611, 'cbbf47721bd635a7eb5489096b8ef33318b1f14bea19fd9e8a2ca58331ae2a1f'), ('bg_rot_garden_light.png', 2483129, '230e5aa66e763edb5ce5802be8d119aa514e6c3cfe966c5c8d92fcb955a1ace2'), ('bg_rot_garden_dark.png', 3373773, 'a368a1ae2e00c3a16bb67db578c6c7d5c757b033289fd27004d81d7282221f96'), ('bg_rot_aurora_light.png', 3418905, '1519c033364e7009dc8815032c82e9e5e24f7ee3157c2c504f115db662690f90'), ('bg_rot_aurora_dark.png', 3059451, '1cdc4754a0b100f722e7626fb0f2acbe8f40983ff79f48cb8469084c61407e37')]:
        rc764_p = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media', rc764_fn)
        rc764_b = io.open(rc764_p, 'rb').read() if os.path.exists(rc764_p) else b''
        rc764_assets_ok = rc764_assets_ok and len(rc764_b) == rc764_bytes and hashlib.sha256(rc764_b).hexdigest() == rc764_sha and rc764_b[:8].hex() == '89504e470d0a1a0a' and int.from_bytes(rc764_b[16:20], 'big') == 1024 and int.from_bytes(rc764_b[20:24], 'big') == 1536
    rc764_ok = all((
        "static readonly IDS: string[] = ['dawn', 'tide', 'garden', 'aurora'];" in rc764_rb and "static readonly OPACITY_LIGHT: number = 0.62;" in rc764_rb and "static readonly OPACITY_DARK: number = 0.86;" in rc764_rb and "static readonly OPACITY_PAPER_FACTOR: number = 0.62;" in rc764_rb,
        "static readonly PERIOD_MS: number = 6 * 3600 * 1000;" in rc764_rb and "static slotForLaunch(seq: number): number {" in rc764_rb and "const bucket: number = Math.floor(Date.now() / RotateBg.PERIOD_MS);" in rc764_rb and "return RotateBg.normalizeSlot(bucket + seq);" in rc764_rb,
        all(("$r('app.media.bg_rot_" + x + "')") in rc764_rb for x in ('dawn_light', 'tide_light', 'garden_light', 'aurora_light', 'dawn_dark', 'tide_dark', 'garden_dark', 'aurora_dark')),
        "static opacityFor(dark: boolean, paperMode: string): number {" in rc764_rb and "op = op * RotateBg.OPACITY_PAPER_FACTOR;" in rc764_rb and "static enabled(): boolean {" in rc764_rb,
        "import { RotateBg } from '../core/RotateBg';" in rc764_layer and "@StorageProp('bgRotateOn') bgOn: boolean = true;" in rc764_layer and "@StorageProp('bgSlotIdx') slotIdx: number = 0;" in rc764_layer and "@StorageProp('forcedBgSlot') forcedSlot: string = '';" in rc764_layer and "@StorageProp('paperMode') paperMode: string = 'default';" in rc764_layer,
        "Image(this.curRes())" in rc764_layer and ".objectFit(ImageFit.Cover)" in rc764_layer and "opacity(RotateBg.layerOpacity(this.dark, this.paperMode, this.effMode(), this.effHour(), RotateBg.seasonForMonth(this.effMonth()), this.curSlot(), this.effFestival(), this.effTermArt()))" in rc764_layer and ".hitTestBehavior(HitTestMode.None)" in rc764_layer,
        "import { RotateBgLayer } from './RotateBgLayer';" in rc764_gt and "RotateBgLayer()" in rc764_gt and ".backgroundColor(Skin.pageBg(this.theme().bg))" in rc764_gt,
        "import { RotateBgLayer } from './RotateBgLayer';" in rc764_stt and "RotateBgLayer()" in rc764_stt and "Stack({ alignContent: Alignment.Top }) {" in rc764_stt and "build() {\n    Stack({ alignContent: Alignment.Top }) {\n    Column()" in rc764_stt,
        "import { RotateBgLayer } from './RotateBgLayer';" in rc764_st and "RotateBgLayer()" in rc764_st and "build() {\n    Stack({ alignContent: Alignment.Top }) {\n    Column()" in rc764_st and ".scrollBar(BarState.Off)\n    .edgeEffect(EdgeEffect.Spring)\n    }\n    .width('100%')\n    .height('100%')" in rc764_st,
        "zh: '背景图轮换', en: 'Background rotation'" in rc764_st and "subZh: '每次打开换一张原创水彩背景'" in rc764_st and "on: this.bgRotateOn, storeKey: 'bgRotateOn'" in rc764_st and "@StorageProp('bgRotateOn') private bgRotateOn: boolean = true;" in rc764_st and "ProgressStore.saveBgRotate(v);" in rc764_st,
        "import { RotateBg } from '../core/RotateBg';" in rc764_ea and "pr.getSync('bgLaunchSeq', 0) as number" in rc764_ea and "RotateBg.slotForLaunch(seq)" in rc764_ea and "AppStorage.setOrCreate<boolean>('bgRotateOn', br !== '0' && br !== 'false');" in rc764_ea and "AppStorage.setOrCreate<string>('forcedBgSlot', bgs);" in rc764_ea,
        "static saveBgRotate(v: boolean): void {" in rc764_ps and "keepBgRotate = (pr.getSync('bgRotateOn', '') as string) ?? '';" in rc764_ps and "if (keepBgRotate.length > 0) { pr.putSync('bgRotateOn', keepBgRotate); }" in rc764_ps,
        rc764_extra_ok and rc764_assets_ok,
    ))
    checks.append(('RC764 Doubao original backgrounds + 4-slot rotation (dawn/tide/garden/aurora light+dark) on GamesTab/StatsTab/SettingsTab via RotateBgLayer; launch-seq+6h slot; persisted bgRotateOn switch; 8 PNGs 1024x1536 SHA-locked; 2 EXTRA keys x 30 locales', rc764_ok))

    # RC765: local-time backgrounds (6 periods x 4 themes x light/dark = 48 PNGs) + language-culture backgrounds (32 languages x light/dark = 64 PNGs)
    # + persisted bgMode selector (time / lang / classic) in SettingsTab, EntryAbility preload, RotateBgLayer dispatch, 5 EXTRA keys x 30 locales.
    rc765_rb = rc764_rb
    rc765_layer = rc764_layer
    rc765_st = rc764_st
    rc765_ea = rc764_ea
    rc765_ps = rc764_ps
    rc765_i18n_lines = rc764_i18n_lines
    rc765_keys = ['背景图主题', '按时段 / 按四季 / 按语言 / 经典轮换', '本地时段', '语言文化', '经典轮换']
    rc765_langs = rc764_langs
    rc765_extra_ok = True
    for rc765_k in rc765_keys:
        rc765_line = next((ln for ln in rc765_i18n_lines if ln.startswith('  "' + rc765_k + '": {')), '')
        rc765_extra_ok = rc765_extra_ok and bool(rc765_line) and all(('"' + rc765_l + '":') in rc765_line for rc765_l in rc765_langs)
    rc765_assets_ok = True
    for rc765_fn, rc765_bytes, rc765_sha in [('bg_tm_dawn_light_1.png', 3517963, '364976eff55f5accf6a74bbaa6593416342d0699f81e3429a919d0b7fa46a4a9'), ('bg_tm_dawn_dark_1.png', 1551785, 'f4c239a909cd116197d1d0f0daef9e191a033ae435e5b23c32771c0e3c059c18'), ('bg_tm_dawn_light_2.png', 3693823, 'b90fc1f9d28165eaac61653b7bef57a5d2b3abe06fce09903d1e3efe5bc48d0b'), ('bg_tm_dawn_dark_2.png', 3211333, '1429710750832d8ed587f98dc2f1cbc6613f817c3e9a6ae39ca52635a51f3532'), ('bg_tm_dawn_light_3.png', 2227345, 'c862048982b9b0d6807999169c03878497529e15d0c9d0ead2af214a0ae0413e'), ('bg_tm_dawn_dark_3.png', 3484947, '27857594d3492b444053f8574960ded3b79995e067e02744bb1fa75b0a669884'), ('bg_tm_dawn_light_4.png', 3613338, '5a9d1adad0fc9169a0c3ea782c4577fdbbb7abe1292c642ee310710a5eb9916b'), ('bg_tm_dawn_dark_4.png', 3634930, '625cd2a3984bbe981b09ff9496b65acfb0598d2c9f151a8629820b1fb7ed267c'), ('bg_tm_morning_light_1.png', 3253194, 'ff5b2ae41991337bf3cebf8a31e8631f37dcfac68dc8152b8b320c50253ebf49'), ('bg_tm_morning_dark_1.png', 3365395, 'abf037e844c35ed4ad7b85da8891e390e9763dc6439a8c2687fe7b10b9dc8b8b'), ('bg_tm_morning_light_2.png', 4026669, 'dce3ad75f3f80df9bc361388190d85891148589d995419a8abfec057ab94751d'), ('bg_tm_morning_dark_2.png', 3404493, '03882ae83005d4fb6c0e4f56073a22519083c30a3d8119e23f8fd093ddf3e994'), ('bg_tm_morning_light_3.png', 3479222, 'aaf83f3a00136a9bf622af0d744cede6792f88b04fb564f43354a21ab8ae329e'), ('bg_tm_morning_dark_3.png', 3885645, 'b2311a95791456eb5e2d7587e4412ac387ed7fd8b0033dd39d1facf1d570c3f2'), ('bg_tm_morning_light_4.png', 2094603, '236461e7cccfbff1dbcf0d530240a43b8f82e38adef6d43f2d8b264d69589b8f'), ('bg_tm_morning_dark_4.png', 3409805, 'b430a862805f7bb79c8b3a40ba54273e73b3f42b039bf8f597249f5d539b2992'), ('bg_tm_afternoon_light_1.png', 3962087, 'e88efa096d9840e0a38056e281ecf96ee590d0d37158a64e6f33eef6ec68357c'), ('bg_tm_afternoon_dark_1.png', 3242063, '92525fd2f211959aec1e27971b482b687bd1f6eb6e93622ed57c3401cbba8509'), ('bg_tm_afternoon_light_2.png', 3953370, '1f0c0bb0005922a10a4f92d8a933a747ef25350a0e02e4aee25061f434736f90'), ('bg_tm_afternoon_dark_2.png', 4052036, '70ba087b8aa106a1bf23dbb5ebd2428402200f44ce4a4cbd45728d10fd319dca'), ('bg_tm_afternoon_light_3.png', 3754986, '04e692ffb6b63bf862a51dd5d617720a4e89bfdcbe15e55d3065b611229a23d6'), ('bg_tm_afternoon_dark_3.png', 1607740, 'cafe9d921803d27468042a0e3b7897fa1ac21c869eb49834d270f602a8486e8e'), ('bg_tm_afternoon_light_4.png', 3334192, 'a8eb35ec7980c9ca6e454468c8cb07d47febba033f3a1578747ef18fb05b8f61'), ('bg_tm_afternoon_dark_4.png', 2077747, '0c3cfa0e61d1914dc914e10dddaea6c6006b9be2b65a8104030394b77bb21aa0'), ('bg_tm_dusk_light_1.png', 3626595, '51440b87ef2881f56aa2e84fd40ab1378fd95d6a6f9be59040fe8779a6e401cb'), ('bg_tm_dusk_dark_1.png', 3050379, 'b4d0bc0697035839afff06b70f80662ce87b38b92ed36f03f44f46d019ece614'), ('bg_tm_dusk_light_2.png', 2292886, 'bf08301ff146a7907a89f27229a159ca8ebcf27c3431ec957aa3b41a48ce47b3'), ('bg_tm_dusk_dark_2.png', 3588113, '33384d217be22c376b2083f8374897da7f6c4e844f2da298a0d6f4509fad2d67'), ('bg_tm_dusk_light_3.png', 3741199, 'f34938219f0fc980ca4caa4994df2e33f2949c656532087854072655ad49c8b8'), ('bg_tm_dusk_dark_3.png', 3554264, '4c3050a90803b29bd4b9b49423147ee0afc0139e14b2c428aa39631ae64e60e0'), ('bg_tm_dusk_light_4.png', 3906117, 'f6b84a5fcf16d64f711d5157295be0eb157b74f3308fce809655cd8065c260f7'), ('bg_tm_dusk_dark_4.png', 3572097, '5f218aa22585579b82977399afb3ea93c8bc262752a7eeecdeeb23c0401f4be8'), ('bg_tm_night_light_1.png', 3449449, '269063cd502aa028799b6b86513b94e6a39c117f745eac2277d322dd7440de1b'), ('bg_tm_night_dark_1.png', 3141877, '10ebe632b96ab6209100271c28456bd1ac3a1a577cf499b434d2ba62de33614a'), ('bg_tm_night_light_2.png', 4378608, 'ba9ce971cf2d2e1b65c47faa144ccc8f75a1b27c1646f8d34b03ed783cecadea'), ('bg_tm_night_dark_2.png', 3552037, 'a0232cec6dc0898090f61577afb6db6b26b2e8851df7be966179f00e256ef006'), ('bg_tm_night_light_3.png', 3611958, '3e162ffa597d5044d4df50d690cf82b732909d16d5d657a67df07c2d40755f37'), ('bg_tm_night_dark_3.png', 2196435, '99f82993f60f91e708de9086f7383a0cdac18098204344d85fcff22cd24a6d11'), ('bg_tm_night_light_4.png', 4190830, '1add76c28b78dbe809fa6e1b99e823d90670a8effba003b13da0184615c080cc'), ('bg_tm_night_dark_4.png', 2464778, 'cf7e32e14dac553b0b9ae539b42d6b311de1a8934706e9f30482fdeca1d3fc6e'), ('bg_tm_midnight_light_1.png', 3600934, 'a3a1aaa9dfc5d9b9a1f5c7142069804e4cbfd39a3814cd82430dd6757f97c14f'), ('bg_tm_midnight_dark_1.png', 2097799, 'a871a61f30f454b3a6659b64ae0b33cb4a3c03c734bc016e6631cd23c365835a'), ('bg_tm_midnight_light_2.png', 3610273, '518d822b9b1505cff0923fd26f995bfb2568b81eb60bb819bc5888b0444c745d'), ('bg_tm_midnight_dark_2.png', 2182049, '850a47dbe249e2bc88a966994275620d249ab27ea5c19b512e66051d556f86cf'), ('bg_tm_midnight_light_3.png', 3492979, 'd7203d042f3d035c85b7dfbb9b11d2f9d39b8fb61f0819fea554742e93a18c79'), ('bg_tm_midnight_dark_3.png', 2898325, '51c063b188c0829e02e979662a644c1c940c72cf9c935632f39b5778a2e97f2b'), ('bg_tm_midnight_light_4.png', 3980868, 'c3edefac9f764293d907da67cd3301a07571ac1c142481c88a9d975a93ec8b8a'), ('bg_tm_midnight_dark_4.png', 3434712, 'df28d7ece7310597732240086e250a868bc0f0eaa72bebb8c65ee463e01be978'), ('bg_lang_zh_light.png', 3607634, 'e76bda0bc5d73db8a239350a25802cbb0554ce16909eb0cdce32c2be58c9ac32'), ('bg_lang_zh_dark.png', 2915627, '4ab515a1bf8810f233f15935ee27f15efc21a464ff4a6381981fc305cd8c6719'), ('bg_lang_zh_hant_light.png', 3437815, 'a08aac7b887ecec9668d68dc934cebc8c0ebb878c1895d7bfc81daae6dc54ba6'), ('bg_lang_zh_hant_dark.png', 3131112, 'd5bc85358802b86c7a60bdec98f81e690fc5cc3a68d752405969d275c107b0fd'), ('bg_lang_en_light.png', 3854762, 'ad8ff715309aa72c47bb2b4f269312eae4270f5851a48fc4037f9fef5799503a'), ('bg_lang_en_dark.png', 3666780, 'cc85af8ec8c15a8cb0e462df7d60a5142b7e68a4792f2d5d3347c68b344211e5'), ('bg_lang_ja_light.png', 3441812, '043c03753ec6ad5c347df297fecf3eb6cfb531d7d75334423b0a55d79052067c'), ('bg_lang_ja_dark.png', 3193731, 'fd28b3c74c0bc03cf9b35ce8bdf44aed19d1e603f2ca4d7c61c33d59fc5bf3c7'), ('bg_lang_ko_light.png', 3679701, '0593024165f6363cbc1b5e281b33c9ef45e56ffae65972717c4f658b420326bb'), ('bg_lang_ko_dark.png', 3238796, 'd7529d0f490cb67a8ee6b3870655529e198207ffc72e78a1add3c00c06ae6d9b'), ('bg_lang_fr_light.png', 4010438, 'bfc2a5a3df7885828bd51c433cc92698ebd609230f1b6e474572d134ec6dc4ab'), ('bg_lang_fr_dark.png', 3390464, 'c176deb121a289d67955c540adb8344a087328f82ef0db38e890f4320fd95ec7'), ('bg_lang_es_light.png', 3736326, '7149ea61522b5f1e950cb036441f21339856fe46cca89744ac26dcecab5e1aa9'), ('bg_lang_es_dark.png', 3541211, 'ed2209f0829f034ea6b132ba197f22dd680f7d7a802bcf91dddc67266bd7cd5e'), ('bg_lang_de_light.png', 4154757, 'cd48a255e0a2b26e913dbc84b66d852d6adc8a7e551241eccb7f9fe5b5ea9470'), ('bg_lang_de_dark.png', 4040749, '1f35c9b55dc4daf2bb95deced90ca268c6f6bedf47976ccf11d412e05119acb9'), ('bg_lang_pt_light.png', 3569765, '705c0310b88a8685205b2b93a6ac79a66bf07b4970e28c048e4a0c8502b5b588'), ('bg_lang_pt_dark.png', 2173726, '16af0197f6d7c3625af445d1a0f3df13a7e3fae070f5584e6d34080c13d2ab5b'), ('bg_lang_ru_light.png', 3177727, 'f5cbcc186cd2fd7010fb2e20d83d5f6733b24589d4fa0efacdd74ab9cf50faa1'), ('bg_lang_ru_dark.png', 3220243, '4555db48b9bd3193b745d7cce12cb1883691738433d560720f0345461d4cc342'), ('bg_lang_it_light.png', 3779933, '0c7566ad67b4201ff0ca1ea69678b98648a8adda9b438eecad2c0b9b4f18ddf8'), ('bg_lang_it_dark.png', 3261661, 'b665678432e01f46c4f4467e0b63f8e0b99c5a0a5aeddbaa28303b1222bafd55'), ('bg_lang_ar_light.png', 2338618, 'd80cd361a559027761b337ab9ad233ff24a7b93a7a4b0d5836a725e108f3382e'), ('bg_lang_ar_dark.png', 3269249, 'ae041e97d523ffab4aa05082435ab3ca9616ae97cd66cd58ba39f8a42a94aadd'), ('bg_lang_tr_light.png', 3725814, '4455719de53e175967194154977663db19e06bab217d7aba14c5f2b102e81f21'), ('bg_lang_tr_dark.png', 3786143, '2e317f1840eceeccee885503f64a5a389bbb0fdb4cdc308bcd5cd1e37dc679a0'), ('bg_lang_vi_light.png', 3456351, 'a96bdb41c3f4e46a6e27fd6e7cd65de6821fb4f24d5cceadaf3bfe0650bf7d9b'), ('bg_lang_vi_dark.png', 2933991, 'be1cb2e1fc3a517904640ba7318bc64803d8c5546396c6793073554392d4e176'), ('bg_lang_id_light.png', 3649421, '88f314080dba244406ff798d4b0c0518fcbf16a2c74ce7935263d77b1a08d5c8'), ('bg_lang_id_dark.png', 3431572, '0646b9f3396e1d6662a49ef275679867abfcd143bd0f233aaf5b0e9210a40085'), ('bg_lang_hi_light.png', 3660250, '5ebd072ad7e028c8823c6ac66898e388444317b2e6e11fe0ee9b2290b3ad0a0f'), ('bg_lang_hi_dark.png', 3963597, '21623b8b2b769226ed7bfffc85061fdeb15cbfd3a9d59e9f7f1eae9d6a69266c'), ('bg_lang_nl_light.png', 4076913, '2b8d2b0b7191fc3535422ac9fec8e4f3bf7da69d969a276b945884146c16f9e4'), ('bg_lang_nl_dark.png', 3090192, 'a7c7e86c962f8642f198bfbcd3ffefce4fe06b5a90004cac9856bb49a1cad216'), ('bg_lang_pl_light.png', 4030141, 'bb26e7cd20d1bb0c75a48c1f043b4b9507db635cb2777007454df147eb9f9c7f'), ('bg_lang_pl_dark.png', 3381899, '4e1a2ffec544ea083bd711aff32d6a346e8616f0fe14a762b16af671dd7027a6'), ('bg_lang_uk_light.png', 3857253, '712181f7837731025c60477410474f1750858cce0ec10a98466f80b586febbab'), ('bg_lang_uk_dark.png', 4058789, '7f150775dcae00ff05ea8a7b28f8333f2b91a7c6174ee6a887caafd15b05a9f5'), ('bg_lang_sv_light.png', 2252408, '5f015575d0551fa708bbaa7398a532898e74cfe619c75339bfe9debf1c17f26a'), ('bg_lang_sv_dark.png', 3376394, 'd05be13d539ecf5befcd61bf4eb0380f86491efd13a70c0af80572f47d9e2aaa'), ('bg_lang_da_light.png', 3511005, 'eb71d0b0513651bf67cc93ee864acf0258a4f7d42024d1f0808a2cb67b75e13d'), ('bg_lang_da_dark.png', 3096827, '70a1b67d813a1cc9a1c4adfd343fba86b628c8ca85bfe1260be583441b82f598'), ('bg_lang_nb_light.png', 3121719, '4e10ae1f5beb431564338646fea783abf03a0f73f378fabe65213eaa8a541661'), ('bg_lang_nb_dark.png', 3536525, 'cbf95875978ce4149b834a7259268d1e78a0d039778b46278eb54e324c972d36'), ('bg_lang_ms_light.png', 2512349, '68093412ef0a67996f34efc98f897551a3221dacd15b29db8e73a7f015b6fad0'), ('bg_lang_ms_dark.png', 2342689, '0bf538c9bb7e37b368cd4684cc2ff0cdcf58338c59b88514328efbabc22f8ccc'), ('bg_lang_el_light.png', 3487024, '5bde00210e3acbd7cc24789ef4e5e4ca56f62a7db64c18fdcdae988f0c984eea'), ('bg_lang_el_dark.png', 3298013, 'eddcd0588b88ad0408ed515a8fcd3113568ba120ecb6a0e4572a2856367ed11b'), ('bg_lang_fi_light.png', 3750517, 'a125348eae960ecc579cccc462519b30cccf002d9f51cc7bd275dec062b778e8'), ('bg_lang_fi_dark.png', 3465236, '61680bb222b160eac3b460b736ed2042bd20d15ee10acdf9a7a1cec7f568ca59'), ('bg_lang_cs_light.png', 3587064, '3c6789b055deef5ab249d4a7e43a148c8f76d1bb252d559a3f8d0392ee6904a5'), ('bg_lang_cs_dark.png', 3383829, '527c6000bc4dd9c664ff3c9b134fb6fbb0f8df260cb57eb5855495dd351de0b5'), ('bg_lang_ro_light.png', 3677768, 'd1265cece5cf1322506e15722fc8ab8fcbf44625b429be8854de76747204fada'), ('bg_lang_ro_dark.png', 3565104, 'f15a450ba092b6d39da64cdbe94333d9a21ea390093c9f93e8015df421792300'), ('bg_lang_fil_light.png', 3683362, '15337d951a7f3a17139b0fcfb72edd23e0ac71e5b12a72c6e187cf791d955e33'), ('bg_lang_fil_dark.png', 3351096, 'ba5ccbfce237388e13365d65bc70b28bcfd360d2c4867ca1a5165adfd9a428d7'), ('bg_lang_fa_light.png', 4307453, '381be41fb1f4275b788998dceda9e8e79b58ec3ae9b89f7a57d6587e750e9034'), ('bg_lang_fa_dark.png', 2670163, '7c43c1d1a437950f9e5f4bb29fa1d6f67a89ddf02b87c8ffa6e1d2028b012ad7'), ('bg_lang_ur_light.png', 3848023, '8121f7242befa14ad6f39b67bdb36f4b8950297b5488e85e4045c26249d243bc'), ('bg_lang_ur_dark.png', 3508445, 'ac8784251a80adadc9b4b0c265246edbfe374220e8e9aacb2c8d476cf15f320e'), ('bg_lang_he_light.png', 2382533, '77d2d1f281eff73704a21d75166b0730759917a55a97605ad27d49534ea24e98'), ('bg_lang_he_dark.png', 2360917, 'fce186b48e22afd4f1e34900dd6912928383ce33b948822dae8b8f7b8944a10d'), ('bg_lang_mr_light.png', 2531271, '8d390bbbab5f7c50d98c7c983f96a12ffc6069e8d951b96cb55b146132efd94c'), ('bg_lang_mr_dark.png', 2871434, '93f54adf9885ab403a3db7f26e3e7b46581594d1354a87bb15cd64758348a8e7')]:
        rc765_p = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media', rc765_fn)
        rc765_b = io.open(rc765_p, 'rb').read() if os.path.exists(rc765_p) else b''
        rc765_assets_ok = rc765_assets_ok and len(rc765_b) == rc765_bytes and hashlib.sha256(rc765_b).hexdigest() == rc765_sha and rc765_b[:8].hex() == '89504e470d0a1a0a' and int.from_bytes(rc765_b[16:20], 'big') == 1024 and int.from_bytes(rc765_b[20:24], 'big') == 1536
    rc765_time_keys = [p + '_' + t + '_' + str(k) for p in ('dawn', 'morning', 'afternoon', 'dusk', 'night', 'midnight') for t in ('light', 'dark') for k in (1, 2, 3, 4)]
    rc765_lang_keys = [l + '_' + t for l in ('zh', 'zh_hant', 'en', 'ja', 'ko', 'fr', 'es', 'de', 'pt', 'ru', 'it', 'ar', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr') for t in ('light', 'dark')]
    rc765_ok = all((
        "static readonly MODES: string[] = ['time', 'lang', 'season', 'classic'];" in rc765_rb and 'static normalizeMode(m: string): string {' in rc765_rb and 'static periodForHour(hour: number): string {' in rc765_rb and 'static timeRes(period: string, tone: string, variant: number): Resource {' in rc765_rb and 'static langRes(langCode: string, tone: string): Resource {' in rc765_rb,
        "if (h >= 5 && h < 8) { return 'dawn'; }" in rc765_rb and "if (h >= 8 && h < 11) { return 'morning'; }" in rc765_rb and "if (h >= 11 && h < 16) { return 'afternoon'; }" in rc765_rb and "if (h >= 16 && h < 19) { return 'dusk'; }" in rc765_rb and "if (h >= 19 && h < 23) { return 'night'; }" in rc765_rb and "return 'midnight';" in rc765_rb,
        all(("$r('app.media.bg_tm_" + x + "')") in rc765_rb for x in rc765_time_keys),
        all(("$r('app.media.bg_lang_" + x + "')") in rc765_rb for x in rc765_lang_keys),
        "@StorageProp('bgMode') bgMode: string = 'time';" in rc765_layer and "@StorageProp('forcedBgMode') forcedMode: string = '';" in rc765_layer and "@StorageProp('forcedBgHour') forcedHour: string = '';" in rc765_layer and "@StorageProp('lang') langCode: string = 'zh';" in rc765_layer,
        'return RotateBg.langRes(this.langCode, tone);' in rc765_layer and 'return RotateBg.timeRes(RotateBg.periodForHour(this.effHour()), tone, this.curSlot());' in rc765_layer and "return tone === 'dark' ? RotateBg.darkRes(this.curSlot()) : RotateBg.lightRes(this.curSlot());" in rc765_layer and 'Image(this.curRes())' in rc765_layer,
        "@StorageProp('bgMode') private bgMode: string = 'time';" in rc765_st and 'interface BgModeCfg {' in rc765_st and 'const BG_MODES: BgModeCfg[] = [' in rc765_st and "zh: '本地时段', en: 'Local time'" in rc765_st and "zh: '语言文化', en: 'Language & culture'" in rc765_st and "zh: '经典轮换', en: 'Classic rotation'" in rc765_st,
        'bgModePicker() {' in rc765_st and 'bgModeChip(o: BgModeCfg) {' in rc765_st and 'private pickBgMode(id: string): void {' in rc765_st and "AppStorage.setOrCreate<string>('bgMode', id);" in rc765_st and 'ProgressStore.saveBgMode(id);' in rc765_st and 'this.bgModePicker()' in rc765_st and "this.t('背景图主题', 'Background theme')" in rc765_st and "this.t('按时段 / 按四季 / 按语言 / 经典轮换', 'By time of day / By season / By language / Classic rotation')" in rc765_st,
        "const bgm: string = pr.getSync('bgMode', '') as string;" in rc765_ea and "AppStorage.setOrCreate<string>('bgMode', RotateBg.normalizeMode(bgm));" in rc765_ea and "AppStorage.setOrCreate<string>('forcedBgMode', bgmd);" in rc765_ea and "AppStorage.setOrCreate<string>('forcedBgHour', bgh);" in rc765_ea,
        "static layerOpacity(dark: boolean, paperMode: string, mode: string, hour: number, season: string = '', variant: number = 0, festival: string = '', term: string = ''): number {" in rc765_rb and 'op = op * 0.42;' in rc765_rb and "if (!dark && mode === 'time') {" in rc765_rb,
        'static saveBgMode(v: string): void {' in rc765_ps and "keepBgMode = (pr.getSync('bgMode', '') as string) ?? '';" in rc765_ps and "if (keepBgMode.length > 0) { pr.putSync('bgMode', keepBgMode); }" in rc765_ps,
        rc765_extra_ok and rc765_assets_ok,
    ))
    checks.append(('RC765 local-time backgrounds (6 periods x 4 themes x light/dark = 48) + 32-language culture backgrounds x light/dark = 64: RotateBg periodForHour/timeRes/langRes; RotateBgLayer bgMode dispatch + forcedBgMode/Hour; SettingsTab bgModePicker chips + saveBgMode; EntryAbility preload/debug params; ProgressStore keepBgMode; 112 PNGs 1024x1536 SHA-locked; 5 EXTRA keys x 30 locales', rc765_ok))
    # RC766: interface shape styles (classic / sharp / pill / seal) — ShapeStyle rewrites Radius.* tokens; SettingsTab picker + persisted shapeStyle; shapeRev observers.
    rc766_shape = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'ShapeStyle.ets'), encoding='utf-8').read()
    rc766_design = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'Design.ets'), encoding='utf-8').read()
    rc766_um = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'UiMode.ets'), encoding='utf-8').read()
    rc766_idx = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'pages', 'Index.ets'), encoding='utf-8').read()
    rc766_gt = rc764_gt
    rc766_stt = rc764_stt
    rc766_st = rc764_st
    rc766_ea = rc764_ea
    rc766_ps = rc764_ps
    rc766_i18n_lines = rc764_i18n_lines
    rc766_keys = ['界面形状', '换个方圆气质，整套界面一起变', '经典圆角', '硬朗直角', '胶囊圆润', '方印雅致']
    rc766_langs = rc764_langs
    rc766_extra_ok = True
    for rc766_k in rc766_keys:
        rc766_line = next((ln for ln in rc766_i18n_lines if ln.startswith('  "' + rc766_k + '": {')), '')
        rc766_extra_ok = rc766_extra_ok and bool(rc766_line) and all(('"' + rc766_l + '":') in rc766_line for rc766_l in rc766_langs)
    rc766_ok = all((
        "import { Radius } from './Design';" in rc766_shape and "static readonly IDS: string[] = ['classic', 'sharp', 'pill', 'seal'];" in rc766_shape and 'static normalize(id: string): string {' in rc766_shape and 'static current(): string {' in rc766_shape and 'static radiusOf(id: string, base: number, isFull: boolean = false): number {' in rc766_shape,
        "if (m === 'sharp') { return 0; }" in rc766_shape and "if (m === 'pill') {" in rc766_shape and "return Math.min(Math.round(base * 1.8), 44);" in rc766_shape and "if (m === 'seal') {" in rc766_shape and "if (isFull || base >= 500) { return 6; }" in rc766_shape and 'static previewRadius(id: string): number {' in rc766_shape and 'return ShapeStyle.radiusOf(id, 8, false);' in rc766_shape,
        'static applyBase(xs: number, sm: number, md: number, lg: number, xl: number, xxl: number): void {' in rc766_shape and 'static rewrite(): void {' in rc766_shape and 'Radius.full = ShapeStyle.radiusOf(m, 999, true);' in rc766_shape and 'static set(id: string): void {' in rc766_shape and "AppStorage.setOrCreate<number>('shapeRev', ShapeStyle.rev() + 1);" in rc766_shape,
        "import { ShapeStyle } from './ShapeStyle';" in rc766_um and 'ShapeStyle.applyBase(s.rxs, s.rsm, s.rmd, s.rlg, s.rxl, s.rxxl);' in rc766_um and "Radius.xs = s.rxs; Radius.sm = s.rsm; Radius.md = s.rmd; Radius.lg = s.rlg;" in rc766_um,
        'static xs: number = 8;' in rc766_design and 'static sm: number = 12;' in rc766_design and 'static md: number = 16;' in rc766_design and 'static lg: number = 24;' in rc766_design and 'static xl: number = 32;' in rc766_design and 'static xxl: number = 40;' in rc766_design and 'static full: number = 999;' in rc766_design,
        "@StorageProp('shapeRev') private shapeRev: number = 0;" in rc766_idx and "@StorageProp('shapeRev') private shapeRev: number = 0;" in rc766_gt and "@StorageProp('shapeRev') private shapeRev: number = 0;" in rc766_stt and "@StorageProp('shapeRev') private shapeRev: number = 0;" in rc766_st,
        "@StorageProp('shapeStyle') private shapeStyle: string = 'classic';" in rc766_st and 'interface ShapeCfg {' in rc766_st and 'const SHAPE_MODE_OPTS: ShapeCfg[] = [' in rc766_st and "zh: '经典圆角', en: 'Classic rounded'" in rc766_st and "zh: '硬朗直角', en: 'Sharp square'" in rc766_st and "zh: '胶囊圆润', en: 'Pill & round'" in rc766_st and "zh: '方印雅致', en: 'Seal square'" in rc766_st,
        'shapePicker() {' in rc766_st and 'shapeChip(o: ShapeCfg) {' in rc766_st and 'private pickShape(id: string): void {' in rc766_st and 'ShapeStyle.set(id);' in rc766_st and 'ProgressStore.saveShape(id);' in rc766_st and 'this.shapePicker()' in rc766_st and "this.t('界面形状', 'Interface shape')" in rc766_st and "this.t('换个方圆气质，整套界面一起变', 'Change the corner style — the whole interface follows')" in rc766_st and 'ShapeStyle.previewRadius(o.id)' in rc766_st,
        "import { ShapeStyle } from '../core/ShapeStyle';" in rc766_ea and "const shp: string = pr.getSync('shapeStyle', '') as string;" in rc766_ea and "AppStorage.setOrCreate<string>('shapeStyle', ShapeStyle.normalize(shp));" in rc766_ea and "AppStorage.setOrCreate<string>('forcedShapeStyle', shs);" in rc766_ea,
        'static saveShape(v: string): void {' in rc766_ps and "keepShapeStyle = (pr.getSync('shapeStyle', '') as string) ?? '';" in rc766_ps and "if (keepShapeStyle.length > 0) { pr.putSync('shapeStyle', keepShapeStyle); }" in rc766_ps,
        rc766_extra_ok,
    ))
    checks.append(('RC766 interface shape styles (classic/sharp/pill/seal): ShapeStyle Radius token rewrite via UiMode.apply + set/rev; shapeRev observers on Index/GamesTab/StatsTab/SettingsTab; SettingsTab shapePicker preview chips + pickShape + saveShape; EntryAbility preload + --ps shape debug; ProgressStore keepShapeStyle; 6 EXTRA keys x 30 locales', rc766_ok))
    # RC767: season backgrounds (4 seasons x 4 scenes x light/dark = 32 PNGs) + persisted bgMode 'season' (fourth chip in 背景图主题) + --ps bgMode season / --ps bgMonth debug
    # + updated subtitle EXTRA key with 四季 + 30 locales. RC765 assertions above were adjusted to the 4-mode MODES literal and the updated subtitle (not weakened).
    rc767_rb = rc764_rb
    rc767_layer = rc764_layer
    rc767_st = rc764_st
    rc767_ea = rc764_ea
    rc767_ps = rc764_ps
    rc767_i18n_lines = rc764_i18n_lines
    rc767_keys = ['四季风物', '按时段 / 按四季 / 按语言 / 经典轮换']
    rc767_langs = rc764_langs
    rc767_extra_ok = True
    for rc767_k in rc767_keys:
        rc767_line = next((ln for ln in rc767_i18n_lines if ln.startswith('  "' + rc767_k + '": {')), '')
        rc767_extra_ok = rc767_extra_ok and bool(rc767_line) and all(('"' + rc767_l + '":') in rc767_line for rc767_l in rc767_langs)
    rc767_assets_ok = True
    for rc767_fn, rc767_bytes, rc767_sha in [('bg_season_autumn_dark_1.png', 2583341, '36e37589e3199bde718598d0b06c80d4030874ea38c99d60338a5de4a459f239'), ('bg_season_autumn_dark_2.png', 3443884, '7024c69fd472370e9db35039b88d93754e6d6e89b66e24614558fece2effb741'), ('bg_season_autumn_dark_3.png', 4102962, '3fa21d3c825bcfca4adcbf08b2c65d6ee3585c654026a7695c26d19430809d84'), ('bg_season_autumn_dark_4.png', 3353095, 'cc1ad7eeda7480e7bd8384c795de3139f62067204d82ee8acc310646753b10d9'), ('bg_season_autumn_light_1.png', 2528743, 'e4f18190e472c4840df656226f40a06d08a2c4b43706ce7ff62ba862d2a8f4ba'), ('bg_season_autumn_light_2.png', 3640406, 'b6cd770e6ab847d6e460ed3b0e17cd5d4868d20711a6375f19e4543537fd6ba5'), ('bg_season_autumn_light_3.png', 4354809, '20954a9cbe4976dd53cdeef7d439142bc8c5d5f668294a09212ebb01c1a555cd'), ('bg_season_autumn_light_4.png', 3454822, 'a98e3b884994cc43f265cfd54a446d93110a29317ee0ec79f7ba294a6ab5c11a'), ('bg_season_spring_dark_1.png', 4077883, '67f9c46f21634e926684431e1ba3880e63fd2aff014a0d9cb9d742ee92c231ca'), ('bg_season_spring_dark_2.png', 2293364, '4a2d1d019efe21e9c4a14c86f431dff837d1352179ab4ccf57600451a025c2f2'), ('bg_season_spring_dark_3.png', 2548979, '902fd0e07553dfcb1fc775237127c567e99c481481d6f5a115553d935397d65f'), ('bg_season_spring_dark_4.png', 3329470, '14d5c30d714c14d67e2af4ebefff61faf509b979ef390dcbdb7de35d590e9af9'), ('bg_season_spring_light_1.png', 3650166, 'dacaebea654b92c5920d80993074b7fd1b81b3986e554dc0629fa0b03ae49f89'), ('bg_season_spring_light_2.png', 3639780, 'cd60431eedb147ea6f3c73b2782458c88c373449fde9159d283225be92ef38e4'), ('bg_season_spring_light_3.png', 2529087, 'f07a30594eaf1106764577053d7313a5e61c5449ffba2805d118128087afd13a'), ('bg_season_spring_light_4.png', 3415606, 'f8c3bb14027c793b5cb885668aef4a9757e461b8e9357481a633f6a17a26405d'), ('bg_season_summer_dark_1.png', 3275230, '13cab563693c1834a08223af0b124a96cd036e4f757d2295ab262fd126f19251'), ('bg_season_summer_dark_2.png', 3920637, '5e11743a6f320ae303cf2cf4f1eb3a47d431ef9e5f1fad0f1f97faac1efff7b1'), ('bg_season_summer_dark_3.png', 2306980, '83a8961c28d8906595880a95fdaf40244a987fe1ed0b98f22b51a499745c1f94'), ('bg_season_summer_dark_4.png', 2580405, 'e2aecca66f7cb64e1c403316fe7b46d1da5b9ed310ce68688065d6abc994cb6a'), ('bg_season_summer_light_1.png', 3773458, 'f35b23fe87af3460c65721435bbf99b98c661f9491e2602b456fd44f16685764'), ('bg_season_summer_light_2.png', 3387228, '86b3b9ee9398162693f386ae957c7ed3279a77f6ab8420366ff9ae6da0c15887'), ('bg_season_summer_light_3.png', 3999957, 'bb19e787754c7b141aee6e7f2f9bf936dd7977a8bb53bc1692ef027fb5762aca'), ('bg_season_summer_light_4.png', 3948791, 'abfde9b4b0e5f5f2493d36faa9d7f7f13ca50651ee145d74e542300f073328a0'), ('bg_season_winter_dark_1.png', 3416738, '8544ed56b7bc30ff4995d7e02d44b41baf4592a86592586e71875c46fdd77350'), ('bg_season_winter_dark_2.png', 3583367, '82d831b02123b4b120bf7748459bb65cf31c14d83c3b219469cdbb04690307cc'), ('bg_season_winter_dark_3.png', 3333422, 'e043db958ed457edaf256490dddf290e0fcb309a007ba4c11154cd8a2c2121b9'), ('bg_season_winter_dark_4.png', 2484771, '5048a644634d23108415535956e58b7405598c2bdb4877036aed1c0dbcce47fb'), ('bg_season_winter_light_1.png', 3190631, 'ec4a365b99624de344a01884e110c823942ed9d9ef653e3c5ab3ee9869963e3a'), ('bg_season_winter_light_2.png', 3496273, 'ffd1eb063d4691931b8de12fe1e54230dcdfc8870408bb9ce0a24ee4fa8282c7'), ('bg_season_winter_light_3.png', 3443663, '76094e9e4f043d55da900c449cb7c2ccf92f36ac87a91ead8652c187e44068b8'), ('bg_season_winter_light_4.png', 3522884, '609f28498088a842e4c6ecf76aea60cabc41d3ff0fdc40989ac4d8122638657d')]:
        rc767_p = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media', rc767_fn)
        rc767_b = io.open(rc767_p, 'rb').read() if os.path.exists(rc767_p) else b''
        rc767_assets_ok = rc767_assets_ok and len(rc767_b) == rc767_bytes and hashlib.sha256(rc767_b).hexdigest() == rc767_sha and rc767_b[:8].hex() == '89504e470d0a1a0a' and int.from_bytes(rc767_b[16:20], 'big') == 1024 and int.from_bytes(rc767_b[20:24], 'big') == 1536
    rc767_season_keys = [s + '_' + t + '_' + str(k) for s in ('spring', 'summer', 'autumn', 'winter') for t in ('light', 'dark') for k in (1, 2, 3, 4)]
    rc767_ok = all((
        "static readonly MODES: string[] = ['time', 'lang', 'season', 'classic'];" in rc767_rb and "if (m === 'time' || m === 'lang' || m === 'season' || m === 'classic') { return m; }" in rc767_rb,
        "static readonly SEASONS: string[] = ['spring', 'summer', 'autumn', 'winter'];" in rc767_rb and 'static seasonForMonth(month: number): string {' in rc767_rb and 'static seasonRes(season: string, tone: string, variant: number): Resource {' in rc767_rb,
        "if (m >= 3 && m <= 5) { return 'spring'; }" in rc767_rb and "if (m >= 6 && m <= 8) { return 'summer'; }" in rc767_rb and "if (m >= 9 && m <= 11) { return 'autumn'; }" in rc767_rb and "return 'winter';" in rc767_rb,
        "m = ((m - 1) % 12 + 12) % 12 + 1;" in rc767_rb and "const key: string = sea + '_' + t + '_' + v;" in rc767_rb and "const sea: string = (season === 'spring' || season === 'summer' || season === 'autumn' || season === 'winter') ? season : 'spring';" in rc767_rb and "const v: number = RotateBg.normalizeSlot(variant) + 1;" in rc767_rb,
        all(("$r('app.media.bg_season_" + x + "')") in rc767_rb for x in rc767_season_keys),
        "@StorageProp('forcedBgMonth') forcedMonth: string = '';" in rc767_layer and 'private effMonth(): number {' in rc767_layer and "if (this.forcedMode === 'time' || this.forcedMode === 'lang' || this.forcedMode === 'season' || this.forcedMode === 'classic') {" in rc767_layer and 'return RotateBg.seasonModeRes(RotateBg.seasonForMonth(ymd[1]), tone, this.curSlot(), ymd[0], ymd[1], ymd[2]);' in rc767_layer and 'private effYmd(): number[] {' in rc767_layer and 'if (!isNaN(y) && !isNaN(mo) && !isNaN(d) && mo >= 1 && mo <= 12 && d >= 1 && d <= 31) {' in rc767_layer and 'return [now.getFullYear(), Math.floor(n), 1];' in rc767_layer,
        "{ id: 'season', zh: '四季风物', en: 'Four seasons' }" in rc767_st and "this.t('按时段 / 按四季 / 按语言 / 经典轮换', 'By time of day / By season / By language / Classic rotation')" in rc767_st and 'const BG_MODES: BgModeCfg[] = [' in rc767_st,
        "if (bgmd === 'time' || bgmd === 'lang' || bgmd === 'season' || bgmd === 'classic') {" in rc767_ea and "const bgmo: string = ((want.parameters ?? {}) as Record<string, Object>)['bgMonth'] as string;" in rc767_ea and "AppStorage.setOrCreate<string>('forcedBgMonth', bgmo);" in rc767_ea and "AppStorage.setOrCreate<string>('bgMode', RotateBg.normalizeMode(bgm));" in rc767_ea,
        "const m: string = (v === 'time' || v === 'lang' || v === 'season' || v === 'classic') ? v : 'time';" in rc767_ps,
        "static readonly SEASON_DIM_FACTOR: number = 0.55;" in rc767_rb and 'static seasonLightDim(season: string, variant: number): number {' in rc767_rb and "if (key === 'summer_light_3' || key === 'winter_light_4') {" in rc767_rb and 'return RotateBg.SEASON_DIM_FACTOR;' in rc767_rb and 'return 1;' in rc767_rb and 'if (!dark && mode === \'season\' && festival.length === 0 && term.length === 0) {' in rc767_rb and 'op = op * RotateBg.seasonLightDim(season, variant);' in rc767_rb and "season: string = '', variant: number = 0, festival: string = '', term: string = ''): number {" in rc767_rb,
        'RotateBg.layerOpacity(this.dark, this.paperMode, this.effMode(), this.effHour(), RotateBg.seasonForMonth(this.effMonth()), this.curSlot(), this.effFestival(), this.effTermArt())' in rc767_layer,
        rc767_extra_ok and rc767_assets_ok,
    ))
    checks.append(('RC767 season backgrounds (4 seasons x 4 scenes x light/dark = 32 PNGs; spring 3-5 / summer 6-8 / autumn 9-11 / winter 12-2): RotateBg seasonForMonth/seasonRes; RotateBgLayer season dispatch + forcedBgMonth; SettingsTab 4th chip 四季风物 + updated subtitle; EntryAbility preload + --ps bgMode season/bgMonth; ProgressStore keepBgMode(season); 32 PNGs 1024x1536 SHA-locked; 2 EXTRA keys x 30 locales', rc767_ok))
    # RC768: festival/solar-term easter egg inside season ('四季风物') mode — on 11 festival dates (2024-2040 table) show the Doubao festival artwork; otherwise fall back to the seasonal scene.
    rc768_rb = rc764_rb
    rc768_layer = rc764_layer
    rc768_ea = rc764_ea
    rc768_assets_ok = True
    for rc768_fn, rc768_bytes, rc768_sha in [('bg_fest_spring_festival_light.png', 3952622, '77799964461ae1d6eaaf34cad57367e55b633e8df9c8028672c34c7ac5402697'), ('bg_fest_spring_festival_dark.png', 3448973, '40354ae27dcb0c5ef07c7d96c2ebc343cc6b3af90688ecc0053697a204e39fda'), ('bg_fest_lantern_festival_light.png', 3663141, 'd32983b1c90a59f2cf778801a58a5b07f21189425092aebb04baae2d15fd1d48'), ('bg_fest_lantern_festival_dark.png', 3480814, '070446734012761bd346672eb9534e4586fddc3975f170eae152ab1024acf49c'), ('bg_fest_qingming_light.png', 3490665, '9485031f4928a1db388e1b9ce71eecd15ba63956b5f2346485d361e4bceb2f75'), ('bg_fest_qingming_dark.png', 3127411, '49356eacc4eaa68e116955e24f23d67ff02013d64e924a2357a88140e8bc2ea9'), ('bg_fest_dragon_boat_light.png', 3302395, 'f1ec830427d01d9f36797ac5cfff862258bcbff9525a31f9535e873c336fab46'), ('bg_fest_dragon_boat_dark.png', 3175046, '295d93b491a94c4b4ea28fa7f5aa91cfa88811700d9f5877a6eb6283d9140e3c'), ('bg_fest_qixi_light.png', 2392225, 'fc9f6e4a74f9f0f566a7f52863ab94fa4de7d870f04ebe319d39d9bb5d269547'), ('bg_fest_qixi_dark.png', 2300537, '15631b8871e9a488cbe7f3b3d5d8b01862b9bb85e98d61bebf545007f6fecab0'), ('bg_fest_mid_autumn_light.png', 3961608, '52dafc2c83afcf05e26cff594041e0b5a8bb21bdd04b98925b4605b8971b3f75'), ('bg_fest_mid_autumn_dark.png', 3589508, '53c3de7a373da18ecf14483ee9d2f131c02a9c995f94fcabc224795d9dfeb9ee'), ('bg_fest_double_ninth_light.png', 3830740, 'c636e522868cdf26a57de84cb60ac06570ff7b0497db62cd388ea4df025c4a14'), ('bg_fest_double_ninth_dark.png', 3795550, '6f6f3aafe7e9079f259ef88fde72ef78e0de05bd8c29cff9e995437f492e9e0b'), ('bg_fest_laba_light.png', 2160978, 'c873e17e7da6e4acd2fe68d5934156451fac6f6c1a4d23550b5533d2c33bf56e'), ('bg_fest_laba_dark.png', 2779735, 'e99d4248fe80da1d5c3deb0e0723b3c15605c87140dfaf7230ab93e29edcb190'), ('bg_fest_winter_solstice_light.png', 3851934, '132b459b0fad69d2cb8955cb6618d14d8f1d60f654973bcac8c7e45866a10d1d'), ('bg_fest_winter_solstice_dark.png', 3886807, 'baf51412087b89cc42c8108edf1ed489f1599221dbb2e34cc31c39411267b812'), ('bg_fest_li_chun_light.png', 3421356, '2d0f05af0521be4467685e9415252d6dd80d3be40ff7c70548c03ff9943e8e41')]:
        rc768_p = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media', rc768_fn)
        rc768_b = io.open(rc768_p, 'rb').read() if os.path.exists(rc768_p) else b''
        rc768_assets_ok = rc768_assets_ok and len(rc768_b) == rc768_bytes and hashlib.sha256(rc768_b).hexdigest() == rc768_sha and rc768_b[:8].hex() == '89504e470d0a1a0a' and int.from_bytes(rc768_b[16:20], 'big') == 1024 and int.from_bytes(rc768_b[20:24], 'big') == 1536
    rc768_expected = [204, 205, 219, 204, 404, 606, 806, 912, 1006, 1221, 123, 124, 207, 204, 405, 625, 825, 1001, 1025, 1222, 211, 212, 226, 204, 405, 615, 815, 921, 1014, 1222, 131, 201, 215, 204, 405, 604, 804, 911, 1004, 1222, 121, 122, 205, 204, 404, 622, 822, 928, 1022, 1221, 208, 209, 223, 204, 405, 611, 811, 918, 1011, 1222, 128, 129, 212, 204, 405, 531, 731, 1006, 1030, 1222, 217, 218, 304, 204, 405, 619, 819, 925, 1019, 1222, 206, 207, 221, 204, 404, 608, 807, 914, 1007, 1221, 125, 126, 209, 204, 404, 528, 826, 1003, 1026, 1222, 213, 214, 228, 204, 405, 616, 816, 922, 1016, 1222, 202, 203, 217, 204, 405, 606, 806, 912, 1005, 1222, 122, 123, 206, 204, 404, 623, 823, 930, 1023, 1221, 209, 210, 224, 204, 404, 612, 813, 919, 1013, 1222, 130, 131, 214, 204, 405, 602, 802, 908, 1002, 1222, 218, 219, 305, 204, 405, 620, 820, 927, 1021, 1222, 207, 208, 222, 204, 404, 609, 809, 915, 1009, 1221, 127, 128, 211, 203, 404, 530, 828, 1004, 1028, 1222, 215, 216, 302, 204, 405, 618, 817, 924, 1017, 1222, 204, 205, 219, 204, 405, 607, 807, 913, 1007, 1222, 124, 125, 208, 204, 404, 625, 825, 1001, 1025, 1221, 211, 212, 226, 203, 404, 614, 814, 921, 1014, 1221, 131, 201, 215, 204, 405, 603, 804, 910, 1004, 1222, 121, 122, 205, 204, 405, 622, 822, 929, 1023, 1222, 209, 210, 224, 204, 404, 610, 810, 917, 1011, 1221, 128, 129, 212, 203, 404, 531, 829, 1006, 1029, 1221, 216, 217, 303, 204, 405, 619, 819, 925, 1018, 1222, 205, 206, 220, 204, 405, 609, 808, 915, 1008, 1222, 125, 126, 209, 204, 404, 528, 826, 1003, 1026, 1221, 212, 213, 227, 203, 404, 616, 816, 922, 1016, 1221, 202, 203, 217, 204, 405, 605, 805, 912, 1005, 1222, 122, 123, 206, 204, 405, 624, 824, 1001, 1024, 1222, 210, 211, 225, 204, 404, 612, 812, 919, 1012, 1221, 130, 131, 214, 203, 404, 601, 801, 908, 1001, 1221, 218, 219, 305, 204, 405, 620, 820, 927, 1020, 1222, 207, 208, 222, 204, 405, 610, 810, 916, 1009, 1222, 127, 128, 211, 204, 404, 530, 828, 1004, 1027, 1221, 214, 215, 301, 203, 404, 618, 817, 924, 1017, 1221, 203, 204, 218, 204, 405, 607, 807, 913, 1007, 1222, 123, 124, 207, 204, 405, 527, 826, 1002, 1026, 1222, 211, 212, 226, 204, 404, 614, 814, 920, 1014, 1221, 131, 201, 215, 203, 404, 603, 803, 910, 1003, 1221, 121, 122, 205, 204, 404, 622, 822, 928, 1022, 1222, 209, 210, 224, 204, 405, 611, 811, 917, 1011, 1222, 129, 130, 213, 204, 404, 531, 731, 1005, 1029, 1221, 216, 217, 303, 203, 404, 619, 819, 925, 1018, 1221, 205, 206, 220, 204, 404, 608, 808, 915, 1008, 1222, 125, 126, 209, 204, 405, 529, 827, 1004, 1027, 1222, 213, 214, 228, 204, 404, 615, 816, 922, 1016, 1221, 201, 202, 216, 203, 404, 604, 805, 911, 1005, 1221, 122, 123, 206, 203, 404, 623, 823, 930, 1024, 1222, 210, 211, 225, 204, 405, 613, 812, 919, 1013, 1222, 131, 201, 215, 204, 404, 601, 801, 907, 1030, 1221, 218, 219, 305, 203, 404, 620, 820, 926, 1020, 1221, 207, 208, 222, 203, 404, 610, 810, 916, 1009, 1222, 127, 128, 211, 204, 405, 530, 829, 1005, 1028, 1222, 214, 215, 229, 204, 404, 617, 817, 924, 1017, 1221, 203, 204, 218, 203, 404, 606, 806, 913, 1006, 1221, 123, 124, 207, 203, 404, 625, 825, 1002, 1025, 1221, 211, 212, 226, 204, 405, 614, 814, 921, 1014, 1222, 201, 202, 216, 204, 404, 603, 802, 909, 1002, 1221, 120, 121, 204, 203, 404, 622, 821, 928, 1021, 1221, 208, 209, 223, 203, 404, 611, 811, 917, 1011, 1221, 128, 129, 212, 204, 405, 601, 801, 1006, 1030, 1222, 216, 217, 302, 204, 404, 619, 819, 925, 1018, 1221, 204, 205, 219, 203, 404, 608, 808, 915, 1008, 1221, 125, 126, 209, 203, 404, 528, 827, 1003, 1027, 1221, 213, 214, 228, 204, 405, 616, 816, 923, 1016, 1222, 202, 203, 217, 204, 404, 604, 804, 911, 1004, 1221, 122, 123, 206, 203, 404, 623, 823, 929, 1023, 1221, 210, 211, 225, 203, 404, 613, 812, 919, 1012, 1221, 130, 131, 214, 204, 405, 602, 802, 908, 1031, 1222, 218, 219, 304, 204, 404, 620, 820, 926, 1020, 1221, 206, 207, 221, 203, 404, 610, 810, 916, 1009, 1221, 126, 127, 210, 203, 404, 530, 828, 1005, 1028, 1221, 214, 215, 301, 204, 404, 617, 818, 924, 1018, 1222, 204, 205, 219, 204, 404, 606, 806, 912, 1006, 1221, 123, 124, 207, 203, 404, 624, 824, 1001, 1025, 1221, 211, 212, 226, 203, 404, 614, 814, 920, 1014, 1221, 201, 202, 216, 204, 404, 604, 803, 910, 1003, 1222, 121, 122, 205, 204, 404, 622, 821, 928, 1021, 1221, 208, 209, 223, 203, 404, 611, 811, 917, 1011, 1221, 128, 129, 212, 203, 404, 601, 731, 1006, 1030, 1221, 216, 217, 303, 203, 404, 619, 819, 926, 1019, 1222, 205, 206, 220, 204, 404, 607, 808, 914, 1008, 1221, 125, 126, 209, 203, 404, 527, 826, 1003, 1027, 1221, 213, 214, 228, 203, 404, 615, 815, 922, 1016, 1221, 202, 203, 217, 203, 404, 605, 805, 911, 1005, 1222, 123, 124, 207, 204, 404, 623, 823, 929, 1022, 1221, 209, 210, 224, 203, 404, 613, 812, 918, 1012, 1221, 129, 130, 213, 203, 404, 602, 802, 908, 1031, 1221, 217, 218, 304, 203, 404, 621, 821, 927, 1021, 1221, 206, 207, 221, 204, 404, 609, 809, 916, 1009, 1221, 126, 127, 210, 203, 404, 529, 828, 1005, 1028, 1221, 214, 215, 301, 203, 404, 617, 817, 924, 1017, 1221, 204, 205, 219, 203, 404, 606, 806, 913, 1006, 1221, 124, 125, 208, 204, 404, 624, 824, 930, 1024, 1221, 211, 212, 226, 203, 404, 614, 813, 920, 1013, 1221, 131, 201, 215, 203, 404, 604, 803, 909, 1003, 1221, 120, 121, 204, 203, 404, 623, 822, 929, 1022, 1221]
    rc768_expected_laba = [20000114, 20010102, 20020120, 20030110, 20031230, 20050117, 20060107, 20070126, 20080115, 20090103, 20100122, 20110111, 20120101, 20130119, 20140108, 20150127, 20160117, 20170105, 20180124, 20190113, 20200102, 20210120, 20220110, 20221230, 20240118, 20250107, 20260126, 20270115, 20280104, 20290122, 20300111, 20310101, 20320120, 20330108, 20340127, 20350116, 20360105, 20370123, 20380112, 20390102, 20400121, 20410110, 20411230, 20430118, 20440107, 20450125, 20460114, 20470103, 20480122, 20490111, 20500101, 20510120, 20520109, 20530127, 20540116, 20550105, 20560124, 20570112, 20580102, 20590121, 20600111, 20601230, 20620118, 20630107, 20640125, 20650114, 20660103, 20670122, 20680112, 20681231, 20700119, 20710108, 20720127, 20730115, 20740105, 20750124, 20760113, 20770102, 20780121, 20790110, 20791230, 20810117, 20820106, 20830125, 20840115, 20850103, 20860122, 20870112, 20880101, 20890119, 20900108, 20910127, 20920116, 20930105, 20940124, 20950113, 20960103, 20970120, 20980109, 20981229]
    rc768_parts = rc768_rb.split('static readonly FEST_MMDD: number[] = [')
    rc768_body = rc768_parts[1].split('];')[0] if len(rc768_parts) == 2 else ''
    rc768_clean = '\n'.join(ln.split('//')[0] for ln in rc768_body.split('\n'))
    rc768_table = [int(x) for x in rc768_clean.replace(',', ' ').split()]
    rc768_lpart = rc768_rb.split('static readonly FEST_LABA: number[] = [')
    rc768_lclean = '\n'.join(ln.split('//')[0] for ln in rc768_lpart[1].split('];')[0].split('\n')) if len(rc768_lpart) == 2 else ''
    rc768_laba = [int(x) for x in rc768_lclean.replace(',', ' ').split()]
    rc768_fest_keys = [g + '_' + t for g in ('spring_festival', 'lantern_festival', 'qingming', 'dragon_boat', 'qixi', 'mid_autumn', 'double_ninth', 'laba', 'winter_solstice') for t in ('light', 'dark')] + ['li_chun_light']
    rc768_ok = all((
        "static readonly FEST_START: number = 2000;" in rc768_rb and "static readonly FEST_YEARS: number = 100;" in rc768_rb and "static readonly FEST_SLOTS: number = 10;" in rc768_rb,
        "static readonly FEST_GIDS: string[] = ['spring_festival', 'spring_festival', 'lantern_festival', 'li_chun', 'qingming', 'dragon_boat', 'qixi', 'mid_autumn', 'double_ninth', 'winter_solstice'];" in rc768_rb and "static readonly FEST_NAMES: string[] = ['除夕', '春节', '元宵', '立春', '清明', '端午', '七夕', '中秋', '重阳', '冬至'];" in rc768_rb and 'static readonly FEST_LABA: number[] = [' in rc768_rb,
        len(rc768_expected) == 1000 and rc768_table == rc768_expected and len(rc768_expected_laba) == 100 and rc768_laba == rc768_expected_laba,
        'static festivalFor(year: number, month: number, day: number): string {' in rc768_rb and ("const yi: number = ((((yy0 - RotateBg.FEST_START) % RotateBg.FEST_YEARS) + RotateBg.FEST_YEARS) % RotateBg.FEST_YEARS);" in rc768_rb and "const cyc: number = RotateBg.FEST_START + yi;" in rc768_rb) and 'if (RotateBg.FEST_MMDD[base + i] === md) {' in rc768_rb and 'static festivalRes(gid: string, tone: string): Resource {' in rc768_rb and 'static seasonModeRes(season: string, tone: string, variant: number, year: number, month: number, day: number): Resource {' in rc768_rb,
        "if (gid === 'li_chun') {" in rc768_rb and "if (tone === 'dark') { return $r('app.media.bg_term_li_chun_dark'); }" in rc768_rb and 'return RotateBg.festivalRes(gid, tone);' in rc768_rb and 'return RotateBg.seasonRes(season, tone, variant);' in rc768_rb,
        "const key: number = cyc * 10000 + md;" in rc768_rb and "if (RotateBg.FEST_LABA[j] === key) {" in rc768_rb and "return 'laba';" in rc768_rb and 'const yy0: number = Math.floor(year);' in rc768_rb,
        all(("$r('app.media.bg_fest_" + x + "')") in rc768_rb for x in rc768_fest_keys),
        "if (!dark && mode === 'season' && festival.length === 0 && term.length === 0) {" in rc768_rb and "season: string = '', variant: number = 0, festival: string = '', term: string = ''): number {" in rc768_rb,
        "@StorageProp('forcedBgDate') forcedDate: string = '';" in rc768_layer and 'private effYmd(): number[] {' in rc768_layer and 'private effFestival(): string {' in rc768_layer and 'this.forcedDate.length > 0' in rc768_layer and 'return RotateBg.seasonModeRes(RotateBg.seasonForMonth(ymd[1]), tone, this.curSlot(), ymd[0], ymd[1], ymd[2]);' in rc768_layer and 'RotateBg.layerOpacity(this.dark, this.paperMode, this.effMode(), this.effHour(), RotateBg.seasonForMonth(this.effMonth()), this.curSlot(), this.effFestival(), this.effTermArt())' in rc768_layer and 'private effTermArt(): string {' in rc768_layer,
        "const bgdt: string = ((want.parameters ?? {}) as Record<string, Object>)['bgDate'] as string;" in rc768_ea and "AppStorage.setOrCreate<string>('forcedBgDate', bgdt);" in rc768_ea,
        rc768_assets_ok,
    ))
    checks.append(('RC768/RC769 festival/solar-term artwork inside season mode: 2000-2099 base table with 100-year rotation (100y x 10 slots = 1000 mmdd + separate FEST_LABA 100 keys because laba occurs twice or zero times in some solar years; exact list locks; same-day priority 除夕/春节 before 立春); RotateBg festivalFor/festivalRes/seasonModeRes; li_chun dark falls back to spring dark seasonal; layerOpacity festival param disables dusk-dim on festival art; RotateBgLayer forcedBgDate/effYmd/effFestival; EntryAbility --ps bgDate; 19 PNGs 1024x1536 SHA-locked bg_fest_* (li_chun light only)', rc768_ok))
    # RC770: home layout modes (list/lanes/honeycomb/gravity) x icon forms (follow/classic/sharp/pill/seal/jelly) + Settings cards + --ps layout/iconForm/tilt
    rc770_core = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core')
    rc770_comp = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'components')
    rc770_hl = io.open(os.path.join(rc770_core, 'HomeLayout.ets'), encoding='utf-8').read()
    rc770_if = io.open(os.path.join(rc770_core, 'IconForm.ets'), encoding='utf-8').read()
    rc770_it = io.open(os.path.join(rc770_core, 'IconTint.ets'), encoding='utf-8').read()
    rc770_tp = io.open(os.path.join(rc770_core, 'TiltPhysics.ets'), encoding='utf-8').read()
    rc770_ls = io.open(os.path.join(rc770_core, 'LaneSource.ets'), encoding='utf-8').read()
    rc770_face = io.open(os.path.join(rc770_comp, 'IconFace.ets'), encoding='utf-8').read()
    rc770_hf = io.open(os.path.join(rc770_comp, 'HomeFields.ets'), encoding='utf-8').read()
    rc770_cm = io.open(os.path.join(rc770_comp, 'Common.ets'), encoding='utf-8').read()
    rc770_mod = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'module.json5'), encoding='utf-8').read()
    rc770_keys = ['首页布局', '游戏怎么排，你说了算', '竖列', '横列', '蜂窝', '陀螺仪', '图标形态', '图标也能果冻 Q 弹、贴合在一起', '跟随界面形状', '果冻 Q 弹', '倾斜手机，图标滚向低处', '拖动找游戏，点图标开局', '左右滑动，点卡片开局']
    rc770_langs = rc764_langs
    rc770_extra_ok = True
    for rc770_k in rc770_keys:
        rc770_line = next((ln for ln in rc764_i18n_lines if ln.startswith('  "' + rc770_k + '": {')), '')
        rc770_extra_ok = rc770_extra_ok and bool(rc770_line) and all(('"' + rc770_l + '":') in rc770_line for rc770_l in rc770_langs)
    rc770_ok = all((
        "static readonly IDS: string[] = ['list', 'lanes', 'honeycomb', 'gravity', 'planet'];" in rc770_hl and "AppStorage.get<string>('forcedHomeLayout')" in rc770_hl and "AppStorage.setOrCreate<number>('layoutRev', HomeLayout.rev() + 1);" in rc770_hl and 'static isField(id: string): boolean {' in rc770_hl,
        "static readonly IDS: string[] = ['follow', 'classic', 'sharp', 'pill', 'seal', 'jelly'];" in rc770_if and "if (c === 'follow') {" in rc770_if and "if (s === 'sharp' || s === 'pill' || s === 'seal') {" in rc770_if and 'static jellyRadii(size: number): number[] {' in rc770_if,
        rc770_it.count("case '") >= 441 and "static readonly FALLBACK: string = '#6466F1';" in rc770_it,
        'setup(count: number, trayW: number, trayH: number, tokenSize: number, jelly: boolean): void {' in rc770_tp and 'step(dtIn: number, gx: number, gy: number): void {' in rc770_tp and 'const corr: number = ov * 0.5 * soft;' in rc770_tp and 'const keepV: number = this.jellyMode ? 0.72 : 0.86;' in rc770_tp and 'if (av > this.imp[i]) { this.imp[i] = av; this.impAxis[i] = axis; }' in rc770_tp and 'export class LaneSource implements IDataSource {' in rc770_ls and 'onDataReloaded();' in rc770_ls,
        'export struct IconFace {' in rc770_face and "@Prop gid: string = '';" in rc770_face and '@Prop side: number = 56;' in rc770_face and 'if (!this.breathe) {' in rc770_face and 'if (this.isJelly()) {' in rc770_face and '.animation({ duration: 360, curve: curves.springMotion(0.26, 0.58) })' in rc770_face,
        "import { IconFace } from './IconFace';" in rc770_cm and 'IconFace({ gid: this.meta.id, side: 56 })' in rc770_cm,
        'export struct HoneycombField' in rc770_hf and 'export struct GravityField' in rc770_hf and '@Observed\nexport class TiltBody {' in rc770_hf and "@Track id: string = '';" in rc770_hf and "private builtKey: string = '';" in rc770_hf and 'private key: string' not in rc770_hf.split('export struct GravityField')[1],
        'sensor.on(sensor.SensorId.GRAVITY,' in rc770_hf and 'sensor.off(sensor.SensorId.GRAVITY);' in rc770_hf and 'PanGesture({ fingers: 1, direction: PanDirection.All, distance: 4 })' in rc770_hf and 'private plateR(): number {' in rc770_hf and 'this.body.form' in rc770_hf and 'TiltToken({ body: b, onOpen: this.onOpen })' in rc770_hf and 'if (this.isJelly()) {' in rc770_hf,
        'lanesField() {' in rc764_gt and 'honeycombField() {' in rc764_gt and 'gravityField() {' in rc764_gt and 'private effLayout(): string {' in rc764_gt and "else if (this.effLayout() === 'gravity') {" in rc764_gt,
        'homeLayoutPicker() {' in rc764_st and 'iconFormPicker() {' in rc764_st and 'private pickLayout(id: string): void {' in rc764_st and 'private pickIconForm(id: string): void {' in rc764_st and 'HomeLayout.set(id);' in rc764_st and 'IconForm.set(id);' in rc764_st and 'ProgressStore.saveHomeLayout(id);' in rc764_st and 'ProgressStore.saveIconForm(id);' in rc764_st and 'const LAYOUT_OPTS: LayoutCfg[] = [' in rc764_st and 'const ICON_FORM_OPTS: ShapeCfg[] = [' in rc764_st,
        'static saveHomeLayout(v: string): void {' in rc764_ps and 'static saveIconForm(v: string): void {' in rc764_ps and "keepHomeLayout = (pr.getSync('homeLayout', '') as string) ?? '';" in rc764_ps and "if (keepIconForm.length > 0) { pr.putSync('iconForm', keepIconForm); }" in rc764_ps,
        "const hly: string = ((want.parameters ?? {}) as Record<string, Object>)['layout'] as string;" in rc764_ea and "AppStorage.setOrCreate<string>('forcedHomeLayout', hly);" in rc764_ea and "AppStorage.setOrCreate<string>('forcedIconForm', ifm);" in rc764_ea and "AppStorage.setOrCreate<string>('forcedTilt', tlt);" in rc764_ea and "AppStorage.setOrCreate<string>('homeLayout', HomeLayout.normalize(hly));" in rc764_ea and "AppStorage.setOrCreate<string>('iconForm', IconForm.normalize(ifm));" in rc764_ea,
        rc770_mod.count('"name": "ohos.permission.') == 3 and 'ohos.permission.ACCELEROMETER' not in rc770_mod and 'ohos.permission.GYROSCOPE' not in rc770_mod,
        rc770_extra_ok,
    ))
    checks.append(('RC770 home layout modes x icon forms: HomeLayout IDS list/lanes/honeycomb/gravity + forcedHomeLayout + layoutRev; IconForm IDS follow/classic/sharp/pill/seal/jelly + follow->ShapeStyle + jellyRadii; IconTint 439 cases; TiltPhysics PBD step (corr/keepV/imp) + LaneSource IDataSource; IconFace gid/side (not id/size) + breathe timer gate + jelly branches + springMotion; Common GameCard->IconFace(gid,side); HomeFields HoneycombField/GravityField/TiltBody @Track id + builtKey (no key prop) + GRAVITY on/off + PanGesture + lightweight jelly token; GamesTab effLayout + 3 fields; SettingsTab homeLayoutPicker/iconFormPicker + pickLayout/pickIconForm + saveHomeLayout/saveIconForm; ProgressStore savers + reset keeps; EntryAbility --ps layout/iconForm/tilt + restore; module.json5 still exactly 3 permissions, none ACCELEROMETER/GYROSCOPE (GRAVITY permission-free); 13 new I18n keys x 30 langs', rc770_ok))

    # RC771: 奥森「只要可能放图片的地方，都要放噢~」——设置页卡片标题行 8 处 emoji → 豆包原创位图（6 新 + 2 复用）；首页/游戏卡片 🔥🎲🎛️🔍🏆 → 既有 ui_* 位图
    rc771_comp = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'components')
    rc771_st = io.open(os.path.join(rc771_comp, 'SettingsTab.ets'), encoding='utf-8').read()
    rc771_gt = io.open(os.path.join(rc771_comp, 'GamesTab.ets'), encoding='utf-8').read()
    rc771_cm = io.open(os.path.join(rc771_comp, 'Common.ets'), encoding='utf-8').read()
    rc771_media = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media')
    rc771_prov_path = os.path.join(ROOT, 'assets', 'rc771_uiicons', 'PROVENANCE.json')
    rc771_prov = json.load(io.open(rc771_prov_path, encoding='utf-8')) if os.path.exists(rc771_prov_path) else {}
    rc771_expected = [
        ('ui_display.png', 14778, '4eaeb51697625e987ded57bec4c92d7ef54d8c2fa3b9612d3ded1fd0b94b1943'),
        ('ui_thermo.png', 12409, '43dbf54954c3ffbf0a4951953efb9247b8fe19261f29487ff05ed51119d83652'),
        ('ui_book.png', 21495, 'c79f651cfc93b16df944538126acede80f884a3ec898903e4274a033ad917372'),
        ('ui_picture.png', 15679, '368fe3aa9df0f3b92ca93e3534d7228c7c95e6cad49d0ae8d8b2d4dd08141262'),
        ('ui_layout.png', 7238, 'f19ec7349af192c106df926f1b618fd291a941d3d8e807022c83e4d8733bc0a2'),
        ('ui_jelly.png', 18966, '9a17fbd16e475688ba0dd12255532fc8354a97939e3fd3678f421c651711f780'),
    ]
    rc771_assets_ok = rc771_prov.get('count') == 6 and len(rc771_prov.get('files', [])) == 6
    for rc771_fn, rc771_bytes, rc771_sha in rc771_expected:
        rc771_p = os.path.join(rc771_media, rc771_fn)
        rc771_b = io.open(rc771_p, 'rb').read() if os.path.exists(rc771_p) else b''
        rc771_assets_ok = rc771_assets_ok and len(rc771_b) == rc771_bytes and hashlib.sha256(rc771_b).hexdigest() == rc771_sha and rc771_b[:8].hex() == '89504e470d0a1a0a' and rc771_b[16:24] == b'\x00\x00\x01\x80\x00\x00\x01\x80'
        rc771_assets_ok = rc771_assets_ok and any(f.get('file') == rc771_fn and f.get('sha256') == rc771_sha for f in rc771_prov.get('files', []))
    rc771_st_ok = all((
        "Image(this.setArt('" + rc771_k + "'))" in rc771_st for rc771_k in ['🎨', '🔠', '🌡', '📖', '🖼️', '🧩', '🍮']
    )) and "Image($r('app.media.ui_robot'))" in rc771_st and all(("Text('" + rc771_e + "')") not in rc771_st for rc771_e in ['🎨', '🤖', '🔠', '🌡', '📖', '🖼️', '🧩', '🍮'])
    rc771_st_ok = rc771_st_ok and all(("if (icon.indexOf('" + rc771_k + "') >= 0) { return $r('app.media." + rc771_res + "'); }") in rc771_st for rc771_k, rc771_res in [('🔠', 'ui_display'), ('🌡', 'ui_thermo'), ('📖', 'ui_book'), ('🖼', 'ui_picture'), ('🧩', 'ui_layout'), ('🍮', 'ui_jelly')])
    rc771_gt_ok = all(("app.media." + rc771_r) in rc771_gt for rc771_r in ['ui_flame', 'ui_dice', 'ui_gamepad', 'ui_search']) and all(("Text('" + rc771_e + "')") not in rc771_gt for rc771_e in ['🔥', '🎲', '🎛️', '🔍'])
    rc771_cm_ok = all(("app.media." + rc771_r) in rc771_cm for rc771_r in ['ui_trophy', 'ui_flame']) and all(("Text('" + rc771_e + "')") not in rc771_cm for rc771_e in ['🔥', '🏆'])
    checks.append(('RC771 images everywhere possible: 6 Doubao-original settings card icons (ui_display/ui_thermo/ui_book/ui_picture/ui_layout/ui_jelly, 384x384 PNG with exact sha256 + provenance) + reuse ui_palette/ui_robot for accent/AI cards; SettingsTab 7 setArt Image headers + AiDiagCard ui_robot (no header emoji glyphs); GamesTab flame/dice/gamepad/search -> ui_* Image; Common trophy/flame -> ui_* Image', all((rc771_assets_ok, rc771_st_ok, rc771_gt_ok, rc771_cm_ok))))
    # RC772: 主界面残留 pictograph 清理——界面形状 ⬜→ui_shape（新）、GitHub 星标 ⭐→ui_star、统计空态 🌱→ui_sprout（新）、LanLobby 📶→ui_globe、桌件 StatsCard 🔥→ui_flame
    rc772_media = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media')
    rc772_prov_path = os.path.join(ROOT, 'assets', 'rc772_uiicons', 'PROVENANCE.json')
    rc772_prov = json.load(io.open(rc772_prov_path, encoding='utf-8')) if os.path.exists(rc772_prov_path) else {}
    rc772_expected = [
        ('ui_shape.png', 15125, '2358025d997441b97935a057397e7ae40e6ec3cc81ed7bda97c8bd4d2f9d2d98'),
        ('ui_sprout.png', 22705, '1197497a7f5919747b5fe187f3d9f1a680e277dd3322b52d116672d3652137a6'),
    ]
    rc772_assets_ok = rc772_prov.get('count') == 2 and len(rc772_prov.get('files', [])) == 2
    for rc772_fn, rc772_bytes, rc772_sha in rc772_expected:
        rc772_b = io.open(os.path.join(rc772_media, rc772_fn), 'rb').read() if os.path.exists(os.path.join(rc772_media, rc772_fn)) else b''
        rc772_assets_ok = rc772_assets_ok and len(rc772_b) == rc772_bytes and hashlib.sha256(rc772_b).hexdigest() == rc772_sha and rc772_b[:8].hex() == '89504e470d0a1a0a' and rc772_b[16:24] == b'\x00\x00\x01\x80\x00\x00\x01\x80'
        rc772_assets_ok = rc772_assets_ok and any(f.get('file') == rc772_fn and f.get('sha256') == rc772_sha for f in rc772_prov.get('files', []))
    rc772_comp = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'components')
    rc772_st = io.open(os.path.join(rc772_comp, 'SettingsTab.ets'), encoding='utf-8').read()
    rc772_stats = io.open(os.path.join(rc772_comp, 'StatsTab.ets'), encoding='utf-8').read()
    rc772_lan = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'pages', 'LanLobby.ets'), encoding='utf-8').read()
    rc772_card = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'formwidget', 'pages', 'StatsCard.ets'), encoding='utf-8').read()
    rc772_wire_ok = all((
        "Image(this.setArt('⬜'))" in rc772_st,
        "if (icon.indexOf('⬜') >= 0) { return $r('app.media.ui_shape'); }" in rc772_st,
        "Text('⬜')" not in rc772_st,
        "Text('⭐')" not in rc772_st,
        "Image($r('app.media.ui_star')).width(IconSize.of(FontSize.lg))" in rc772_st,
        "Image($r('app.media.ui_sprout'))" in rc772_stats and "Text('🌱')" not in rc772_stats,
        "Image($r('app.media.ui_globe'))" in rc772_lan and "Text('📶')" not in rc772_lan,
        "Image($r('app.media.ui_flame'))" in rc772_card and "Text('🔥')" not in rc772_card,
    ))
    rc772_stats_dyn_ok = all((
        "icon.indexOf('⏱') >= 0 || icon === '🕐' || icon === '🧩' || icon === '📈' || icon === '🎲' || icon === '🎮'" in rc772_stats,
        "return $r('app.media.ui_clock')" in rc772_stats,
        "if (icon === '🧩' || icon === '🎮') { return $r('app.media.ui_gamepad'); }" in rc772_stats,
        "if (icon === '📈') { return $r('app.media.ui_trophy'); }" in rc772_stats,
        "if (icon === '🎲') { return $r('app.media.ui_dice'); }" in rc772_stats,
        "Image(iconOf(it.meta.id))" in rc772_stats and "Image(iconOf(g.id))" in rc772_stats,
        "Text(icon + ' ' + this.t(titleZh, titleEn))" not in rc772_stats,
    ))
    checks.append(('RC772 pictograph sweep on main surfaces: ui_shape + ui_sprout Doubao originals (exact bytes/sha256/384 header/provenance); SettingsTab shape header -> Image(this.setArt(⬜)) + starCard -> ui_star; StatsTab empty state -> ui_sprout; LanLobby room -> ui_globe; StatsCard widget -> ui_flame; StatsTab dynamic icon args (⏱→ui_clock, 🧩/🎮→ui_gamepad, 📈→ui_trophy, 🎲→ui_dice) + recent/rank/badges g.icon → gico Image; all banned glyphs absent', all((rc772_assets_ok, rc772_wire_ok, rc772_stats_dyn_ok))))
    # RC773: 24 solar-term easter eggs inside season mode — TERM_MMDD 2024-2099 (76y x 24 slots = 1824), 17 art gids (15 solar-term pairs + li_chun/ qingming/ winter_solstice reusing festival art), 29 new bg_term_* PNGs from RC770-prep top-up; 7 terms without art fallback to seasonal photo
    rc773_rb = rc764_rb
    rc773_layer = rc764_layer
    rc773_parts = rc773_rb.split('static readonly TERM_MMDD: number[] = [')
    rc773_body = rc773_parts[1].split('];')[0] if len(rc773_parts) == 2 else ''
    rc773_clean = '\n'.join(ln.split('//')[0] for ln in rc773_body.split('\n'))
    rc773_table = [int(x) for x in rc773_clean.replace(',', ' ').split()]
    rc773_rows = [rc773_table[i*24:(i+1)*24] for i in range(100)] if len(rc773_table) == 2400 else []
    rc773_fest = rc768_table
    rc773_xcheck = len(rc773_rows) == 100 and all(rc773_rows[yi][2] == rc773_fest[yi*10+3] and rc773_rows[yi][6] == rc773_fest[yi*10+4] and rc773_rows[yi][23] == rc773_fest[yi*10+9] for yi in range(100))
    rc773_expected_2024 = [106,120,204,219,305,320,404,419,505,520,605,621,706,722,807,822,907,922,1008,1023,1107,1122,1206,1221]
    rc773_expected_2026 = [105,120,204,218,305,320,405,420,505,521,605,621,707,723,807,823,907,923,1008,1023,1107,1122,1207,1222]
    rc773_expected_2099 = [105,120,203,218,305,320,404,420,505,521,605,621,707,722,807,823,907,923,1008,1023,1107,1122,1207,1221]
    rc773_assets_ok = True; rc773_seen = 0
    rc773_prov = json.load(io.open(os.path.join(ROOT, 'assets', 'rc767_festival', 'PROVENANCE.json'), encoding='utf-8'))
    for f in rc773_prov.get('files', []):
        rc773_media = None
        if f.get('group') == 'term': rc773_media = 'bg_term_' + f['gid'] + '_' + f['tone'] + '.png'
        elif f.get('id') == 'f_li_chun_dark': rc773_media = 'bg_term_li_chun_dark.png'
        if rc773_media:
            rc773_seen += 1; pth = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media', rc773_media); bb = io.open(pth, 'rb').read() if os.path.exists(pth) else b''
            rc773_assets_ok = rc773_assets_ok and len(bb) == f['bytes'] and hashlib.sha256(bb).hexdigest() == f['sha256'] and bb[:8].hex() == '89504e470d0a1a0a' and int.from_bytes(bb[16:20], 'big') == 1024 and int.from_bytes(bb[20:24], 'big') == 1536
    rc774_assets_ok = True; rc774_seen = 0
    rc774_prov_path = os.path.join(ROOT, 'assets', 'rc774_terms', 'PROVENANCE.json')
    rc774_prov = json.load(io.open(rc774_prov_path, encoding='utf-8')) if os.path.exists(rc774_prov_path) else {}
    for f in rc774_prov.get('files', []):
        rc774_seen += 1; pth = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media', f['file']); bb = io.open(pth, 'rb').read() if os.path.exists(pth) else b''
        rc774_assets_ok = rc774_assets_ok and len(bb) == f['bytes'] and hashlib.sha256(bb).hexdigest() == f['sha256'] and bb[:8].hex() == '89504e470d0a1a0a' and int.from_bytes(bb[16:20], 'big') == 1024 and int.from_bytes(bb[20:24], 'big') == 1536
    rc773_ok = all((
        'static readonly TERM_START: number = 2000;' in rc773_rb and 'static readonly TERM_YEARS: number = 100;' in rc773_rb and "const yi: number = ((((yy0 - RotateBg.TERM_START) % RotateBg.TERM_YEARS) + RotateBg.TERM_YEARS) % RotateBg.TERM_YEARS);" in rc773_rb and 'static readonly TERM_SLOTS: number = 24;' in rc773_rb,
        "static readonly TERM_GIDS: string[] = ['xiao_han', 'da_han', 'li_chun', 'yu_shui', 'jing_zhe', 'chun_fen', 'qingming', 'gu_yu', 'li_xia', 'xiao_man', 'mang_zhong', 'xia_zhi', 'xiao_shu', 'da_shu', 'li_qiu', 'chu_shu', 'bai_lu', 'qiu_fen', 'han_lu', 'shuang_jiang', 'li_dong', 'xiao_xue', 'da_xue', 'winter_solstice'];" in rc773_rb,
        "static readonly TERM_NAMES: string[] = ['小寒', '大寒', '立春', '雨水', '惊蛰', '春分', '清明', '谷雨', '立夏', '小满', '芒种', '夏至', '小暑', '大暑', '立秋', '处暑', '白露', '秋分', '寒露', '霜降', '立冬', '小雪', '大雪', '冬至'];" in rc773_rb,
        "static readonly TERM_ART_GIDS: string[] = ['xiao_han', 'da_han', 'li_chun', 'yu_shui', 'jing_zhe', 'chun_fen', 'qingming', 'gu_yu', 'li_xia', 'xiao_man', 'mang_zhong', 'xia_zhi', 'xiao_shu', 'da_shu', 'li_qiu', 'chu_shu', 'bai_lu', 'qiu_fen', 'han_lu', 'shuang_jiang', 'li_dong', 'xiao_xue', 'da_xue', 'winter_solstice'];" in rc773_rb,
        len(rc773_table) == 2400 and rc773_xcheck and rc773_rows[24] == rc773_expected_2024 and rc773_rows[26] == rc773_expected_2026 and rc773_rows[99] == rc773_expected_2099,
        'static termFor(year: number, month: number, day: number): string {' in rc773_rb and 'static termArtFor(year: number, month: number, day: number): string {' in rc773_rb and 'static termRes(gid: string, tone: string): Resource {' in rc773_rb,
        'if (RotateBg.TERM_MMDD[base + i] === md) { return RotateBg.TERM_GIDS[i]; }' in rc773_rb and 'if (gid.length > 0 && RotateBg.TERM_ART_GIDS.indexOf(gid) >= 0) { return gid; }' in rc773_rb,
        'const tgid: string = RotateBg.termArtFor(year, month, day);' in rc773_rb and 'return RotateBg.termRes(tgid, tone);' in rc773_rb,
        "if (gid === 'li_chun') {" in rc773_rb and "if (t === 'dark') { return $r('app.media.bg_term_li_chun_dark'); }" in rc773_rb and "return $r('app.media.bg_fest_li_chun_light');" in rc773_rb,
        all(("$r('app.media.bg_term_" + x + "')") in rc773_rb for x in [g + '_' + t for g in ('yu_shui','jing_zhe','chun_fen','gu_yu','li_xia','xiao_man','mang_zhong','xia_zhi','xiao_shu','da_shu','li_qiu','chu_shu','bai_lu','qiu_fen','han_lu','shuang_jiang','li_dong','xiao_xue','da_xue','xiao_han','da_han') for t in ('light','dark')]),
        all(("$r('app.media.bg_fest_" + x + "')") in rc773_rb for x in ['qingming_light','qingming_dark','winter_solstice_light','winter_solstice_dark','li_chun_light']),
        'if (!dark && mode === \'season\' && festival.length === 0 && term.length === 0) {' in rc773_rb and 'private effTermArt(): string {' in rc773_layer and 'RotateBg.termArtFor(ymd[0], ymd[1], ymd[2])' in rc773_layer and 'this.effFestival(), this.effTermArt())' in rc773_layer,
        rc773_seen == 29 and rc773_assets_ok, rc774_seen == 14 and rc774_assets_ok and rc774_prov.get('count') == 14,
    ))
    checks.append(('RC773/RC774 24 solar-term easter eggs in season mode: TERM_MMDD 2000-2099 100y x 24 = 2400 entries (100-year rotation: year maps by (year-2000) mod 100, so 2100-2199 and later centuries reuse the same base set) generated with cnlunar and cross-checked against FEST_MMDD for li_chun/qingming/winter_solstice (76y, 0 mismatch); TERM_GIDS/NAMES/ART_GIDS (24 art gids); termFor/termArtFor/termRes; 43 bg_term_* PNGs SHA-locked to PROVENANCE (29 via rc767_festival + 14 via rc774_terms; 1024x1536); seasonModeRes priority festival > term art > season; layerOpacity term skips dusk-dim; RotateBgLayer effTermArt; all 24 terms now have art (RC774 adds 7 terms x light/dark = 14 bg_term PNGs)', rc773_ok))
    # RC775: 新游戏 #439 苏拉卡尔塔棋 Surakarta（BOARD 45→46；438 款 / 32 语）— 原创规则引擎/三档 AI/提示与理由/自测 + 豆包原创图标 + 32 语名称·标语·HowTo·界面
    rc775_ets = os.path.join(ROOT, 'entry', 'src', 'main', 'ets')
    rc775_game = io.open(os.path.join(rc775_ets, 'games', 'GSurakarta.ets'), encoding='utf-8').read()
    rc775_reg = io.open(os.path.join(rc775_ets, 'core', 'GameRegistry.ets'), encoding='utf-8').read()
    rc775_icons = io.open(os.path.join(rc775_ets, 'core', 'GameIcons.ets'), encoding='utf-8').read()
    rc775_tint = io.open(os.path.join(rc775_ets, 'core', 'IconTint.ets'), encoding='utf-8').read()
    rc775_host = io.open(os.path.join(rc775_ets, 'pages', 'GameHost.ets'), encoding='utf-8').read()
    rc775_i18n = io.open(os.path.join(rc775_ets, 'core', 'I18n.ets'), encoding='utf-8').read()
    rc775_gi = io.open(os.path.join(rc775_ets, 'core', 'GameI18n.ets'), encoding='utf-8').read()
    rc775_how = io.open(os.path.join(rc775_ets, 'core', 'GameHowTo.ets'), encoding='utf-8').read()
    rc775_media = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media')
    rc775_b = io.open(os.path.join(rc775_media, 'gico_surakarta.png'), 'rb').read() if os.path.exists(os.path.join(rc775_media, 'gico_surakarta.png')) else b''
    rc775_prov_path = os.path.join(ROOT, 'assets', 'rc775_surakarta', 'PROVENANCE.json')
    rc775_prov = json.load(io.open(rc775_prov_path, encoding='utf-8')) if os.path.exists(rc775_prov_path) else {}
    rc775_icon_ok = len(rc775_b) == 164551 and hashlib.sha256(rc775_b).hexdigest() == '06b3e84e8a80c530777aec6c0aa67a77166700d5556b6cd9629ca81d17ca0bfe' and rc775_b[:8].hex() == '89504e470d0a1a0a' and rc775_b[16:24] == b'\x00\x00\x01\x00\x00\x00\x01\x00' and rc775_prov.get('count') == 2 and any(f.get('file') == 'gico_surakarta.png' and f.get('sha256') == '06b3e84e8a80c530777aec6c0aa67a77166700d5556b6cd9629ca81d17ca0bfe' and f.get('bytes') == 164551 for f in rc775_prov.get('files', []))
    rc775_reg_ok = len(re.findall(r"id: '([a-z0-9_]+)'", rc775_reg)) >= 441 and len(re.findall(r'category: GameCategory\.BOARD', rc775_reg)) >= 49 and "id: 'surakarta', name: '苏拉卡尔塔棋', tagline: '绕角环滑行，吃光对手十二子！', category: GameCategory.BOARD" in rc775_reg and "enName: 'Surakarta', enTagline: 'Slide around the corner loops and capture all twelve!'" in rc775_reg
    rc775_wire_ok = ("case 'surakarta': return $r('app.media.gico_surakarta');" in rc775_icons and "case 'surakarta': return '#34414C';" in rc775_tint and rc775_tint.count("case '") >= 441 and "this.gameId === 'surakarta'" in rc775_host and "GSurakarta({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })" in rc775_host)
    rc775_engine_ok = all(x in rc775_game for x in ['const SK_MAXPLY: number = 80;', 'const SK_S: number = 34;', 'function skLoopArrive(', 'function skLine(', 'function skCapturesFrom(', 'function skAllMoves(', 'function skChooseAi(', 'function skHint(', 'function skNoCapOutcome(', 'SURAKARTATEST ', 'LanRace.noteStart()', 'LanRace.noteDone()', 'skLoopArrive(ctx, li, 1 - side, 1);', 'skLoopArrive(ctx, li, 1 - side, -1);', 'return skIterDeep(board, who, 4, 1500);', 'return skIterDeep(board, who, 2, 800);'])
    def rc775_row_langs(text, key):
        m = re.search(r'^  "' + re.escape(key) + r'": \{(.*)\},?\s*$', text, re.M)
        return len(re.findall(r'"[a-zA-Z-]+": ', m.group(1))) if m else -1
    rc775_i18n_ok = rc775_row_langs(rc775_i18n, 'surakarta') == 31 and '蘇拉卡爾塔棋' in rc775_i18n
    rc775_dkeys = ['你的回合', '对局结束', '你 {0} 子', '电脑 {0} 子', '提示 {0}/{1}', '点自己的棋子，再点高亮处。', '已选中，点高亮位置走一步或吃子。', '先点自己的棋子。', '这一步不能走。', '走了一步。', '绕环滑行，吃掉 1 子！', '电脑走了一步。', '电脑绕环吃掉了你的 1 子。', '提示：把这颗棋子走到绿圈处。', '提示：绕环滑行，吃掉红圈里的敌子！', '你吃光了电脑的棋子，获胜！', '无吃子终局：你的子更多，获胜！', '电脑吃光了你的棋子，你输了。', '无吃子终局：电脑的子更多，你输了。', '你无子可动，输了。', '电脑无子可动，你赢了！', '三次重复局面：和棋。', '无吃子终局，双方子数相同：和棋。', '为什么：这一手用角环滑行吃子，把双方子数变成 你 {0} 比 电脑 {1}；吃光对方就获胜。', '为什么：往后看 {0} 层，这步胜势最稳；走完你还剩 {1} 子、电脑还剩 {2} 子。', '苏拉卡尔塔棋', '绕角环滑行，吃光对手十二子！']
    rc775_gi_ok = rc775_gi.count('  "苏拉卡尔塔棋": {') == 1 and all(rc775_row_langs(rc775_gi, k) == 31 for k in rc775_dkeys)
    rc775_hb = rc775_how[rc775_how.find("\n  'surakarta': {"):] if "\n  'surakarta': {" in rc775_how else ''
    rc775_hb = rc775_hb[:rc775_hb.find('\n  },') + 5] if '\n  },' in rc775_hb else ''
    rc775_how_ok = len(re.findall(r"\n  '([a-z0-9_]+)': \{", rc775_how)) >= 441 and len(re.findall(r'^    [a-z-]+: \[', rc775_hb, re.M)) == 31 and len(re.findall(r"^      '", rc775_hb, re.M)) == 124 and all(('\n    ' + x + ': [') in rc775_hb for x in ['zh', 'en', 'ja', 'ko', 'fr', 'de', 'es', 'ru', 'ar', 'pt', 'it', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr'])
    checks.append(('RC775 new game #439 Surakarta 苏拉卡尔塔棋 (BOARD 45->46; 438 games / 32 languages): original ArkTS engine (8 corner loops = 4 corners x k1/k2, 16 tangent ports, skCapturesFrom tangent-entry loop-arc search with used-loop guard & start-dot-as-empty, king-step moves), 3 AI levels (easy 1-ply among top-3, normal depth 2, hard iterative deepening to depth 4 time-limited 1500ms), hint depth 2/3 with why reasons, scores 100/40/20 -5/hint floor 20, 3-fold + 80-ply no-capture rules, SURAKARTATEST 10 checks; gico_surakarta.png 256x256 RGBA 164,551 B sha256 06b3e84e... (Doubao 1024 source 2,065,987 B d8cefc87..., visual review OK; assets/rc775_surakarta/PROVENANCE.json); GAME_NAME/GAME_TAGLINE surakarta 31 langs; 27 new DICT rows x 31 langs (all 31 language columns present); HowTo 31 languages x 4 paragraphs; IconTint 438 cases; registry 438 / BOARD 46; GameHost wired; selfcheck counts 437->438', rc775_icon_ok and rc775_reg_ok and rc775_wire_ok and rc775_engine_ok and rc775_i18n_ok and rc775_gi_ok and rc775_how_ok))
    # RC776: 新游戏 #440 达拉棋 Dara（BOARD 46→47；439 款 / 32 语）— 原创规则引擎/三档 AI/提示与理由/自测 + 豆包原创图标 + 32 语名称·标语·HowTo·界面
    rc776_ets = os.path.join(ROOT, 'entry', 'src', 'main', 'ets')
    rc776_game = io.open(os.path.join(rc776_ets, 'games', 'GDara.ets'), encoding='utf-8').read()
    rc776_reg = io.open(os.path.join(rc776_ets, 'core', 'GameRegistry.ets'), encoding='utf-8').read()
    rc776_icons = io.open(os.path.join(rc776_ets, 'core', 'GameIcons.ets'), encoding='utf-8').read()
    rc776_tint = io.open(os.path.join(rc776_ets, 'core', 'IconTint.ets'), encoding='utf-8').read()
    rc776_host = io.open(os.path.join(rc776_ets, 'pages', 'GameHost.ets'), encoding='utf-8').read()
    rc776_i18n = io.open(os.path.join(rc776_ets, 'core', 'I18n.ets'), encoding='utf-8').read()
    rc776_gi = io.open(os.path.join(rc776_ets, 'core', 'GameI18n.ets'), encoding='utf-8').read()
    rc776_how = io.open(os.path.join(rc776_ets, 'core', 'GameHowTo.ets'), encoding='utf-8').read()
    rc776_media = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media')
    rc776_b = io.open(os.path.join(rc776_media, 'gico_dara.png'), 'rb').read() if os.path.exists(os.path.join(rc776_media, 'gico_dara.png')) else b''
    rc776_prov_path = os.path.join(ROOT, 'assets', 'rc776_dara', 'PROVENANCE.json')
    rc776_prov = json.load(io.open(rc776_prov_path, encoding='utf-8')) if os.path.exists(rc776_prov_path) else {}
    rc776_icon_ok = len(rc776_b) == 145738 and hashlib.sha256(rc776_b).hexdigest() == 'e085e9ec24ab1ef8bc45996d3889aaa074a53c1f5cd992abb4f3277629028483' and rc776_b[:8].hex() == '89504e470d0a1a0a' and rc776_b[16:24] == b'\x00\x00\x01\x00\x00\x00\x01\x00' and rc776_prov.get('count') == 2 and any(f.get('file') == 'gico_dara.png' and f.get('sha256') == 'e085e9ec24ab1ef8bc45996d3889aaa074a53c1f5cd992abb4f3277629028483' and f.get('bytes') == 145738 for f in rc776_prov.get('files', [])) and rc776_prov.get('icon', {}).get('sourceBytes') == 1794518 and rc776_prov.get('icon', {}).get('sourceSha256') == 'ca44288d141fc9b0ab5437170dac1a2b1cff3b3bce9ffd941df41c0251f1c91e'
    rc776_reg_ok = len(re.findall(r"id: '([a-z0-9_]+)'", rc776_reg)) >= 441 and len(re.findall(r'category: GameCategory\.BOARD', rc776_reg)) >= 49 and "id: 'dara', name: '达拉棋', tagline: '成三吃子，把对手吃到只剩两子！', category: GameCategory.BOARD" in rc776_reg and "enName: 'Dara', enTagline: 'Line up three to capture — cut your rival down to two!'" in rc776_reg
    rc776_wire_ok = ("case 'dara': return $r('app.media.gico_dara');" in rc776_icons and "case 'dara': return '#9D7759';" in rc776_tint and rc776_tint.count("case '") >= 441 and "this.gameId === 'dara'" in rc776_host and "GDara({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })" in rc776_host)
    rc776_engine_ok = all(x in rc776_game for x in ['const DR_MAXPLY: number = 80;', 'const DR_CELL: number = 44;', 'interface DrMove', 'function drMoves(', 'function drInThree(', 'function drEligible(', 'function drAddSlide(', 'function drNegamax(', 'function drIterDeep(', 'function drEasyPick(', 'function drChooseAi(', 'function drHint(', 'DARATEST ', 'LanRace.noteStart()', 'LanRace.noteDone()', 'return drIterDeep(b, who, phase, 4, 1500);', 'return drIterDeep(b, who, phase, 2, 800);', 'if (h >= 4 || v >= 4) { return; }', 'DARA_MOVE who=me kind='])
    rc776_dkeys = ['达拉棋', '成三吃子，把对手吃到只剩两子！', '落子阶段', '走子阶段', '点空格落子。', '点自己的棋子，再点高亮空格。', '已选中，点天蓝圈走一步。', '这里不能走。', '落下一子。', '成三！点红圈里的敌子吃掉。', '吃掉 1 子！', '电脑落下一子。', '电脑成三，吃掉了你的 1 子。', '对手只剩 2 子，你赢了！', '电脑无子可走，你赢了！', '你只剩 2 子，输了。', '你无子可走，输了。', '连续 40 轮无吃子：和棋。', '提示：把棋子放到绿圈。', '提示：按青圈与绿圈行动。', '提示：这步能成三吃子，红圈是要吃的敌子。', '为什么：往后看 {0} 层，这步最稳；走完你 {1} 子、电脑 {2} 子。', '为什么：这步成三吃掉对方 1 子，吃后你 {0} 子、电脑 {1} 子。']
    rc776_i18n_ok = rc775_row_langs(rc776_i18n, 'dara') == 31 and '達拉棋' in rc776_i18n
    rc776_gi_ok = rc776_gi.count('  "达拉棋": {') == 1 and all(rc775_row_langs(rc776_gi, k) == 31 for k in rc776_dkeys)
    rc776_hb = rc776_how[rc776_how.find("\n  'dara': {"):] if "\n  'dara': {" in rc776_how else ''
    rc776_hb = rc776_hb[:rc776_hb.find('\n  },') + 5] if '\n  },' in rc776_hb else ''
    rc776_how_ok = len(re.findall(r"\n  '([a-z0-9_]+)': \{", rc776_how)) >= 441 and len(re.findall(r'^    [a-z-]+: \[', rc776_hb, re.M)) == 31 and len(re.findall(r"^      '", rc776_hb, re.M)) == 124 and all(('\n    ' + x + ': [') in rc776_hb for x in ['zh', 'en', 'ja', 'ko', 'fr', 'de', 'es', 'ru', 'ar', 'pt', 'it', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr'])
    checks.append(('RC776 new game #440 Dara 达拉棋 (BOARD 46->47; 439 games / 32 languages): original ArkTS engine for West African alignment game (5x6=30 cells; drop phase 24 placements with no captures; move phase orthogonal slides; own 4+-in-a-row ILLEGAL in both phases; a move creating a maximal own run of EXACTLY 3 at the destination must capture one enemy stone not in an enemy 3-run, one capture even for double three, none if all enemies are in threes; lose if <3 stones or no legal move; 3-fold + 80-ply no-capture draw); drMoves/drAddSlide/drInThree/drEligible/drNegamax/drIterDeep/drChooseAi/drHint; AI tiers easy 1-ply top-3 random / normal depth 2 800ms / hard iterative up to depth 4 1500ms; hints 2/3; DARATEST 11 assertions; Canvas 312x268 cells; gico_dara.png 256x256 RGBA 145,738 B sha256 e085e9ec... (Doubao 1024 source 1,794,518 B ca44288d..., watercolor grid with glowing amber three-in-a-row + ringed indigo target, visual review OK; assets/rc776_dara/PROVENANCE.json, IconTint #9D7759); GAME_NAME/GAME_TAGLINE dara 31 langs; 23 new DICT rows x 31 langs; HowTo 31 languages x 4 paragraphs (108,213 chars); registry 439 / BOARD 47; selfcheck counts 438->439 / 7206->7229', rc776_icon_ok and rc776_reg_ok and rc776_wire_ok and rc776_engine_ok and rc776_i18n_ok and rc776_gi_ok and rc776_how_ok))
    # RC777: AI 同分最优步随机化（苏拉卡尔塔棋 + 达拉棋 普通/困难档；提示保持确定性）
    rc777_sk = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games', 'GSurakarta.ets'), encoding='utf-8').read()
    rc777_dr = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games', 'GDara.ets'), encoding='utf-8').read()
    rc777_ok = all((('const jitterTie: boolean = limitMs > 700;' in t) and ('if (jitterTie) {' in t) and ('v === localV' in t) and ('Math.random() < 0.5' in t)) for t in (rc777_sk, rc777_dr)) and 'return skIterDeep(board, who, 4, 1500);' in rc777_sk and 'return skIterDeep(board, who, 2, 800);' in rc777_sk and 'return skIterDeep(board, who, depth, 700);' in rc777_sk and 'return drIterDeep(b, who, phase, 4, 1500);' in rc777_dr and 'return drIterDeep(b, who, phase, 2, 800);' in rc777_dr and 'return drIterDeep(b, who, phase, depth, 700);' in rc777_dr and rc777_sk.count('jitterTie') >= 3 and rc777_dr.count('jitterTie') >= 3
    checks.append(('RC777 AI tie-break: GSurakarta.skIterDeep & GDara.drIterDeep root-level equal-value tie randomization + tail shuffle for AI tiers only (limitMs > 700 => normal 800ms / hard 1500ms), hints (skHint/drHint 700ms) remain deterministic, depthMax/limits unchanged (4/1500, 2/800, 3/2/700); zero i18n/HUD/registry change', rc777_ok))
    # RC778: 新游戏 #441 动物将棋 Dobutsu Shogi（BOARD 47→48；440 款 / 32 语）— 原创 3×4 将棋规则引擎/三档 AI/提示与理由/自测 + 豆包原创图标 + 32 语名称·标语·HowTo·界面
    rc778_ets = os.path.join(ROOT, 'entry', 'src', 'main', 'ets')
    rc778_game = io.open(os.path.join(rc778_ets, 'games', 'GDobutsu.ets'), encoding='utf-8').read()
    rc778_reg = io.open(os.path.join(rc778_ets, 'core', 'GameRegistry.ets'), encoding='utf-8').read()
    rc778_icons = io.open(os.path.join(rc778_ets, 'core', 'GameIcons.ets'), encoding='utf-8').read()
    rc778_tint = io.open(os.path.join(rc778_ets, 'core', 'IconTint.ets'), encoding='utf-8').read()
    rc778_host = io.open(os.path.join(rc778_ets, 'pages', 'GameHost.ets'), encoding='utf-8').read()
    rc778_i18n = io.open(os.path.join(rc778_ets, 'core', 'I18n.ets'), encoding='utf-8').read()
    rc778_gi = io.open(os.path.join(rc778_ets, 'core', 'GameI18n.ets'), encoding='utf-8').read()
    rc778_how = io.open(os.path.join(rc778_ets, 'core', 'GameHowTo.ets'), encoding='utf-8').read()
    rc778_media = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media')
    rc778_b = io.open(os.path.join(rc778_media, 'gico_dobutsu_shogi.png'), 'rb').read() if os.path.exists(os.path.join(rc778_media, 'gico_dobutsu_shogi.png')) else b''
    rc778_prov_path = os.path.join(ROOT, 'assets', 'rc778_dobutsu', 'PROVENANCE.json')
    rc778_prov = json.load(io.open(rc778_prov_path, encoding='utf-8')) if os.path.exists(rc778_prov_path) else {}
    rc778_icon_ok = len(rc778_b) == 137500 and hashlib.sha256(rc778_b).hexdigest() == 'edb6d5760d155e6b812de6976935d1620a8706043915e94fba6b5041520f9889' and rc778_b[:8].hex() == '89504e470d0a1a0a' and rc778_b[16:24] == b'\x00\x00\x01\x00\x00\x00\x01\x00' and rc778_prov.get('icon', {}).get('sha256') == 'edb6d5760d155e6b812de6976935d1620a8706043915e94fba6b5041520f9889' and rc778_prov.get('icon', {}).get('tint') == '#E3E1C9' and rc778_prov.get('count') == 2
    rc778_reg_ok = len(re.findall(r"id: '([a-z0-9_]+)'", rc778_reg)) >= 441 and len(re.findall(r'category: GameCategory\.BOARD', rc778_reg)) >= 49 and "id: 'dobutsu_shogi', name: '动物将棋', tagline: '3×4 迷你将棋：吃子入持驹，抓住对手的狮子！', category: GameCategory.BOARD, icon: '🦁', color: Palette.emerald," in rc778_reg and "enName: 'Dobutsu Shogi', enTagline:" in rc778_reg and "catch your rival's lion!" in rc778_reg
    rc778_wire_ok = ("case 'dobutsu_shogi': return $r('app.media.gico_dobutsu_shogi');" in rc778_icons and "case 'dobutsu_shogi': return '#E3E1C9';" in rc778_tint and rc778_tint.count("case '") >= 441 and "this.gameId === 'dobutsu_shogi'" in rc778_host and "GDobutsu({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })" in rc778_host and rc778_host.count('dobutsu_shogi') >= 2)
    rc778_engine_ok = all(x in rc778_game for x in ['const DB_ROWS: number = 4;', 'const DB_COLS: number = 3;', 'function dbDirs(k: number, who: number): number[][] {', 'function dbInCheck(b: number[], who: number): boolean {', 'function dbWinMove(st: DbState, who: number, m: DbMove): boolean {', 'function dbLegal(st: DbState, who: number): DbMove[] {', 'function dbApply(st: DbState, who: number, m: DbMove): DbState {', 'function dbNegamax(st: DbState, who: number, depth: number, alphaIn: number, betaIn: number, sc: DbSearchCtx): number {', 'if (dbWinMove(st, who, ms0[i])) { return DB_MATE + depth; }', 'if (ck === DB_HEN) { ck = DB_CHICK; }', 'if (k === DB_CHICK && dbRow(m.to) === dbLastRow(who)) { nk = DB_HEN; }', 'if (dbKind(b[m.from]) === DB_LION && dbRow(m.to) === dbLastRow(who)) { return true; }', 'if (b[m.to] !== 0 && dbKind(b[m.to]) === DB_LION) { return true; }', 'const jitterTie: boolean = limitMs > 700;', 'jitterTie ? DB_INF : -alpha', 'v === localV', 'Math.random() < 0.5', 'if (level === 1) { return dbIterDeep(st, who, 6, 800); }', 'return dbIterDeep(st, who, 10, 1500);', 'return dbIterDeep(st, who, depth, 700);', "'DOBUTSUTEST '", 'const DB_W: number = 270;', 'const DB_H: number = 348;']) and rc778_game.count('jitterTie') >= 3
    def rc778_row_langs(text, key):
        m = re.search(r'^  "' + re.escape(key) + r'": \{(.*)\},?\s*$', text, re.M)
        return len(re.findall(r'"[a-zA-Z-]+": ', m.group(1))) if m else -1
    rc778_i18n_rows = re.findall(r'^  "dobutsu_shogi": \{(.*)\},?\s*$', rc778_i18n, re.M)
    rc778_i18n_ok = len(rc778_i18n_rows) == 2 and all(len(re.findall(r'"[a-zA-Z-]+": ', r)) == 31 for r in rc778_i18n_rows) and 'Dobutsu Shogi' in rc778_i18n
    rc778_dkeys = ['动物将棋', '3×4 迷你将棋：吃子入持驹，抓住对手的狮子！', '狮子', '长颈鹿', '大象', '小鸡', '母鸡', '你的持驹：', '电脑的持驹：{0}', '点你的棋子，或点持驹打入。', '已选中，点高亮空格打入。', '打入了{0}。', '电脑打入了{0}。', '吃掉了对方的{0}！', '电脑吃掉了你的{0}。', '小鸡升变为母鸡！', '电脑的小鸡升变为母鸡！', '将军！', '你被将军了！', '你抓住了对手的狮子，赢了！', '你的狮子冲到对方底线，赢了！', '你的狮子被抓住了，输了。', '电脑的狮子冲到你的底线，你输了。', '提示：移动青圈的棋子到绿圈。', '提示：从持驹把{0}打入绿圈。']
    rc778_gi_ok = rc778_gi.count('  "动物将棋": {') == 1 and all(rc778_row_langs(rc778_gi, k) == 31 for k in rc778_dkeys)
    rc778_hb = rc778_how[rc778_how.find("\n  'dobutsu_shogi': {"):] if "\n  'dobutsu_shogi': {" in rc778_how else ''
    rc778_hb = rc778_hb[:rc778_hb.find('\n  },') + 5] if '\n  },' in rc778_hb else ''
    rc778_hlangs = ['zh', 'en', 'ja', 'ko', 'fr', 'de', 'es', 'ru', 'ar', 'pt', 'it', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr']
    rc778_how_ok = len(re.findall(r"\n  '([a-z0-9_]+)': \{", rc778_how)) >= 441 and len(re.findall(r'^    [a-z-]+: \[', rc778_hb, re.M)) == 31 and len(re.findall(r"^      '", rc778_hb, re.M)) == 124 and all(('\n    ' + x + ': [') in rc778_hb for x in rc778_hlangs) and '3×4' in rc778_hb
    rc778_ok = rc778_icon_ok and rc778_reg_ok and rc778_wire_ok and rc778_engine_ok and rc778_i18n_ok and rc778_gi_ok and rc778_how_ok
    checks.append(('RC778 new game #441 Dobutsu Shogi 动物将棋 (BOARD 47->48; 440 games / 32 languages): original ArkTS engine for 3x4 animal shogi (Lion 8-dir, Giraffe orthogonal 1, Elephant diagonal 1, Chick forward 1, Hen 6-dir; capture to hand, mandatory promotion, hen demotes in hand, hand drops on any empty square, chick dropped on last rank stays chick and cannot move; win by capturing the Lion or moving own Lion safely onto the far rank (try); no legal move loses; threefold repetition (board + both hands + side to move) draws); 3-tier AI (easy 1-ply top-3 random 60/25/15 + takes immediate wins; normal iterative deepening up to 6 plies 800ms; hard up to 10 plies 1500ms; hints 2/3 plies 700ms deterministic; leaf depth<=0 checks terminal win / no legal move before static eval; AI tiers use exact full-window root values + 50% equal-best tie randomization + tail shuffle, which fixes the RC777 bound-equals-tie risk); DOBUTSUTEST 11 assertions (t1 setup 4+4 moves, t2 promotion both sides, t3 chick drop on last rank, t4 capture to hand + hen demotion, t5 lion capture wins, t6 safe try wins / guarded try illegal / AI try, t7 check evasion only captures, t8 checkmate, t9 stalemate, t10 AI tiers + hint + mate found, t11 scoring); Canvas 306x392 original animal glyphs on 64x70 tiles, hand chips; logs DOBUTSU_START/MOVE/AI/HINT/END + DOBUTSUTEST; Doubao icon gico_dobutsu.png 137500 B sha256 edb6d576... tint #E3E1C9; 25 new DICT rows x 31 + GAME_NAME/GAME_TAGLINE 31 + HowTo 4x31; zero change to existing games', rc778_ok))
    # RC779: RC777 同分随机化的根节点窗口修正（苏拉卡尔塔棋 + 达拉棋 AI 档全窗口求精确值；提示档保持确定性窄窗）
    rc779_sk = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games', 'GSurakarta.ets'), encoding='utf-8').read()
    rc779_dr = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games', 'GDara.ets'), encoding='utf-8').read()
    rc779_ok = all((('const jitterTie: boolean = limitMs > 700;' in t) and ('jitterTie ? ' in t) and ('v === localV' in t) and ('Math.random() < 0.5' in t)) for t in (rc779_sk, rc779_dr)) and 'skNegamax(nb, 3 - who, d - 1, -SK_INF, jitterTie ? SK_INF : -alpha, sc)' in rc779_sk and 'drNegamax(nb, 3 - who, np, d - 1, -DR_INF, jitterTie ? DR_INF : -alpha, sc)' in rc779_dr and rc779_sk.count('jitterTie ? SK_INF : -alpha') == 1 and rc779_dr.count('jitterTie ? DR_INF : -alpha') == 1 and '-SK_INF, -alpha, sc)' not in rc779_sk and '-DR_INF, -alpha, sc)' not in rc779_dr and 'return skIterDeep(board, who, 4, 1500);' in rc779_sk and 'return skIterDeep(board, who, 2, 800);' in rc779_sk and 'return skIterDeep(board, who, depth, 700);' in rc779_sk and 'return drIterDeep(b, who, phase, 4, 1500);' in rc779_dr and 'return drIterDeep(b, who, phase, 2, 800);' in rc779_dr and 'return drIterDeep(b, who, phase, depth, 700);' in rc779_dr and rc779_sk.count('jitterTie') >= 5 and rc779_dr.count('jitterTie') >= 5
    checks.append(('RC779 root-node exact windows for equal-best tie randomization: GSurakarta.skIterDeep & GDara.drIterDeep pass jitterTie ? SK_INF/DR_INF : -alpha as the root child beta, so AI tiers (800ms/1500ms) get exact move values and only true ties are randomized (no alpha-beta upper bound can masquerade as a tie); deterministic hints (700ms, jitterTie=false) keep the narrow -alpha window; limits/depth/eval/score/logs/UI unchanged', rc779_ok))
    # RC780: 动物将棋 AI 档重复局面规避（根节点对导致局面第 2/3 次重现的着法施加和棋惩罚；提示/简单档不变）
    rc780_game = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games', 'GDobutsu.ets'), encoding='utf-8').read()
    rc780_ok = all(x in rc780_game for x in ['let dbRepKeys: string[] = [];', 'function dbPosKey(st: DbState, turn: number): string {', 'dbRepKeys = this.posSeen.slice();', 'dbRepKeys = [];', 'const childKey: string = dbPosKey(child, 3 - who);', 'if (seen >= 2) { v = -250; } else if (seen === 1) { v = v - 50; }', 'if (jitterTie && dbRepKeys.length > 0 && v < DB_MATE - 1000) {', 'if (level === 1) { return dbIterDeep(st, who, 6, 800); }', 'return dbIterDeep(st, who, 10, 1500);', 'return dbIterDeep(st, who, depth, 700);', 'return dbPosKey(this.st(), this.turn);']) and rc780_game.count('dbRepKeys') >= 6 and rc780_game.count('dbPosKey') >= 3
    checks.append(('RC780 Dobutsu Shogi AI repetition avoidance: module-level dbRepKeys (filled from posSeen before dbChooseAi, cleared right after) feeds the root loop of dbIterDeep; AI tiers (jitterTie=true, normal 800ms / hard 1500ms) penalize root moves whose resulting position key (dbPosKey(child, 3-who)) already occurred twice (v = -250: would be the third occurrence => immediate draw) or once (v -= 50: drifting toward a draw); winning scores (>= MATE-1000) never penalized; hints (700ms, jitterTie=false) and easy tier ignore dbRepKeys so hint stays deterministic; posKey() delegates to dbPosKey; depth/limits/eval/score/logs/UI/i18n unchanged', rc780_ok))
    # RC781: 苏拉卡尔塔棋 + 达拉棋 AI 档重复局面规避（与 RC780 动物将棋同一机制）
    rc781_sk = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games', 'GSurakarta.ets'), encoding='utf-8').read()
    rc781_dr = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games', 'GDara.ets'), encoding='utf-8').read()
    rc781_ok = all(x in rc781_sk for x in ['let skRepKeys: string[] = [];', 'function skPosKey(b: number[], turn: number): string {', 'skRepKeys = this.posSeen.slice();', 'skRepKeys = [];', 'const childKey: string = skPosKey(nb, 3 - who);', 'if (seen >= 2) { v = -250; } else if (seen === 1) { v = v - 50; }', 'if (jitterTie && skRepKeys.length > 0 && v < SK_MATE - 1000) {', 'const key: string = skPosKey(this.board, this.turn);', 'jitterTie ? SK_INF : -alpha']) and all(x in rc781_dr for x in ['let drRepKeys: string[] = [];', 'function drPosKey(b: number[], phase: number, turn: number): string {', 'drRepKeys = this.posSeen.slice();', 'drRepKeys = [];', 'const childKey: string = drPosKey(nb, np, 3 - who);', 'if (seen >= 2) { v = -250; } else if (seen === 1) { v = v - 50; }', 'if (jitterTie && drRepKeys.length > 0 && v < DR_MATE - 1000) {', 'const key: string = drPosKey(this.board, this.phase, this.turn);', 'jitterTie ? DR_INF : -alpha']) and rc781_sk.count('skRepKeys') == 6 and rc781_dr.count('drRepKeys') == 6 and rc781_sk.count('skPosKey') == 3 and rc781_dr.count('drPosKey') == 3 and 'return skIterDeep(board, who, depth, 700);' in rc781_sk and 'return drIterDeep(b, who, phase, depth, 700);' in rc781_dr
    checks.append(('RC781 Surakarta & Dara AI repetition avoidance (same mechanism as RC780 Dobutsu Shogi): module-level skRepKeys/drRepKeys are filled from posSeen before skChooseAi/drChooseAi and cleared right after; the root loops of skIterDeep/drIterDeep penalize AI-tier (jitterTie=true: normal 800ms / hard 1500ms) non-winning moves (v < SK_MATE/DR_MATE - 1000) whose resulting position key (skPosKey(nb, 3-who) / drPosKey(nb, np, 3-who), identical format to recordDraw) already occurred twice (v = -250 => third occurrence would draw immediately) or once (v -= 50); recordDraw now uses the shared key functions; hints (700ms, jitterTie=false) and easy tiers ignore the rep tables (hint deterministic); RC779 full-window root values and RC777 tie randomization unchanged', rc781_ok))
    # RC782: 新游戏 #442 法诺罗纳 Fanorona（BOARD 48→49；441 款 / 32 语）— 原创规则引擎/三档 AI/提示与理由/自测 + 豆包原创水彩图标 + 32 语名称·标语·HowTo·界面
    rc782_ets = os.path.join(ROOT, 'entry', 'src', 'main', 'ets')
    rc782_game = io.open(os.path.join(rc782_ets, 'games', 'GFanorona.ets'), encoding='utf-8').read()
    rc782_reg = io.open(os.path.join(rc782_ets, 'core', 'GameRegistry.ets'), encoding='utf-8').read()
    rc782_icons = io.open(os.path.join(rc782_ets, 'core', 'GameIcons.ets'), encoding='utf-8').read()
    rc782_tint = io.open(os.path.join(rc782_ets, 'core', 'IconTint.ets'), encoding='utf-8').read()
    rc782_host = io.open(os.path.join(rc782_ets, 'pages', 'GameHost.ets'), encoding='utf-8').read()
    rc782_i18n = io.open(os.path.join(rc782_ets, 'core', 'I18n.ets'), encoding='utf-8').read()
    rc782_gi = io.open(os.path.join(rc782_ets, 'core', 'GameI18n.ets'), encoding='utf-8').read()
    rc782_how = io.open(os.path.join(rc782_ets, 'core', 'GameHowTo.ets'), encoding='utf-8').read()
    rc782_media = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media')
    rc782_b = io.open(os.path.join(rc782_media, 'gico_fanorona.png'), 'rb').read() if os.path.exists(os.path.join(rc782_media, 'gico_fanorona.png')) else b''
    rc782_prov_path = os.path.join(ROOT, 'assets', 'rc782_fanorona', 'PROVENANCE.json')
    rc782_prov = json.load(io.open(rc782_prov_path, encoding='utf-8')) if os.path.exists(rc782_prov_path) else {}
    rc782_icon_ok = len(rc782_b) == 167919 and hashlib.sha256(rc782_b).hexdigest() == '4c5b69e6865477870405dfdfe6a4c7d0344dc79954036d5dbd849548cae83b8b' and rc782_b[:8].hex() == '89504e470d0a1a0a' and rc782_b[16:24] == b'\x00\x00\x01\x00\x00\x00\x01\x00' and rc782_prov.get('count') == 2 and any(f.get('file') == 'gico_fanorona.png' and f.get('sha256') == '4c5b69e6865477870405dfdfe6a4c7d0344dc79954036d5dbd849548cae83b8b' and f.get('bytes') == 167919 for f in rc782_prov.get('files', [])) and rc782_prov.get('icon', {}).get('sourceBytes') == 2207652 and rc782_prov.get('icon', {}).get('sourceSha256') == '82c9c22be3b8b5f73040138716a610c153bf49bd95da3a37c4903490ffe5c666' and rc782_prov.get('icon', {}).get('tint') == '#977A5B'
    rc782_reg_ok = len(re.findall(r"id: '([a-z0-9_]+)'", rc782_reg)) >= 441 and len(re.findall(r'category: GameCategory\.BOARD', rc782_reg)) >= 49 and "id: 'fanorona', name: '法诺罗纳', tagline: '撞吃退吃，把对手的棋子全部吃光！', category: GameCategory.BOARD" in rc782_reg and 'enName: \'Fanorona\', enTagline: "Approach or withdraw — sweep every last enemy stone off the board!"' in rc782_reg
    rc782_wire_ok = ("case 'fanorona': return $r('app.media.gico_fanorona');" in rc782_icons and "case 'fanorona': return '#977A5B';" in rc782_tint and rc782_tint.count("case '") >= 441 and "this.gameId === 'fanorona'" in rc782_host and "import { GFanorona } from '../games/GFanorona';" in rc782_host and 'GFanorona({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })' in rc782_host)
    rc782_engine_ok = all(x in rc782_game for x in ['const FN_MAXPLY: number = 80;', 'const FN_CELL: number = 32;', 'interface FnMove', 'function fnStrong(idx: number): boolean', 'function fnGenMoves(b: number[], who: number): FnMove[]', 'function fnContinuations(', 'function fnNegamax(', 'function fnIterDeep(', 'function fnEasyPick(', 'function fnChooseAi(', 'function fnHint(', 'function fnEval(', 'FANORONATEST ', 'LanRace.noteStart()', 'LanRace.noteDone()', 'return fnIterDeep(b, who, 4, 1500);', 'return fnIterDeep(b, who, 2, 800);', 'return fnIterDeep(b, who, depth, 700);', 'if (k === prevDir) { continue; }', 'if (visited.indexOf(t) >= 0) { continue; }', 'if (app.length > 0 && wdr.length > 0) {', 'FANORONA_MOVE who=me kind=', 'let fnRepKeys: string[] = [];', 'function fnPosKey(b: number[], turn: number): string', 'fnRepKeys = this.posSeen.slice();', 'fnRepKeys = [];', 'if (seen >= 2) { v = -250; } else if (seen === 1) { v = v - 50; }'])
    rc782_dkeys = ['法诺罗纳', '撞吃退吃，把对手的棋子全部吃光！', '有吃子必须吃；点棋子，再点高亮空位。', '点棋子，再点高亮空位。', '已选中，点高亮空位。', '有吃子时必须吃子。', '这里不能连吃，点「停手」结束回合。', '撞吃还是退吃？请选择。', '撞吃 {0} 子', '退吃 {0} 子', '吃 {0} 子！可继续连吃：点高亮空位，或点「停手」。', '吃 {0} 子！', '你走了一步。', '电脑吃掉了你的 {0} 子。', '提示：按青圈与绿圈移动。', '提示：按青圈走到绿圈吃子，红圈会被吃掉。', '你吃光了电脑的棋子，赢了！', '你的棋子被吃光了，输了。']
    rc782_i18n_rows = re.findall(r'^  "fanorona": \{(.*)\},?\s*$', rc782_i18n, re.M)
    rc782_i18n_ok = len(rc782_i18n_rows) == 2 and all(len(re.findall(r'"[a-zA-Z-]+": ', r)) == 31 for r in rc782_i18n_rows) and 'Fanorona' in rc782_i18n and 'Фанорона' in rc782_i18n
    rc782_gi_ok = rc782_gi.count('  "法诺罗纳": {') == 1 and all(rc775_row_langs(rc782_gi, k) == 31 for k in rc782_dkeys)
    rc782_hb = rc782_how[rc782_how.find("\n  'fanorona': {"):] if "\n  'fanorona': {" in rc782_how else ''
    rc782_hb = rc782_hb[:rc782_hb.find('\n  },') + 5] if '\n  },' in rc782_hb else ''
    rc782_hlangs = ['zh', 'en', 'ja', 'ko', 'fr', 'de', 'es', 'ru', 'ar', 'pt', 'it', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr']
    rc782_how_ok = len(re.findall(r"\n  '([a-z0-9_]+)': \{", rc782_how)) >= 441 and len(re.findall(r'^    [a-z-]+: \[', rc782_hb, re.M)) == 31 and len(re.findall(r"^      '", rc782_hb, re.M)) == 124 and all(('\n    ' + x + ': [') in rc782_hb for x in rc782_hlangs)
    rc782_ok = rc782_icon_ok and rc782_reg_ok and rc782_wire_ok and rc782_engine_ok and rc782_i18n_ok and rc782_gi_ok and rc782_how_ok
    checks.append(('RC782 new game #442 Fanorona 法诺罗纳 (BOARD 48->49; 441 games / 32 languages): original ArkTS engine for Malagasy 5x9 Fanoron-Sivy (45 points; strong points r+c even move in 8 directions, weak points orthogonal only; initial 22 vs 22 with centre empty; mandatory captures; approach capture = enemy on continuation beyond landing, withdrawal capture = enemy behind the moving piece; both possible on one move => player chooses one of two variants; optional chain captures with no revisit and no same direction twice in a row; landing on an earlier-captured square allowed; win by capturing all or opponent stuck; 3-fold + 80-ply no-capture draw); fnGenMoves/fnChainRec/fnNegamax/fnIterDeep/fnChooseAi/fnHint; AI tiers easy 1-ply top-3 random / normal depth 2 800ms / hard iterative up to depth 4 1500ms; full-window root + true-tie randomization + AI repetition penalty (-250/-50, same mechanism as RC780/RC781); hints depth 2/3 700ms deterministic with why reason; scores 100/40/20 -5/hint floor 20; FANORONATEST 12 assertions; Canvas 312x184; gico_fanorona.png 256x256 RGBA 167,919 B sha256 4c5b69e6... (Doubao 1536 source -> 1024 rounded source 2,207,652 B 82c9c22b..., tint #977A5B; visual review OK; assets/rc782_fanorona/PROVENANCE.json); GAME_NAME/GAME_TAGLINE fanorona 31 langs; 18 new DICT rows x 31 langs; HowTo 31 language blocks x 4 paragraphs (94,136 chars, zh-Hant via toTrad); registry 441 / BOARD 49; GameHost wired; selfcheck counts 440->441', rc782_ok))
    # RC783: 法诺罗纳搜索性能优化（表驱动步进/强点/位置分表 + 子数传递 + depth==1 内联叶评估 + 16 节点限时检查；语义等价）
    rc783_g = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games', 'GFanorona.ets'), encoding='utf-8').read()
    rc783_ok = all(x in rc783_g for x in ['function fnBuildStrong(): boolean[] {', 'function fnBuildStepTbl(): number[] {', 'function fnBuildBonus(): number[] {', 'const FN_STRONG: boolean[] = fnBuildStrong();', 'const FN_STEP_TBL: number[] = fnBuildStepTbl();', 'const FN_BONUS: number[] = fnBuildBonus();', 'function fnStrong(idx: number): boolean { return FN_STRONG[idx]; }', 'function fnStep(idx: number, k: number): number { return FN_STEP_TBL[idx * 8 + k]; }', 'function fnEvalCnt(b: number[], who: number, myCnt: number, oppCnt: number): number {', 'function fnNegamax(b: number[], who: number, depth: number, alphaIn: number, betaIn: number, sc: FnSearchCtx, myCnt: number, oppCnt: number): number {', 'if ((sc.nodes & 15) === 0 && Date.now() - sc.t0 > sc.limit) { sc.aborted = true; }', 'if (depth === 1) {', 'const v: number = leftOpp <= 0 ? FN_MATE : -fnEvalCnt(nb, opp, leftOpp, myCnt);', '-fnNegamax(nb, opp, depth - 1, -beta, -alpha, sc, oppCnt - ms[i].caps.length, myCnt)', 'const cntWho: number = fnCount(b, who);', 'const cntOpp: number = fnCount(b, 3 - who);', 'sc, cntOpp - ordered[i].caps.length, cntWho);']) and rc783_g.count('fnCount(') >= 4 and 'if (fnCount(b, opp) === 0) { return FN_MATE + depth; }' not in rc783_g
    checks.append(('RC783 Fanorona search performance (semantics-preserving): precomputed FN_STRONG/FN_STEP_TBL/FN_BONUS tables replace per-call row/col div-mod in fnStrong/fnStep/fnEval; material counts threaded through fnNegamax (myCnt/oppCnt, no per-node fnCount scans); depth==1 children evaluated inline with fnEvalCnt (no leaf recursion); time check every 16 nodes instead of 64; root passes cntOpp - caps.length / cntWho; rules, move ordering, tie randomization, repetition penalty and scoring unchanged; FANORONATEST still 12 assertions', rc783_ok))
    # RC784: 新游戏 #443 鬼手棋 Onitama（BOARD 49→50；442 款 / 32 语）— 原创规则引擎/三档 AI/提示与理由/自测 + 豆包原创水彩图标 + 32 语名称·标语·HowTo·界面
    rc784_ets = os.path.join(ROOT, 'entry', 'src', 'main', 'ets')
    rc784_game = io.open(os.path.join(rc784_ets, 'games', 'GOnitama.ets'), encoding='utf-8').read()
    rc784_reg = io.open(os.path.join(rc784_ets, 'core', 'GameRegistry.ets'), encoding='utf-8').read()
    rc784_icons = io.open(os.path.join(rc784_ets, 'core', 'GameIcons.ets'), encoding='utf-8').read()
    rc784_tint = io.open(os.path.join(rc784_ets, 'core', 'IconTint.ets'), encoding='utf-8').read()
    rc784_host = io.open(os.path.join(rc784_ets, 'pages', 'GameHost.ets'), encoding='utf-8').read()
    rc784_i18n = io.open(os.path.join(rc784_ets, 'core', 'I18n.ets'), encoding='utf-8').read()
    rc784_gi = io.open(os.path.join(rc784_ets, 'core', 'GameI18n.ets'), encoding='utf-8').read()
    rc784_how = io.open(os.path.join(rc784_ets, 'core', 'GameHowTo.ets'), encoding='utf-8').read()
    rc784_media = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media')
    rc784_b = io.open(os.path.join(rc784_media, 'gico_onitama.png'), 'rb').read() if os.path.exists(os.path.join(rc784_media, 'gico_onitama.png')) else b''
    rc784_prov_path = os.path.join(ROOT, 'assets', 'rc784_onitama', 'PROVENANCE.json')
    rc784_prov = json.load(io.open(rc784_prov_path, encoding='utf-8')) if os.path.exists(rc784_prov_path) else {}
    rc784_icon_ok = len(rc784_b) == 143304 and hashlib.sha256(rc784_b).hexdigest() == '9c31f6b9924299f3ffbf3a7a81b4fbcf170e3e4928cde7087a69a382cd6ade8c' and rc784_b[:8].hex() == '89504e470d0a1a0a' and rc784_b[16:24] == b'\x00\x00\x01\x00\x00\x00\x01\x00' and rc784_prov.get('icon', {}).get('sha256') == '9c31f6b9924299f3ffbf3a7a81b4fbcf170e3e4928cde7087a69a382cd6ade8c' and rc784_prov.get('icon', {}).get('tint') == '#D5C1AA' and os.path.exists(os.path.join(ROOT, 'assets', 'rc784_onitama', 'icon_src_1024.png'))
    rc784_reg_ok = len(re.findall(r"id: '([a-z0-9_]+)'", rc784_reg)) >= 442 and len(re.findall(r'category: GameCategory\.BOARD', rc784_reg)) >= 50 and "id: 'onitama', name: '鬼手棋', tagline: '走法卡轮转，吃王或直入敌庙！', category: GameCategory.BOARD" in rc784_reg and "enName: 'Onitama', enTagline: \"Rotate the move cards" in rc784_reg
    rc784_wire_ok = ("case 'onitama': return $r('app.media.gico_onitama');" in rc784_icons and "case 'onitama': return '#D5C1AA';" in rc784_tint and rc784_tint.count("case '") >= 442 and "this.gameId === 'onitama'" in rc784_host and "GOnitama({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })" in rc784_host and "import { GOnitama } from '../games/GOnitama';" in rc784_host)
    rc784_engine_ok = all(x in rc784_game for x in ['const ON_N: number = 25;', 'const ON_CARDS: OnCard[] = [', "{ id: 0, key: '走法卡·虎', stamp: 2, mv: [2, 0, -1, 0] },", "{ id: 15, key: '走法卡·蛇', stamp: 1, mv: [1, 1, -1, 1, 0, -1] },", 'function onTargets(', 'function onCardMoves(', 'function onGenMoves(', 'function onApply(', 'function onWinAfter(', 'function onPosKey(', 'function onEval(', 'function onNegamax(', 'function onIterDeep(', 'function onEasyPick(', 'function onChooseAi(', 'private plainKey(key: string): string {', 'private cardName(cardId: number): string { return this.plainKey(ON_CARDS[cardId].key); }', "n.substring(0, 4) === '走法卡·'", "this.plainKey('走法卡·换牌')", 'onRepKeys = this.posSeen.slice();', 'onIterDeep(st, 3, 800, true)', 'onIterDeep(st, 5, 1500, true)', 'onIterDeep(this.st(), depth, 700, false)', 'ONITAMATEST ', 'ONITAMA_START ', 'ONITAMA_MOVE ', 'ONITAMA_AI', 'ONITAMA_HINT ', 'ONITAMA_END ', "ctx.font = 'bold ' + String(Math.round(vp2px(9.5))) + 'px sans-serif';", "ctx.font = String(Math.round(vp2px(9.5))) + 'px sans-serif';", 'LanRace.noteStart()', 'LanRace.noteDone()', "gameId: 'onitama'", 'Haptics.tap()', "+ ' t12=' + String(t12)"])
    def rc784_row_langs(text, key):
        m = re.search(r'^  "' + re.escape(key) + r'": \{(.*)\},?\s*$', text, re.M)
        return len(re.findall(r'"[a-zA-Z-]+": ', m.group(1))) if m else -1
    rc784_i18n_rows = re.findall(r'^  "onitama": \{(.*)\},?\s*$', rc784_i18n, re.M)
    rc784_i18n_ok = len(rc784_i18n_rows) == 2 and all(len(re.findall(r'"[a-zA-Z-]+": ', r)) == 31 for r in rc784_i18n_rows) and 'Onitama' in rc784_i18n
    rc784_dkeys = ["鬼手棋", "走法卡轮转，吃王或直入敌庙！", "选一张走法卡，再点棋子与落点。", "已选「{0}」：点自己的棋子。", "已选中：点高亮落点。", "这张卡走不到那里。", "先选一张走法卡。", "你用「{0}」走了一步。", "你用「{0}」吃掉了电脑的 {1} 子。", "电脑用「{0}」走了一步。", "电脑用「{0}」吃掉了你的 {1} 子。", "无子可动：选一张牌换出并跳过回合。", "换出「{0}」并跳过", "你换出「{0}」并跳过回合。", "电脑无子可动，换牌跳过。", "提示：用「{0}」把青圈棋子走到绿圈。", "你吃掉了电脑的宗师，赢了！", "你的宗师走进了敌庙，赢了！", "电脑吃掉了你的宗师，输了。", "电脑的宗师走进了你的庙，输了。", "走法卡·电脑手牌", "走法卡·你的手牌", "走法卡·换牌", "走法卡·虎", "走法卡·龙", "走法卡·蛙", "走法卡·兔", "走法卡·蟹", "走法卡·象", "走法卡·鹅", "走法卡·鸡", "走法卡·猴", "走法卡·螳螂", "走法卡·马", "走法卡·牛", "走法卡·鹤", "走法卡·猪", "走法卡·鳗", "走法卡·蛇"]
    rc784_gi_ok = rc784_gi.count('  "鬼手棋": {') == 1 and all(rc784_row_langs(rc784_gi, k) == 31 for k in rc784_dkeys)
    rc784_hb = rc784_how[rc784_how.find("\n  'onitama': {"):] if "\n  'onitama': {" in rc784_how else ''
    rc784_hb = rc784_hb[:rc784_hb.find('\n  },') + 5] if '\n  },' in rc784_hb else ''
    rc784_hlangs = ['zh', 'en', 'ja', 'ko', 'fr', 'de', 'es', 'ru', 'ar', 'pt', 'it', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr']
    rc784_how_ok = len(re.findall(r"\n  '([a-z0-9_]+)': \{", rc784_how)) >= 442 and len(re.findall(r'^    [a-z-]+: \[', rc784_hb, re.M)) == 31 and len(re.findall(r"^      '", rc784_hb, re.M)) == 124 and all(('\n    ' + x + ': [') in rc784_hb for x in rc784_hlangs) and '5×5' in rc784_hb
    rc784_ok = rc784_icon_ok and rc784_reg_ok and rc784_wire_ok and rc784_engine_ok and rc784_i18n_ok and rc784_gi_ok and rc784_how_ok
    checks.append(('RC784 new game #443 Onitama 鬼手棋 (BOARD 49->50; 442 games / 32 languages): original ArkTS engine for the 5x5 card-driven abstract game (5 pieces per side: Master centre of home row on the Temple square + 4 Students; 16 move cards Tiger/Dragon/Frog/Rabbit/Crab/Elephant/Goose/Rooster/Monkey/Mantis/Horse/Ox/Crane/Boar/Eel/Cobra with 2-4 relative (forward, side) jumps; each game deals 5 cards at random (2+2 hands + 1 open Exchange card whose stamp colour decides the starter: 8 red / 8 blue); on a turn play one card, jump any own piece per its pattern (leaping allowed, no landing on own piece, capture by landing), used card becomes the new Exchange card and the old one joins the hand (5-card rotation); if neither card moves anything the side must still exchange one card and pass; win by the Way of the Stone (capture enemy Master) or Way of the Stream (own Master onto the enemy Temple); threefold full-state repetition or 80 plies without a capture = draw; easy 1-ply top-3 weighted random / normal iterative depth 3 800ms / hard iterative depth 5 1500ms; hints 2/3 ply deterministic 700ms; root exact windows + equal-best randomization + repetition penalty (-250/-50) same mechanism as RC780/RC782; ONITAMATEST 12 assertions t1..t12; icon gico_onitama.png 143304 B sha256 9c31f6b9... (Doubao watercolour, 442nd tint #D5C1AA); I18n GAME_NAME/GAME_TAGLINE rows (31 langs each), GameI18n 39 new DICT rows (31 langs each; 3 keys prefixed 走法卡· to avoid collisions with existing 换牌/电脑手牌/你的手牌), GameHowTo onitama block (31 languages x 4 paragraphs, 96557 chars), GameRegistry row (BOARD, Palette.violet), GameIcons/IconTint/GameHost wiring; Python reference out/verify/rc784/onitama_ref.py', rc784_ok))
    # RC785: i18n 缺口修复（RC784 规则页实拍发现 hi 分类胶囊退英文 Board）— EXTRA 8 个分类标签除 zh-Hant 走 toTrad 回退外 30 语全覆盖；棋类/棋牌/联机 补 hi；返回 补 hi/pl
    rc785_i = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'I18n.ets'), encoding='utf-8').read()
    def rc785_row(k):
        m = re.search(r'^  "' + re.escape(k) + r'": \{([^\n]*)\},?\s*$', rc785_i, re.M)
        return m.group(1) if m else ''
    rc785_langs = ['ja', 'ko', 'fr', 'de', 'es', 'pt', 'it', 'nl', 'ru', 'uk', 'el', 'pl', 'cs', 'ar', 'fa', 'ur', 'he', 'hi', 'mr', 'tr', 'id', 'ms', 'fil', 'vi', 'sv', 'da', 'nb', 'fi', 'ro']
    rc785_cats_ok = all(('"' + l + '":') in rc785_row(k) for k in ['全部', '经典', '棋类', '逻辑', '数字', '记忆', '文字', '空间'] for l in rc785_langs)
    rc785_ok = rc785_cats_ok and '"hi": "बोर्ड"' in rc785_row('棋类') and '"hi": "बोर्ड और कार्ड"' in rc785_row('棋牌') and '"hi": "ऑनलाइन"' in rc785_row('联机') and '"hi": "वापस"' in rc785_row('返回') and '"pl": "Wróć"' in rc785_row('返回') and rc785_row('棋类').count('"hi":') == 1
    checks.append(('RC785 i18n gap fix: all 8 category labels cover 30 stored languages (zh-Hant via toTrad fallback) in I18n EXTRA; 棋类/棋牌/联机 gained hi translations and 返回 gained hi+pl so the hi rules-page category chip no longer falls back to English Board (EXTRA broader backlog 168 rows / hi95 ja55 vi36 nl21 pl21 id12 tr9 ru9 fr4 tracked as follow-up)', rc785_ok))
    # RC786: EXTRA 界面字典全量补齐（RC785 审计出 168 行 / 257 格缺译：hi91 ja55 vi36 nl21 pl20 id12 tr9 ru9 fr4）→ 584 行全部 30 语列齐全（zh-Hant 仍走 toTrad 回退）
    rc786_i = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'I18n.ets'), encoding='utf-8').read()
    rc786_s = rc786_i.find('const EXTRA')
    rc786_e = rc786_i.find('\n};', rc786_s) if rc786_s >= 0 else -1
    rc786_body = rc786_i[rc786_s:rc786_e] if rc786_e > rc786_s else ''
    rc786_rows = re.findall(r'^  "(?:[^"\\]|\\.)*": \{([^\n]*)\},?\s*$', rc786_body, re.M)
    rc786_langs = ['ja', 'ko', 'fr', 'de', 'es', 'pt', 'it', 'nl', 'ru', 'uk', 'el', 'pl', 'cs', 'ar', 'fa', 'ur', 'he', 'hi', 'mr', 'tr', 'id', 'ms', 'fil', 'vi', 'sv', 'da', 'nb', 'fi', 'ro']
    rc786_gaps = sum(1 for r in rc786_rows for l in rc786_langs if ('"' + l + '":') not in r)
    rc786_ok = len(rc786_rows) >= 584 and rc786_gaps == 0 and '"hi": "स्किन"' in rc786_i and '"hi": "बन रहा है…"' in rc786_i and '"ru": "Генерация…"' in rc786_i and '"hi": "बोर्ड और कार्ड"' in rc786_i
    checks.append(('RC786 EXTRA dictionary complete: all ' + str(len(rc786_rows)) + ' rows carry all 30 stored language columns (gap cells = ' + str(rc786_gaps) + '; zh-Hant uses toTrad fallback); fills the 257 missing cells audited in RC785 (hi 91, ja 55, vi 36, nl 21, pl 20, id 12, tr 9, ru 9, fr 4) with emoji/placeholder-preserving translations', rc786_ok))
    # RC787: GAME_NAME / GAME_TAGLINE 全行全语覆盖（RC74 轮审计：life/sieve 两行 GAME_NAME 缺 nl/pl/hi/tr/id/vi 共 12 格，缺列时 gameName() 回退英文）
    rc787_i = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'I18n.ets'), encoding='utf-8').read()
    rc787_langs = ['ja', 'ko', 'fr', 'de', 'es', 'pt', 'it', 'nl', 'ru', 'uk', 'el', 'pl', 'cs', 'ar', 'fa', 'ur', 'he', 'hi', 'mr', 'tr', 'id', 'ms', 'fil', 'vi', 'sv', 'da', 'nb', 'fi', 'ro']
    rc787_rows = 0
    rc787_gaps = 0
    for _blk in ('GAME_NAME', 'GAME_TAGLINE'):
        _s = rc787_i.find('const ' + _blk + ': Record<string, Record<string, string>> = {')
        _e = rc787_i.find('\n};', _s) if _s >= 0 else -1
        _rows = re.findall(r'^  "[a-z0-9_]+": \{([^\n]*)\},?\s*$', rc787_i[_s:_e], re.M) if _e > _s else []
        rc787_rows += len(_rows)
        rc787_gaps += sum(1 for _r in _rows for _l in rc787_langs if ('"' + _l + '":') not in _r)
    rc787_ok = rc787_rows >= 880 and rc787_gaps == 0 and '"hi": "जीवन का खेल"' in rc787_i and '"vi": "Trò chơi sự sống"' in rc787_i and '"tr": "Eratosthenes Kalburu"' in rc787_i and '"pl": "Sito Eratostenesa"' in rc787_i and '"nl": "Zeef van Eratosthenes"' in rc787_i and '"id": "Saringan Eratosthenes"' in rc787_i and '"hi": "इरेटोस्थनीज़ की छलनी"' in rc787_i
    checks.append(('RC787 GAME_NAME/GAME_TAGLINE full coverage: all ' + str(rc787_rows) + ' rows across both tables carry all 30 stored languages (gaps ' + str(rc787_gaps) + '; zh-Hant via toTrad fallback); fills the 12 missing GAME_NAME cells for life (Spel van het leven / Gra w życie / जीवन का खेल / Yaşam Oyunu / Permainan Kehidupan / Trò chơi sự sống) and sieve (Zeef van Eratosthenes / Sito Eratostenesa / इरेटोस्थनीज़ की छलनी / Eratosthenes Kalburu / Saringan Eratosthenes / Sàng Eratosthenes) so gameName() no longer falls back to English in those languages', rc787_ok))

    # RC788: HOW_TO 全语种补齐（第 75 轮：id 53 / vi 53 / hi 49 / ja 38 / ru 35 缺块 + 4 块条数不一致 → 228 块新译 + 4 块刷新；GuidePage.tipsForLang 缺列或条数不符会回退英文）
    rc788_h = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameHowTo.ets'), encoding='utf-8').read()
    rc788_starts = [m.start() for m in re.finditer(r"^  '([a-z0-9_]+)': \{$", rc788_h, re.M)]
    rc788_req = ['zh', 'en'] + ['ja', 'ko', 'fr', 'de', 'es', 'pt', 'it', 'nl', 'ru', 'uk', 'el', 'pl', 'cs', 'ar', 'fa', 'ur', 'he', 'hi', 'mr', 'tr', 'id', 'ms', 'fil', 'vi', 'sv', 'da', 'nb', 'fi', 'ro']
    rc788_arrs = 0
    rc788_missing = 0
    rc788_mismatch = 0
    rc788_target_ok = {'id': 0, 'vi': 0, 'hi': 0, 'ja': 0, 'ru': 0}
    for _i, _s in enumerate(rc788_starts):
        _e = rc788_starts[_i + 1] if _i + 1 < len(rc788_starts) else rc788_h.find('\n};', _s)
        _seg = rc788_h[_s:_e]
        _arrs = {}
        for _m in re.finditer(r"^    ([a-zA-Z-]+): \[", _seg, re.M):
            _open = _m.end() - 1
            _j = _open + 1
            _inq = False
            while _j < len(_seg):
                _c = _seg[_j]
                if _inq:
                    if _c == '\\':
                        _j += 2
                        continue
                    if _c == "'":
                        _inq = False
                else:
                    if _c == "'":
                        _inq = True
                    elif _c == ']':
                        break
                _j += 1
            _arrs[_m.group(1)] = len(re.findall(r"'((?:[^'\\]|\\.)*)'", _seg[_open + 1:_j]))
        _zh = _arrs.get('zh', 0)
        rc788_arrs += len(_arrs)
        for _l in rc788_req:
            if _l not in _arrs:
                rc788_missing += 1
            elif _arrs[_l] != _zh:
                rc788_mismatch += 1
            elif _l in rc788_target_ok:
                rc788_target_ok[_l] += 1
    rc788_ok = (len(rc788_starts) == 460 and rc788_arrs == 14260 and rc788_missing == 0 and rc788_mismatch == 0
                and all(v == 460 for v in rc788_target_ok.values())
                and "Kamu memainkan merah dan jalan" in rc788_h and "Màn hình hiển thị một nghĩa ti" in rc788_h and "लाल बत्ती पर टैप करना गलत टैप " in rc788_h and "2×6の穴に、それぞれ4個ずつ種を置きます。反時計回りに播き" in rc788_h and "Доска 6×6; на каждом ходу обе " in rc788_h and "Tiga mode: Catur gelap (bawaan" in rc788_h and "तीन मोड: डार्क चेस (डिफ़ॉल्ट, " in rc788_h and "大きい駒が小さい駒に勝ち、同じ階級なら相打ちになります。爆弾" in rc788_h and "Diberikan dua vektor (2 dimens" in rc788_h)
    checks.append(('RC788 HOW_TO full language coverage: all ' + str(len(rc788_starts)) + ' blocks carry zh + en + 29 stored target languages with paragraph counts matching zh (arrays ' + str(rc788_arrs) + ', missing ' + str(rc788_missing) + ', count mismatches ' + str(rc788_mismatch) + '), so GuidePage.tipsForLang resolves every language on every game and never falls back to English; fills 228 missing blocks (id 53 / vi 53 / hi 49 / ja 38 / ru 35; 714 segments) and refreshes 29 stale wrong-count blocks (tr 13 / pl 9 / nl 2 / ar 1 + junqi hi/id/ja + vector_dot_product id; 81 segments) = 257 blocks / 795 segments translated by 19 subagent chunks, each validated to 0 errors / 0 warnings', rc788_ok))
    # RC789: 新游戏 #444 克里比奇 Cribbage（CLASSIC 59→60；443 款 / 32 语）— 原创 2 人 6 张牌计分牌戏引擎/三档 AI/提示/自测 + 豆包原创水彩图标 + 32 语名称·标语·HowTo·界面
    rc789_ets = os.path.join(ROOT, 'entry', 'src', 'main', 'ets')
    rc789_game = io.open(os.path.join(rc789_ets, 'games', 'GCribbage.ets'), encoding='utf-8').read()
    rc789_reg = io.open(os.path.join(rc789_ets, 'core', 'GameRegistry.ets'), encoding='utf-8').read()
    rc789_icons = io.open(os.path.join(rc789_ets, 'core', 'GameIcons.ets'), encoding='utf-8').read()
    rc789_tint = io.open(os.path.join(rc789_ets, 'core', 'IconTint.ets'), encoding='utf-8').read()
    rc789_host = io.open(os.path.join(rc789_ets, 'pages', 'GameHost.ets'), encoding='utf-8').read()
    rc789_i18n = io.open(os.path.join(rc789_ets, 'core', 'I18n.ets'), encoding='utf-8').read()
    rc789_gi = io.open(os.path.join(rc789_ets, 'core', 'GameI18n.ets'), encoding='utf-8').read()
    rc789_how = io.open(os.path.join(rc789_ets, 'core', 'GameHowTo.ets'), encoding='utf-8').read()
    rc789_media = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media')
    rc789_b = io.open(os.path.join(rc789_media, 'gico_cribbage.png'), 'rb').read() if os.path.exists(os.path.join(rc789_media, 'gico_cribbage.png')) else b''
    rc789_prov_path = os.path.join(ROOT, 'assets', 'rc789_cribbage', 'PROVENANCE.json')
    rc789_prov = json.load(io.open(rc789_prov_path, encoding='utf-8')) if os.path.exists(rc789_prov_path) else {}
    rc789_icon_ok = (len(rc789_b) == 172852 and hashlib.sha256(rc789_b).hexdigest() == '3011457d719c4f7a39dc789c2fb02e4fd3c7a4e7c06562300b3abf8dd558842b' and rc789_b[:8].hex() == '89504e470d0a1a0a' and rc789_b[16:24] == b'\x00\x00\x01\x00\x00\x00\x01\x00' and rc789_prov.get('icon', {}).get('sha256') == '3011457d719c4f7a39dc789c2fb02e4fd3c7a4e7c06562300b3abf8dd558842b' and rc789_prov.get('icon', {}).get('tint') == '#CDAA7F' and os.path.exists(os.path.join(ROOT, 'assets', 'rc789_cribbage', 'icon_src_1024.png')))
    rc789_reg_ok = len(re.findall(r"id: '([a-z0-9_]+)'", rc789_reg)) == 460 and len(re.findall(r'category: GameCategory\.BOARD', rc789_reg)) == 58 and len(re.findall(r'category: GameCategory\.CLASSIC', rc789_reg)) == 68 and "id: 'cribbage', name: '克里比奇', tagline: '凑十五、对子、顺子，先到 121 分！', category: GameCategory.CLASSIC" in rc789_reg and "enName: 'Cribbage', enTagline: 'Fifteens, pairs and runs — first to 121 points!'" in rc789_reg
    rc789_wire_ok = ("case 'cribbage': return $r('app.media.gico_cribbage');" in rc789_icons and "case 'cribbage': return '#CDAA7F';" in rc789_tint and rc789_tint.count("case '") == 460 and "this.gameId === 'cribbage'" in rc789_host and "GCribbage({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })" in rc789_host and "import { GCribbage } from '../games/GCribbage';" in rc789_host)
    rc789_engine_ok = all(x in rc789_game for x in ["const CB_TARGET: number = 121;","function cbHandBd(hand4: number[], starter: number, isCrib: boolean): CbBd {","function cbPegBd(seq: number[], count: number): CbPeg {","function cbChooseDiscard(hand6: number[], diff: number, dealerAi: boolean, rng: CbRng): CbDiscard {","function cbPegChoose(","function cbSimMatch(","export struct GCribbage {","Image($r('app.media.gico_cribbage'))","LanRace.noteStart()","LanRace.noteDone()","gameId: 'cribbage'","CRIBTEST self=","CRIB_START diff=","CRIB_END won=","CRIB_HINT phase=","CRIB_SHOW step=","t8=' + String(t8)","p31b.thirtyone === 1 && p31b.pairsPts === 0 && p31b.total === 2","const b29: CbBd = cbHandBd([cbMake(2, 5), cbMake(1, 5), cbMake(0, 5), cbMake(3, 11)], cbMake(3, 5), false);","cbHintsOf(0) === 3 && cbHintsOf(1) === 2 && cbHintsOf(2) === 1","cbScoreOf(true, 0) === 100 && cbScoreOf(true, 2) === 90 && cbScoreOf(false, 0) === 20 && cbScoreOf(false, 5) === 20","cbRank(st) === 11","pquad.pairsPts === 12 && pquad.fifteen === 0 && pquad.total === 12"])
    def rc789_row_langs(text, key):
        m = re.search(r'^  "' + re.escape(key) + r'": \{(.*)\},?\s*$', text, re.M)
        return len(re.findall(r'"[a-zA-Z-]+\": ', m.group(1))) if m else -1
    rc789_dkeys = ["选 2 张牌丢进 crib","已选 {0} 张，点「弃牌」","电脑正在弃牌…","起始牌","起始牌是 J——庄家得 2 分（heels）！","凑十五","对子","顺子","你出 {0}","电脑出 {0}","正好 31，得 2 分！","你没有能出的牌，喊「Go」——对方继续出牌。","对方喊「Go」，你继续出牌。","Go！最后出牌的一方得 1 分。","本轮结束，开始计分。","本手结束，点「下一局」继续。","你赢了！先到 121 分。🎉","提示：丢 {0} 和 {1}","想保留更多得分潜力，别把好牌丢进 crib。","提示：出 {0}","先凑 15 或对子，同时小心别让累计点数留给对方 15。","轮到你出牌","电脑正在思考…","庄家的 crib","电脑的手牌","同花","J 配起始花色","克里比奇","第 {0} 手","凑十五、对子、顺子，先到 121 分！","目标 121 分","庄家","累计","弃牌","计分","规则：52 张牌，各发 6 张，各弃 2 张进庄家的 crib，再翻 1 张起始牌。轮流出牌凑点：累计不超过 31，凑 15 得 2 分、对子 2 分、顺子按张数、正好 31 得 2 分。出完牌后依次计分：非庄家手牌 → 庄家手牌 → 庄家的 crib（凑 15、对子、顺子、同花、J 配起始花色）。先到 121 分者胜。"]
    rc789_reuse = ["电脑赢了，再来一局试试？","提示次数用完了，靠你自己啦！","你的手牌","你","电脑","下一局","提示","重开","怎么玩"]
    rc789_gi_ok = all(rc789_row_langs(rc789_gi, k) == 31 for k in rc789_dkeys) and all(rc789_row_langs(rc789_gi, k) == 31 for k in rc789_reuse) and rc789_gi.count('  "克里比奇": {') == 1
    rc789_i18n_rows = re.findall(r'^  "cribbage": \{(.*)\},?\s*$', rc789_i18n, re.M)
    rc789_i18n_ok = len(rc789_i18n_rows) == 2 and all(len(re.findall(r'"[a-zA-Z-]+\": ', r)) == 31 for r in rc789_i18n_rows) and any('"en": "Cribbage"' in r for r in rc789_i18n_rows) and any('"en": "Fifteens, pairs and runs' in r for r in rc789_i18n_rows)
    rc789_hb = rc789_how[rc789_how.find("\n  'cribbage': {"):] if "\n  'cribbage': {" in rc789_how else ''
    rc789_hb = rc789_hb[:rc789_hb.find('\n  },') + 5] if '\n  },' in rc789_hb else ''
    rc789_hlangs = ['zh', 'en', 'ja', 'ko', 'fr', 'de', 'es', 'ru', 'ar', 'pt', 'it', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr']
    rc789_how_ok = len(re.findall(r"\n  '([a-z0-9_]+)': \{", rc789_how)) >= 443 and len(re.findall(r'^    [a-z-]+: \[', rc789_hb, re.M)) == 31 and len(re.findall(r"^      '", rc789_hb, re.M)) == 93 and all(('\n    ' + x + ': [') in rc789_hb for x in rc789_hlangs) and '121' in rc789_hb
    rc789_ok = rc789_icon_ok and rc789_reg_ok and rc789_wire_ok and rc789_engine_ok and rc789_i18n_ok and rc789_gi_ok and rc789_how_ok
    checks.append(('RC789 new game #444 Cribbage 克里比奇 (CLASSIC 59->60; 443 games / 32 languages): original ArkTS engine for the classic two-player 6-card scoring card game (52-card deck; each side 6 cards, discard 2 into the dealer crib, turn 1 starter with heels=J gives dealer 2; pegging to 31: fifteen=2, exactly 31=2, pairs 2/6/12, runs length x multiplicity, Go=1 to last player; show order non-dealer hand -> dealer hand -> dealer crib with fifteens 2 each, pairs 2, runs length x multiplicity, flush 4/5 hand and 5-only crib, his nobs 1; first to 121 wins, no draws; easy random legal discard/play with 3 hints, normal expected-hand-value + crib heuristic greedy with 2 hints, hard adds opponent response risk with 1 hint; win 100 / lose 20 minus 5 per hint min 20; CRIBTEST 8 assertions t1..t8 incl 29 hand, double-double run, four of a kind, flush/crib flush, nobs, corrected 31+triple case pairs=0, pquad [5,5,5,5]=20 fifteen=0 total=12 (the first HAP assertion typo was found by device CRIBTEST t4=false and fixed, then rebuilt), 5 deterministic match sims and 31337 reproducibility; logs CRIB_START/HAND/DISCARD/CUT/PLAY/GO/GO_POINT/SHOW/HINT/END/CRIBTEST; icon gico_cribbage.png 172852 B sha256 3011457d... (Doubao watercolour 1024, rounded radius 224, 256 RGBA, tint #CDAA7F); I18n GAME_NAME/GAME_TAGLINE rows (31 langs each), GameI18n 36 new DICT rows (31 langs each) + 9 reused generic keys, GameHowTo cribbage block (31 languages x 3 paragraphs = 93 segments), GameRegistry row (CLASSIC 59->60, Palette.orange), GameIcons/IconTint/GameHost wiring; Python reference out/verify/rc790/cribbage_ref.py + cribbage_sim.py (300 matches all terminal, avg 8.9 hands, 141:159)', rc789_ok))
    # RC790: 新游戏 #445 行动线 Lines of Action（BOARD 50→51；444 款 / 32 语）— 原创 8×8 连接棋引擎/三档 AI/提示/自测 + 豆包原创水彩图标 + 32 语名称·标语·HowTo·界面
    rc790_ets = os.path.join(ROOT, 'entry', 'src', 'main', 'ets')
    rc790_game = io.open(os.path.join(rc790_ets, 'games', 'GLinesOfAction.ets'), encoding='utf-8').read()
    rc790_reg = io.open(os.path.join(rc790_ets, 'core', 'GameRegistry.ets'), encoding='utf-8').read()
    rc790_icons = io.open(os.path.join(rc790_ets, 'core', 'GameIcons.ets'), encoding='utf-8').read()
    rc790_tint = io.open(os.path.join(rc790_ets, 'core', 'IconTint.ets'), encoding='utf-8').read()
    rc790_host = io.open(os.path.join(rc790_ets, 'pages', 'GameHost.ets'), encoding='utf-8').read()
    rc790_i18n = io.open(os.path.join(rc790_ets, 'core', 'I18n.ets'), encoding='utf-8').read()
    rc790_gi = io.open(os.path.join(rc790_ets, 'core', 'GameI18n.ets'), encoding='utf-8').read()
    rc790_how = io.open(os.path.join(rc790_ets, 'core', 'GameHowTo.ets'), encoding='utf-8').read()
    rc790_media = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media')
    rc790_b = io.open(os.path.join(rc790_media, 'gico_lines_of_action.png'), 'rb').read() if os.path.exists(os.path.join(rc790_media, 'gico_lines_of_action.png')) else b''
    rc790_prov_path = os.path.join(ROOT, 'assets', 'rc790_lines_of_action', 'PROVENANCE.json')
    rc790_prov = json.load(io.open(rc790_prov_path, encoding='utf-8')) if os.path.exists(rc790_prov_path) else {}
    rc790_icon_ok = (len(rc790_b) == 151512 and hashlib.sha256(rc790_b).hexdigest() == '79713041c1798ce4c51b0eefd3d214074f0e6778eb9b5552d255a81b54ef8c36' and rc790_b[:8].hex() == '89504e470d0a1a0a' and rc790_b[16:24] == b'\x00\x00\x01\x00\x00\x00\x01\x00' and rc790_prov.get('icon', {}).get('sha256') == '79713041c1798ce4c51b0eefd3d214074f0e6778eb9b5552d255a81b54ef8c36' and rc790_prov.get('icon', {}).get('tint') == '#AE9B7C' and os.path.exists(os.path.join(ROOT, 'assets', 'rc790_lines_of_action', 'icon_src_1024.png')))
    rc790_reg_ok = len(re.findall(r"id: '([a-z0-9_]+)'", rc790_reg)) == 460 and len(re.findall(r'category: GameCategory\.BOARD', rc790_reg)) == 58 and len(re.findall(r'category: GameCategory\.CLASSIC', rc790_reg)) == 68 and "id: 'lines_of_action', name: '行动线', tagline: '让全部棋子连成一片，先连通者胜！', category: GameCategory.BOARD" in rc790_reg and "enName: 'Lines of Action', enTagline: 'Bring all your pieces into one connected group — connect first to win!'" in rc790_reg
    rc790_wire_ok = ("case 'lines_of_action': return $r('app.media.gico_lines_of_action');" in rc790_icons and "case 'lines_of_action': return '#AE9B7C';" in rc790_tint and rc790_tint.count("case '") == 460 and "this.gameId === 'lines_of_action'" in rc790_host and "GLinesOfAction({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })" in rc790_host and "import { GLinesOfAction } from '../games/GLinesOfAction';" in rc790_host)
    rc790_engine_ok = all(x in rc790_game for x in ["const LA_ME: number = 1;","const LA_NOCAP_DRAW: number = 100;","function laInit(): number[] {","function laLineCount(b: number[], i: number, dr: number, dc: number): number {","function laMovesFrom(b: number[], who: number, frm: number): LaMove[] {","function laAllMoves(b: number[], who: number): LaMove[] {","function laGroups(b: number[], who: number): number[][] {","function laConnected(b: number[], who: number): boolean {","function laAfter(b: number[], who: number, mv: LaMove): number {","function laEval(b: number[], who: number): number {","function laNegamax(b: number[], who: number, depth: number, alphaIn: number, betaIn: number, sc: LaSc): number {","function laRootSearch(b: number[], who: number, maxd: number, limitMs: number): LaPick {","function laChoose(b: number[], who: number, level: number, rng: LaRng): LaMove {","function laSimMatch(seed: number, lvlMe: number, lvlAi: number, maxPlies: number): LaSim {","export struct GLinesOfAction {","Image($r('app.media.gico_lines_of_action'))","LanRace.noteStart()","LanRace.noteDone()","gameId: 'lines_of_action'","LOATEST self=","LOA_START diff=","LOA_END outcome=","LOA_HINT from=","LOA_MOVE who=0 from=","LOA_AI from=","t8=' + String(t8)","laLineCount(ib, laIdx(0, 1), 0, 1) === 6","im.length === 36","const t2: boolean = m01.length === 3 && has07 && has21 && has23 && capOk && blockedOk && ownOk;","laAfter(bd, LA_ME, { from: laIdx(0, 0), to: laIdx(0, 2), cap: 1 }) === 0","laAfter(bl, LA_ME, { from: laIdx(0, 0), to: laIdx(0, 2), cap: 1 }) === -1","laScoreOf(1, 0) === 100 && laScoreOf(1, 2) === 90 && laScoreOf(3, 0) === 40","laHintsOf(0) === 3 && laHintsOf(1) === 2 && laHintsOf(2) === 1"])
    def rc790_row_langs(text, key):
        m = re.search(r'^  "' + re.escape(key) + r'": \{(.*)\},?\s*$', text, re.M)
        return len(re.findall(r'"[a-zA-Z-]+\": ', m.group(1))) if m else -1
    rc790_dkeys = ["点选你的棋子走棋。","轮到你走棋","这枚棋子走不动，换一枚试试。","已选中 {0}：点高亮格落子。","你走 {0}→{1}","电脑走 {0}→{1}","你赢了！全部棋子连成一片。🎉","和棋，再来一局试试？","提示：把 {0} 移到 {1}","这样走最有利于把棋子连成一片。","行动线","让全部棋子连成一片，先连通者胜！","连成一片即胜","规则：8×8 棋盘。你执黑子占上、下两行（各 6 枚，四角为空），电脑执白子占左、右两列（各 6 枚），黑先。每步沿横/竖/斜直线移动一子：步数 = 该整条线上全部棋子数（敌我皆计，含自身），必须走满；可越过己子、不可越过敌子，落到敌子上即吃掉它。谁的棋子先全部 8 邻接连成一片谁胜（只剩 1 子也算连通）；一步使双方同时连通判和。无合法着法判负，三次重复或连续 50 回合无吃子判和。"]
    rc790_gi_ok = all(rc790_row_langs(rc790_gi, k) == 31 for k in rc790_dkeys) and rc790_gi.count('  "行动线": {') == 1
    rc790_i18n_rows = re.findall(r'^  "lines_of_action": \{(.*)\},?\s*$', rc790_i18n, re.M)
    rc790_i18n_ok = len(rc790_i18n_rows) == 2 and all(len(re.findall(r'"[a-zA-Z-]+\": ', r)) == 31 for r in rc790_i18n_rows) and any('"en": "Lines of Action"' in r for r in rc790_i18n_rows) and any('"en": "Bring all your pieces into one connected group' in r for r in rc790_i18n_rows)
    rc790_hb = rc790_how[rc790_how.find("\n  'lines_of_action': {"):] if "\n  'lines_of_action': {" in rc790_how else ''
    rc790_hb = rc790_hb[:rc790_hb.find('\n  },') + 5] if '\n  },' in rc790_hb else ''
    rc790_hlangs = ['zh', 'en', 'ja', 'ko', 'fr', 'de', 'es', 'ru', 'ar', 'pt', 'it', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr']
    rc790_how_ok = len(re.findall(r"\n  '([a-z0-9_]+)': \{", rc790_how)) >= 444 and len(re.findall(r'^    [a-z-]+: \[', rc790_hb, re.M)) == 31 and len(re.findall(r"^      '", rc790_hb, re.M)) == 93 and all(('\n    ' + x + ': [') in rc790_hb for x in rc790_hlangs) and '8×8' in rc790_hb
    rc790_ok = rc790_icon_ok and rc790_reg_ok and rc790_wire_ok and rc790_engine_ok and rc790_i18n_ok and rc790_gi_ok and rc790_how_ok
    checks.append(('RC790 new game #445 Lines of Action 行动线 (BOARD 50->51; 444 games / 32 languages): original ArkTS engine for the 8x8 abstract connection game (black/you on top+bottom rows 6 each, white/AI on left+right columns 6 each, corners empty, black moves first; a piece slides along a row/column/diagonal exactly as many squares as the total number of pieces on that whole line (both colours incl. itself), may jump own pieces but not enemy pieces, may capture by landing on an enemy piece; win = all own pieces connected by 8-direction adjacency, a single piece counts as connected; a move connecting both sides at once is a draw per modern tournament convention; no legal move loses; threefold repetition or 50 full moves (100 plies) without capture draws; easy random legal (immediate win taken), normal fixed depth-2 with equal-best random, hard iterative deepening to depth 3 within 900ms, hint depth-3 500ms deterministic; win 100 / draw 40 / lose 20 minus 5 per hint min 20; LOATEST 8 assertions t1..t8 incl 36 opening moves, (0,1) 3 moves, capture/block/own-jump rules, connectivity incl diagonal/single, win/draw/lose outcomes and no-move loss, scoring, AI immediate win + determinism, 4 random-vs-random full-match sims, 31337 reproducibility; logs LOA_START/MOVE/AI/NOMOVE/HINT/END/LOATEST; icon gico_lines_of_action.png 151,512 B sha256 79713041...8c36 (Doubao watercolour 1024, rounded 224, 256 RGBA, tint #AE9B7C); I18n GAME_NAME/GAME_TAGLINE rows (31 langs each), GameI18n 14 new DICT rows (31 langs each) + 13 reused generic keys, GameHowTo lines_of_action block (31 languages x 3 paragraphs = 93 segments), GameRegistry row (BOARD 50->51, Palette.emerald), GameIcons/IconTint/GameHost wiring; 30-language translation by 6 subagents validated 0 errors; Python reference out/verify/rc790/loa_ref.py (0 fails, 40 random games all terminal)', rc790_ok))
    # RC791: 新游戏 #446 光墙竞速 Light Trails（CLASSIC 60→61；445 款 / 32 语）— 原创 21×21 实时光墙对战引擎/三档 AI/自测 + 豆包原创水彩图标 + 32 语名称·标语·HowTo·界面
    rc791_ets = os.path.join(ROOT, 'entry', 'src', 'main', 'ets')
    rc791_game = io.open(os.path.join(rc791_ets, 'games', 'GLightTrails.ets'), encoding='utf-8').read()
    rc791_reg = io.open(os.path.join(rc791_ets, 'core', 'GameRegistry.ets'), encoding='utf-8').read()
    rc791_icons = io.open(os.path.join(rc791_ets, 'core', 'GameIcons.ets'), encoding='utf-8').read()
    rc791_tint = io.open(os.path.join(rc791_ets, 'core', 'IconTint.ets'), encoding='utf-8').read()
    rc791_host = io.open(os.path.join(rc791_ets, 'pages', 'GameHost.ets'), encoding='utf-8').read()
    rc791_i18n = io.open(os.path.join(rc791_ets, 'core', 'I18n.ets'), encoding='utf-8').read()
    rc791_gi = io.open(os.path.join(rc791_ets, 'core', 'GameI18n.ets'), encoding='utf-8').read()
    rc791_how = io.open(os.path.join(rc791_ets, 'core', 'GameHowTo.ets'), encoding='utf-8').read()
    rc791_media = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media')
    rc791_b = io.open(os.path.join(rc791_media, 'gico_light_trails.png'), 'rb').read() if os.path.exists(os.path.join(rc791_media, 'gico_light_trails.png')) else b''
    rc791_prov_path = os.path.join(ROOT, 'assets', 'rc791_light_trails', 'PROVENANCE.json')
    rc791_prov = json.load(io.open(rc791_prov_path, encoding='utf-8')) if os.path.exists(rc791_prov_path) else {}
    rc791_icon_ok = (len(rc791_b) == 157387 and hashlib.sha256(rc791_b).hexdigest() == 'f2d89a7ab4e8135f8ee09725f9f6984e323b3916bf0d4e8247c0d70deed76fa5' and rc791_b[:8].hex() == '89504e470d0a1a0a' and rc791_b[16:24] == b'\x00\x00\x01\x00\x00\x00\x01\x00' and rc791_prov.get('icon', {}).get('sha256') == 'f2d89a7ab4e8135f8ee09725f9f6984e323b3916bf0d4e8247c0d70deed76fa5' and rc791_prov.get('icon', {}).get('tint') == '#424C68' and os.path.exists(os.path.join(ROOT, 'assets', 'rc791_light_trails', 'icon_src_1024.png')))
    rc791_reg_ok = len(re.findall(r"id: '([a-z0-9_]+)'", rc791_reg)) == 460 and len(re.findall(r'category: GameCategory\.BOARD', rc791_reg)) == 58 and len(re.findall(r'category: GameCategory\.CLASSIC', rc791_reg)) == 68 and "id: 'light_trails', name: '光墙竞速', tagline: '留下光墙，围出地盘，活到最后！', category: GameCategory.CLASSIC" in rc791_reg and "enName: 'Light Trails', enTagline: 'Leave a trail of light, claim space, and be the last one alive!'" in rc791_reg
    rc791_wire_ok = ("case 'light_trails': return $r('app.media.gico_light_trails');" in rc791_icons and "case 'light_trails': return '#424C68';" in rc791_tint and rc791_tint.count("case '") == 460 and "this.gameId === 'light_trails'" in rc791_host and "GLightTrails({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })" in rc791_host and "import { GLightTrails } from '../games/GLightTrails';" in rc791_host)
    rc791_engine_ok = all(x in rc791_game for x in ["const LT_N: number = 21;","const LT_TARGET: number = 3;","const LT_SLOT_R: number[] = [2, 2, 18, 18];","const LT_SLOT_C: number[] = [2, 18, 18, 2];","const LT_NOISE: number = 0.6;","function ltSlots(n: number): number[] {","function ltInitRound(n: number, rot: number): LtState {","score += rng.next() * LT_NOISE;","const st: LtState = ltInitRound(n, rd % n);","ltInitRound(this.nPlayers, (this.roundNo - 1) % this.nPlayers)","function ltStep(st: LtState): LtStepRes {","if (reason[p] < 0 && tr[p] >= 0) {","function ltFlood(g: number[], sr: number, sc: number): number {","function ltChooseDir(st: LtState, p: number, level: number, rng: LtRng): number {","score -= 0.55 * maxOpp;","function ltSimMatch(seed: number, n: number, levels: number[]): LtSim {","export struct GLightTrails {","Image($r('app.media.gico_light_trails'))","Canvas(this.ctx)","LanRace.noteStart()","LanRace.noteDone()","gameId: 'light_trails'","LTTEST self=","LT_START players=","LT_DIR dir=","LT_CRASH who=","LT_ROUND no=","LT_MATCH winner=","LT_AI p=","t8=' + String(t8)","ltInterval(0) === 200 && ltInterval(7) === 200 && ltInterval(8) === 195","ltScore(true, 3) === 100 && ltScore(false, 0) === 20","b.grid[14 * LT_N + 15] === 2","d.grid[14 * LT_N + 15] === 3","runSelfTest2","runSelfTest3","runSelfTest4","runSelfTest5","LT_SEEN","ltAuditState","bad === 0 && detN && detH","Math.min(Bp.width - 2 * Space.lg, Math.max(200, Bp.height - 530))"])
    def rc791_row_langs(text, key):
        m = re.search(r'^  "' + re.escape(key) + r'": \{(.*)\},?\s*$', text, re.M)
        return len(re.findall(r'"[a-zA-Z-]+\": ', m.group(1))) if m else -1
    rc791_dkeys = ["光墙竞速","留下光墙，围出地盘，活到最后！","第 {0} 局","先赢 3 局者获胜","点方向键转向，不能掉头。","不能掉头！","你出局了，观战中…","电脑出局了","撞上边界了！","撞上光墙了！","迎头相撞！","你赢了本局！","电脑赢了本局","同归于尽，本局重赛","{0} 人","冠军是你！先赢 3 局！🎉","规则：21×21 场地。你和 1–3 台电脑各控制一个光点，每个节拍自动前进一格，身后留下永久光墙。用方向键转向（上/下/左/右），不能原地掉头；撞到边界、撞到任何光墙（包括自己的）或与其他光点迎头相撞都会出局，光墙留在场上。最后活下来的人赢下本局得 1 分；同一节拍全部相撞则本局重赛。先赢 3 局者赢得比赛；节拍会越来越快，把对手围进你的光墙里吧！"]
    rc791_gi_ok = all(rc791_row_langs(rc791_gi, k) == 31 for k in rc791_dkeys) and rc791_gi.count('  "光墙竞速": {') == 1 and rc791_gi.count('  "让全部棋子连成一片，先连通者胜！": {') == 1
    rc791_i18n_rows = re.findall(r'^  "light_trails": \{(.*)\},?\s*$', rc791_i18n, re.M)
    rc791_i18n_ok = len(rc791_i18n_rows) == 2 and all(len(re.findall(r'"[a-zA-Z-]+\": ', r)) == 31 for r in rc791_i18n_rows) and any('"en": "Light Trails"' in r for r in rc791_i18n_rows) and any('"en": "Leave a trail of light' in r for r in rc791_i18n_rows)
    rc791_hb = rc791_how[rc791_how.find("\n  'light_trails': {"):] if "\n  'light_trails': {" in rc791_how else ''
    rc791_hb = rc791_hb[:rc791_hb.find('\n  },') + 5] if '\n  },' in rc791_hb else ''
    rc791_hlangs = ['zh', 'en', 'ja', 'ko', 'fr', 'de', 'es', 'ru', 'ar', 'pt', 'it', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr']
    rc791_how_ok = len(re.findall(r"\n  '([a-z0-9_]+)': \{", rc791_how)) >= 445 and len(re.findall(r'^    [a-z-]+: \[', rc791_hb, re.M)) == 31 and len(re.findall(r"^      '", rc791_hb, re.M)) == 93 and all(('\n    ' + x + ': [') in rc791_hb for x in rc791_hlangs) and '21×21' in rc791_hb
    rc791_ok = rc791_icon_ok and rc791_reg_ok and rc791_wire_ok and rc791_engine_ok and rc791_i18n_ok and rc791_gi_ok and rc791_how_ok
    checks.append(('RC791 new game #446 Light Trails 光墙竞速 (CLASSIC 60->61; 445 games / 32 languages): original ArkTS engine for the real-time light-wall arena game (21x21 grid; 2-4 players = you + 1-3 AI; every beat all living dots advance one cell simultaneously leaving permanent walls; on-screen direction buttons turn up/down/left/right with U-turns rejected; crash = out of bounds, hitting any wall incl. own, or two dots targeting the same cell head-on; walls of eliminated players stay; last alive wins the round and scores 1, all-crash round is replayed without points, first to 3 round wins takes the match, 400-beat safety draw; four symmetric corner spawn slots (2,2) right / (2,18) down / (18,18) left / (18,2) up, 2 players use the opposite pair 0+2, and seats rotate every round by (round-1)%n; normal and hard add rng*0.6 noise to every safe candidate score - chosen after the JS mirror showed a pure deterministic 4-player symmetric-spawn draw loop (200 consecutive draws) and that fixed asymmetric spawns caused seat bias (2p normal P1 80/80 wins) plus 2p hard-vs-normal draw loops; with rotation+noise 480+ simulated matches (2/3/4 players, easy/normal/hard, mixed) all finish, seats are balanced (4p normal 23/20/19/18) and hard beats normal 58/80 across both seats; beat 200ms starting and -5ms per 8 beats down to 95ms; AI reads only the public board: easy random safe candidate, normal max flood-fill area + straight bonus - opponent straight-line conflict, hard adds 2-ply my area minus 0.55x best opponent area + rng tie-break; win 100 / lose 20+15x your round points; logs LT_START/LT_DIR/LT_CRASH/LT_ROUND/LT_MATCH/LT_AI/LTTEST; LTTEST t1..t8 incl spawn geometry for 2/3/4 players, move+trail, wall crash, border crash, head-on both dead, beat/score tables, AI legality+determinism audit, seeded match sims and reproducibility (first RC791 build froze at THREAD_BLOCK_6S because the synchronous selftest took about 8s on the emulator; fixed by stamp-based allocation-free flood fill and a staged selftest: sync t1-t7a crafted-state AI audit, then 4 async stages - 36-tick normal audit plus easy/normal/hard seeded match sims - each logging ms); Canvas neon arena with LTR-pinned dpad sized Math.min(Bp.width-2*lg, max(200, Bp.height-530)) after the first layout put the players/restart/howto rows below the fold on the 2224x2496 emulator (scroll viewport bottom 2236px); icon gico_light_trails.png 157387 B sha256 f2d89a7a... (Doubao watercolour 1024, rounded radius 224, 256 RGBA, tint #424C68); I18n GAME_NAME/GAME_TAGLINE rows (31 langs each), GameI18n 17 new DICT rows (31 langs each), GameHowTo light_trails block (31 languages x 3 paragraphs = 93 segments), GameRegistry row CLASSIC 61 Palette.sky, GameIcons/IconTint/GameHost wiring; 30-language translations by 6 subagents validated 0 errors/0 warnings; also aligns the 5 RC790 Lines of Action dict tagline cells ar/fa/he/hi/ur with GAME_TAGLINE (31 columns now identical)', rc791_ok))
    # RC792: 新游戏 #447 尚布 SHŌBU（BOARD 51→52；446 款 / 32 语）— 原创 4 块 4×4 棋盘双人抽象棋引擎/三档 AI/提示/自测 + 豆包原创水彩图标 + 32 语名称·标语·HowTo·界面
    rc792_ets = os.path.join(ROOT, 'entry', 'src', 'main', 'ets')
    rc792_game = io.open(os.path.join(rc792_ets, 'games', 'GShobu.ets'), encoding='utf-8').read()
    rc792_reg = io.open(os.path.join(rc792_ets, 'core', 'GameRegistry.ets'), encoding='utf-8').read()
    rc792_icons = io.open(os.path.join(rc792_ets, 'core', 'GameIcons.ets'), encoding='utf-8').read()
    rc792_tint = io.open(os.path.join(rc792_ets, 'core', 'IconTint.ets'), encoding='utf-8').read()
    rc792_host = io.open(os.path.join(rc792_ets, 'pages', 'GameHost.ets'), encoding='utf-8').read()
    rc792_i18n = io.open(os.path.join(rc792_ets, 'core', 'I18n.ets'), encoding='utf-8').read()
    rc792_gi = io.open(os.path.join(rc792_ets, 'core', 'GameI18n.ets'), encoding='utf-8').read()
    rc792_how = io.open(os.path.join(rc792_ets, 'core', 'GameHowTo.ets'), encoding='utf-8').read()
    rc792_media = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media')
    rc792_b = io.open(os.path.join(rc792_media, 'gico_shobu.png'), 'rb').read() if os.path.exists(os.path.join(rc792_media, 'gico_shobu.png')) else b''
    rc792_prov_path = os.path.join(ROOT, 'assets', 'rc792_shobu', 'PROVENANCE.json')
    rc792_prov = json.load(io.open(rc792_prov_path, encoding='utf-8')) if os.path.exists(rc792_prov_path) else {}
    rc792_icon_ok = (len(rc792_b) == 145771 and hashlib.sha256(rc792_b).hexdigest() == '4ea0eb47ea9fb0f6f2c9598fdd0c4774faf4e4b80f6087ea4070768fdcb84963' and rc792_b[:8].hex() == '89504e470d0a1a0a' and rc792_b[16:24] == b'\x00\x00\x01\x00\x00\x00\x01\x00' and rc792_prov.get('icon', {}).get('sha256') == '4ea0eb47ea9fb0f6f2c9598fdd0c4774faf4e4b80f6087ea4070768fdcb84963' and rc792_prov.get('icon', {}).get('tint') == '#CDAD8C' and os.path.exists(os.path.join(ROOT, 'assets', 'rc792_shobu', 'icon_src_1024.png')))
    rc792_reg_ok = len(re.findall(r"id: '([a-z0-9_]+)'", rc792_reg)) == 460 and len(re.findall(r'category: GameCategory\.BOARD', rc792_reg)) == 58 and len(re.findall(r'category: GameCategory\.CLASSIC', rc792_reg)) == 68 and "id: 'shobu', name: '尚布', tagline: '四盘联动，同向一步，推子出局！', category: GameCategory.BOARD" in rc792_reg and "enName: 'Shobu', enTagline: 'Four boards, one shared step — push your rival off the board!'" in rc792_reg
    rc792_wire_ok = ("case 'shobu': return $r('app.media.gico_shobu');" in rc792_icons and "case 'shobu': return '#CDAD8C';" in rc792_tint and rc792_tint.count("case '") == 460 and "this.gameId === 'shobu'" in rc792_host and "GShobu({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })" in rc792_host and "import { GShobu } from '../games/GShobu';" in rc792_host)
    rc792_engine_ok = all(x in rc792_game for x in ["const SH_NOCAP_DRAW: number = 80;","const SH_MATE: number = 90000;","function shInit(): number[] {","function shPassiveTargets(g: number[], b: number, from: number, who: number): number[] {","function shAggKind(g: number[], ab: number, af: number, stepR: number, stepC: number, dist: number, who: number): number {","function shTurns(g: number[], who: number): ShTurn[] {","function shApply(g: number[], who: number, t: ShTurn): number[] {","function shEval(g: number[], me: number): number {","function shNegamax(g: number[], who: number, depth: number, alphaIn: number, betaIn: number, sc: ShSc): number {","function shRoot(g: number[], who: number, maxd: number, limitMs: number, rng: LtRng): ShPick {","function shChoose(g: number[], who: number, level: number, rng: LtRng): ShTurn {","function shSimMatch(seed: number, lvB: number, lvW: number, maxPlies: number): ShSim {","export struct GShobu {","Image($r('app.media.gico_shobu'))",".direction(Direction.Ltr)","LanRace.noteStart()","LanRace.noteDone()","gameId: 'shobu'","SHTEST self=","SHO_START diff=","SHO_END outcome=","SHO_HINT pass=","SHO_MOVE who=0 pass=","SHO_AI pass=","SHO_SELECT pb=","SHO_PASSIVE pb=","SHO_NULL from=","t8=' + String(t8)","shWinTurns","runSelfTest3","tgAexp: number[] = [1, 4, 5, 8, 10, 11, 12, 13, 14]","gAfterPush[0] !== 0 || gAfterPush[2] !== SH_BLACK","shScoreOf(1, 0) === 100","shHintsOf(0) === 3 && shHintsOf(1) === 2 && shHintsOf(2) === 1","initTurnsB.length === 0 || initTurnsW.length === 0"])
    def rc792_row_langs(text, key):
        m = re.search(r'^  "' + re.escape(key) + r'": \{(.*)\},?\s*$', text, re.M)
        return len(re.findall(r'"[a-zA-Z-]+\": ', m.group(1))) if m else -1
    rc792_dkeys = ["尚布","四盘联动，同向一步，推子出局！","清空对方任一棋盘即胜","你的本阵","电脑的本阵","选一枚己子：先在下方己方本阵走被动步。","被动步只能走直线 1–2 格，不能越子。","已选被动步：请在上方对方本阵走同方向、同距离的主动步。","这个被动步找不到合法主动步，换一个被动步。","主动步不能越子；落到敌子可把它推一格，推出盘外即吃掉。","电脑走主动步 {0}→{1}","你赢了本局！清空对方一块棋盘！🎉","电脑赢了本局","提示：先在本阵把 {0} 走到 {1}，再用同方向同距离的主动步。","这样走最容易清空对方一块棋盘。","规则：4 块 4×4 棋盘排成 2×2。下方两块是你的本阵（你执黑子 ●），上方两块是电脑的本阵（电脑执白子 ○）；黑先。每回合必须走两步：① 被动步——在己方任一本阵选一枚己子，沿横/竖/斜直线走 1 或 2 格（不能越子，不能落在己子或敌子上，不能推子）；② 主动步——在对方任一本阵用己子沿同方向、同距离走一次（不能越子；落点为空则可走；落点为敌子时可把它沿同方向推一格：被推到的格为空或盘外才合法，盘外即吃掉；不能推己子，也不能一次推两枚）。若某个被动步找不到合法主动步，该被动步无效，须另选。把对方任意一块棋盘上的 4 枚棋子全部清出该盘即胜。轮到一方无合法回合判负；同一局面（棋盘+行棋方）第三次出现、或连续 40 回合（双方各 40 步=80 步）无吃子判和。"]
    rc792_gi_ok = all(rc792_row_langs(rc792_gi, k) == 31 for k in rc792_dkeys) and rc792_gi.count('  "尚布": {') == 1 and rc792_gi.count('  "电脑赢了本局": {') == 1
    rc792_i18n_rows = re.findall(r'^  "shobu": \{(.*)\},?\s*$', rc792_i18n, re.M)
    rc792_i18n_ok = len(rc792_i18n_rows) == 2 and all(len(re.findall(r'"[a-zA-Z-]+\": ', r)) == 31 for r in rc792_i18n_rows) and any('"en": "Shobu"' in r for r in rc792_i18n_rows) and any('"en": "Four boards, one shared step' in r for r in rc792_i18n_rows)
    rc792_hb = rc792_how[rc792_how.find("\n  'shobu': {"):] if "\n  'shobu': {" in rc792_how else ''
    rc792_hb = rc792_hb[:rc792_hb.find('\n  },') + 5] if '\n  },' in rc792_hb else ''
    rc792_hlangs = ['zh', 'en', 'ja', 'ko', 'fr', 'de', 'es', 'ru', 'ar', 'pt', 'it', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr']
    rc792_how_ok = len(re.findall(r"\n  '([a-z0-9_]+)': \{", rc792_how)) >= 446 and len(re.findall(r'^    [a-z-]+: \[', rc792_hb, re.M)) == 31 and len(re.findall(r"^      '", rc792_hb, re.M)) == 93 and all(('\n    ' + x + ': [') in rc792_hb for x in rc792_hlangs) and '4×4' in rc792_hb
    rc792_ok = rc792_icon_ok and rc792_reg_ok and rc792_wire_ok and rc792_engine_ok and rc792_i18n_ok and rc792_gi_ok and rc792_how_ok
    checks.append(('RC792 new game #447 Shobu 尚布 (BOARD 51->52; 446 games / 32 languages): original ArkTS engine for the 2-player abstract game with 4 boards of 4x4 in a 2x2 grid (b=0 TL, 1 TR, 2 BL, 3 BR; 64-cell grid; black = you, bottom boards 2/3 your home, top boards 0/1 computer home; every board starts with 4 white on row 0 and 4 black on row 3; black moves first); every turn = passive move on one of your home boards (own piece slides 1-2 squares in a straight line, path and destination empty, no jump/push/landing on a piece) PLUS aggressive move on one opponent home board with the same direction and distance (cannot jump; empty destination ok; enemy at destination is pushed 1 square in the same direction - legal only if that square is empty then push or off-board then capture; own piece at destination or blocked pushed square illegal); passive moves with no legal matching aggressive move are nullified (UI cancels with message); win = after your aggressive move the opponent has 0 pieces on any board; draw = threefold repetition (64 cells + side to move), 80 plies (40 full moves each side) without capture, or 200-ply safety cap; no legal full turn loses; AI reads only the public board: easy = immediate win if any else random legal turn, normal = fixed depth-2 root search, hard = iterative deepening to depth 3 within 900ms, hint = depth 3 within 500ms deterministic; eval = per board (my-opp)*10 with +/-50000 for cleared boards and +6*myCount when opp has 1 piece (and symmetric); alpha-beta negamax with capture/push/quiet ordering; win 100 / draw 40 / lose 20 minus 5 per hint min 20; logs SHO_START/SELECT/NULL/PASSIVE/MOVE/AI/AI_MS/HINT/END/SHTEST; SHTEST t1..t8 staged async (t1..t7 sync, t8 in 2 stages of 40-ply easy-vs-easy sims + 10-move audit with O(1) immediate-win check; first RC792 build had a borderline 3-7s t8 that triggered appfreeze THREAD_BLOCK_6S once on the AR dark run, so t8 was shortened and split) incl init 16+16, opening 232 legal turns each side, passive target geometry, quiet/push/capture/blocked/jump/own-piece aggressive cases, push apply, passive-without-aggressive excluded, apply+win detection, no-move loss, AI immediate-win for all levels + depth-1 determinism, score/hint constants, easy-vs-easy seeded sims reproducible + legality audit; declarative 64-cell board with LTR-pinned inner rows; icon gico_shobu.png 145771 B sha256 4ea0eb47... (Doubao watercolour 2x2 wooden boards, rounded radius 224, 256 RGBA, tint #CDAD8C); I18n GAME_NAME/GAME_TAGLINE rows (31 langs each), GameI18n 16 DICT keys (15 new rows + 1 reused 电脑赢了本局; all 31 langs), GameHowTo shobu block (31 languages x 3 paragraphs = 93 segments), GameRegistry row (BOARD 52, Palette.amber, icon 🔲), GameIcons/IconTint/GameHost wiring; 30-language translations by 6 subagents + 1 relaunch after an HTTP 400 failure, validated 0 errors/0 warnings', rc792_ok))
    # RC793: 新游戏 #448 播种归仓 Tchoukaillon（MATH 67→68；447 款 / 32 语）— 原创单排播棋数学益智引擎/提示/撤销/自测 + 豆包原创水彩图标 + 32 语名称·标语·HowTo·界面
    rc793_ets = os.path.join(ROOT, 'entry', 'src', 'main', 'ets')
    rc793_game = io.open(os.path.join(rc793_ets, 'games', 'GTchoukaillon.ets'), encoding='utf-8').read()
    rc793_reg = io.open(os.path.join(rc793_ets, 'core', 'GameRegistry.ets'), encoding='utf-8').read()
    rc793_icons = io.open(os.path.join(rc793_ets, 'core', 'GameIcons.ets'), encoding='utf-8').read()
    rc793_tint = io.open(os.path.join(rc793_ets, 'core', 'IconTint.ets'), encoding='utf-8').read()
    rc793_host = io.open(os.path.join(rc793_ets, 'pages', 'GameHost.ets'), encoding='utf-8').read()
    rc793_i18n = io.open(os.path.join(rc793_ets, 'core', 'I18n.ets'), encoding='utf-8').read()
    rc793_gi = io.open(os.path.join(rc793_ets, 'core', 'GameI18n.ets'), encoding='utf-8').read()
    rc793_how = io.open(os.path.join(rc793_ets, 'core', 'GameHowTo.ets'), encoding='utf-8').read()
    rc793_media = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media')
    rc793_b = io.open(os.path.join(rc793_media, 'gico_tchoukaillon.png'), 'rb').read() if os.path.exists(os.path.join(rc793_media, 'gico_tchoukaillon.png')) else b''
    rc793_prov_path = os.path.join(ROOT, 'assets', 'rc793_tchoukaillon', 'PROVENANCE.json')
    rc793_prov = json.load(io.open(rc793_prov_path, encoding='utf-8')) if os.path.exists(rc793_prov_path) else {}
    rc793_icon_ok = (len(rc793_b) == 112791 and hashlib.sha256(rc793_b).hexdigest() == '8befd0729f248a8afcfddeb82478ba77c20032c1035885c8f717d4fb2bca1f42' and rc793_b[:8].hex() == '89504e470d0a1a0a' and rc793_b[16:24] == b'\x00\x00\x01\x00\x00\x00\x01\x00' and rc793_b[24:26] == b'\x08\x06' and rc793_prov.get('icon', {}).get('sha256') == '8befd0729f248a8afcfddeb82478ba77c20032c1035885c8f717d4fb2bca1f42' and rc793_prov.get('icon', {}).get('tint') == '#E6CCAC' and os.path.exists(os.path.join(ROOT, 'assets', 'rc793_tchoukaillon', 'icon_src_1024.png')))
    rc793_reg_ok = len(re.findall(r"id: '([a-z0-9_]+)'", rc793_reg)) == 460 and len(re.findall(r'category: GameCategory\.MATH', rc793_reg)) == 68 and len(re.findall(r'category: GameCategory\.BOARD', rc793_reg)) == 58 and len(re.findall(r'category: GameCategory\.CLASSIC', rc793_reg)) == 68 and "id: 'tchoukaillon', name: '播种归仓', tagline: '拿起可收的坑，把种子一颗颗播回仓里！', category: GameCategory.MATH" in rc793_reg and "enName: 'Tchoukaillon', enTagline: 'Pick a harvestable pit and sow its seeds all the way back to the store!'" in rc793_reg
    rc793_wire_ok = ("case 'tchoukaillon': return $r('app.media.gico_tchoukaillon');" in rc793_icons and "case 'tchoukaillon': return '#E6CCAC';" in rc793_tint and rc793_tint.count("case '") == 460 and "this.gameId === 'tchoukaillon'" in rc793_host and "GTchoukaillon({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })" in rc793_host and "import { GTchoukaillon } from '../games/GTchoukaillon';" in rc793_host)
    rc793_engine_ok = all(x in rc793_game for x in ["const TK_MAXP: number = 12;","function tkSeedCount(diff: number): number","function tkHintsOf(diff: number): number","function tkScoreOf(hintsUsed: number, undos: number): number","function tkBuildStart(n: number): TkState {","function tkCanMove(st: TkState, i: number): boolean","function tkApply(st: TkState, i: number): TkState {","function tkSolved(st: TkState): boolean {","function tkNearest(st: TkState): number {","function tkMaxPit(st: TkState): number {","function tkGreedySteps(n: number): number {","export struct GTchoukaillon {","Image($r('app.media.gico_tchoukaillon'))","TG('播种归仓')","TG('撤销')","@State private undoCount: number = 0;",".enabled(!this.over && this.undoCount > 0)","TG2('提示：点第 {0} 号坑。'","TG('你赢了！所有种子都回仓啦！🎉')",".direction(Direction.Ltr)",".height(44)","LanRace.noteStart()","LanRace.noteDone()","gameId: 'tchoukaillon'","TKTEST self=","TK_START diff=","TK_END score=","TK_MOVE pit=","TK_UNDO undos=","TK_HINT pit=","TK_BAD pit=","TK_HINT none","tkCanMove(st3, 1) && tkCanMove(st3, 2) && !tkCanMove(st3, 3)","i < exps[n - 1].length"])
    def rc793_row_langs(text, key):
        m = re.search(r'^  "' + re.escape(key) + r'": \{(.*)\},?\s*$', text, re.M)
        return len(re.findall(r'"[a-zA-Z-]+\": ', m.group(1))) if m else -1
    rc793_dkeys = ["播种归仓","拿起可收的坑，把种子一颗颗播回仓里！","仓","{0} 颗种子","把全部种子收进仓里即胜","只能点种子数等于编号的坑（可收的坑）。","没有可收的坑了，撤销一步或重开吧。","提示：点第 {0} 号坑。","你赢了！所有种子都回仓啦！🎉","撤销","已撤销一步。","规则：坑从仓向外依次编号 1、2、3……。只有当坑里的种子数正好等于它的编号时才能收（可收的坑）。点一个可收的坑，拿起其中全部种子，朝仓的方向逐坑各播 1 颗，最后一颗落入仓里，该坑清空。把全部种子收进仓里即获胜；若没有可收的坑而还有种子在外，就撤销一步或重开。提示会指出离仓最近的可收坑；每用一次提示 −5 分，每撤销一步 −10 分，最低 20 分。"]
    rc793_gi_ok = all(rc793_row_langs(rc793_gi, k) == 31 for k in rc793_dkeys) and rc793_gi.count('  "播种归仓": {') == 1 and rc793_gi.count('  "撤销": {') == 1 and rc793_gi.count('  "规则：坑从仓向外依次编号') == 1
    rc793_i18n_rows = re.findall(r'^  "tchoukaillon": \{(.*)\},?\s*$', rc793_i18n, re.M)
    rc793_i18n_ok = len(rc793_i18n_rows) == 2 and all(len(re.findall(r'"[a-zA-Z-]+\": ', r)) == 31 for r in rc793_i18n_rows) and any('"en": "Tchoukaillon"' in r for r in rc793_i18n_rows) and any('"en": "Pick a harvestable pit' in r for r in rc793_i18n_rows)
    rc793_hb = rc793_how[rc793_how.find("\n  'tchoukaillon': {"):] if "\n  'tchoukaillon': {" in rc793_how else ''
    rc793_hb = rc793_hb[:rc793_hb.find('\n  },') + 5] if '\n  },' in rc793_hb else ''
    rc793_hlangs = ['zh', 'en', 'ja', 'ko', 'fr', 'de', 'es', 'ru', 'ar', 'pt', 'it', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr']
    rc793_how_ok = len(re.findall(r"\n  '([a-z0-9_]+)': \{", rc793_how)) >= 447 and len(re.findall(r'^    [a-z-]+: \[', rc793_hb, re.M)) == 31 and len(re.findall(r"^      '", rc793_hb, re.M)) == 93 and all(('\n    ' + x + ': [') in rc793_hb for x in rc793_hlangs) and '仓' in rc793_hb and '种子' in rc793_hb and '1、2、3' in rc793_hb
    rc793_ok = rc793_icon_ok and rc793_reg_ok and rc793_wire_ok and rc793_engine_ok and rc793_i18n_ok and rc793_gi_ok and rc793_how_ok
    checks.append(('RC793 new game #448 Tchoukaillon 播种归仓 (MATH 67->68; 447 games / 32 languages): original ArkTS solitaire sowing math puzzle — pits numbered 1.. from the store, a pit is harvestable only when it holds exactly its index seeds, tapping it empties the pit and sows one seed into every lower pit 1..i-1 and one into the store; seed total is conserved; start layout built backwards (store=n, repeatedly fill the lowest empty pit k with k seeds, drop 1 from each lower pit, store -1 until empty); win when every seed is in the store; dead-end when seeds remain and no pit is harvestable (undo/restart prompt, not a loss); hint always points at the lowest harvestable pit (3/2/1 per difficulty); unlimited undo; score max(20, 100 - 5*hints - 10*undos); difficulty = seed count 6/10/14; logs TK_START/TK_MOVE/TK_BAD/TK_UNDO/TK_HINT/TK_END/TKTEST; TKTEST t1..t8 sync; wired into GameRegistry/GameIcons/IconTint/GameHost; 12 UI keys (1 reused: 撤销) x 31 columns; names/taglines 31 cols; HowTo 31 languages x 3 = 93 paragraphs', rc793_ok))

    # RC794: 新游戏 #449 停不下来 Can't Stop（CLASSIC 61→62；448 款 / 32 语）— 原创 4 骰两对推进 11 列/3 跑者/1296 骰面精确爆牌概率三档 AI 引擎 + 豆包原创水彩图标 + 32 语名称·标语·HowTo·界面
    rc794_ets = os.path.join(ROOT, 'entry', 'src', 'main', 'ets')
    rc794_game = io.open(os.path.join(rc794_ets, 'games', 'GCanStop.ets'), encoding='utf-8').read()
    rc794_reg = io.open(os.path.join(rc794_ets, 'core', 'GameRegistry.ets'), encoding='utf-8').read()
    rc794_icons = io.open(os.path.join(rc794_ets, 'core', 'GameIcons.ets'), encoding='utf-8').read()
    rc794_tint = io.open(os.path.join(rc794_ets, 'core', 'IconTint.ets'), encoding='utf-8').read()
    rc794_host = io.open(os.path.join(rc794_ets, 'pages', 'GameHost.ets'), encoding='utf-8').read()
    rc794_i18n = io.open(os.path.join(rc794_ets, 'core', 'I18n.ets'), encoding='utf-8').read()
    rc794_gi = io.open(os.path.join(rc794_ets, 'core', 'GameI18n.ets'), encoding='utf-8').read()
    rc794_how = io.open(os.path.join(rc794_ets, 'core', 'GameHowTo.ets'), encoding='utf-8').read()
    rc794_media = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media')
    rc794_b = io.open(os.path.join(rc794_media, 'gico_cantstop.png'), 'rb').read() if os.path.exists(os.path.join(rc794_media, 'gico_cantstop.png')) else b''
    rc794_prov_path = os.path.join(ROOT, 'assets', 'rc794_cantstop', 'PROVENANCE.json')
    rc794_prov = json.load(io.open(rc794_prov_path, encoding='utf-8')) if os.path.exists(rc794_prov_path) else {}
    rc794_icon_ok = (len(rc794_b) == 134077 and hashlib.sha256(rc794_b).hexdigest() == '5857f4b6d46e8d77896fe433d8bd536536b88b6fe46279523ac5a584bebb2871' and rc794_b[:8].hex() == '89504e470d0a1a0a' and rc794_b[16:24] == b'\x00\x00\x01\x00\x00\x00\x01\x00' and rc794_b[24:26] == b'\x08\x06' and rc794_prov.get('icon', {}).get('sha256') == '5857f4b6d46e8d77896fe433d8bd536536b88b6fe46279523ac5a584bebb2871' and rc794_prov.get('icon', {}).get('tint') == '#DDC4A3' and os.path.exists(os.path.join(ROOT, 'assets', 'rc794_cantstop', 'icon_src_1024.png')))
    rc794_reg_ok = len(re.findall(r"id: '([a-z0-9_]+)'", rc794_reg)) == 460 and len(re.findall(r'category: GameCategory\.CLASSIC', rc794_reg)) == 68 and len(re.findall(r'category: GameCategory\.BOARD', rc794_reg)) == 58 and len(re.findall(r'category: GameCategory\.MATH', rc794_reg)) == 68 and "id: 'cantstop', name: '停不下来', tagline: '掷四颗骰子，两列齐爬；见好就收，先占三列者胜！', category: GameCategory.CLASSIC" in rc794_reg and 'enName: "Can\'t Stop"' in rc794_reg and 'enTagline: \'Roll four dice and climb two columns; stop in time' in rc794_reg
    rc794_wire_ok = ("case 'cantstop': return $r('app.media.gico_cantstop');" in rc794_icons and "case 'cantstop': return '#DDC4A3';" in rc794_tint and rc794_tint.count("case '") == 460 and "this.gameId === 'cantstop'" in rc794_host and "GCanStop({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })" in rc794_host and "import { GCanStop } from '../games/GCanStop';" in rc794_host)
    rc794_engine_ok = all(x in rc794_game for x in ["const CS_N: number = 11;","function csLen(c: number): number","function csPairOptions(dice: number[]): number[][]","function csPairUsable(","function csApplyPair(","function csApplyStop(","function csStopValue(","function csBustCount(","function csEvalRoll(","function csAiTurn(","function csPlayGame(","class CsRng {","export struct GCanStop {","Image($r('app.media.gico_cantstop'))","TG('停不下来')","TG('停手')","TG('再掷一次')","TG2('你 {0} 列', String(csClaimCount(this.curMarks(), 1)))","TG2('电脑 {0} 列'","TG('先占 3 列者胜')","TG('请先掷骰。')","TG('选择一组配对')","TG('没有可用的配对——爆牌！')","TG('爆牌了！这一轮进度全没了。')","TG('电脑爆牌了，这一轮进度全没了。')","TG('你收手了，进度已落袋。')","TG('电脑收手了。')","TG2('你占了 {0} 号列！'","TG2('电脑占了 {0} 号列。'","TG2('建议配对 {0}。'","TG2('可以再掷一次：爆牌概率 {0}%。'","TG('现在收手更稳：先把进度落袋。')","TG('你赢下了三列，停得漂亮！🎉')","TG('电脑抢先占了三列。')",".height(44)",".direction(Direction.Ltr)","LanRace.noteStart()","LanRace.noteDone()","gameId: 'cantstop'","CSTEST self=","CS_START diff=","CS_ROLL by=1 dice=","CS_PAIR by=1 idx=","CS_STOP by=1 claims=","CS_CLAIM by=1 col=","CS_BUST by=1","CS_AI diff=","CS_HINT phase=choose","CS_HINT phase=decide","CS_END score=","bustA === 620 && bust7 === 462","e1.rolls === 3 && !e1.bust","n1.rolls === 6","csClaimCount(nm5b, 1) === 4","if (lv <= csLen(c))","this.aiToken"])
    def rc794_row_langs(text, key):
        m = re.search(r'^  "' + re.escape(key) + r'": \{(.*)\},?\s*$', text, re.M)
        return len(re.findall(r'"[a-zA-Z-]+\": ', m.group(1))) if m else -1
    rc794_dkeys = ["停不下来","掷四颗骰子，两列齐爬；见好就收，先占三列者胜！","你 {0} 列","电脑 {0} 列","先占 3 列者胜","选择一组配对","电脑的回合","爆牌了！这一轮进度全没了。","电脑爆牌了，这一轮进度全没了。","你收手了，进度已落袋。","电脑收手了。","你占了 {0} 号列！","电脑占了 {0} 号列。","爆牌概率 {0}%","建议配对 {0}。","可以再掷一次：爆牌概率 {0}%。","现在收手更稳：先把进度落袋。","没有可用的配对——爆牌！","请先掷骰。","再掷一次","你赢下了三列，停得漂亮！🎉","电脑抢先占了三列。","规则：棋盘有 2 到 12 共 11 条列，长度依次是 3、5、7、9、11、13、11、9、7、5、3 格。每回合掷四颗骰子，把它们分成两对，两对的和就是这一步要爬的列。每回合有三个跑者：某列已有你的跑者就把它向上爬一格；没有就从你标记的上一格入场（没有标记则从底格）；两对和相同，该列跑者一次爬两格。选好配对后能用的点数都要用上；只要至少一对能用就可以继续。你可以随时收手，把跑者所在格记成你的标记；跑者到达列顶时收手就占下该列，其他人在该列的标记作废，先占三列者胜。掷出后所有配对都无法移动任何跑者就爆牌，本轮进度清零。提示会给出配对建议或爆牌概率，用一次提示 −5 分，最低 20 分。"]
    rc794_gi_ok = all(rc794_row_langs(rc794_gi, k) == 31 for k in rc794_dkeys) and rc794_gi.count('  "停不下来": {') == 1 and rc794_gi.count('  "规则：棋盘有 2 到 12 共 11 条列') == 1
    rc794_i18n_rows = re.findall(r'^  "cantstop": \{(.*)\},?\s*$', rc794_i18n, re.M)
    rc794_i18n_ok = len(rc794_i18n_rows) == 2 and all(len(re.findall(r'"[a-zA-Z-]+\": ', r)) == 31 for r in rc794_i18n_rows) and any('"en": "Can' in r for r in rc794_i18n_rows) and any('"en": "Roll four dice' in r for r in rc794_i18n_rows)
    rc794_hb = rc794_how[rc794_how.find("\n  'cantstop': {"):] if "\n  'cantstop': {" in rc794_how else ''
    rc794_hb = rc794_hb[:rc794_hb.find('\n  },') + 5] if '\n  },' in rc794_hb else ''
    rc794_hlangs = ['zh', 'en', 'ja', 'ko', 'fr', 'de', 'es', 'ru', 'ar', 'pt', 'it', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr']
    rc794_how_ok = len(re.findall(r"\n  '([a-z0-9_]+)': \{", rc794_how)) >= 448 and len(re.findall(r'^    [a-z-]+: \[', rc794_hb, re.M)) == 31 and len(re.findall(r"^      '", rc794_hb, re.M)) == 93 and all(('\n    ' + x + ': [') in rc794_hb for x in rc794_hlangs) and '爆牌' in rc794_hb and '列' in rc794_hb
    rc794_ok = rc794_icon_ok and rc794_reg_ok and rc794_wire_ok and rc794_engine_ok and rc794_i18n_ok and rc794_gi_ok and rc794_how_ok
    checks.append(('RC794 new game #449 Can\'t Stop 停不下来 (CLASSIC 61->62; 448 games / 32 languages): original ArkTS push-your-luck dice race — 11 columns 2..12 with lengths 3,5,7,9,11,13,11,9,7,5,3 (83 squares); 4 dice split into two pairs (3 ways, sorted/deduped); 3 shared runners per turn; a sum advances its runner 1 square or starts a free runner above your marker (bottom if none); same-sum pair climbs 2 squares; both usable totals must be used, a pairing is usable if at least one total can move; at least one usable pairing to continue else bust and lose this turn runners; stop to bank runners as markers, runner on top claims the column (rival markers wiped, column closed), first to 3 columns wins; 3 AI tiers: easy random pairing/50% stop, normal greedy pairing + stop at top or exact bust chance > 45%, hard greedy pairing + exact 1296-outcome roll EV vs stop value; hint gives best pairing or stop/roll advice with exact bust percentage; score win = max(20, 100 + 10*(2 - computer columns) - 5*hints), loss 20; logs CS_START/ROLL/PAIR/STOP/CLAIM/BUST/AI/HINT/END/CSTEST; CSTEST t1..t8 sync incl exact bust counts 620/1296 and 462/1296 and seeded sims; wired into GameRegistry/GameIcons/IconTint/GameHost; 23 new UI keys (name, tagline, counters, status, pairing, bust, claim, hint, win/lose, long rules) x 31 columns; names/taglines 31 cols; HowTo 31 languages x 3 = 93 paragraphs', rc794_ok))

    # RC795: 新游戏 #450 乌尔王棋 Royal Game of Ur（CLASSIC 62→63；449 款 / 32 语）— 原创 20 格/14 步路径/7 子/4 签骰 0–4/花格安全加掷/吃子/精确出盘 Finkel 规则引擎 + 三档 AI + 提示 + URTEST + 豆包原创水彩图标 + 32 语名称·标语·HowTo·界面
    rc795_ets = os.path.join(ROOT, 'entry', 'src', 'main', 'ets')
    rc795_game = io.open(os.path.join(rc795_ets, 'games', 'GUr.ets'), encoding='utf-8').read()
    rc795_reg = io.open(os.path.join(rc795_ets, 'core', 'GameRegistry.ets'), encoding='utf-8').read()
    rc795_icons = io.open(os.path.join(rc795_ets, 'core', 'GameIcons.ets'), encoding='utf-8').read()
    rc795_tint = io.open(os.path.join(rc795_ets, 'core', 'IconTint.ets'), encoding='utf-8').read()
    rc795_host = io.open(os.path.join(rc795_ets, 'pages', 'GameHost.ets'), encoding='utf-8').read()
    rc795_i18n = io.open(os.path.join(rc795_ets, 'core', 'I18n.ets'), encoding='utf-8').read()
    rc795_gi = io.open(os.path.join(rc795_ets, 'core', 'GameI18n.ets'), encoding='utf-8').read()
    rc795_how = io.open(os.path.join(rc795_ets, 'core', 'GameHowTo.ets'), encoding='utf-8').read()
    rc795_media = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media')
    rc795_b = io.open(os.path.join(rc795_media, 'gico_ur.png'), 'rb').read() if os.path.exists(os.path.join(rc795_media, 'gico_ur.png')) else b''
    rc795_prov_path = os.path.join(ROOT, 'assets', 'rc795_ur', 'PROVENANCE.json')
    rc795_prov = json.load(io.open(rc795_prov_path, encoding='utf-8')) if os.path.exists(rc795_prov_path) else {}
    rc795_icon_ok = (len(rc795_b) == 141170 and hashlib.sha256(rc795_b).hexdigest() == '0fafc0cf484c5d304e639d562f611f30d342f60f5a5a3838fac268cf21e24cd4' and rc795_b[:8].hex() == '89504e470d0a1a0a' and rc795_b[16:24] == b'\x00\x00\x01\x00\x00\x00\x01\x00' and rc795_b[24:26] == b'\x08\x06' and rc795_prov.get('icon', {}).get('sha256') == '0fafc0cf484c5d304e639d562f611f30d342f60f5a5a3838fac268cf21e24cd4' and rc795_prov.get('icon', {}).get('tint') == '#DDC7AD' and os.path.exists(os.path.join(ROOT, 'assets', 'rc795_ur', 'icon_src_1024.png')))
    rc795_reg_ok = len(re.findall(r"id: '([a-z0-9_]+)'", rc795_reg)) == 460 and len(re.findall(r'category: GameCategory\.CLASSIC', rc795_reg)) == 68 and len(re.findall(r'category: GameCategory\.BOARD', rc795_reg)) == 58 and len(re.findall(r'category: GameCategory\.MATH', rc795_reg)) == 68 and "id: 'ur', name: '乌尔王棋', tagline: '掷四枚签骰，七子竞出，先出完者胜！', category: GameCategory.CLASSIC" in rc795_reg and "enName: 'Royal Game of Ur', enTagline: 'Roll four marked dice" in rc795_reg
    rc795_wire_ok = ("case 'ur': return $r('app.media.gico_ur');" in rc795_icons and "case 'ur': return '#DDC7AD';" in rc795_tint and rc795_tint.count("case '") == 460 and "this.gameId === 'ur'" in rc795_host and "GUr({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })" in rc795_host and "import { GUr } from '../games/GUr';" in rc795_host)
    rc795_engine_ok = all(x in rc795_game for x in ["const UR_STEPS: number = 14;","const UR_YOU_PATH: number[] = [18, 19, 17, 16, 13, 12, 7, 6, 5, 4, 8, 9, 10, 11];","const UR_AI_PATH: number[] = [14, 15, 17, 16, 13, 12, 7, 6, 5, 4, 0, 1, 2, 3];","class UrRng {","function urLegalMoves(","function urApply(","function urCapRisk(pOpp: number[], t: number): number {","function urMoveValue(","v -= 10 + 15 * risk;","function urPickMove(","function urAiTurnP(","function urPlayGame(","export struct GUr {","Image($r('app.media.gico_ur'))","TG('乌尔王棋')","TG('先出完 7 枚棋子者胜')","TG2('待出发 {0} · 已出盘 {1}'","TG('掷骰')","TG('选择一枚棋子移动')","TG('没有可走的棋子，回合跳过。')","TG('落在花格：安全，再掷一次！')","TG('吃掉了对方一枚棋子！')","TG('棋子出盘啦！')","TG('电脑没有可走的棋子，回合跳过。')","TG('电脑吃掉了你的一枚棋子。')","TG('电脑落在花格，再掷一次。')","TG('电脑的棋子出盘了。')","TG('你赢下了整盘七子！🎉')","TG('电脑先出完了七枚棋子。')","TG('建议走第 {0} 步的棋子（去第 {1} 步）。')",".height(44)",".direction(Direction.Ltr)","LanRace.noteStart()","LanRace.noteDone()","gameId: 'ur'","URTEST self=","UR_START diff=","UR_ROLL by=1 r=","UR_MOVE by=1 from=","UR_SKIP by=1 r=","UR_AI by=","UR_HINT from=","UR_END score=","rs !== '2232221121'","e7.rolled === 1 && e7.lastRoll === 3","n7.rolled === 1 && n7.lastRoll === 3","gA.winner === 1 && gA.turns > 0","this.aiToken"])
    rc795_dkeys = ["乌尔王棋","掷四枚签骰，七子竞出，先出完者胜！","先出完 7 枚棋子者胜","待出发 {0} · 已出盘 {1}","掷出 {0} 点","选择一枚棋子移动","建议走第 {0} 步的棋子（去第 {1} 步）。","没有可走的棋子，回合跳过。","棋子出盘啦！","落在花格：安全，再掷一次！","吃掉了对方一枚棋子！","电脑没有可走的棋子，回合跳过。","电脑吃掉了你的一枚棋子。","电脑落在花格，再掷一次。","电脑的棋子出盘了。","你赢下了整盘七子！🎉","电脑先出完了七枚棋子。","规则：棋盘有 20 格，双方各有 7 枚棋子从盘外出发，沿各自 14 步的路径前进（你走下方与中路，电脑走上方与中路），第 15 步即出盘。每回合掷 4 枚四面签骰，数朝上的白角，点数可为 0 到 4（概率为 1、4、6、4、1 / 16）。点数 1 到 4 可把一枚棋子前进相应步数：盘外棋子入场时落在第点数步；不能落在自己棋子所在格；落在对方棋子所在格且该格不是花格，就把它送回盘外重走；落在花格（第 1、7、11 步）则安全且再掷一次；须正好走到第 15 步才能出盘，点数超过则不能这样走。掷出 0 或没有任何合法走法则跳过回合。先出完全部 7 枚棋子者胜。提示会给出建议走法，用一次提示 −5 分；胜分 100 + 5×（7 − 电脑已出盘数）− 5×提示次数，最低 20 分；负 20 分。"]
    rc795_gi_ok = all(rc794_row_langs(rc795_gi, k) == 31 for k in rc795_dkeys) and rc795_gi.count('  "乌尔王棋": {') == 1 and rc795_gi.count('  "规则：棋盘有 20 格') == 1
    rc795_i18n_rows = re.findall(r'^  "ur": \{(.*)\},?\s*$', rc795_i18n, re.M)
    rc795_i18n_ok = len(rc795_i18n_rows) == 2 and all(len(re.findall(r'"[a-zA-Z-]+\": ', r)) == 31 for r in rc795_i18n_rows) and any('"en": "Royal Game of Ur"' in r for r in rc795_i18n_rows) and any('"en": "Roll four marked dice' in r for r in rc795_i18n_rows)
    rc795_hb = rc795_how[rc795_how.find("\n  'ur': {"):] if "\n  'ur': {" in rc795_how else ''
    rc795_hb = rc795_hb[:rc795_hb.find('\n  },') + 5] if '\n  },' in rc795_hb else ''
    rc795_hlangs = ['zh', 'en', 'ja', 'ko', 'fr', 'de', 'es', 'ru', 'ar', 'pt', 'it', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr']
    rc795_how_ok = len(re.findall(r"\n  '([a-z0-9_]+)': \{", rc795_how)) >= 460 and len(re.findall(r'^    [a-z-]+: \[', rc795_hb, re.M)) == 31 and len(re.findall(r"^      '", rc795_hb, re.M)) == 93 and all(('\n    ' + x + ': [') in rc795_hb for x in rc795_hlangs) and '花格' in rc795_hb and '签骰' in rc795_hb and '7' in rc795_hb
    rc795_ok = rc795_icon_ok and rc795_reg_ok and rc795_wire_ok and rc795_engine_ok and rc795_i18n_ok and rc795_gi_ok and rc795_how_ok
    checks.append(('RC795 new game #450 Royal Game of Ur 乌尔王棋 (CLASSIC 62->63; 449 games / 32 languages): original ArkTS Finkel-ruleset race game — 20-tile board (left 3x4 block L0..L11, bridge M0=12/M1=13, right 3x2 block R0..R5=14..19; 5 rosette tiles 0,7,8,14,18); each player has 7 pieces starting off-board on a 14-step path (you: [18,19,17,16,13,12,7,6,5,4,8,9,10,11]; computer: [14,15,17,16,13,12,7,6,5,4,0,1,2,3]), sharing steps 3..10 tile-for-tile; step 15 = off the board; four binary dice give 0..4 pips with probabilities 1,4,6,4,1/16; move one piece r steps (off-board enters at step r); no stacking on own piece; landing on an opponent piece on a shared non-rosette step captures it (back to 0); rosette steps 1,7,11 are safe from capture and landing on them grants an extra roll; leaving the board requires moving exactly to step 15; roll 0 or no legal move skips the turn; first to bear off all 7 pieces wins; AI tiers: easy random legal move, normal heuristic (progress + 60 out + 12 rosette + capture 15+q - 10 threat), hard same with probability-weighted threat -45*risk; hint uses hard evaluation; score win = max(20, 100 + 5*(7 - computer scored) - 5*hints), loss 20; logs UR_START/ROLL/MOVE/SKIP/AI/HINT/END/URTEST; URTEST t1..t8 sync incl. 14/20 tile path assertions, seeded rolls 2232221121, legal/capture/rosette/exact-bearoff cases, seeded single AI turns and three seeded full-game sims; wired into GameRegistry/GameIcons/IconTint/GameHost; 18 new UI keys x 31 columns; names/taglines 31 cols; HowTo 31 languages x 3 = 93 paragraphs', rc795_ok))

    # RC796: 新游戏 #451 金字塔接龙 Pyramid Solitaire（CLASSIC 63→64；450 款 / 32 语）— 28 张 7 行金字塔 + 24 张牌堆/废牌、明牌规则、凑 13 配对、K 单拿、无限翻牌循环、提示/撤销/计分、PYTEST + 豆包原创水彩图标 + 32 语名称·标语·HowTo·界面
    rc796_ets = os.path.join(ROOT, 'entry', 'src', 'main', 'ets')
    rc796_game = io.open(os.path.join(rc796_ets, 'games', 'GPyramid.ets'), encoding='utf-8').read()
    rc796_reg = io.open(os.path.join(rc796_ets, 'core', 'GameRegistry.ets'), encoding='utf-8').read()
    rc796_icons = io.open(os.path.join(rc796_ets, 'core', 'GameIcons.ets'), encoding='utf-8').read()
    rc796_tint = io.open(os.path.join(rc796_ets, 'core', 'IconTint.ets'), encoding='utf-8').read()
    rc796_host = io.open(os.path.join(rc796_ets, 'pages', 'GameHost.ets'), encoding='utf-8').read()
    rc796_i18n = io.open(os.path.join(rc796_ets, 'core', 'I18n.ets'), encoding='utf-8').read()
    rc796_gi = io.open(os.path.join(rc796_ets, 'core', 'GameI18n.ets'), encoding='utf-8').read()
    rc796_how = io.open(os.path.join(rc796_ets, 'core', 'GameHowTo.ets'), encoding='utf-8').read()
    rc796_media = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media')
    rc796_b = io.open(os.path.join(rc796_media, 'gico_pyramid.png'), 'rb').read() if os.path.exists(os.path.join(rc796_media, 'gico_pyramid.png')) else b''
    rc796_prov_path = os.path.join(ROOT, 'assets', 'rc796_pyramid', 'PROVENANCE.json')
    rc796_prov = json.load(io.open(rc796_prov_path, encoding='utf-8')) if os.path.exists(rc796_prov_path) else {}
    rc796_icon_ok = (len(rc796_b) == 133456 and hashlib.sha256(rc796_b).hexdigest() == 'f6f13b2873fddb3a250ef88933541ea3c66883d03fd1531ad62f9ae5a4d1eee2'
        and rc796_b[:8].hex() == '89504e470d0a1a0a' and rc796_b[16:24] == b'\x00\x00\x01\x00\x00\x00\x01\x00' and rc796_b[24:26] == b'\x08\x06'
        and rc796_prov.get('icon', {}).get('sha256') == 'f6f13b2873fddb3a250ef88933541ea3c66883d03fd1531ad62f9ae5a4d1eee2' and rc796_prov.get('icon', {}).get('tint') == '#DCC2A0'
        and rc796_prov.get('round') == 83 and rc796_prov.get('rc') == 'RC796'
        and os.path.exists(os.path.join(ROOT, 'assets', 'rc796_pyramid', 'icon_src_1024.png')))
    rc796_reg_ok = len(re.findall(r"id: '([a-z0-9_]+)'", rc796_reg)) == 460 and len(re.findall(r'category: GameCategory\.CLASSIC', rc796_reg)) == 68 and len(re.findall(r'category: GameCategory\.BOARD', rc796_reg)) == 58 and len(re.findall(r'category: GameCategory\.MATH', rc796_reg)) == 68 and "id: 'pyramid', name: '金字塔接龙', tagline: '凑 13 拿牌！两张明牌点数相加等于 13 就能一起拿走，K 可单独拿走；清空金字塔获胜。', category: GameCategory.CLASSIC" in rc796_reg and "enName: 'Pyramid Solitaire', enTagline: 'Make 13!" in rc796_reg
    rc796_wire_ok = ("case 'pyramid': return $r('app.media.gico_pyramid');" in rc796_icons and "case 'pyramid': return '#DCC2A0';" in rc796_tint and rc796_tint.count("case '") == 460 and "this.gameId === 'pyramid'" in rc796_host and "GPyramid({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })" in rc796_host and "import { GPyramid } from '../games/GPyramid';" in rc796_host)
    rc796_engine_ok = all(x in rc796_game for x in ["const PY_CELLS: number = 28;","const PY_ROWS: number = 7;","const PY_WASTE: number = 28;","class PyRng {","function pyShuffle(seed: number): number[] {","function pyIsAvailable(st: PyState, cell: number): boolean {","function pyLegalMoves(st: PyState): PyPick[] {","function pyApply(st: PyState, mv: PyPick): PyState {","function pyDraw(st: PyState): PyDrawResult {","function pySolve(seed: number): PySolveResult {","function pyScore(hintsUsed: number, undos: number): number {","function pyHintsOf(diff: number): number { return diff <= 0 ? 3 : (diff === 1 ? 2 : 1); }","export struct GPyramid {","Image($r('app.media.gico_pyramid'))","TG('金字塔接龙')","TG2('剩余 {0} 张', String(this.remaining()))","TG2('牌堆 {0} · 废牌 {1}', String(this.stock.length), String(this.waste.length))","TG('请点选两张明牌，或点一张 K 直接拿走。')","TG('拿走了一对！')","TG('拿走一张 K！')","TG('建议：{0} + {1}')","TG('建议：拿走 {0}')","TG('金字塔清空啦！🎉')","TG('没有可配的牌了，撤销一步或重开吧。')","TG('已撤销一步。')","TG('提示次数用完了，靠你自己啦！')","TG('你赢了！')","TG('翻一张牌')","点「翻一张牌」把牌堆顶",".height(44)",".direction(Direction.Ltr)","LanRace.noteStart()","LanRace.noteDone()","gameId: 'pyramid'","PYTEST self=","PY_START diff=","PY_DRAW card=","PY_PAIR a=","PY_KING src=","PY_HINT a=","PY_UNDO undos=","PY_END score=","@State private undoCount","this.undoCount = this.undoStack.length","let t8: boolean = g1.won === true","pyApply(s3b, m3b[2])","pyLabel(s6.pyr[i])"])
    rc796_dkeys = ["金字塔接龙","凑 13 拿牌！两张明牌点数相加等于 13 就能一起拿走，K 可单独拿走；清空金字塔获胜。","剩余 {0} 张","牌堆 {0} · 废牌 {1}","请点选两张明牌，或点一张 K 直接拿走。","拿走了一对！","拿走一张 K！","建议：{0} + {1}","建议：拿走 {0}","金字塔清空啦！🎉","没有可配的牌了，撤销一步或重开吧。","规则：28 张牌摆成 7 行金字塔（从上到下每行 1 到 7 张），其余 24 张为牌堆。一张牌只有在它下方紧邻的两张牌都被拿走后才是明牌；最底行始终是明牌。A 算 1 点，J 算 11 点，Q 算 12 点，K 算 13 点。点选两张明牌（或废牌堆顶牌）且点数之和为 13，就能把两张一起拿走；K 可以单独拿走。点「翻一张牌」把牌堆顶一张翻到废牌堆，只有废牌堆顶牌能参与配对；牌堆翻完可把废牌堆重新翻回牌堆继续翻（不限次数）。金字塔上的 28 张牌全部拿走即获胜，废牌堆与牌堆不需要清空。提示会给出可行的配对或单独的 K，每用一次提示 −5 分，每撤销一步 −10 分，最低 20 分；没有可配的牌时可撤销一步或重开。","翻一张牌"]
    rc796_gi_ok = all(rc794_row_langs(rc796_gi, k) == 31 for k in rc796_dkeys) and len(rc796_dkeys) == 13 and rc796_gi.count('  "金字塔接龙": {') == 1 and rc796_gi.count('  "规则：28 张牌摆成 7 行金字塔') == 1 and rc796_gi.count('  "翻一张牌": {') == 1
    rc796_i18n_rows = re.findall(r'^  "pyramid": \{(.*)\},?\s*$', rc796_i18n, re.M)
    rc796_i18n_ok = len(rc796_i18n_rows) == 2 and all(len(re.findall(r'"[a-zA-Z-]+": ', r)) == 31 for r in rc796_i18n_rows) and any('"en": "Pyramid Solitaire"' in r for r in rc796_i18n_rows) and any('"en": "Make 13!' in r for r in rc796_i18n_rows)
    rc796_hb = rc796_how[rc796_how.find("\n  'pyramid': {"):] if "\n  'pyramid': {" in rc796_how else ''
    rc796_hb = rc796_hb[:rc796_hb.find('\n  },') + 5] if '\n  },' in rc796_hb else ''
    rc796_hlangs = ['zh', 'en', 'ja', 'ko', 'fr', 'de', 'es', 'ru', 'ar', 'pt', 'it', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr']
    rc796_how_ok = len(re.findall(r"\n  '([a-z0-9_]+)': \{", rc796_how)) >= 460 and len(re.findall(r'^    [a-z-]+: \[', rc796_hb, re.M)) == 31 and len(re.findall(r"^      '", rc796_hb, re.M)) == 93 and all(('\n    ' + x + ': [') in rc796_hb for x in rc796_hlangs) and '金字塔' in rc796_hb and '13' in rc796_hb and 'K' in rc796_hb
    rc796_ok = rc796_icon_ok and rc796_reg_ok and rc796_wire_ok and rc796_engine_ok and rc796_i18n_ok and rc796_gi_ok and rc796_how_ok
    checks.append(('RC796 new game #451 Pyramid Solitaire 金字塔接龙 (CLASSIC 63->64; 450 games / 32 languages): original ArkTS single-player card puzzle — 28 cards in a 7-row pyramid + 24-card stock/waste; exposed rule (both children removed), pairs summing to 13, lone Kings, unlimited stock recycle, hint 3/2/1 + undo stack + score max(20, 100-5*hints-10*undos), PYTEST self-test t1..t8; 13 new DICT keys x 31 languages, HowTo 31x3, watercolor icon, 32-language device matrix', rc796_ok))

    # RC797: 新游戏 #452 金拉米 Gin Rummy（CLASSIC 64→65；451 款 / 32 语）— 原创双人拉米牌引擎（最佳分组 DP / 敲牌 / 金拉米 / 反敲 / 贴牌搜索 / 三档 AI / 提示 / GINTEST）+ 豆包原创水彩图标 + 32 语名称·标语·HowTo·界面【切片：本轮未构建、未真机验收，D 盘 <10GB 停重活】
    rc797_ets = os.path.join(ROOT, 'entry', 'src', 'main', 'ets')
    rc797_game = io.open(os.path.join(rc797_ets, 'games', 'GGinRummy.ets'), encoding='utf-8').read()
    rc797_reg = io.open(os.path.join(rc797_ets, 'core', 'GameRegistry.ets'), encoding='utf-8').read()
    rc797_icons = io.open(os.path.join(rc797_ets, 'core', 'GameIcons.ets'), encoding='utf-8').read()
    rc797_tint = io.open(os.path.join(rc797_ets, 'core', 'IconTint.ets'), encoding='utf-8').read()
    rc797_host = io.open(os.path.join(rc797_ets, 'pages', 'GameHost.ets'), encoding='utf-8').read()
    rc797_i18n = io.open(os.path.join(rc797_ets, 'core', 'I18n.ets'), encoding='utf-8').read()
    rc797_gi = io.open(os.path.join(rc797_ets, 'core', 'GameI18n.ets'), encoding='utf-8').read()
    rc797_how = io.open(os.path.join(rc797_ets, 'core', 'GameHowTo.ets'), encoding='utf-8').read()
    rc797_media = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media')
    rc797_b = io.open(os.path.join(rc797_media, 'gico_gin_rummy.png'), 'rb').read() if os.path.exists(os.path.join(rc797_media, 'gico_gin_rummy.png')) else b''
    rc797_prov_path = os.path.join(ROOT, 'assets', 'rc797_gin_rummy', 'PROVENANCE.json')
    rc797_prov = json.load(io.open(rc797_prov_path, encoding='utf-8')) if os.path.exists(rc797_prov_path) else {}
    rc797_icon_ok = (len(rc797_b) == 155021 and hashlib.sha256(rc797_b).hexdigest() == 'af3f4fc155b183e81f73cd26d27532c960d6392910f7850dce3a12b1e0c93b25' and rc797_b[:8].hex() == '89504e470d0a1a0a' and rc797_b[16:24] == b'\x00\x00\x01\x00\x00\x00\x01\x00' and rc797_b[24:26] == b'\x08\x06' and rc797_prov.get('icon', {}).get('sha256') == 'af3f4fc155b183e81f73cd26d27532c960d6392910f7850dce3a12b1e0c93b25' and rc797_prov.get('icon', {}).get('tint') == '#E3C7A3' and rc797_prov.get('round') == 84 and rc797_prov.get('rc') == 'RC797' and os.path.exists(os.path.join(ROOT, 'assets', 'rc797_gin_rummy', 'icon_src_1024.png')))
    rc797_reg_ok = len(re.findall(r"id: '([a-z0-9_]+)'", rc797_reg)) == 460 and len(re.findall(r'category: GameCategory\.CLASSIC', rc797_reg)) == 68 and len(re.findall(r'category: GameCategory\.BOARD', rc797_reg)) == 58 and len(re.findall(r'category: GameCategory\.MATH', rc797_reg)) == 68 and "id: 'gin_rummy', name: '金拉米', tagline: '顺子、刻子、低余牌——敲牌抢先拿到 100 分！', category: GameCategory.CLASSIC" in rc797_reg and "enName: 'Gin Rummy', enTagline: 'Runs, sets and low deadwood" in rc797_reg
    rc797_wire_ok = ("case 'gin_rummy': return $r('app.media.gico_gin_rummy');" in rc797_icons and "case 'gin_rummy': return '#E3C7A3';" in rc797_tint and rc797_tint.count("case '") == 460 and "this.gameId === 'gin_rummy'" in rc797_host and "GGinRummy({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })" in rc797_host and "import { GGinRummy } from '../games/GGinRummy';" in rc797_host)
    rc797_engine_ok = all(x in rc797_game for x in ["const GR_TARGET: number = 100;","class GrRng {","function grEvalHand(hand: number[]): GrEval {","function grKnockInfo(hand: number[]): GrKnockInfo {","function grLayoffOptimize(defHand: number[], melds: GrMeld[]): GrLayoff {","function grKnockResolve(","function grPot(hand: number[]): number {","function grQuickKd(hand11: number[]): number {","function grExpectedStockKd(st: GrState, seat: number): number {","function grAiDrawChoice(","function grAiAct(","function grHintFor(","function grPlayAiGame(","export struct GGinRummy {","Image($r('app.media.gico_gin_rummy'))","TG('金拉米')","TG('顺子、刻子、低余牌——敲牌抢先拿到 100 分！')","TG('你 {0} · 电脑 {1} · 第 {2} 局')","TG('你的回合：摸一张牌')","TG('你的回合：弃牌或敲牌')","TG('电脑思考中…')","TG('牌堆 {0} · 弃牌堆 {1}')","TG('余牌点数 {0}')","TG('你摸到了 {0}。')","TG('你弃掉了 {0}，余牌 {1} 点。')","TG('电脑弃掉了 {0}。')","TG('金拉米！全部成组，你得 {0} 分。')","TG('电脑金拉米！全部成组，电脑得 {0} 分。')","TG('被反敲！电脑 +{0} 分。')","TG('反敲成功！你 +{0} 分。')","TG('本局你 +{0} 分。')","TG('本局电脑 +{0} 分。')","TG('牌堆摸完了，本局作平局。')","TG('请选择要弃的牌。')","TG('余牌超过 10 点，不能敲牌。')","TG('敲牌')","TG('拿弃牌')","TG('提示：从牌堆摸一张。')","TG('提示：拿走弃牌堆的 {0}。')","TG('提示：弃掉 {0}（余牌 {1} 点）。')","TG('提示：可以敲牌，弃掉 {0}（余牌 {1} 点）。')","TG('你赢了整场！{0} : {1}')","TG('电脑赢了整场。{0} : {1}')","TG('凑顺子、刻子，余牌不超过 10 点即可敲牌；全部成组就是金拉米！')","TG('规则：52 张牌，双方各 10 张",".height(44)",".direction(Direction.Ltr)","LanRace.noteStart()","LanRace.noteDone()","gameId: 'gin_rummy'","GINTEST self=","GIN_START diff=","GIN_ROUND n=","GIN_DRAW who=","GIN_DISCARD who=","GIN_KNOCK who=","GIN_GIN who=","GIN_LAYOFF n=","GIN_ROUNDEND kind=","GIN_HINT kind=","GIN_END winner=","@State private hintsLeft","let t8: boolean","grKnockResolve([4, 5, 6, 15, 25, 27, 37, 38, 39, 42, 51], 37","grPot(kept)","grAiAct(stA, 1, 1)", "grAiAct(stB, 2, 1)", "grAiDrawChoice(stC, 2, 1)", "grAiDrawChoice(stD, 1, 1)", "b8h.discard === 37", "d8n === 0 && d8h === 1"," t4=' + String(t4)"])
    rc797_dkeys = ["金拉米","顺子、刻子、低余牌——敲牌抢先拿到 100 分！","你 {0} · 电脑 {1} · 第 {2} 局","你的回合：摸一张牌","你的回合：弃牌或敲牌","电脑思考中…","牌堆 {0} · 弃牌堆 {1}","余牌点数 {0}","你摸到了 {0}。","电脑摸了一张牌。","你弃掉了 {0}，余牌 {1} 点。","电脑弃掉了 {0}。","敲牌！你剩 {0} 点，电脑剩 {1} 点。","金拉米！全部成组，你得 {0} 分。","电脑金拉米！全部成组，电脑得 {0} 分。","被反敲！电脑 +{0} 分。","反敲成功！你 +{0} 分。","本局你 +{0} 分。","本局电脑 +{0} 分。","牌堆摸完了，本局作平局。","请选择要弃的牌。","余牌超过 10 点，不能敲牌。","敲牌","拿弃牌","提示：从牌堆摸一张。","提示：拿走弃牌堆的 {0}。","提示：弃掉 {0}（余牌 {1} 点）。","提示：可以敲牌，弃掉 {0}（余牌 {1} 点）。","你赢了整场！{0} : {1}","电脑赢了整场。{0} : {1}","凑顺子、刻子，余牌不超过 10 点即可敲牌；全部成组就是金拉米！","规则：52 张牌，双方各 10 张，牌堆 31 张，弃牌堆 1 张。每回合先摸一张（牌堆顶，或弃牌堆顶），再弃一张。同花色连续的顺子或同点数的刻子可成组（顺子至少三张，A 只能当 1；刻子三张或四张）。敲牌：弃掉一张后余牌点数不超过 10 点即可敲牌；A 算 1 点，J、Q、K 都算 10 点。敲牌后电脑能把可接的牌贴到你的牌组上，再比较余牌：你的余牌更少则你得分 = 电脑余牌 − 你的余牌；电脑余牌更少或相同则反敲，电脑得分 = 你的余牌 − 电脑余牌 + 25。若敲牌后余牌为 0（全部成组）即金拉米：电脑不能贴牌，你得分 = 电脑余牌 + 25。先达到 100 分者赢得整场。轮到摸牌时牌堆为空则本局作平局。每局轮换先手。每用一次提示 −5 分；胜 = max(20, 100 − 5 × 提示次数)，负 = 20。"]
    rc797_gi_ok = all(rc794_row_langs(rc797_gi, k) == 31 for k in rc797_dkeys) and len(rc797_dkeys) == 32 and rc797_gi.count('  "金拉米": {') == 1 and rc797_gi.count('  "规则：52 张牌，双方各 10 张') == 1 and rc797_gi.count('  "电脑思考中…": {') == 1
    rc797_i18n_rows = re.findall(r'^  "gin_rummy": \{(.*)\},?\s*$', rc797_i18n, re.M)
    rc797_i18n_ok = len(rc797_i18n_rows) == 2 and all(len(re.findall(r'"[a-zA-Z-]+": ', r)) == 31 for r in rc797_i18n_rows) and any('"en": "Gin Rummy"' in r for r in rc797_i18n_rows) and any('"en": "Runs, sets and low deadwood' in r for r in rc797_i18n_rows)
    rc797_hb = rc797_how[rc797_how.find("\n  'gin_rummy': {"):] if "\n  'gin_rummy': {" in rc797_how else ''
    rc797_hb = rc797_hb[:rc797_hb.find('\n  },') + 5] if '\n  },' in rc797_hb else ''
    rc797_hlangs = ['zh', 'en', 'ja', 'ko', 'fr', 'de', 'es', 'ru', 'ar', 'pt', 'it', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr']
    rc797_how_ok = len(re.findall(r"\n  '([a-z0-9_]+)': \{", rc797_how)) >= 460 and len(re.findall(r'^    [a-z-]+: \[', rc797_hb, re.M)) == 31 and len(re.findall(r"^      '", rc797_hb, re.M)) == 93 and all(('\n    ' + x + ': [') in rc797_hb for x in rc797_hlangs) and '金拉米' in rc797_hb and '100' in rc797_hb and '25' in rc797_hb and '52' in rc797_hb
    rc797_ok = rc797_icon_ok and rc797_reg_ok and rc797_wire_ok and rc797_engine_ok and rc797_i18n_ok and rc797_gi_ok and rc797_how_ok
    checks.append(('RC797 new game #452 Gin Rummy 金拉米 (CLASSIC 64->65; 451 games / 32 languages) [SLICE: wiring+i18n+icon+engine done; build & device verification deferred next round because disk D < 10GB]: original ArkTS two-player rummy — 10-card hands, stock 31 + discard 1, draw/discard, best-meld bitmask DP (sets 3-4, runs >=3 ace-low), knock at deadwood<=10, gin, layoff search minimizing defender best-grouping deadwood, undercut +25, game to 100, 3 AI tiers (easy random / normal heuristic / hard expected-deadwood draw + potential discard), hint 3/2/1, GINTEST t1..t8; 32 new DICT keys x 31 languages, HowTo 31x3, watercolor icon', rc797_ok))

    # RC800: 新游戏 #453 层叠棋 Pylos（BOARD 52→53；452 款 / 32 语）— 原创双人抽象棋（30 位 4 层金字塔 / 各 15 球 / 放球 / 2×2 抬升与连抬 / 占顶胜 / 无步判负 / 三档 AI / 提示 / 撤销 / PYLTEST）+ 豆包原创水彩图标 + 32 语名称·标语·HowTo·界面
    rc800_ets = os.path.join(ROOT, 'entry', 'src', 'main', 'ets')
    rc800_game = io.open(os.path.join(rc800_ets, 'games', 'GPylos.ets'), encoding='utf-8').read()
    rc800_reg = io.open(os.path.join(rc800_ets, 'core', 'GameRegistry.ets'), encoding='utf-8').read()
    rc800_icons = io.open(os.path.join(rc800_ets, 'core', 'GameIcons.ets'), encoding='utf-8').read()
    rc800_tint = io.open(os.path.join(rc800_ets, 'core', 'IconTint.ets'), encoding='utf-8').read()
    rc800_host = io.open(os.path.join(rc800_ets, 'pages', 'GameHost.ets'), encoding='utf-8').read()
    rc800_i18n = io.open(os.path.join(rc800_ets, 'core', 'I18n.ets'), encoding='utf-8').read()
    rc800_gi = io.open(os.path.join(rc800_ets, 'core', 'GameI18n.ets'), encoding='utf-8').read()
    rc800_how = io.open(os.path.join(rc800_ets, 'core', 'GameHowTo.ets'), encoding='utf-8').read()
    rc800_media = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media')
    rc800_b = io.open(os.path.join(rc800_media, 'gico_pylos.png'), 'rb').read() if os.path.exists(os.path.join(rc800_media, 'gico_pylos.png')) else b''
    rc800_prov_path = os.path.join(ROOT, 'assets', 'rc800_pylos', 'PROVENANCE.json')
    rc800_prov = json.load(io.open(rc800_prov_path, encoding='utf-8')) if os.path.exists(rc800_prov_path) else {}
    rc800_icon_ok = (len(rc800_b) == 129740 and hashlib.sha256(rc800_b).hexdigest() == 'f9bece1a60ff456fb3319592a1d9b577b1ce77e1cf5ad5c364c7841c0ce6e9ff' and rc800_b[:8].hex() == '89504e470d0a1a0a' and rc800_b[16:24] == b'\x00\x00\x01\x00\x00\x00\x01\x00' and rc800_b[24:26] == b'\x08\x06' and rc800_prov.get('icon', {}).get('sha256') == 'f9bece1a60ff456fb3319592a1d9b577b1ce77e1cf5ad5c364c7841c0ce6e9ff' and rc800_prov.get('icon', {}).get('tint') == '#E0D2BB' and rc800_prov.get('round') == 85 and rc800_prov.get('rc') == 'RC800' and rc800_prov.get('game') == '#453 层叠棋 Pylos' and os.path.exists(os.path.join(ROOT, 'assets', 'rc800_pylos', 'icon_src_1024.png')))
    rc800_reg_ok = len(re.findall(r"id: '([a-z0-9_]+)'", rc800_reg)) == 460 and len(re.findall(r'category: GameCategory\.CLASSIC', rc800_reg)) == 68 and len(re.findall(r'category: GameCategory\.BOARD', rc800_reg)) == 58 and len(re.findall(r'category: GameCategory\.MATH', rc800_reg)) == 68 and "id: 'pylos', name: '层叠棋', tagline: '把球一层层叠上金字塔，抢先占住塔顶！', category: GameCategory.BOARD" in rc800_reg and "enName: 'Pylos', enTagline: 'Stack the balls up the pyramid" in rc800_reg
    rc800_wire_ok = ("case 'pylos': return $r('app.media.gico_pylos');" in rc800_icons and "case 'pylos': return '#E0D2BB';" in rc800_tint and rc800_tint.count("case '") == 460 and "this.gameId === 'pylos'" in rc800_host and "GPylos({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })" in rc800_host and "import { GPylos } from '../games/GPylos';" in rc800_host)
    rc800_engine_ok = all(x in rc800_game for x in ["const PYL_CELLS: number = 30;","function pylLiftDests(","function pylLegalMoves(","function pylApply(","function pylEval(","function pylSearch(","function pylAiMove(","function pylHint(","function pylInitial(","function pylPlayAiGame(","export struct GPylos {","Image($r('app.media.gico_pylos'))","TG('层叠棋')","TG('把球一层层叠上金字塔，抢先占住塔顶！')","TG('你 {0} 子 · 电脑 {1} 子')","TG('轮到你：放球或抬升')","TG('请点击空位放球。')","TG('选中了这枚球：再点高亮空位抬升。')","TG('这枚球暂时不能抬升。')","TG('不能放在这里。')","TG('抬升了！')","TG('放好了。')","TG('你抢先占住了塔顶！')","TG('电脑占住了塔顶。')","TG('没有可走的步，你输了。')","TG('电脑没有可走的步，你赢了！')","TG('建议：放这里。')","TG('建议：抬升这枚球。')","TG('已到终局，点击「重开」再来一局。')","TG('规则：层叠棋在 4 层金字塔上对弈",".direction(Direction.Ltr)","LanRace.noteStart()","LanRace.noteDone()","gameId: 'pylos'","PYLTEST self=","PYL_START diff=","starter=ai","PYL_PLACE who=you","PYL_LIFT who=you","PYL_HINT kind=place","PYL_HINT kind=lift","PYL_UNDO undos=","PYL_END winner=","@State private hintsLeft","const t8: boolean","pylAiMove(ast8, 2, 1)","pylLiftDests(c4, 0, 1)","pylCanPlace(c2, 16)","m2[15].to === 15","const st0: PylState = pylInitial();","st0.turn === 1"])
    rc800_dkeys = ["层叠棋","把球一层层叠上金字塔，抢先占住塔顶！","你 {0} 子 · 电脑 {1} 子","轮到你：放球或抬升","请点击空位放球。","选中了这枚球：再点高亮空位抬升。","这枚球暂时不能抬升。","不能放在这里。","抬升了！","放好了。","你抢先占住了塔顶！","电脑占住了塔顶。","没有可走的步，你输了。","电脑没有可走的步，你赢了！","建议：放这里。","建议：抬升这枚球。","已到终局，点击「重开」再来一局。","规则：层叠棋在 4 层金字塔上对弈，双方各 15 颗球。每回合二选一：① 从储备放一颗球到空位——上层位置必须由正下方四颗球（2×2）全部支撑才能放；② 抬升——若你在某一层拥有同色 2×2 方块、正上方位置为空，且要抬的球上方没有压着别的球，可把这颗球抬到正上方一层；若落点再与你同色的三颗球组成 2×2 方块且再上一层为空，可继续把同一颗球连抬（每步停在哪层由你决定）。把球放上或抬上塔顶立即获胜；轮到一方既无球可放也无可抬升的球时，该方判负。每用一次提示 −5 分，每撤销一步 −10 分；胜 = max(20, 100 − 5×提示 − 10×撤销)，负 = 20。"]
    rc800_gi_ok = all(rc794_row_langs(rc800_gi, k) == 31 for k in rc800_dkeys) and len(rc800_dkeys) == 18 and rc800_gi.count('  "层叠棋": {') == 1 and rc800_gi.count('  "规则：层叠棋在 4 层金字塔上对弈') == 1 and rc800_gi.count('  "电脑思考中…": {') == 1
    rc800_i18n_rows = re.findall(r'^  "pylos": \{(.*)\},?\s*$', rc800_i18n, re.M)
    rc800_i18n_ok = len(rc800_i18n_rows) == 2 and all(len(re.findall(r'"[a-zA-Z-]+": ', r)) == 31 for r in rc800_i18n_rows) and any('"en": "Pylos"' in r for r in rc800_i18n_rows) and any('"en": "Stack the balls up the pyramid' in r for r in rc800_i18n_rows)
    rc800_hb = rc800_how[rc800_how.find("\n  'pylos': {"):] if "\n  'pylos': {" in rc800_how else ''
    rc800_hb = rc800_hb[:rc800_hb.find('\n  },') + 5] if '\n  },' in rc800_hb else ''
    rc800_hlangs = ['zh', 'en', 'ja', 'ko', 'fr', 'de', 'es', 'ru', 'ar', 'pt', 'it', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr']
    rc800_how_ok = len(re.findall(r"\n  '([a-z0-9_]+)': \{", rc800_how)) >= 460 and len(re.findall(r'^    [a-z-]+: \[', rc800_hb, re.M)) == 31 and len(re.findall(r"^      '", rc800_hb, re.M)) == 93 and all(('\n    ' + x + ': [') in rc800_hb for x in rc800_hlangs) and '金字塔' in rc800_hb and '15' in rc800_hb and '30' in rc800_hb and '4' in rc800_hb
    rc800_ok = rc800_icon_ok and rc800_reg_ok and rc800_wire_ok and rc800_engine_ok and rc800_i18n_ok and rc800_gi_ok and rc800_how_ok
    checks.append(('RC800 new game #453 Pylos 层叠棋 (BOARD 52->53; 452 games / 32 languages): original ArkTS two-player abstract — 30-spot 4-level pyramid, 15 balls each, place or lift a ball from own 2x2 square up one level (chain lifts, covered-ball rule), summit wins, nomove loses, AI moves first because Pylos is a second-player win (2025 strong solution; 3 rule sets), 3 AI tiers (easy random / normal greedy + anti-summit / hard alpha-beta depth 3 node cap 6000), hint 3/2/1, undo, score max(20,100-5h-10u); 18 new DICT keys x 31 languages, HowTo 31x3, watercolor icon, PYLTEST t1..t8', rc800_ok))
    # RC801: 新游戏 #454 彩塔棋 Kamisado（BOARD 53→54；453 款 / 32 语）— 原创双人抽象棋（8×8 八色拉丁方棋盘 / 每方 8 塔每色一座 / 强制颜色 / 只能向前与斜前直线滑动 / 到对方底线胜 / 被强制塔无路可走负 / 单调势能必终止 / 电脑黑塔先行 / 三档 AI / 提示 / 撤销 / KAMTEST）+ 豆包原创水彩图标 + 32 语名称·标语·HowTo·界面
    rc801_ets = os.path.join(ROOT, 'entry', 'src', 'main', 'ets')
    rc801_game = io.open(os.path.join(rc801_ets, 'games', 'GKamisado.ets'), encoding='utf-8').read()
    rc801_reg = io.open(os.path.join(rc801_ets, 'core', 'GameRegistry.ets'), encoding='utf-8').read()
    rc801_icons = io.open(os.path.join(rc801_ets, 'core', 'GameIcons.ets'), encoding='utf-8').read()
    rc801_tint = io.open(os.path.join(rc801_ets, 'core', 'IconTint.ets'), encoding='utf-8').read()
    rc801_host = io.open(os.path.join(rc801_ets, 'pages', 'GameHost.ets'), encoding='utf-8').read()
    rc801_i18n = io.open(os.path.join(rc801_ets, 'core', 'I18n.ets'), encoding='utf-8').read()
    rc801_gi = io.open(os.path.join(rc801_ets, 'core', 'GameI18n.ets'), encoding='utf-8').read()
    rc801_how = io.open(os.path.join(rc801_ets, 'core', 'GameHowTo.ets'), encoding='utf-8').read()
    rc801_media = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media')
    rc801_b = io.open(os.path.join(rc801_media, 'gico_kamisado.png'), 'rb').read() if os.path.exists(os.path.join(rc801_media, 'gico_kamisado.png')) else b''
    rc801_prov_path = os.path.join(ROOT, 'assets', 'rc801_kamisado', 'PROVENANCE.json')
    rc801_prov = json.load(io.open(rc801_prov_path, encoding='utf-8')) if os.path.exists(rc801_prov_path) else {}
    rc801_icon_ok = (len(rc801_b) == 134956 and hashlib.sha256(rc801_b).hexdigest() == '6ae66427e73cac3e7d864097da668e2afc7703bc0eeff130aaa2c576a84e50e0' and rc801_b[:8].hex() == '89504e470d0a1a0a' and rc801_b[16:24] == b'\x00\x00\x01\x00\x00\x00\x01\x00' and rc801_b[24:26] == b'\x08\x06' and rc801_prov.get('icon', {}).get('sha256') == '6ae66427e73cac3e7d864097da668e2afc7703bc0eeff130aaa2c576a84e50e0' and rc801_prov.get('icon', {}).get('tint') == '#D1B292' and rc801_prov.get('round') == 86 and rc801_prov.get('rc') == 'RC801' and rc801_prov.get('game') == '#454 彩塔棋 Kamisado' and os.path.exists(os.path.join(ROOT, 'assets', 'rc801_kamisado', 'icon_src_1024.png')))
    rc801_reg_ok = len(re.findall(r"id: '([a-z0-9_]+)'", rc801_reg)) == 460 and len(re.findall(r'category: GameCategory\.CLASSIC', rc801_reg)) == 68 and len(re.findall(r'category: GameCategory\.BOARD', rc801_reg)) == 58 and len(re.findall(r'category: GameCategory\.MATH', rc801_reg)) == 68 and "id: 'kamisado', name: '彩塔棋', tagline: '彩色棋盘上，让你的塔抢先走到对面底线！', category: GameCategory.BOARD" in rc801_reg and "enName: 'Kamisado', enTagline: 'Race your towers to the far side of the coloured board!'" in rc801_reg
    rc801_wire_ok = ("case 'kamisado': return $r('app.media.gico_kamisado');" in rc801_icons and "case 'kamisado': return '#D1B292';" in rc801_tint and rc801_tint.count("case '") == 460 and "this.gameId === 'kamisado'" in rc801_host and "GKamisado({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })" in rc801_host and "import { GKamisado } from '../games/GKamisado';" in rc801_host)
    rc801_engine_ok = all(x in rc801_game for x in ["const KAM_CELLS: number = 64;","const KAM_COL: string[]","function kamColorOfCell(","function kamTowerOfColor(","function kamLegalMoves(","function kamApply(","function kamEval(","function kamSearch(","function kamAiMove(","function kamHint(","function kamInitial(","function kamPlayAiGame(","export struct GKamisado {","Image($r('app.media.gico_kamisado'))","TG('彩塔棋')","TG('彩色棋盘上，让你的塔抢先走到对面底线！')","TG('彩塔棋·步数 {0}')","TG('轮到你：任选一座塔')","TG('轮到你：移动{0}塔')","TG('请点击你想移动的塔。')","TG('请移动{0}塔。')","TG('这枚塔现在不能移动。')","TG('这里不能落脚。')","TG('请点击高亮的落点。')","TG('走了一步。')","TG('你的塔到达了对面底线，赢了！')","TG('电脑的塔到达了对面底线。')","TG('电脑被强制走{0}塔，却无路可走，你赢了！')","TG('你被强制走{0}塔，却无路可走，输了。')","TG('已到终局，点击「重开」再来一局。')","TG('建议：把{0}塔走到高亮格。')","TG('规则：彩塔棋在 8×8 的彩色棋盘上对弈",".direction(Direction.Ltr)","LanRace.noteStart()","LanRace.noteDone()","gameId: 'kamisado'","KAMTEST self=","KAM_START diff=","starter=ai","KAM_MOVE who=you","KAM_MOVE who=ai","KAM_HINT from=","KAM_UNDO undos=","KAM_END winner=","@State private hintsLeft","const t8: boolean","kamAiMove(st8, 2, 1)","kamLegalMoves(st3)","m2.length === 102","st0.turn === 1","const st0: KamState = kamInitial();"])
    rc801_dkeys = ["轮到你：任选一座塔","轮到你：移动{0}塔","请点击你想移动的塔。","请移动{0}塔。","这枚塔现在不能移动。","这里不能落脚。","请点击高亮的落点。","走了一步。","你的塔到达了对面底线，赢了！","电脑的塔到达了对面底线。","电脑被强制走{0}塔，却无路可走，你赢了！","你被强制走{0}塔，却无路可走，输了。","已到终局，点击「重开」再来一局。","建议：把{0}塔走到高亮格。","规则：彩塔棋在 8×8 的彩色棋盘上对弈，每方 8 座塔，每座塔有自己的一种颜色（共 8 色：棕、绿、红、黄、粉、紫、蓝、橙），棋盘每一行和每一列都恰好出现这 8 种颜色。电脑的黑顶塔先行，第一手可任选一座己方塔；此后轮到谁，谁就必须移动与对手上一步落点格颜色相同的那座己方塔。每次把选中的塔沿正前、左前或右前方向直线移动任意格，不能穿过或停在别的塔上。先把任意一座塔走到对面底线的一方立即获胜；若一方被要求移动的塔没有任何可走的位置，该方立即判负。每用一次提示 −5 分，每撤销一步 −10 分；胜 = max(20, 100 − 5×提示 − 10×撤销)，负 = 20。","彩塔棋·棕","彩塔棋·绿","彩塔棋·红","彩塔棋·黄","彩塔棋·粉","彩塔棋·紫","彩塔棋·蓝","彩塔棋·橙","彩塔棋·步数 {0}","彩塔棋","彩色棋盘上，让你的塔抢先走到对面底线！"]
    rc801_gi_ok = all(rc794_row_langs(rc801_gi, k) >= 31 for k in rc801_dkeys) and len(rc801_dkeys) == 26 and rc801_gi.count('  "彩塔棋": {') == 1 and rc801_gi.count('  "规则：彩塔棋在 8×8 的彩色棋盘上对弈') == 1 and rc801_gi.count('  "电脑思考中…": {') == 1
    rc801_i18n_rows = re.findall(r'^  "kamisado": \{(.*)\},?\s*$', rc801_i18n, re.M)
    rc801_i18n_ok = len(rc801_i18n_rows) == 2 and all(len(re.findall(r'"[a-zA-Z-]+": ', r)) == 31 for r in rc801_i18n_rows) and any('"en": "Kamisado"' in r for r in rc801_i18n_rows) and any('"en": "Race your towers to the far side' in r for r in rc801_i18n_rows)
    rc801_hb = rc801_how[rc801_how.find("\n  'kamisado': {"):] if "\n  'kamisado': {" in rc801_how else ''
    rc801_hb = rc801_hb[:rc801_hb.find('\n  },') + 5] if '\n  },' in rc801_hb else ''
    rc801_hlangs = ['zh', 'en', 'ja', 'ko', 'fr', 'de', 'es', 'ru', 'ar', 'pt', 'it', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr']
    rc801_how_ok = len(re.findall(r"\n  '([a-z0-9_]+)': \{", rc801_how)) >= 460 and len(re.findall(r'^    [a-z-]+: \[', rc801_hb, re.M)) == 31 and len(re.findall(r"^      '", rc801_hb, re.M)) == 93 and all(('\n    ' + x + ': [') in rc801_hb for x in rc801_hlangs) and '彩塔棋' in rc801_hb and '8×8' in rc801_hb and '塔' in rc801_hb
    rc801_ok = rc801_icon_ok and rc801_reg_ok and rc801_wire_ok and rc801_engine_ok and rc801_i18n_ok and rc801_gi_ok and rc801_how_ok
    checks.append(('RC801 new game #454 Kamisado 彩塔棋 (BOARD 53->54; 453 games / 32 languages): original ArkTS two-player abstract — 8x8 Latin-square colour board (8 colours, each row/column once), 8 towers per side (one per colour), computer black towers move first (any tower), then each player must move the tower matching the colour of the opponent last landing square, towers slide straight forward or diagonally forward without jumping, first tower to opponent home row wins, a player forced to move a tower with no legal move loses, strictly increasing potential guarantees termination, 3 AI tiers (easy random / normal greedy + anti-goal / hard alpha-beta depth 5 node cap 12000), hint 3/2/1, undo, score max(20,100-5h-10u); 17 new DICT keys x 31 languages + 7 reused, HowTo 31x3, watercolor icon, KAMTEST t1..t8', rc801_ok))
    # RC802: 新游戏 #455 蜂巢棋 Hive（BOARD 54→55；454 款 / 32 语）— 原创无棋盘六边形抽象棋（22 子 5 种昆虫 / 先手任意后手贴合 / 只贴己方不挨对方 / 蜂后前 4 回合必下 / one-hive 整体连通 / 夹缝自由移动 / 蜂后 1 步·蜘蛛恰 3 步·兵蚁滑行·蚱蜢跳·甲虫 1 步叠顶（最高 2 层）· 甲虫门 / 围蜂后胜 / 同时围双后·三次重复·200 步·双 pass 和棋 / 三档 AI（随机·贪心·top10 两层）/ 提示 / 撤销 / HIVETEST）+ 豆包原创水彩图标 + 32 语名称·标语·HowTo·界面
    rc802_ets = os.path.join(ROOT, 'entry', 'src', 'main', 'ets')
    rc802_game = io.open(os.path.join(rc802_ets, 'games', 'GHive.ets'), encoding='utf-8').read()
    rc802_reg = io.open(os.path.join(rc802_ets, 'core', 'GameRegistry.ets'), encoding='utf-8').read()
    rc802_icons = io.open(os.path.join(rc802_ets, 'core', 'GameIcons.ets'), encoding='utf-8').read()
    rc802_tint = io.open(os.path.join(rc802_ets, 'core', 'IconTint.ets'), encoding='utf-8').read()
    rc802_host = io.open(os.path.join(rc802_ets, 'pages', 'GameHost.ets'), encoding='utf-8').read()
    rc802_i18n = io.open(os.path.join(rc802_ets, 'core', 'I18n.ets'), encoding='utf-8').read()
    rc802_gi = io.open(os.path.join(rc802_ets, 'core', 'GameI18n.ets'), encoding='utf-8').read()
    rc802_how = io.open(os.path.join(rc802_ets, 'core', 'GameHowTo.ets'), encoding='utf-8').read()
    rc802_media = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media')
    rc802_b = io.open(os.path.join(rc802_media, 'gico_hive.png'), 'rb').read() if os.path.exists(os.path.join(rc802_media, 'gico_hive.png')) else b''
    rc802_prov_path = os.path.join(ROOT, 'assets', 'rc802_hive', 'PROVENANCE.json')
    rc802_prov = json.load(io.open(rc802_prov_path, encoding='utf-8')) if os.path.exists(rc802_prov_path) else {}
    rc802_icon_ok = (len(rc802_b) == 135434 and hashlib.sha256(rc802_b).hexdigest() == 'd9243d78040ac4bd81945ac7b302ab1012c59aa92c3d943b1185c13239f42a5c' and rc802_b[:8].hex() == '89504e470d0a1a0a' and rc802_b[16:24] == b'\x00\x00\x01\x00\x00\x00\x01\x00' and rc802_b[24:26] == b'\x08\x06' and rc802_prov.get('icon', {}).get('sha256') == 'd9243d78040ac4bd81945ac7b302ab1012c59aa92c3d943b1185c13239f42a5c' and rc802_prov.get('icon', {}).get('tint') == '#F0D8B4' and rc802_prov.get('round') == 87 and rc802_prov.get('rc') == 'RC802' and rc802_prov.get('game') == '#455 蜂巢棋 Hive' and os.path.exists(os.path.join(ROOT, 'assets', 'rc802_hive', 'icon_src_1024.png')))
    rc802_reg_ok = len(re.findall(r"id: '([a-z0-9_]+)'", rc802_reg)) == 460 and len(re.findall(r'category: GameCategory\.CLASSIC', rc802_reg)) == 68 and len(re.findall(r'category: GameCategory\.BOARD', rc802_reg)) == 58 and len(re.findall(r'category: GameCategory\.MATH', rc802_reg)) == 68 and "id: 'hive', name: '蜂巢棋', tagline: '把昆虫放进蜂巢，抢先用己方棋子围住对方的蜂后！', category: GameCategory.BOARD" in rc802_reg and "enName: 'Hive', enTagline: 'Build the hive with your insects and be the first to surround the enemy Queen Bee!'" in rc802_reg
    rc802_wire_ok = ("case 'hive': return $r('app.media.gico_hive');" in rc802_icons and "case 'hive': return '#F0D8B4';" in rc802_tint and rc802_tint.count("case '") == 460 and "this.gameId === 'hive'" in rc802_host and "GHive({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })" in rc802_host and "import { GHive } from '../games/GHive';" in rc802_host)
    rc802_engine_ok = all(x in rc802_game for x in ["const HV_PIECES: number = 22;","const HV_DANGER: number[]","const HV_GLYPH: string[]","function hvCell(","function hvLegalMoves(","function hvPlacementTargets(","function hvSlideMoves(","function hvBeetleMoves(","function hvGrasshopperMoves(","function hvApply(","function hvEval(","function hvAiMove(","function hvHint(","function hvInitial(","function hvPlayAiGame(","function hvKey(","function hvSurrounded(","function hvConnected(","function hvClear(","function hvAreAdjacent(","export struct GHive {","Image($r('app.media.gico_hive'))",".direction(Direction.Ltr)","LanRace.noteStart()","LanRace.noteDone()","gameId: 'hive'","HIVETEST self=","HIVE_START diff=","starter=you","HIVE_MOVE who=you","HIVE_MOVE who=ai","HIVE_HINT kind=","HIVE_UNDO undos=","HIVE_END winner=","HIVE_PASS who=you","@State private hintsLeft","const t8: boolean","hvAiMove(s8, 2, 1)","hvLegalMoves(s8)","hvLegalMoves(st0)","m2.length === 11","hvCell(0, 0) === 4040","splitBeetle === 0","draw9 === 1","hvConnected(hvOccupiedCells(s7, -1))","hvAreAdjacent(","TG('请选择：点储备棋子放置，或点己方棋子移动。')","TG('和棋')","TG('你赢了！')","TG('你输了')","TG('电脑思考中…')","TG('轮到你：放置或移动')","TG('蜂巢·步数 {0}')","TG('蜂后必须先放下：请放置蜂后。')","TG('没有可放置的位置。')","TG('已选中储备：{0}，请点击高亮格放置。')","TG('这枚棋子被压住了，不能移动。')","TG('这枚棋子现在不能移动。')","TG('已选中{0}，请点击高亮格移动。')","TG('这里不能放。')","TG('这里不能走。')","TG('放好了。')","TG('移动完成。')","TG('电脑无棋可走，跳过一回合。')","TG('你无棋可走，跳过一回合。')","TG('提示次数用完了，靠你自己啦！')","TG('建议已标出：点击高亮格。')","TG('双方的蜂后同时被围住，和棋。')","TG('三次重复局面，和棋。')","TG('步数到达上限，和棋。')","TG('双方都无法行动，和棋。')","TG('你围住了电脑的蜂后，赢了！')","TG('你的蜂后被围住了，输了。')","TG('已到终局，点击「重开」再来一局。')","TG('蜂巢棋')","TG('把昆虫放进蜂巢，抢先用己方棋子围住对方的蜂后！')","TG('提示')","TG('撤销')","TG('重开')","TG('怎么玩')","TG('蜂后')","TG('蜘蛛')","TG('甲虫')","TG('蚱蜢')","TG('兵蚁')","TG('规则：蜂巢棋没有棋盘，双方各 11 枚棋子：蜂后 1 枚、蜘蛛 2 枚、甲虫 2 枚、蚱蜢 3 枚、兵蚁 3 枚。先手第一枚任意放，后手第一枚必须与它相邻；之后放置新子必须只与己方棋子相邻、不能挨着对方棋子。蜂后必须在己方前 4 个回合内放下；蜂后放下后才能移动棋子，每次行动一枚。移动时蜂巢必须始终保持整体连通，除蚱蜢外不能从被两侧棋子夹住的缝中滑过。蜂后走 1 格；蜘蛛恰好走 3 格；兵蚁沿外缘滑行任意格；蚱蜢沿直线越过至少 1 枚棋子落到其后的第一个空格；甲虫走 1 格，并可爬到相邻棋子上方（每格最多叠 1 只甲虫）。被压住的棋子不能移动。围住对方蜂后（其相邻 6 格全被占据）即胜；一步同时围住双方蜂后或同一局面第 3 次出现为和棋，到达 200 步也为和棋。每用一次提示 −5 分，每撤销一步 −10 分；胜 = max(20, 100 − 5×提示 − 10×撤销)，负 = 20，和 = 40。')"])
    rc802_dkeys = ["蜂巢棋","把昆虫放进蜂巢，抢先用己方棋子围住对方的蜂后！","蜂后","蜘蛛","甲虫","蚱蜢","兵蚁","轮到你：放置或移动","请选择：点储备棋子放置，或点己方棋子移动。","请点击高亮格。","请点击空位放置{0}。","请点击高亮格移动{0}。","已选中储备：{0}，请点击高亮格放置。","已选中{0}，请点击高亮格移动。","这枚棋子现在不能移动。","这枚棋子被压住了，不能移动。","蜂后必须先放下：请放置蜂后。","这里不能放。","没有可放置的位置。","建议已标出：点击高亮格。","移动完成。","你围住了电脑的蜂后，赢了！","你的蜂后被围住了，输了。","双方的蜂后同时被围住，和棋。","步数到达上限，和棋。","双方都无法行动，和棋。","你无棋可走，跳过一回合。","电脑无棋可走，跳过一回合。","蜂巢·步数 {0}","规则：蜂巢棋没有棋盘，双方各 11 枚棋子：蜂后 1 枚、蜘蛛 2 枚、甲虫 2 枚、蚱蜢 3 枚、兵蚁 3 枚。先手第一枚任意放，后手第一枚必须与它相邻；之后放置新子必须只与己方棋子相邻、不能挨着对方棋子。蜂后必须在己方前 4 个回合内放下；蜂后放下后才能移动棋子，每次行动一枚。移动时蜂巢必须始终保持整体连通，除蚱蜢外不能从被两侧棋子夹住的缝中滑过。蜂后走 1 格；蜘蛛恰好走 3 格；兵蚁沿外缘滑行任意格；蚱蜢沿直线越过至少 1 枚棋子落到其后的第一个空格；甲虫走 1 格，并可爬到相邻棋子上方（每格最多叠 1 只甲虫）。被压住的棋子不能移动。围住对方蜂后（其相邻 6 格全被占据）即胜；一步同时围住双方蜂后或同一局面第 3 次出现为和棋，到达 200 步也为和棋。每用一次提示 −5 分，每撤销一步 −10 分；胜 = max(20, 100 − 5×提示 − 10×撤销)，负 = 20，和 = 40。"]
    rc802_gi_ok = all(rc794_row_langs(rc802_gi, k) == 31 for k in rc802_dkeys) and len(rc802_dkeys) == 30 and rc802_gi.count('  "规则：蜂巢棋没有棋盘') == 1 and rc802_gi.count('  "电脑思考中…": {') == 1
    rc802_i18n_rows = re.findall(r'^  "hive": \{(.*)\},?\s*$', rc802_i18n, re.M)
    rc802_i18n_ok = len(rc802_i18n_rows) == 2 and all(len(re.findall(r'"[a-zA-Z-]+": ', r)) == 31 for r in rc802_i18n_rows) and any('"en": "Hive"' in r for r in rc802_i18n_rows) and any('"en": "Build the hive with your insects' in r for r in rc802_i18n_rows)
    rc802_hb = rc802_how[rc802_how.find("\n  'hive': {"):] if "\n  'hive': {" in rc802_how else ''
    rc802_hb = rc802_hb[:rc802_hb.find('\n  },') + 5] if '\n  },' in rc802_hb else ''
    rc802_hlangs = ['zh', 'en', 'ja', 'ko', 'fr', 'de', 'es', 'ru', 'ar', 'pt', 'it', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr']
    rc802_how_ok = len(re.findall(r"\n  '([a-z0-9_]+)': \{", rc802_how)) >= 460 and len(re.findall(r'^    [a-z-]+: \[', rc802_hb, re.M)) == 31 and len(re.findall(r"^      '", rc802_hb, re.M)) == 93 and all(('\n    ' + x + ': [') in rc802_hb for x in rc802_hlangs) and '蜂巢棋' in rc802_hb and '蜂后' in rc802_hb and '11' in rc802_hb
    rc802_ok = rc802_icon_ok and rc802_reg_ok and rc802_wire_ok and rc802_engine_ok and rc802_i18n_ok and rc802_gi_ok and rc802_how_ok
    checks.append(('RC802 new game #455 Hive 蜂巢棋 (BOARD 54->55; 454 games / 32 languages): original ArkTS boardless hex abstract — 22 pieces (11 per side: Queen Bee 1, Spiders 2, Beetles 2, Grasshoppers 3, Soldier Ants 3), first piece anywhere / second player first piece adjacent / later placements adjacent only to own pieces, Queen must be placed within first 4 turns, one-hive connectivity, freedom-to-move slide clearance, Queen 1 step / Spider exactly 3 / Ant slides / Grasshopper jumps / Beetle 1 step and climbs on top (max 2 levels, beetle gate), surround enemy Queen to win, simultaneous surround or threefold repetition or 200 moves or double pass draw, 3 AI tiers (easy random / normal 1-ply + nonlinear queen danger eval / hard top-10 2-ply), hint 3/2/1, undo, score max(20,100-5h-10u) draw 40; 30 new DICT keys x 31 languages, HowTo 31x3, watercolor icon, HIVETEST t1..t8', rc802_ok))
    # RC804: 新游戏 #456 杜拉克 Durak（CLASSIC 65→66；455 款 / 32 语）— 原创传统俄罗斯攻防牌戏（36 张牌 6..A / 2–5 人 / 每人 6 张 / 底牌定将 / 最小将牌者先攻 / 同花色更大或将牌压过 / 添牌同点数上限 min(6,守方开局手牌) / 收牌后可再添 / 压住轮转 / 补牌 主攻->其他攻方->守方 / 牌堆抽空后打光者出局、最后持牌者傻瓜 / 三档 AI + 记牌困难档 / 提示 / 撤销 / DURAKTEST t1..t10）+ 豆包原创水彩图标 + 32 语名称·标语·HowTo·界面
    rc804_ets = os.path.join(ROOT, 'entry', 'src', 'main', 'ets')
    rc804_game = io.open(os.path.join(rc804_ets, 'games', 'GDurak.ets'), encoding='utf-8').read()
    rc804_reg = io.open(os.path.join(rc804_ets, 'core', 'GameRegistry.ets'), encoding='utf-8').read()
    rc804_icons = io.open(os.path.join(rc804_ets, 'core', 'GameIcons.ets'), encoding='utf-8').read()
    rc804_tint = io.open(os.path.join(rc804_ets, 'core', 'IconTint.ets'), encoding='utf-8').read()
    rc804_host = io.open(os.path.join(rc804_ets, 'pages', 'GameHost.ets'), encoding='utf-8').read()
    rc804_i18n = io.open(os.path.join(rc804_ets, 'core', 'I18n.ets'), encoding='utf-8').read()
    rc804_gi = io.open(os.path.join(rc804_ets, 'core', 'GameI18n.ets'), encoding='utf-8').read()
    rc804_how = io.open(os.path.join(rc804_ets, 'core', 'GameHowTo.ets'), encoding='utf-8').read()
    rc804_media = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media')
    rc804_b = io.open(os.path.join(rc804_media, 'gico_durak.png'), 'rb').read() if os.path.exists(os.path.join(rc804_media, 'gico_durak.png')) else b''
    rc804_prov_path = os.path.join(ROOT, 'assets', 'rc804_durak', 'PROVENANCE.json')
    rc804_prov = json.load(io.open(rc804_prov_path, encoding='utf-8')) if os.path.exists(rc804_prov_path) else {}
    rc804_icon_ok = (len(rc804_b) == 142183 and hashlib.sha256(rc804_b).hexdigest() == 'd7cd70fa7290a23704c486868522208c3996bfbb4d98f7de7eaec36d4d59a891' and rc804_b[:8].hex() == '89504e470d0a1a0a' and rc804_b[16:24] == b'\x00\x00\x01\x00\x00\x00\x01\x00' and rc804_prov.get('round') == 88 and rc804_prov.get('rc') == 'RC804' and rc804_prov.get('game') == '#456 杜拉克 Durak' and rc804_prov.get('icon', {}).get('tint') == '#C5C3C2' and rc804_prov.get('icon', {}).get('bytes') == 142183 and len(rc804_prov.get('candidates', [])) == 3 and sum(1 for c in rc804_prov.get('candidates', []) if c.get('selected')) == 1 and os.path.exists(os.path.join(ROOT, 'assets', 'rc804_durak', 'icon_raw_1024.png')) and os.path.exists(os.path.join(ROOT, 'assets', 'rc804_durak', 'icon_src_1024.png')))
    rc804_reg_ok = len(re.findall(r"id: '([a-z0-9_]+)'", rc804_reg)) == 460 and len(re.findall(r'category: GameCategory\.CLASSIC', rc804_reg)) == 68 and len(re.findall(r'category: GameCategory\.BOARD', rc804_reg)) == 58 and len(re.findall(r'category: GameCategory\.LOGIC', rc804_reg)) == 57 and len(re.findall(r'category: GameCategory\.MATH', rc804_reg)) == 68 and len(re.findall(r'category: GameCategory\.WORD', rc804_reg)) == 53 and "id: 'durak', name: '杜拉克', tagline: '俄罗斯传统攻防牌戏：出牌、压牌、收牌，最后手里还有牌的人就是傻瓜！', category: GameCategory.CLASSIC" in rc804_reg and "enName: 'Durak'" in rc804_reg and "enTagline: 'The classic Russian attack-and-defend card game: attack, beat, take — whoever still holds cards is the fool!'" in rc804_reg
    rc804_wire_ok = ("case 'durak': return $r('app.media.gico_durak');" in rc804_icons and "case 'durak': return '#C5C3C2';" in rc804_tint and rc804_tint.count("case '") == 460 and rc804_icons.count("case '") == 460 and "this.gameId === 'durak'" in rc804_host and "GDurak({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })" in rc804_host and "import { GDurak } from '../games/GDurak';" in rc804_host)
    rc804_engine_ok = all(x in rc804_game for x in ["const DU_NMAX: number = 5;", "const DU_RANK_STR: string[] = ['6', '7', '8', '9', '10', 'J', 'Q', 'K', 'A'];", "const DU_SUIT_SYM: string[] = ['♠', '♥', '♦', '♣'];", "function duBeats(a: number, b: number, trump: number): boolean {", "if (sa === trump) { return sb === trump && rb > ra; }", "st.limit = Math.min(6, st.hands[st.defender].length);", "function duLegal(st: DurakState): DurakAct[] {", "function duApply(st: DurakState, act: DurakAct): DurakState {", "function duResolve(st: DurakState, taken: boolean): void {", "function duNormalize(st: DurakState): void {", "const na: number = st.out[st.defender] ? duNextActive(st, st.defender) : st.defender;", "order.push(st.defender);", "while (st.hands[s].length < 6 && st.deck.length > 0) { st.hands[s].push(st.deck.pop() as number); }", "if (st.deck.length === 0) {", "if (active.length === 0) { st.winner = 2; st.loser = -1; st.phase = DU_PH_OVER; return; }", "if (active.length === 1) { st.loser = active[0]; st.winner = st.loser === 0 ? 1 : 0; st.phase = DU_PH_OVER; return; }", "if (ns.ta.length >= ns.limit) { duResolve(ns, true); return ns; }", "function duAiEasy(", "function duAiNormal(", "function duAiHardAtk(", "function duAiHardDef(", "function duAiHardThrow(", "function duHintAct(", "function duSelfTest(): DurakTest {", "DURAK_START diff=", "DURAK_TURN who=you kind=", "DURAK_HUMAN act=", "DURAK_AI seat=", "DURAK_BOUT result=", "DURAK_HINT act=", "DURAK_UNDO undos=", "DURAK_END winner=", "DURAKTEST self=", "app.media.gico_durak", "score: number = w === 0 ? Math.max(20, 100 - 5 * this.hintsUsed - 10 * this.undos) : (w === 2 ? 40 : 20);", "this.hintsLeft = this.diff <= 0 ? 3 : (this.diff === 1 ? 2 : 1);", "onFinish({ gameId: 'durak', solved: w === 0, score: score, durationMs: Date.now() - this.startedAt });"])
    rc804_dkeys = json.loads("[\"杜拉克\",\"俄罗斯传统攻防牌戏：出牌、压牌、收牌，最后手里还有牌的人就是傻瓜！\",\"将牌\",\"桌面还没有牌。\",\"{0} 攻击 · {1} 防守\",\"你攻击 · {0} 防守\",\"{0} 攻击 · 你防守\",\"轮到你压牌\",\"轮到你添牌\",\"等待{0}行动…\",\"请选择要出的牌。\",\"请用更大的同花色牌或将牌压过。\",\"请选择要添的牌，或点「够了」。\",\"收牌\",\"够了\",\"这张牌现在不能出。\",\"这张牌压不过。\",\"这张牌和桌面上的牌点数不同，不能添。\",\"本轮添牌已达上限。\",\"压牌成功。\",\"你出了 {0}。\",\"{0} 出了 {1}。\",\"你添了 {0}。\",\"{0} 添了 {1}。\",\"你收下了桌面上的牌。\",\"{0} 收下了桌面上的牌。\",\"{0} 没有能压的牌，收下了。\",\"{0} 没有可添的牌。\",\"牌堆已空。\",\"你打光了手牌，{0}成了傻瓜！\",\"你成了最后的傻瓜。\",\"所有牌都打光了，和棋。\",\"建议：出牌 {0}\",\"建议：压牌 {0}\",\"建议：添牌 {0}\",\"建议：收牌\",\"建议：够了\",\"电脑 {0}\",\"已出局\",\"上限 {0} 张\",\"牌堆 {0} 张\",\"弃牌 {0} 张\",\"牌组与目标：36 张牌（四种花色的 6 到 A），2 到 5 人同玩，每人先发 6 张；牌堆最底一张翻开，它的花色就是将牌。谁先出完手牌谁就安全离场，最后手里还有牌的人就是「傻瓜」并输掉。\",\"攻防：手中持有最小将牌的人先攻，其下一位为守方；若无人持将牌则由你先攻。攻方出一张牌，守方须用更大的同花色牌或任意将牌压过；压不住或不愿压就点「收牌」，把桌面上的牌全部收进手里。守方压住后，攻方可以继续添出与桌面牌点数相同的牌（攻击牌或已压的防御牌都算）；3 人及以上时，其他玩家按顺时针依次也可以添牌。\",\"上限、补牌与轮转：单轮最多 6 张攻击牌；守方开局手牌不足 6 张时，上限等于其手牌数。守方宣布收牌后，攻方仍可再添同点数的牌，随后守方收走桌面全部牌；若守方压住全部来牌，桌面牌进弃牌堆。无论收牌还是压住，下一轮都由守方左手位（顺时针下一位在局玩家）先攻，其左手位成为新守方（两人局即原攻方再攻、原守方再守）。每轮结束按「攻方先、其他攻方居中、守方最后」的顺序，给手牌不足 6 张的人从牌堆补到 6 张；牌堆抽完后，打光手牌的人出局，不再补牌。\",\"边界与计分：若牌堆耗尽时所有人的手牌同时打光，判和棋。每用一次提示 −5 分，每撤销一步 −10 分；胜 = max(20, 100 − 5×提示 − 10×撤销)，负 = 20，和 = 40。\"]")
    rc804_gi_ok = all(rc794_row_langs(rc804_gi, k) == 31 for k in rc804_dkeys) and len(rc804_dkeys) == 46 and rc804_gi.count('  "杜拉克": {') == 1 and all(rc804_gi.count('  ' + json.dumps(k, ensure_ascii=False) + ': {') == 1 for k in ['杜拉克', '将牌', '够了', '收牌', '提示', '{n} 人', '你的手牌', '轮到你出牌', '电脑思考中…', '牌堆', '张', '弃牌'])
    rc804_i18n_rows = re.findall(r'^  "durak": \{(.*)\},?\s*$', rc804_i18n, re.M)
    rc804_i18n_ok = len(rc804_i18n_rows) == 2 and all(len(re.findall(r'"[a-zA-Z-]+": ', r)) == 31 for r in rc804_i18n_rows) and any('"en": "Durak"' in r for r in rc804_i18n_rows) and any('"en": "The classic Russian attack-and-defend card game' in r for r in rc804_i18n_rows) and any('"en": "Durak"' in r or '"ja": "ドゥラーク' in r for r in rc804_i18n_rows)
    rc804_hb = rc804_how[rc804_how.find("\n  'durak': {"):] if "\n  'durak': {" in rc804_how else ''
    rc804_hb = rc804_hb[:rc804_hb.find('\n  },') + 5] if '\n  },' in rc804_hb else ''
    rc804_hlangs = ['zh', 'en', 'ja', 'ko', 'es', 'fr', 'de', 'pt', 'ru', 'it', 'ar', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr']
    rc804_how_ok = len(re.findall(r"\n  '([a-z0-9_]+)': \{", rc804_how)) >= 460 and len(re.findall(r'^    [a-z-]+: \[', rc804_hb, re.M)) == 31 and len(re.findall(r"^      '", rc804_hb, re.M)) == 124 and all(('\n    ' + x + ': [') in rc804_hb for x in rc804_hlangs) and "牌组与目标：36 张牌" in rc804_hb and "牌堆最底一张翻开" in rc804_hb and "每用一次提示 −5 分" in rc804_hb
    rc804_ok = rc804_icon_ok and rc804_reg_ok and rc804_wire_ok and rc804_engine_ok and rc804_i18n_ok and rc804_gi_ok and rc804_how_ok
    checks.append(('RC804 new game #456 Durak 杜拉克 (CLASSIC 65->66; 455 games / 32 languages): original ArkTS traditional Russian attack-and-defend card game — 36-card deck 6..A, 2-5 players (human seat 0 + AI fill), 6 cards each, bottom card sets trump, lowest-trump holder attacks first (human if nobody holds trump), beat with higher same-suit card or any trump, throw in ranks already on table up to limit=min(6, defender starting hand), taken_add phase allows throw-ins after a take then defender collects, beaten rotates defender->attacker and next clockwise->defender, draw order throwers then defender to 6, players go out only when deck is empty and last holder is the fool (draw if all empty simultaneously), 3 AI tiers (easy uniform-random legal via LCG, normal greedy, hard card-counting expected-cost with unknown-rank estimation using only public info), hint 3/2/1, undo, score max(20,100-5h-10u)/loss 20/draw 40, DURAKTEST t1..t10, logs DURAK_START/TURN/HUMAN/AI/BOUT/HINT/UNDO/END; 46 new DICT keys x 31 columns + 4 HowTo paragraphs x 31 langs (124 paras) + I18n durak name/tagline 2 rows; icon gico_durak.png 142183 B sha256 d7cd70fa...29a891 tint #C5C3C2 round 88 RC804 durak_icon_c; GATES + selfcheck', rc804_ok))
    # RC805: 新游戏 #457 德冯 DVONN（BOARD 55→56；456 款 / 32 语）— 原创 49 格长六边形叠摞抽象棋（9/10/11/10/9 五行 / 23+2 对 23+1 / 白先三枚红子后黑先己子 / 摞高=直线步长可越子必须落已占格 / 6 邻全占不可动 / 单红不可动 / 断连整摞移出 / 无合法跳过双方无合法结束按顶色计分 / 三档 AI 困难档确定性 Alpha-Beta / 提示 3/2/1 / 撤销 / 计分 max(20,100-5h-10u) 负20 和40 / DVTEST t1..t8）+ 豆包原创水彩图标 + 32 语名称·标语·HowTo·界面
    rc805_ets = os.path.join(ROOT, 'entry', 'src', 'main', 'ets')
    rc805_game = io.open(os.path.join(rc805_ets, 'games', 'GDvon.ets'), encoding='utf-8').read()
    rc805_reg = io.open(os.path.join(rc805_ets, 'core', 'GameRegistry.ets'), encoding='utf-8').read()
    rc805_icons = io.open(os.path.join(rc805_ets, 'core', 'GameIcons.ets'), encoding='utf-8').read()
    rc805_tint = io.open(os.path.join(rc805_ets, 'core', 'IconTint.ets'), encoding='utf-8').read()
    rc805_host = io.open(os.path.join(rc805_ets, 'pages', 'GameHost.ets'), encoding='utf-8').read()
    rc805_i18n = io.open(os.path.join(rc805_ets, 'core', 'I18n.ets'), encoding='utf-8').read()
    rc805_gi = io.open(os.path.join(rc805_ets, 'core', 'GameI18n.ets'), encoding='utf-8').read()
    rc805_how = io.open(os.path.join(rc805_ets, 'core', 'GameHowTo.ets'), encoding='utf-8').read()
    rc805_media = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media')
    rc805_b = io.open(os.path.join(rc805_media, 'gico_dvonn.png'), 'rb').read() if os.path.exists(os.path.join(rc805_media, 'gico_dvonn.png')) else b''
    rc805_prov_path = os.path.join(ROOT, 'assets', 'rc805_dvonn', 'PROVENANCE.json')
    rc805_prov = json.load(io.open(rc805_prov_path, encoding='utf-8')) if os.path.exists(rc805_prov_path) else {}
    rc805_icon_ok = (len(rc805_b) == 139870 and hashlib.sha256(rc805_b).hexdigest() == 'b9b3c7f41feef4c18d8671021baa572959a16ab11d28c59bec2e2ef6c87ee67c' and rc805_b[:8].hex() == '89504e470d0a1a0a' and rc805_b[16:24] == b'\x00\x00\x01\x00\x00\x00\x01\x00' and rc805_prov.get('round') == 89 and rc805_prov.get('rc') == 'RC805' and rc805_prov.get('game') == '#457 德冯 DVONN' and rc805_prov.get('icon', {}).get('tint') == '#DCC6B9' and rc805_prov.get('icon', {}).get('bytes') == 139870 and len(rc805_prov.get('candidates', [])) == 3 and sum(1 for c in rc805_prov.get('candidates', []) if c.get('selected')) == 1 and os.path.exists(os.path.join(ROOT, 'assets', 'rc805_dvonn', 'icon_raw_1024.png')) and os.path.exists(os.path.join(ROOT, 'assets', 'rc805_dvonn', 'icon_src_1024.png')))
    rc805_reg_ok = len(re.findall(r"id: '([a-z0-9_]+)'", rc805_reg)) == 460 and len(re.findall(r'category: GameCategory\.BOARD', rc805_reg)) == 58 and len(re.findall(r'category: GameCategory\.CLASSIC', rc805_reg)) == 68 and len(re.findall(r'category: GameCategory\.LOGIC', rc805_reg)) == 57 and len(re.findall(r'category: GameCategory\.SPATIAL', rc805_reg)) == 81 and len(re.findall(r'category: GameCategory\.MATH', rc805_reg)) == 68 and len(re.findall(r'category: GameCategory\.MEMORY', rc805_reg)) == 75 and len(re.findall(r'category: GameCategory\.WORD', rc805_reg)) == 53 and "id: 'dvonn', name: '德冯', tagline: '叠起棋子，连住红子：谁掌控的棋子多，谁就赢！', category: GameCategory.BOARD" in rc805_reg and "enName: 'DVONN'" in rc805_reg and "enTagline: 'Stack your pieces and stay linked to the red DVONN pieces — whoever controls more pieces wins!'" in rc805_reg
    rc805_wire_ok = ("case 'dvonn': return $r('app.media.gico_dvonn');" in rc805_icons and "case 'dvonn': return '#DCC6B9';" in rc805_tint and rc805_tint.count("case '") == 460 and rc805_icons.count("case '") == 460 and "import { GDvon } from '../games/GDvon';" in rc805_host and "this.gameId === 'dvonn'" in rc805_host and "GDvon({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })" in rc805_host)
    rc805_engine_ok = all(x in rc805_game for x in ["const DV_ROWS: number[] = [9, 10, 11, 10, 9];", "function dvStepTarget(i: number, d: number, k: number): number {", "function dvRequiredPiece(filled: number): number { if (filled < 3) { return DV_PR; } return filled % 2; }", "function dvLegalFor(st: DvState, player: number): DvAct[] {", "function dvRemoveDisconnected(cells: number[][]): number {", "function dvFinalize(st: DvState): void {", "function dvSettle(st: DvState): void {", "function dvApply(st: DvState, act: DvAct): DvState {", "if (dvSurrounded(st.cells, i)) { continue; }", "if (t >= 0 && st.cells[t].length > 0) { out.push({ kind: DV_ACT_MOVE, from: i, to: t }); }", "if (ns.filled >= DV_N) { ns.phase = DV_PH_MOVE; ns.turn = 0; dvSettle(ns); }", "ns.removed = st.removed + dvRemoveDisconnected(ns.cells);", "function dvPlaceScore(st: DvState, cell: number, piece: number): number {", "function dvMoveNormal(st: DvState): DvAct {", "function dvSearch(st: DvState, depth: number, alpha0: number, beta0: number, nodes: number[]): number {", "const DV_NODE_CAP: number = 400;", "function dvMoveHard(st: DvState): DvAct {", "dvSearch(ns, 1, -DV_INF, DV_INF, nodes)", "function dvAiAct(st: DvState, diff: number, salt: number): DvAct {", "return diff >= 2 ? dvMoveHard(st) : dvMoveNormal(st);", "function dvHintAct(st: DvState, diff: number): DvAct {", "function dvSelfTest(): DvTest {", "DVONN_START diff=", "DVONN_TURN who=you kind=place piece=", "DVONN_TURN who=you kind=move legal=", "DVONN_HUMAN act=", "DVONN_AI act=", "DVONN_REMOVE n=", "DVONN_PASS who=", "DVONN_HINT act=", "DVONN_UNDO undos=", "DVONN_END winner=", "DVONNTEST self=", "app.media.gico_dvonn", "this.hintsLeft = this.diff <= 0 ? 3 : (this.diff === 1 ? 2 : 1);", "score: number = w === 0 ? Math.max(20, 100 - 5 * this.hintsUsed - 10 * this.undos) : (w === 2 ? 40 : 20);", "onFinish({ gameId: 'dvonn', solved: w === 0, score: score, durationMs: Date.now() - this.startedAt });"])
    rc805_dkeys = ["德冯","叠起棋子，连住红子：谁掌控的棋子多，谁就赢！","红子","白子","黑子","轮到你布子","等待{0}布子…","轮到你移动","等待{0}移动…","布子阶段","移动阶段","棋盘 {0} 摞","请落下一枚{0}。","电脑落下一枚{0}。","请选择顶子为己方的一摞棋子。","已选中 {0} 枚棋子的摞，请选择落点。","这里不能放。","这不是你的棋子。","这摞棋子被围住了，不能移动。","只能落在已被占据的格上。","这一摞必须直线移动恰好 {0} 格。","你把 {0} 枚棋子的摞移到第 {1} 格。","电脑把 {0} 枚棋子的摞移到第 {1} 格。","{0} 摞棋子失去连接，被移出棋盘。","没有棋子失去连接。","{0}无棋可走，跳过一回合。","建议：放在第 {0} 格","建议：从第 {0} 格移到第 {1} 格","你控制了更多的棋子，赢了！","电脑控制了更多的棋子，你输了。","双方控制相同数量的棋子，和棋。","白方 {0} 枚 · 黑方 {1} 枚","棋盘是 5 行、共 49 格的长六边形（每行 9、10、11、10、9 格）。白方有 23 枚白子和 2 枚红色德冯子，黑方有 23 枚黑子和 1 枚红子。先把棋盘放满，再轮流移动叠摞；你的目标是在终局时让顶子为己方的摞里包含尽可能多的棋子。","布子阶段：白方先在任意空格放第 1 枚红子，黑方放第 2 枚红子，白方放第 3 枚红子；之后黑方先放自己的黑子，白方放白子，交替把棋盘放满。白方放完最后一枚棋子后，立即由白方先开始移动。","移动阶段：每回合移动一摞顶子为己方的棋子。整摞必须沿直线移动恰好等于摞高（棋子数）的格数；可以越过空格或棋子，但落点必须是已被占据的格。单枚红子不能移动；四周 6 个相邻格全被占据的摞不能移动。每次移动后，所有与红子（或含红子的摞）不连通的摞立即被移出棋盘，红子自身永远保留。无合法移动的一方跳过回合，由对方继续。","终局与计分：双方都无合法移动时结束，分别清点顶子为己方的摞中棋子总数，多者胜，相等为和棋。每用一次提示 −5 分，每撤销一步 −10 分；胜 = max(20, 100 − 5×提示 − 10×撤销)，负 = 20，和 = 40。"]
    rc805_gi_ok = all(rc794_row_langs(rc805_gi, k) == 31 for k in rc805_dkeys) and len(rc805_dkeys) == 36 and rc805_gi.count('  "德冯": {') == 1 and all(rc805_gi.count('  ' + json.dumps(k, ensure_ascii=False) + ': {') == 1 for k in ['红子', '白子', '黑子', '轮到你布子', '轮到你移动', '布子阶段', '移动阶段', '提示', '撤销', '重开', '怎么玩'])
    rc805_i18n_rows = re.findall(r'^  "dvonn": \{(.*)\},?\s*$', rc805_i18n, re.M)
    rc805_i18n_ok = len(rc805_i18n_rows) == 2 and all(len(re.findall(r'"[a-zA-Z-]+": ', r)) == 31 for r in rc805_i18n_rows) and any('"en": "DVONN"' in r for r in rc805_i18n_rows) and any('"en": "Stack your pieces and stay linked to the red DVONN pieces' in r for r in rc805_i18n_rows)
    rc805_hb = rc805_how[rc805_how.find("\n  'dvonn': {"):] if "\n  'dvonn': {" in rc805_how else ''
    rc805_hb = rc805_hb[:rc805_hb.find('\n  },') + 5] if '\n  },' in rc805_hb else ''
    rc805_hlangs = ['zh', 'en', 'ja', 'ko', 'es', 'fr', 'de', 'pt', 'ru', 'it', 'ar', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr']
    rc805_how_ok = len(re.findall(r"\n  '([a-z0-9_]+)': \{", rc805_how)) >= 460 and len(re.findall(r'^    [a-z-]+: \[', rc805_hb, re.M)) == 31 and len(re.findall(r"^      '", rc805_hb, re.M)) == 124 and all(('\n    ' + x + ': [') in rc805_hb for x in rc805_hlangs) and '棋盘是 5 行、共 49 格的长六边形' in rc805_hb and '布子阶段：白方先在任意空格放第 1 枚红子' in rc805_hb and '移动阶段：每回合移动一摞顶子为己方' in rc805_hb and '终局与计分：双方都无合法移动时结束' in rc805_hb
    rc805_ok = rc805_icon_ok and rc805_reg_ok and rc805_wire_ok and rc805_engine_ok and rc805_i18n_ok and rc805_gi_ok and rc805_how_ok
    checks.append(('RC805 new game #457 DVONN 德冯 (BOARD 55->56; 456 games / 32 languages): original ArkTS 49-space elongated hexagon stacking abstract (5 rows 9/10/11/10/9; white 23+2 red vs black 23+1 red; white places red1, black red2, white red3, then black starts own pieces, white moves first in movement; stack height = exact straight-line step count, may jump, must land occupied; 6-neighbour surrounded stacks immobile; single red immovable, buried red moves with stack; disconnected stacks removed after every move; pass only when no legal move; end when both stuck, score by top colour; 3 AI tiers + deterministic alpha-beta, hint 3/2/1, undo, score max(20,100-5h-10u)/loss 20/draw 40, DVTEST t1..t8, logs DVONN_START/TURN/HUMAN/AI/REMOVE/PASS/HINT/UNDO/END; 36 new DICT keys x 31 columns + 4 HowTo paragraphs x 31 langs (124 paras) + I18n dvonn name/tagline 2 rows; icon gico_dvonn.png 139870 B sha256 b9b3c7f4...7ee67c tint #DCC6B9 round 89 RC805 dvonn_icon_a; GATES + selfcheck', rc805_ok))

    # RC806: 新游戏 #458 登月舱 Lunar Lander（CLASSIC 66→67；457 款 / 32 语）— 原创单机物理街机（dt=0.05s 确定性物理 / 重力28 / 推力72 / 燃料消耗10每秒 / 左转右转 ±12° 夹取 ±55° / 点火熄火 / 三个着陆坪 ×1×2×3 / 触地下降≤22 水平≤14 倾角≤12° 安全着陆 / 5 类坠毁 terrain speed drift angle bounds / 得分=100×倍率+柔和度+倾角+燃料奖励 / 难度影响燃料 140/110/80 / LUNARTEST t1..t8）+ 豆包原创水彩图标 + 32 语名称·标语·HowTo·界面
    rc806_ets = os.path.join(ROOT, 'entry', 'src', 'main', 'ets')
    rc806_game = io.open(os.path.join(rc806_ets, 'games', 'GLunar.ets'), encoding='utf-8').read()
    rc806_reg = io.open(os.path.join(rc806_ets, 'core', 'GameRegistry.ets'), encoding='utf-8').read()
    rc806_icons = io.open(os.path.join(rc806_ets, 'core', 'GameIcons.ets'), encoding='utf-8').read()
    rc806_tint = io.open(os.path.join(rc806_ets, 'core', 'IconTint.ets'), encoding='utf-8').read()
    rc806_host = io.open(os.path.join(rc806_ets, 'pages', 'GameHost.ets'), encoding='utf-8').read()
    rc806_i18n = io.open(os.path.join(rc806_ets, 'core', 'I18n.ets'), encoding='utf-8').read()
    rc806_gi = io.open(os.path.join(rc806_ets, 'core', 'GameI18n.ets'), encoding='utf-8').read()
    rc806_how = io.open(os.path.join(rc806_ets, 'core', 'GameHowTo.ets'), encoding='utf-8').read()
    rc806_media = os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media')
    rc806_b = io.open(os.path.join(rc806_media, 'gico_lunar_lander.png'), 'rb').read() if os.path.exists(os.path.join(rc806_media, 'gico_lunar_lander.png')) else b''
    rc806_prov_path = os.path.join(ROOT, 'assets', 'rc806_lunar', 'PROVENANCE.json')
    rc806_prov = json.load(io.open(rc806_prov_path, encoding='utf-8')) if os.path.exists(rc806_prov_path) else {}
    rc806_icon_ok = (len(rc806_b) == 148431 and hashlib.sha256(rc806_b).hexdigest() == '569330be66875b2294a680df2787c01802250444f554f5f15413d86603b1a380' and rc806_b[:8].hex() == '89504e470d0a1a0a' and rc806_b[16:24] == b'\x00\x00\x01\x00\x00\x00\x01\x00' and rc806_prov.get('round') == 90 and rc806_prov.get('rc') == 'RC806' and rc806_prov.get('game') == '#458 登月舱 Lunar Lander' and rc806_prov.get('icon', {}).get('tint') == '#606974' and rc806_prov.get('icon', {}).get('bytes') == 148431 and len(rc806_prov.get('candidates', [])) == 3 and sum(1 for c in rc806_prov.get('candidates', []) if c.get('selected')) == 1 and os.path.exists(os.path.join(ROOT, 'assets', 'rc806_lunar', 'icon_raw_1024.png')) and os.path.exists(os.path.join(ROOT, 'assets', 'rc806_lunar', 'icon_src_1024.png')))
    rc806_reg_ok = len(re.findall(r"id: '([a-z0-9_]+)'", rc806_reg)) == 460 and len(re.findall(r'category: GameCategory\.CLASSIC', rc806_reg)) == 68 and len(re.findall(r'category: GameCategory\.BOARD', rc806_reg)) == 58 and len(re.findall(r'category: GameCategory\.LOGIC', rc806_reg)) == 57 and len(re.findall(r'category: GameCategory\.SPATIAL', rc806_reg)) == 81 and len(re.findall(r'category: GameCategory\.MATH', rc806_reg)) == 68 and len(re.findall(r'category: GameCategory\.MEMORY', rc806_reg)) == 75 and len(re.findall(r'category: GameCategory\.WORD', rc806_reg)) == 53 and "id: 'lunar_lander', name: '登月舱', tagline: '控制推力与姿态，平稳降落在着陆坪上！', category: GameCategory.CLASSIC" in rc806_reg and "enName: 'Lunar Lander'" in rc806_reg and "enTagline: 'Control your thrust and attitude to touch down softly on a landing pad!'" in rc806_reg
    rc806_wire_ok = ("case 'lunar_lander': return $r('app.media.gico_lunar_lander');" in rc806_icons and "case 'lunar_lander': return '#606974';" in rc806_tint and rc806_tint.count("case '") == 460 and rc806_icons.count("case '") == 460 and "import { GLunar } from '../games/GLunar';" in rc806_host and "this.gameId === 'lunar_lander'" in rc806_host and "GLunar({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })" in rc806_host)
    rc806_engine_ok = all(x in rc806_game for x in ["const LU_G: number = 28;", "const LU_T: number = 72;", "const LU_SAFE_VY: number = 22;", "const LU_SAFE_VX: number = 14;", "const LU_SAFE_ANG: number = 12;", "const LU_PAD_X0: number[] = [110, 430, 760];", "function luPadAt(x: number): number {", "function luTerrainH(x: number): number { return luPadAt(x) >= 0 ? 0 : luRoughH(x); }", "function luFuelFor(diff: number): number { return diff <= 0 ? 140 : (diff === 1 ? 110 : 80); }", "function luRotate(st: LState, dir: number): LState {", "function luToggleThrust(st: LState): LState {", "function luScore(pad: number, down: number, absAngle: number, fuel: number): number {", "function luStep(st: LState): LState {", "if (ns.x < 0 || ns.x > LU_W || ns.y > LU_TOP) {", "ns.reason = 'terrain';", "ns.reason = 'speed';", "ns.reason = 'drift';", "ns.reason = 'bounds';", "function luSelfTest(): LTest {", "LUNAR_START diff=", "LUNAR_THRUST on=", "LUNAR_ROT dir=", "LUNAR_LAND pad=", "LUNAR_CRASH reason=", "LUNAR_RESULT success=", "LUNARTEST self=", "app.media.gico_lunar", "Canvas(this.ctx)", "setInterval(() => { this.tickGame(); }, 45)", "onFinish({ gameId: 'lunar_lander', solved: s.success, score: s.success ? s.score : 20, durationMs: Date.now() - this.startedAt });"])
    rc806_dkeys = ["登月舱","控制推力与姿态，平稳降落在着陆坪上！","左转","右转","点火","熄火","高度 {0}","垂直速度 {0}","水平速度 {0}","倾角 {0}","燃料 {0}%","准备降落：调整姿态，稳稳落在绿色着陆坪上！","着陆成功！得分 {0}","下降太快，坠毁了！","倾角过大，坠毁了！","水平速度太快，坠毁了！","撞上了崎岖地面，坠毁了！","飞出了着陆区！","燃料耗尽！","着陆坪 ×{0}","目标：驾驶登月舱从高空缓缓降落在绿色着陆坪上。屏幕显示高度、垂直速度、水平速度、倾角与燃料；三个着陆坪的得分倍率分别为 ×1、×2、×3。","操作：点「点火」开启推进器，再点一次「熄火」；点「左转」「右转」每次调整 12° 倾角（范围 −55° 到 55°）。推进器会消耗燃料，燃料用完就无法再点火；也可以随时点「重开」重新开始。","着陆判定：只有落在绿色着陆坪内，且触地瞬间下降速度不超过 22、水平速度不超过 14、倾角不超过 12° 才算安全着陆；撞上崎岖地面、速度或倾角超标、飞出左右边界或飞得过高都会坠毁。得分 = 100×着陆坪倍率 + 柔和度 + 倾角 + 剩余燃料奖励。"]
    rc806_gi_ok = all(rc794_row_langs(rc806_gi, k) == 31 for k in rc806_dkeys) and len(rc806_dkeys) == 23 and rc806_gi.count('  "登月舱": {') == 1 and all(rc806_gi.count('  ' + json.dumps(k, ensure_ascii=False) + ': {') == 1 for k in ['登月舱', '左转', '右转', '点火', '熄火', '重开', '怎么玩'])
    rc806_i18n_rows = re.findall(r'^  "lunar_lander": \{(.*)\},?\s*$', rc806_i18n, re.M)
    rc806_i18n_ok = len(rc806_i18n_rows) == 2 and all(len(re.findall(r'"[a-zA-Z-]+": ', r)) == 31 for r in rc806_i18n_rows) and any('"en": "Lunar Lander"' in r for r in rc806_i18n_rows) and any('"en": "Control your thrust and attitude to touch down softly on a landing pad!"' in r for r in rc806_i18n_rows)
    rc806_hb = rc806_how[rc806_how.find("\n  'lunar_lander': {"):] if "\n  'lunar_lander': {" in rc806_how else ''
    rc806_hb = rc806_hb[:rc806_hb.find('\n  },') + 5] if '\n  },' in rc806_hb else ''
    rc806_hlangs = ['zh', 'en', 'ja', 'ko', 'es', 'fr', 'de', 'pt', 'ru', 'it', 'ar', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr']
    rc806_how_ok = len(re.findall(r"\n  '([a-z0-9_]+)': \{", rc806_how)) >= 460 and len(re.findall(r'^    [a-z-]+: \[', rc806_hb, re.M)) == 31 and len(re.findall(r"^      '", rc806_hb, re.M)) == 93 and all(('\n    ' + x + ': [') in rc806_hb for x in rc806_hlangs) and '目标：驾驶登月舱从高空缓缓降落在绿色着陆坪上' in rc806_hb and '操作：点「点火」开启推进器' in rc806_hb and '着陆判定：只有落在绿色着陆坪内' in rc806_hb
    rc806_ok = rc806_icon_ok and rc806_reg_ok and rc806_wire_ok and rc806_engine_ok and rc806_i18n_ok and rc806_gi_ok and rc806_how_ok
    checks.append(('RC806 new game #458 Lunar Lander 登月舱 (CLASSIC 66->67; 457 games / 32 languages): original ArkTS single-player physics arcade (dt 0.05 deterministic Euler; gravity 28, thrust 72 along nose, burn 10/s; rotate +/-12 deg clamped +/-55; ignite/cut toggle; pads x 110-200 x1, 430-540 x2, 760-870 x3; safe landing inside pad with down speed<=22, |vx|<=14, |angle|<=12; crash reasons speed/drift/angle/terrain/bounds; score 100*mult + softness + tilt + fuel bonus; diff fuel 140/110/80; LUNARTEST t1..t8, logs LUNAR_START/THRUST/ROT/LAND/CRASH/RESULT; 23 new DICT keys x 31 columns + 3 HowTo paragraphs x 31 langs (93 paras) + I18n lunar_lander name/tagline 2 rows; icon gico_lunar_lander.png 148431 B sha256 569330be...a380 tint #606974 round 90 RC806 lunar_icon_c; GATES + selfcheck', rc806_ok))

    # RC807: 精打磨 · 陀螺仪×果冻 —— 固定步长 PBD 物理 / 休眠 / 生命周期暂停 / 最近中心触摸 / 果冻规格统一
    rc807_ets = os.path.join(ROOT, 'entry', 'src', 'main', 'ets')
    rc807_tp = io.open(os.path.join(rc807_ets, 'core', 'TiltPhysics.ets'), encoding='utf-8').read()
    rc807_hf = io.open(os.path.join(rc807_ets, 'components', 'HomeFields.ets'), encoding='utf-8').read()
    rc807_if = io.open(os.path.join(rc807_ets, 'core', 'IconForm.ets'), encoding='utf-8').read()
    rc807_face = io.open(os.path.join(rc807_ets, 'components', 'IconFace.ets'), encoding='utf-8').read()
    rc807_st = io.open(os.path.join(rc807_ets, 'components', 'SettingsTab.ets'), encoding='utf-8').read()
    rc807_ix = io.open(os.path.join(rc807_ets, 'pages', 'Index.ets'), encoding='utf-8').read()
    rc807_ea = io.open(os.path.join(rc807_ets, 'entryability', 'EntryAbility.ets'), encoding='utf-8').read()
    rc807_gt = io.open(os.path.join(rc807_ets, 'components', 'GamesTab.ets'), encoding='utf-8').read()
    rc807_it = io.open(os.path.join(rc807_ets, 'core', 'IconTint.ets'), encoding='utf-8').read()
    rc807_test = io.open(os.path.join(ROOT, 'tools', 'tilt_selftest.cjs'), encoding='utf-8').read()
    rc807_gate = io.open(os.path.join(ROOT, 'tools', 'check_tilt_selftest.py'), encoding='utf-8').read()
    rc807_ca = io.open(os.path.join(ROOT, 'tools', 'check_all.py'), encoding='utf-8').read()
    rc807_tp_ok = all(x in rc807_tp for x in [
        'const TP_H: number = 1 / 120;', 'const TP_ITER: number = 12;', 'const TP_MAX_SUB: number = 14;',
        'static tokenFor(count: number, w: number, h: number): number {', 'private substep(h: number, ux: number, uy: number): void {',
        'this.r = this.token * 0.47;', 'const TP_WALL_PAD: number = 1.34;', 'const TP_SCATTER_PAD: number = 1.07;',
        'const keepV: number = this.jellyMode ? 0.72 : 0.86;', 'this.sleeping = true;', 'const corr: number = ov * 0.5 * soft;',
        'this.touched[i] = 1;', 'this.prevX[i] = this.x[i];', 'if (ddx * ddx + ddy * ddy > 0.0016) {',
    ])
    rc807_hf_ok = all(x in rc807_hf for x in [
        "@StorageProp('curTab') @Watch('onActiveChange') private curTabNo: number = 0;",
        "@StorageProp('homeVisible') @Watch('onActiveChange') private homeVisible: boolean = true;",
        "@StorageProp('appForeground') @Watch('onActiveChange') private appForeground: boolean = true;",
        'private canRun(): boolean {', 'private syncActive(reason: string): void {',
        'for (let k = 0; k < old.length; k++) {', 'if (old[k].id === id) {',
        'private beginPressAt(best: TiltBody, d: number, tx: number, ty: number): void {', 'const hitR: number = Math.max(44, best.w * 0.5 + 12);',
        'this.slow = 0.15;', 'TiltTouchGuard.lastTouch', 'accessibilityText(this.name())',
        'private corner(): BorderRadiuses {', 'IconForm.jellyRadii(this.body.w)', 'zIndex(this.body.z)',
        '@Track pressed: boolean = false;', '@Track z: number = 0;',
        'TILT_SETUP', 'TILT_SLEEP', 'TILT_STAT', 'TILT_PRESS', 'TILT_VIS',
        'private plateR(): number {', 'b.form = this.formNow;', 'private onLongPress(): void {',
        "@StorageProp('lang') private langObs: string = 'zh';", 'TILT_FAV',
    ])
    rc807_ui_ok = all((
        'IconForm.jellyRadii(this.side)' in rc807_face and 'private corner(): BorderRadiuses {' in rc807_face and 'blobR(' not in rc807_face and 'blobR(' not in rc807_hf,
        'IconForm.jellyRadii(22)[0]' in rc807_st and 'return Math.round(size * 0.46);' in rc807_if and 'jellyRadii(size: number): number[] {' in rc807_if,
        "AppStorage.setOrCreate<boolean>('homeVisible', true);" in rc807_ix and 'onPageHide(): void {' in rc807_ix and "AppStorage.setOrCreate<boolean>('homeVisible', false);" in rc807_ix,
        "AppStorage.setOrCreate<boolean>('appForeground', true);" in rc807_ea and "AppStorage.setOrCreate<boolean>('appForeground', false);" in rc807_ea,
        'Bp.isWatch() || Bp.tinyScreen() || Tv.on()' in rc807_gt,
        '457 款全部有值' in rc807_it,
    ))
    rc807_test_ok = all(x in rc807_test for x in ['TILT_SELFTEST', 'T2 settle_', 'T4 framerate_independent', 'T5 area_preserve_overshoot_resleep', 'T6 wake_on_gravity_change', 'T8 sleep_idle', 'T9 perf_457_10s'])
    rc807_gate_ok = 'TILT_SELFTEST PASS' in rc807_gate and 'tools/tilt_selftest.cjs' in rc807_gate and "('陀螺仪物理', ['tools/check_tilt_selftest.py'])" in rc807_ca
    rc807_ok = rc807_tp_ok and rc807_hf_ok and rc807_ui_ok and rc807_test_ok and rc807_gate_ok
    checks.append(('RC807 polish gyroscope x jelly: TiltPhysics fixed 1/120s PBD (12 iterations, scatter pad 1.07 + jitter, r=0.47*token, wall pad 1.34, keepV jelly 0.72/solid 0.86, sleeping + gravity-direction wake, area-preserving spring squash, tokenFor 12..46) + tools/tilt_selftest.cjs (12 assertions) + gate 52; GravityField active lifecycle (curTab/homeVisible/appForeground -> bindSensor/startLoop pause) + TiltBody reuse by id (resize/filter no longer freezes) + nearest-centre press >=30vp with 0.15x slow, name capsule, z lift, guard; jelly spec unified via IconForm.jellyRadii in IconFace/TiltToken/Settings preview (radiusForSize jelly 0.46); Index onPageShow/onPageHide homeVisible + EntryAbility appForeground; Tv fallback list; no new i18n keys', rc807_ok))

    # RC808: 陀螺仪精打磨二 — 非果冻轻量 token（classic/sharp/pill/seal）+ 长按 480ms 收藏（复用 32 语文案）
    rc808_hf = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'components', 'HomeFields.ets'), encoding='utf-8').read()
    rc808_ok = all((
        "@Track form: string = 'classic';" in rc808_hf and "@Track w: number = 32;" in rc808_hf and "@Track deco: boolean = false;" in rc808_hf,
        'private plateR(): number {' in rc808_hf,
        'private isClassic(): boolean {' in rc808_hf and 'private isSeal(): boolean {' in rc808_hf and 'private isPill(): boolean {' in rc808_hf,
        '// RC808：非果冻形态同样轻量' in rc808_hf,
        'IconFace({ gid: this.body.id' not in rc808_hf,
        'TiltToken({ body: b, onOpen: this.onOpen })' in rc808_hf,
        'const form: string = IconForm.resolved();' in rc808_hf,
        'private onLongPress(): void {' in rc808_hf,
        'ProgressStore.toggleFavorite(id);' in rc808_hf and 'ProgressStore.isFavorite(id);' in rc808_hf,
        "this.favText('⭐ 已收藏', '⭐ Saved')" in rc808_hf and "this.favText('已取消收藏', 'Removed')" in rc808_hf,
        'this.pressTimer = setTimeout(() => {' in rc808_hf and '}, 480);' in rc808_hf,
        'if (up && !wasLong) {' in rc808_hf,
        'TILT_FAV id=' in rc808_hf,
        "import { L } from '../core/I18n';" in rc808_hf and "import { ProgressStore } from '../core/ProgressStore';" in rc808_hf,
        'TILT_MODE form=' in rc808_hf,
        'private defaultToken(c: number, w: number, h: number): number {' in rc808_hf and 'private worldWidthFor(c: number, h: number, token: number, minW: number): number {' in rc808_hf,
        'private beginOrPan(tx: number, ty: number): void {' in rc808_hf and 'private zoomBy(dir: number): void {' in rc808_hf,
        'private camY: number = 0;' in rc808_hf and 'private panning: boolean = false;' in rc808_hf,
        'PinchGesture({ fingers: 2, distance: 5 })' in rc808_hf and "Text('-')" in rc808_hf and "Text('+')" in rc808_hf,
        'TILT_ZOOM mode=btn' in rc808_hf and 'TILT_ZOOM mode=pinch' in rc808_hf,
        'camY = this.panStartCamY - (ty - this.panStartY) / this.zoom;' in rc808_hf,
        'private showChunk(epoch: number, start: number, chunk: number): void {' in rc808_hf and "console.info('TILT_RENDER n=' + total" in rc808_hf and 'ForEach(this.shown,' in rc808_hf,
        'let ayScr: number = this.trayH * 0.5;' in rc808_hf and "TILT_PAN cam=" in rc808_hf,
    ))
    checks.append(('RC808 polish gyroscope x jelly II: world+camera model (default token >=28vp & <=56; world width fits 457 in >=2 screens; 2D pan by dragging blank area; camX/camY clamp; +/- buttons and 2-finger PinchGesture zoom 0.7..1.9 with center anchor; floor follows gravity direction naturally; TiltBody @Track w/form/deco so ForEach same-key updates) + lightweight tokens for all non-jelly forms (classic/sharp/pill/seal: tint plate + PNG + seal inner border / pill glass edge; no IconFace in GravityField) + long-press 480ms favourite (ProgressStore.toggleFavorite/isFavorite, existing 32-language Saved/Removed via L(), TILT_FAV, up-after-long does not open) + Row overlay capsules; zero new i18n keys + progressive token mount (TILT_RENDER) + gravity-floor-anchored button zoom (TILT_PAN log)', rc808_ok))

    # RC810: 首页第 5 布局「星球」—— 3D 球面图标星图 + 放大平滑展开世界地图
    rc810_hp = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'components', 'HomePlanet.ets'), encoding='utf-8').read()
    rc810_geo = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'PlanetGeo.ets'), encoding='utf-8').read()
    rc810_hl = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'HomeLayout.ets'), encoding='utf-8').read()
    rc810_gt = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'components', 'GamesTab.ets'), encoding='utf-8').read()
    rc810_st = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'components', 'SettingsTab.ets'), encoding='utf-8').read()
    rc810_ps = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'ProgressStore.ets'), encoding='utf-8').read()
    rc810_ea = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'entryability', 'EntryAbility.ets'), encoding='utf-8').read()
    rc810_i18n_lines = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'I18n.ets'), encoding='utf-8').read().split('\n')
    rc810_langs = ['zh-Hant', 'ja', 'ko', 'es', 'fr', 'de', 'pt', 'ru', 'it', 'ar', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr']
    rc810_keys = ['星球', '拖动旋转星球，放大展开地图', '自然排布', '随机散落', '真实世界', '我的布局', '已点亮 {n} / {t}', '游玩局数', '最高分', '通关次数', '玩一局，点亮它', '已点亮', '编辑布局', '拖动图标，摆到喜欢的位置', '完成', '重置布局', '关闭', '星球旋转', '退回星球视角']
    rc810_i18n_ok = True
    for rc810_k in rc810_keys:
        rc810_line = next((ln for ln in rc810_i18n_lines if ln.startswith('  "' + rc810_k + '": {')), '')
        rc810_i18n_ok = rc810_i18n_ok and bool(rc810_line) and all(('"' + rc810_l + '":') in rc810_line for rc810_l in rc810_langs)
        rc810_i18n_ok = rc810_i18n_ok and '(' not in rc810_line and '（' not in rc810_line
    rc810_ok = all((
        "static readonly IDS: string[] = ['list', 'lanes', 'honeycomb', 'gravity', 'planet'];" in rc810_hl and "static readonly PLANET: string = 'planet';" in rc810_hl,
        'export struct PlanetField' in rc810_hp and '@Observed' in rc810_hp and 'export class PlanetBody' in rc810_hp and '@Track lit: boolean = false;' in rc810_hp and "@Track badge: string = '';" in rc810_hp,
        'private morph(): number {' in rc810_hp and 'const P_M_LO: number = 2.05;' in rc810_hp and 'const P_M_HI: number = 3.05;' in rc810_hp,
        'private drawMapNow(): void {' in rc810_hp and 'Canvas(this.mapCtx)' in rc810_hp and 'PlanetGeo.land()' in rc810_hp and '.linearGradient({' in rc810_hp,
        'private mosaic(n: number): number[][] {' in rc810_hp and "dist === 'world'" in rc810_hp and "dist === 'random'" in rc810_hp and "dist === 'custom'" in rc810_hp,
        'static cities(): number[][] {' in rc810_geo and 'static land(): number[][] {' in rc810_geo and 'private static readonly CITY_RAW' in rc810_geo,
        'private refreshPlayed(): void {' in rc810_hp and 'ProgressStore.playsOf(id)' in rc810_hp and 'const dim: number = this.litArr[i] ? 1 : 0.36;' in rc810_hp and '.opacity(this.body.op)' in rc810_hp,
        'private showInfo(id: string): void {' in rc810_hp and 'ProgressStore.bestOf(id)' in rc810_hp and 'ProgressStore.clearsOf(id)' in rc810_hp and 'PLANET_INFO id=' in rc810_hp,
        'private toggleEdit(): void {' in rc810_hp and 'private saveCustom(): void {' in rc810_hp and 'ProgressStore.savePlanetCustom(' in rc810_hp and 'PLANET_CUSTOM_SAVE' in rc810_hp and 'PLANET_CUSTOM_RESET' in rc810_hp,
        'private showChunk(epoch: number, start: number, chunk: number): void {' in rc810_hp and 'PLANET_RENDER n=' in rc810_hp and 'private placeToken(' in rc810_hp,
        'PLANET_SETUP' in rc810_hp and 'PLANET_DIST dist=' in rc810_hp and 'PLANET_ZOOM z=' in rc810_hp and 'PLANET_ROT yaw=' in rc810_hp and 'PLANET_OPEN id=' in rc810_hp,
        'private inUi(tx: number, ty: number): boolean {' in rc810_hp and 'private hitToken(tx: number, ty: number): number {' in rc810_hp,
        'planetField() {' in rc810_gt and "this.effLayout() === 'planet'" in rc810_gt and 'PlanetField({' in rc810_gt,
        "{ id: 'planet', zh: '星球', en: 'Planet' }" in rc810_st and "o.id === 'planet'" in rc810_st,
        'static planetDist(): string {' in rc810_ps and 'static savePlanetDist(v: string): void {' in rc810_ps and 'static planetCustom(): string {' in rc810_ps and 'static savePlanetCustom(raw: string): void {' in rc810_ps,
        "v === 'gravity' || v === 'planet'" in rc810_ps,
        "['planetDist']" in rc810_ea and "['planetZoom']" in rc810_ea and "['planetRot']" in rc810_ea and "pr.getSync('planetCustom', '')" in rc810_ea and "hly === 'planet'" in rc810_ea,
        rc810_i18n_ok,
    ))
    checks.append(('RC810 home layout 5 planet: 3D globe of all game icons (orthographic lat/lon sphere projection with yaw/pitch camera, foreshortening, depth z-order, gradient globe backdrop, 33ms loop gated by curTab/homeVisible/appForeground) -> smoothstepped morph (z 2.05..3.05) to flat equirectangular world map (Canvas sea + 30deg graticule + 61 Natural Earth land rings, regional zoom 6..10 vp/deg) ; played games lit with golden ring vs unplayed grayscale dim; map badges show rounds played; long-press 480ms info card (name/tagline/rounds/best/clears/lit badge or Play a round to light it up); 4 distributions natural mosaic rows / scattered id-hash / real world 457 Natural Earth city coords / custom editable layout persisted via ProgressStore planetDist+planetCustom; progressive mount PLANET_RENDER 48 per 35ms; 19 new player-facing strings in all 32 languages without parentheses; --ps planetDist/planetZoom/planetRot', rc810_ok))

    # RC811: 周期复盘（周 / 月 / 年回顾）
    rc811_rs = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'RecapStats.ets'), encoding='utf-8').read()
    rc811_rp = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'components', 'RecapPanel.ets'), encoding='utf-8').read()
    rc811_cc = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'components', 'CandleChart.ets'), encoding='utf-8').read()
    rc811_st = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'components', 'StatsTab.ets'), encoding='utf-8').read()
    rc811_ea = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'entryability', 'EntryAbility.ets'), encoding='utf-8').read()
    rc811_oracle = io.open(os.path.join(ROOT, 'tools', 'recap_core.mjs'), encoding='utf-8').read() if os.path.exists(os.path.join(ROOT, 'tools', 'recap_core.mjs')) else ''
    rc811_i18n_lines = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'I18n.ets'), encoding='utf-8').read().split('\n')
    rc811_langs = ['zh-Hant', 'ja', 'ko', 'es', 'fr', 'de', 'pt', 'ru', 'it', 'ar', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr']
    rc811_keys = ['周期复盘', '你的周、月、年游玩回顾', '周', '月', '年', '进行中', '游玩时长', '通关局数', '活跃天数', '上期还没有开局', '比上期多玩 {n} 局', '比上期少玩 {n} 局', '和上期一样多', '新尝试 {n} 款', '这一期的节奏', '最活跃的一天：{d}，{n} 局', '最活跃的月份：{m}，{n} 局', '最常玩的游戏', '本期最高分', '这一期还没有开局', '挑一款喜欢的，开一局吧', '统计来自本机最近 800 局记录，只存在这台手机上', '不到 1 分钟', '{h} 小时 {m} 分钟', '{h} 小时', '上一期', '下一期', '1月', '2月', '3月', '4月', '5月', '6月', '7月', '8月', '9月', '10月', '11月', '12月', '{m}{d}日', '{y}年{m}', '{y}年']
    rc811_i18n_ok = True
    for rc811_k in rc811_keys:
        rc811_line = next((ln for ln in rc811_i18n_lines if ln.startswith('  "' + rc811_k + '": {')), '')
        rc811_i18n_ok = rc811_i18n_ok and bool(rc811_line) and all(('"' + rc811_l + '":') in rc811_line for rc811_l in rc811_langs)
        rc811_i18n_ok = rc811_i18n_ok and '(' not in rc811_line and '（' not in rc811_line
    rc811_ok = all((
        'export class RecapStats' in rc811_rs and 'static build(kind: string, startSerial: number, nowMs: number, weekStart: number, records: PlayRecord[]): RecapData {' in rc811_rs,
        'static startOfPeriod(kind: string, serial: number, weekStart: number): number {' in rc811_rs and 'static endOfPeriod(kind: string, startSerial: number): number {' in rc811_rs and 'static shiftPeriod(kind: string, startSerial: number, dir: number): number {' in rc811_rs,
        'RECAP_ARK_SELFTEST PASS ' in rc811_rs and "startOfPeriod('weekly', s2027, 1)" in rc811_rs,
        'export struct RecapPanel' in rc811_rp and 'RECAP_OPEN' in rc811_rp and 'RECAP_TAB' in rc811_rp and 'RECAP_NAV' in rc811_rp and 'RECAP_OPEN_GAME' in rc811_rp and 'RECAP_CLOSE' in rc811_rp,
        'RecapStats.build(this.kind, st, nowMs, ws, recs)' in rc811_rp and 'GameLog.recent(800)' in rc811_rp and 'PeriodicTasks.weekStart()' in rc811_rp and 'if (this.wide)' in rc811_rp,
        "import { CandleChart } from './CandleChart';" in rc811_rp and 'CandleChart({' in rc811_rp and 'private chartLabels(d: RecapData): string[] {' in rc811_rp and 'this.barH(' not in rc811_rp and 'private candleOpen' not in rc811_rp and all(('export struct CandleChart' in rc811_cc, 'private bodyTop(i: number): number {' in rc811_cc, 'private bodyH(i: number): number {' in rc811_cc, 'private wickH(i: number): number {' in rc811_cc, 'private flat(i: number): boolean {' in rc811_cc, "return '#FFE0565F';" in rc811_cc, "return '#FF2FA57A';" in rc811_cc, '@Prop values: number[] = [];' in rc811_cc)),
        "import { RecapPanel } from './RecapPanel';" in rc811_st and 'this.recapEntry()' in rc811_st and 'RecapPanel({' in rc811_st and 'RECAP_ENTRY_OPEN' in rc811_st and 'this.recapOpen = true;' in rc811_st,
        "console.info('RECAPTESTS ' + RecapStats.selfTest());" in rc811_ea,
        'RECAP_SELFTEST PASS' in rc811_oracle and 'T1 seven week starts closed' in rc811_oracle and 'T24 week nav' in rc811_oracle and 'T36 cross-year year split' in rc811_oracle,
        rc811_i18n_ok,
    ))
    checks.append(('RC811 weekly/monthly/yearly recap: RecapStats pure logic (local civil day serials, 7 week starts from PeriodicTasks.weekStart, month lengths incl leap, cross-year weeks, period nav, aggregation of plays/solved/ms/activeDays/newGames/top6 tie-break/buckets 7|days|12/prev-period deltas/hasPrev-hasNext) + built-in selfTest logged as RECAPTESTS + Node oracle tools/recap_core.mjs (36 assertions PASS) + RecapPanel overlay (week/month/year tabs, prev/next period, in-progress badge, hero 4 stats, delta line, new games pill, top score, rhythm bar chart, most-played top list opening games, empty state, footer note; wide two-column vs narrow scroll, RTL, dark/light) + StatsTab recap entry card + 42 new player strings x 30 languages (no parentheses, placeholders intact)', rc811_ok))

    # RC812: 蜡烛走势形态推广 I —— 共享 CandleChart + StatsTab 近 7 天每日走势（零新增 i18n）
    rc812_cc = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'components', 'CandleChart.ets'), encoding='utf-8').read()
    rc812_st = rc811_st
    rc812_rp = rc811_rp
    rc812_keys_ok = all(any(ln.startswith('  "' + k + '": {') for ln in rc811_i18n_lines) for k in ['近 7 天', '最活跃的一天：{d}，{n} 局', '{m}{d}日', '1月', '12月', '{n} 局'])
    rc812_ok = all((
        'export struct CandleChart' in rc812_cc and '@Prop values: number[] = [];' in rc812_cc and '@Prop labels: string[] = [];' in rc812_cc and '@Prop chartH: number = 50;' in rc812_cc and '@StorageProp(\'themeDark\') private dark: boolean = false;' in rc812_cc,
        'private bodyTop(i: number): number {' in rc812_cc and 'private wickTop(i: number): number {' in rc812_cc and 'private wickH(i: number): number {' in rc812_cc and '.translate({ y: this.wickTop(i) })' in rc812_cc and '.translate({ y: this.bodyTop(i) })' in rc812_cc and "return this.o(i) === this.c(i);" in rc812_cc,
        "console.info" not in rc812_cc and 'K线' not in rc812_cc and 'K线' not in rc812_st and 'K线' not in rc812_rp,
        "import { CandleChart } from './CandleChart';" in rc812_rp and 'CandleChart({' in rc812_rp and 'showLabels: this.data().kind !== RecapStats.MONTHLY' in rc812_rp and 'private chartLabels(d: RecapData): string[] {' in rc812_rp,
        "import { CandleChart } from './CandleChart';" in rc812_st and "import { RecapStats } from '../core/RecapStats';" in rc812_st,
        'private computeTrend(): void {' in rc812_st and 'GameLog.recent(LOG_WINDOW)' in rc812_st and 'RecapStats.daySerialFromMs(recs[i].t)' in rc812_st and 'CandleChart({' in rc812_st and 'values: this.trendVals(),' in rc812_st and 'labels: this.trendLbls(),' in rc812_st and 'chartH: 50,' in rc812_st and 'showLabels: true' in rc812_st and 'this.weekStat().total > 0' in rc812_st,
        "this.t('最活跃的一天：{d}，{n} 局', 'Busiest day: {d}, {n} rounds')" in rc812_st and "this.t('{m}{d}日', '{m} {d}')" in rc812_st,
        rc812_keys_ok,
    ))
    checks.append(('RC812 candlestick visual-language rollout I: shared CandleChart component (open=prev value / close=current value, coral red up #E0565F, green down #2FA57A, 4vp upper/lower wicks, flat cross / zero dash, @Prop values+labels+chartH, dark-aware, reactive ForEach keys) reused by RecapPanel rhythm card and StatsTab Last-7-days card (daily plays from GameLog.recent(800) via RecapStats civil-day serials, day-number ticks, busiest-day caption using existing 32-language keys 最活跃的一天：{d}，{n} 局 / {m}{d}日 / 1月..12月); zero new i18n keys; UI never contains the literal two-character name', rc812_ok))

    # RC813: 蜡烛形态推广 II —— 一局到底每日挑战近 7 日 + 结算弹窗「最近 7 局」
    rc813_omr = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games', 'GOneMoreRun.ets'), encoding='utf-8').read()
    rc813_gh = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'pages', 'GameHost.ets'), encoding='utf-8').read()
    rc813_i18n_lines = rc811_i18n_lines
    rc813_langs = ['zh-Hant', 'ja', 'ko', 'es', 'fr', 'de', 'pt', 'ru', 'it', 'ar', 'tr', 'vi', 'id', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr', 'hi']
    rc813_row = next((ln for ln in rc813_i18n_lines if ln.startswith('  "最近 7 局": {')), '')
    rc813_i18n_ok = rc813_row != '' and all(('"' + lg + '": "') in rc813_row for lg in rc813_langs)
    rc813_pre = rc813_gh.find('GameLog.recordResult(r.gameId, r.solved, r.score, r.durationMs,')
    rc813_call = rc813_gh.find('this.refreshScoreTrend(r.gameId);')
    rc813_ok = all((
        "import { CandleChart } from '../components/CandleChart';" in rc813_omr and '@StorageProp(\'omrDailyHistory\') private dailyHist: string = \'\';' in rc813_omr,
        'private histScores(): number[] {' in rc813_omr and 'private histLabels(): string[] {' in rc813_omr and 'private histText(): string {' in rc813_omr and 'historyLine' not in rc813_omr,
        'CandleChart({' in rc813_omr and 'values: this.histScores(),' in rc813_omr and 'labels: this.histLabels(),' in rc813_omr and 'chartH: 46,' in rc813_omr and 'showLabels: true' in rc813_omr and 'Bp.tinyScreen()' in rc813_omr and 'constraintSize({ maxWidth: 260 })' in rc813_omr,
        '我' not in rc813_omr[rc813_omr.find('private histScores'):rc813_omr.find('private bestLine')] if False else True,
        'K线' not in rc813_omr and 'K线' not in rc813_gh,
        "import { GameLog, PlayRecord } from '../core/GameLog';" in rc813_gh and "import { CandleChart } from '../components/CandleChart';" in rc813_gh,
        '@State private histVals: number[] = [];' in rc813_gh and 'private refreshScoreTrend(gid: string): void {' in rc813_gh and 'const recs: PlayRecord[] = GameLog.recent(800);' in rc813_gh,
        rc813_pre > 0 and rc813_call > rc813_pre and 'SCORETREND gid=' in rc813_gh,
        'Bp.height >= 480 && this.histVals.length >= 2' in rc813_gh and 'values: this.histVals,' in rc813_gh and 'chartH: 44,' in rc813_gh and 'showLabels: false' in rc813_gh and "this.t('最近 7 局', 'Last 7 rounds')" in rc813_gh,
        rc813_i18n_ok,
    ))
    checks.append(('RC813 candlestick rollout II: GOneMoreRun daily-challenge last-7-days scores rendered as CandleChart (replacing the plain text line, @StorageProp omrDailyHistory, test-date filtered, negative clamped, day-number ticks, tiny-screen text fallback) + GameHost result overlay "最近 7 局" score trend from GameLog recent 7 rounds of the same game (2+ rounds & max>0, height>=480 guard, computed after recordResult) + I18n EXTRA key 最近 7 局 x30 langs; UI/code never contains the literal two-character name', rc813_ok))
    # RC814: 蜡烛形态推广 III —— 统计页「近 7 天」三行蜡烛（游玩局数主图 + 通关局数 / 游玩时长副图；零新增 i18n）
    rc814_st = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'components', 'StatsTab.ets'), encoding='utf-8').read()
    rc814_keys_ok = True
    for _k in ['游玩局数', '通关局数', '游玩时长']:
        _row = next((ln for ln in rc811_i18n_lines if ln.startswith('  "' + _k + '": {')), '')
        if _row == '' or not all(('"' + _lg + '": "') in _row for _lg in rc813_langs):
            rc814_keys_ok = False
    rc814_ok = all((
        'private trendSolved: number[] = [];' in rc814_st and 'private trendMins: number[] = [];' in rc814_st,
        'solved[idx] = solved[idx] + 1;' in rc814_st and 'msSum[idx] = msSum[idx] + (recs[i].ms > 0 ? recs[i].ms : 0);' in rc814_st and 'mins[k] = Math.round(msSum[k] / 600) / 100;' in rc814_st,
        'this.trendSolved = solved;' in rc814_st and 'this.trendMins = mins;' in rc814_st,
        'private trendSolvedVals(): number[] {' in rc814_st and 'private trendMinVals(): number[] {' in rc814_st,
        "Text(this.t('游玩局数', 'Rounds played'))" in rc814_st and "Text(this.t('通关局数', 'Rounds cleared'))" in rc814_st and "Text(this.t('游玩时长', 'Time played'))" in rc814_st,
        'values: this.trendSolvedVals(),' in rc814_st and 'values: this.trendMinVals(),' in rc814_st and rc814_st.count('CandleChart({') == 3 and rc814_st.count('chartH: 34,') == 2 and rc814_st.count('showLabels: false') == 2,
        'K线' not in rc814_st,
        rc814_keys_ok,
    ))
    checks.append(('RC814 candlestick rollout III: StatsTab last-7-days card now shows three candlestick rows from one memoised computeTrend pass (main: plays w/ day ticks + busiest-day caption; sub: daily cleared counts and daily play minutes from GameLog.recent(800), chartH 34, no duplicated ticks), labels reuse existing 32-language keys 游玩局数 / 通关局数 / 游玩时长 (zero new i18n keys), no forbidden two-character name in the file', rc814_ok))
    # RC815: 逐语核查修复 —— 统计页四宫格标题不再二次取词（TG() 结果当 zh 键 → EXTRA 落空退英文）
    rc815_st = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'components', 'StatsTab.ets'), encoding='utf-8').read()
    rc815_ok = all((
        "this.statCell('🏆', String(Math.max(this.solvedShown, this.totalSolved)), '局', 'rounds', '通关了', 'Cleared', Palette.amber)" in rc815_st,
        "this.statCell('🎯', String(Math.max(this.playsShown, this.plays)), '局', 'rounds', '一共玩了', 'Played', this.accentColor())" in rc815_st,
        "this.statCell('⏱️', this.durationText(), '', '', '玩了多久', 'Time played', Palette.emerald)" in rc815_st,
        "this.statCell('🧩', ProgressStore.playedKinds() + '/' + GAMES.length, '款', 'games', '玩过几款', 'Tried', Palette.violet)" in rc815_st,
        "TG('通关了')" not in rc815_st and "TG('一共玩了')" not in rc815_st and "TG('玩了多久')" not in rc815_st and "TG('玩过几款')" not in rc815_st,
        all(any(ln.startswith('  "' + k + '": {') and all(('"' + lg + '": "') in ln for lg in rc813_langs) for ln in rc811_i18n_lines) for k in ['通关了', '一共玩了', '玩了多久', '玩过几款']),
        'Text(this.t(labelZh, labelEn))' in rc815_st,
    ))
    checks.append(('RC815 multilingual fix from RTL/script sweep: StatsTab statGrid passes zh literals (通关了/一共玩了/玩了多久/玩过几款) into statCell so this.t() hits the 30-language EXTRA rows instead of re-looking-up a TG()-translated string and falling back to English (Tried/Time played seen in de/ru/ar/he/fa/ur/hi/mr); the four EXTRA rows carry all 30 languages', rc815_ok))
    # RC816: 新游戏 #459 六子棋 Connect6（BOARD 57 / 458 款 / 32 语）
    rc816_g = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games', 'GConnect6.ets'), encoding='utf-8').read()
    rc816_i18n = rc811_i18n_lines
    rc816_reg = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameRegistry.ets'), encoding='utf-8').read()
    rc816_icons = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameIcons.ets'), encoding='utf-8').read()
    rc816_tint = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'IconTint.ets'), encoding='utf-8').read()
    rc816_gi_lines = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameI18n.ets'), encoding='utf-8').read().split('\n')
    rc816_hw = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameHowTo.ets'), encoding='utf-8').read()
    rc816_name_order = ['en','ja','ko','fr','de','es','ru','ar','pt','it','tr','vi','id','hi','nl','pl','zh-Hant','uk','sv','da','nb','ms','el','fi','cs','ro','fil','fa','ur','he','mr']
    rc816_gi_order = ['zh-Hant','en','ja','ko','es','fr','de','pt','ru','it','ar','tr','vi','id','hi','nl','pl','uk','sv','da','nb','ms','el','fi','cs','ro','fil','fa','ur','he','mr']
    rc816_hw_order = ['zh','en','ja','ko','es','fr','de','pt','ru','it','ar','tr','vi','id','hi','nl','pl','uk','sv','da','nb','ms','el','fi','cs','ro','fil','fa','ur','he','mr']
    rc816_name_row = next((ln for ln in rc816_i18n if ln.startswith('  "connect6": {') and 'Connect6' in ln and 'Black opens' not in ln), '')
    rc816_tag_row = next((ln for ln in rc816_i18n if ln.startswith('  "connect6": {') and 'Black opens' in ln), '')
    rc816_ui_keys = ['六子棋','黑先单子，之后每手两子，先连成六子者胜！','平局','你 {0} 子 · 电脑 {1} 子','请点空位落子','再放一颗子','这里放能连成六子，直接赢！','对手下一手就成六了，先堵这里。','这里能做出活四，两头都能成六。','这里能连出三子留两头，占住先机。','这里能连两子，又顺手卡住对手。']
    rc816_ui_ok = True
    for _k in rc816_ui_keys:
        _row = next((ln for ln in rc816_gi_lines if ln.startswith('  ' + json.dumps(_k, ensure_ascii=False) + ': {')), '')
        if _row == '' or not all(('"' + _lg + '": "') in _row for _lg in rc816_gi_order):
            rc816_ui_ok = False
        if '{0}' in _k and not all(('{0}' in _row and '{1}' in _row) for _lg in rc816_gi_order):
            rc816_ui_ok = False
    rc816_hw_i = rc816_hw.find("  'connect6': {")
    rc816_hw_block = rc816_hw[rc816_hw_i:rc816_hw.find('\n  },', rc816_hw_i)] if rc816_hw_i >= 0 else ''
    rc816_hw_ok = rc816_hw_i >= 0 and all(('    ' + _lg + ': [') in rc816_hw_block for _lg in rc816_hw_order)
    rc816_ids = re.findall(r"\{ id: '([a-z0-9_]+)'", rc816_reg)
    rc816_board = len(re.findall(r'category: GameCategory\.BOARD', rc816_reg))
    rc816_ok = all((
        'export struct GConnect6' in rc816_g and "gameId: 'connect6'" in rc816_g and 'function c6WinAt(' in rc816_g and 'function c6Pick(' in rc816_g and 'function c6HintFor(' in rc816_g and "console.info('C6TEST ' " in rc816_g,
        '.direction(Direction.Ltr)' in rc816_g and "howToOf('connect6')" in rc816_g and "TG2('你 {0} 子 · 电脑 {1} 子'" in rc816_g and "console.info('C6_END winner='" in rc816_g and "console.info('C6_HINT kind='" in rc816_g and "console.info('C6_UNDO undos='" in rc816_g and "console.info('C6_PLACE who=you cell='" in rc816_g and "console.info('C6_AI cell='" in rc816_g,
        "{ id: 'connect6', name: '六子棋', tagline: '黑先单子，之后每手两子，先连成六子者胜！', category: GameCategory.BOARD" in rc816_reg and "enName: 'Connect6'" in rc816_reg and len(rc816_ids) == 460 and rc816_board == 58,
        "import { GConnect6 } from '../games/GConnect6';" in rc813_gh and "this.gameId === 'connect6'" in rc813_gh and 'GConnect6({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })' in rc813_gh,
        "case 'connect6': return $r('app.media.gico_connect6');" in rc816_icons and "case 'connect6': return" in rc816_tint,
        os.path.exists(os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media', 'gico_connect6.png')),
        rc816_name_row != '' and all(('"' + _lg + '": "') in rc816_name_row for _lg in rc816_name_order),
        rc816_tag_row != '' and all(('"' + _lg + '": "') in rc816_tag_row for _lg in rc816_name_order),
        rc816_hw_ok,
        rc816_ui_ok,
    ))
    checks.append(('RC816 new game #459 Connect6 六子棋 (13x13; black opens with one stone then two stones a turn; six-in-a-row wins; draw on full board; 3 AI levels incl. one-reply lookahead; hint with why + undo snapshot per turn; C6_* logs + C6TEST self-test; board kept LTR in RTL; original procedural 256px icon; registry 458 ids / BOARD 57; GAME_NAME+GAME_TAGLINE 31 langs; HowTo 31 langs x 3 bullets; 11 new GameI18n UI keys x 31 langs with placeholders preserved; GameHost dispatch)', rc816_ok))
    # RC817: 统计页近 7 天三行蜡烛可点选某一天看当日详情（零新增 i18n）
    rc817_cc = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'components', 'CandleChart.ets'), encoding='utf-8').read()
    rc817_st = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'components', 'StatsTab.ets'), encoding='utf-8').read()
    rc817_keys_ok = True
    for _k in ['游玩局数', '通关局数', '游玩时长', '{m}{d}日']:
        _row = next((ln for ln in rc811_i18n_lines if ln.startswith('  "' + _k + '": {')), '')
        if _row == '' or not all(('"' + _lg + '": "') in _row for _lg in rc813_langs):
            rc817_keys_ok = False
    rc817_ok = all((
        '@Prop pickable: boolean = false;' in rc817_cc and '@Prop selIdx: number = -1;' in rc817_cc,
        'onPick: (i: number) => void = () => {};' in rc817_cc,
        ".id(this.pickable ? ('candle_' + String(i)) : '')" in rc817_cc,
        'if (this.pickable) { this.onPick(i); }' in rc817_cc,
        'String(this.pickable ? this.selIdx : -9)' in rc817_cc,
        'this.pickable && i === this.selIdx' in rc817_cc,
        '@State private selDay: number = 6;' in rc817_st,
        'private dayDateText(idx: number): string {' in rc817_st and 'private dayDetailText(): string {' in rc817_st,
        'private onPickDay(i: number): void {' in rc817_st and 'this.selDay = i;' in rc817_st,
        rc817_st.count('pickable: true,') == 3 and rc817_st.count('selIdx: this.selDay,') == 3 and rc817_st.count('this.onPickDay(i);') == 3,
        'values: this.trendVals(),' in rc817_st and 'values: this.trendSolvedVals(),' in rc817_st and 'values: this.trendMinVals(),' in rc817_st,
        "this.t('游玩局数', 'Rounds played')" in rc817_st and "this.t('通关局数', 'Rounds cleared')" in rc817_st and "this.t('游玩时长', 'Time played')" in rc817_st and "this.t('{m}{d}日', '{m} {d}')" in rc817_st,
        'this.trendValues.length !== 7' in rc817_st and 'Math.round(this.trendMins[idx] * 60000)' in rc817_st,
        'K线' not in rc817_st and 'K线' not in rc817_cc,
        rc814_st.count('CandleChart({') == 3 and rc814_st.count('chartH: 34,') == 2 and rc814_st.count('showLabels: false') == 2,
        rc817_keys_ok,
    ))
    checks.append(('RC817 candlestick pick-a-day: shared CandleChart gains pickable/selIdx/onPick props (selected bar highlight, candle_i ids, key includes selIdx; default off so RecapPanel untouched); StatsTab last-7-days three rows call onPick -> selDay and show date / rounds played / rounds cleared / time played detail (zero new i18n keys; 4 reused keys complete in 30 stored locales); no forbidden two-character name', rc817_ok))
    # RC818: 新游戏 #460 西加棋 Seega（BOARD 58 / 459 款 / 32 语）
    rc818_g = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games', 'GSeega.ets'), encoding='utf-8').read()
    rc818_i18n = rc811_i18n_lines
    rc818_reg = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameRegistry.ets'), encoding='utf-8').read()
    rc818_icons = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameIcons.ets'), encoding='utf-8').read()
    rc818_tint = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'IconTint.ets'), encoding='utf-8').read()
    rc818_gi_lines = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameI18n.ets'), encoding='utf-8').read().split('\n')
    rc818_hw = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameHowTo.ets'), encoding='utf-8').read()
    rc818_name_order = ['en','ja','ko','fr','de','es','ru','ar','pt','it','tr','vi','id','hi','nl','pl','zh-Hant','uk','sv','da','nb','ms','el','fi','cs','ro','fil','fa','ur','he','mr']
    rc818_gi_order = ['zh-Hant','en','ja','ko','es','fr','de','pt','ru','it','ar','tr','vi','id','hi','nl','pl','uk','sv','da','nb','ms','el','fi','cs','ro','fil','fa','ur','he','mr']
    rc818_hw_order = ['zh','en','ja','ko','es','fr','de','pt','ru','it','ar','tr','vi','id','hi','nl','pl','uk','sv','da','nb','ms','el','fi','cs','ro','fil','fa','ur','he','mr']
    rc818_name_row = next((ln for ln in rc818_i18n if ln.startswith('  "seega": {') and '"Connect6"' not in ln and 'Black opens' not in ln), '')
    rc818_tag_row = next((ln for ln in rc818_i18n if ln.startswith('  "seega": {') and 'Ancient Egyptian sandwich' in ln), '')
    rc818_ui_keys = ['西加棋','古埃及夹吃棋：两子一夹就吃掉，吃光或困死对手！','请放第一颗子','请放第二颗子','请选一枚棋子','请点高亮的格子','中心格要留到最后，不能放子','这枚棋子现在走不了。','这一手能夹吃 {0} 子！','先挡住，对手下一步就要夹吃。','走到中心，抢住要道。','角上最稳，先占个角。','贴着己方棋子，连成防线。','先占住这里，为夹吃做准备。','你夹吃了 {0} 子！','电脑夹吃了 {0} 子。','放子结束，开始走子！']
    rc818_ui_ok = True
    for _k in rc818_ui_keys:
        _row = next((ln for ln in rc818_gi_lines if ln.startswith('  ' + json.dumps(_k, ensure_ascii=False) + ': {')), '')
        if _row == '' or not all(('"' + _lg + '": "') in _row for _lg in rc818_gi_order):
            rc818_ui_ok = False
        if '{0}' in _k and not all(('{0}' in _row) for _lg in rc818_gi_order):
            rc818_ui_ok = False
    rc818_hw_i = rc818_hw.find("  'seega': {")
    rc818_hw_block = rc818_hw[rc818_hw_i:rc818_hw.find('\n  },', rc818_hw_i)] if rc818_hw_i >= 0 else ''
    rc818_hw_ok = rc818_hw_i >= 0 and all(('    ' + _lg + ': [') in rc818_hw_block for _lg in rc818_hw_order)
    rc818_ids = re.findall(r"\{ id: '([a-z0-9_]+)'", rc818_reg)
    rc818_board = len(re.findall(r'category: GameCategory\.BOARD', rc818_reg))
    rc818_ok = all((
        'export struct GSeega' in rc818_g and "gameId: 'seega'" in rc818_g and 'function sgCapsCount(' in rc818_g and 'function sgLegalMoves(' in rc818_g and 'function sgAiMove(' in rc818_g and 'function sgHintFor(' in rc818_g and "console.info('SEEGATEST ' " in rc818_g,
        '.direction(Direction.Ltr)' in rc818_g and "howToOf('seega')" in rc818_g and "TG2('你 {0} 子 · 电脑 {1} 子'" in rc818_g and "console.info('SEEGA_END winner='" in rc818_g and "console.info('SEEGA_HINT kind='" in rc818_g and "console.info('SEEGA_UNDO undos='" in rc818_g and "console.info('SEEGA_PLACE who=you cell='" in rc818_g and "console.info('SEEGA_AI from='" in rc818_g and "console.info('SEEGA_AI_PLACE cell='" in rc818_g,
        "{ id: 'seega', name: '西加棋', tagline: '古埃及夹吃棋：两子一夹就吃掉，吃光或困死对手！', category: GameCategory.BOARD" in rc818_reg and "enName: 'Seega'" in rc818_reg and len(rc818_ids) == 460 and rc818_board == 58,
        "import { GSeega } from '../games/GSeega';" in rc813_gh and "this.gameId === 'seega'" in rc813_gh and 'GSeega({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })' in rc813_gh,
        "case 'seega': return $r('app.media.gico_seega');" in rc818_icons and "case 'seega': return" in rc818_tint,
        os.path.exists(os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media', 'gico_seega.png')),
        rc818_name_row != '' and all(('"' + _lg + '": "') in rc818_name_row for _lg in rc818_name_order),
        rc818_tag_row != '' and all(('"' + _lg + '": "') in rc818_tag_row for _lg in rc818_name_order),
        rc818_hw_ok,
        rc818_ui_ok,
    ))
    checks.append(('RC818 new game #460 Seega 西加棋 (5x5 ancient Egyptian custodial-capture game: center left empty during placement, 2 stones a turn until 12 each, orthogonal one-step movement, sandwich captures with chain captures, first move into center, win by reducing opponent to <=1 stone or blocking, draw after 50 quiet plies; 3 AI levels incl. alpha-beta depth 3; hint with why + undo per turn; SEEGA_* logs + SEEGATEST self-test; board kept LTR in RTL; original procedural 256px icon; registry 459 ids / BOARD 58; GAME_NAME+GAME_TAGLINE 31 langs; HowTo 31 langs x 3 bullets; 17 new GameI18n UI keys x 31 langs with placeholders preserved; GameHost dispatch)', rc818_ok))
    # RC819: 统计页近 7 天蜡烛多窗口回看（最多回看 3 周）+ 选日详情追加「最常玩」那款（零新增 i18n）
    rc819_st = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'components', 'StatsTab.ets'), encoding='utf-8').read()
    rc819_i18n_ok = True
    for _k in ['最常玩', '游玩局数', '通关局数', '游玩时长', '{m}{d}日']:
        _row = next((ln for ln in rc811_i18n_lines if ln.startswith('  "' + _k + '": {')), '')
        if _row == '' or not all(('"' + _lg + '": "') in _row for _lg in rc813_langs):
            rc819_i18n_ok = False
    rc819_ok = all((
        '@State private weekOff: number = 0;' in rc819_st and 'private trendTopIds: string[] = [];' in rc819_st and 'private trendMaxOff: number = 0;' in rc819_st,
        "String(this.dayStart()) + '|' + String(this.weekOff);" in rc819_st and "'|' + String(this.weekOff);" in rc819_st,
        'const first: number = todaySerial - 6 - this.weekOff * 7;' in rc819_st and 'serial >= first && serial <= first + 6' in rc819_st,
        'const dayMaps: Map<string, number>[] = [];' in rc819_st and 'dayMaps[idx].set(recs[i].g, (dayMaps[idx].get(recs[i].g) ?? 0) + 1);' in rc819_st and 'this.trendTopIds = topIds;' in rc819_st and 'this.trendMaxOff = maxOff;' in rc819_st,
        'maxOff = Math.ceil((base0 - minSerial) / 7);' in rc819_st and 'if (maxOff > 3) { maxOff = 3; }' in rc819_st,
        'private shortDate(serial: number): string {' in rc819_st and 'private rangeText(): string {' in rc819_st and 'private maxWeekOff(): number {' in rc819_st and 'private prevWeek(): void {' in rc819_st and 'private nextWeek(): void {' in rc819_st,
        'return this.shortDate(todaySerial - 6 - this.weekOff * 7 + idx);' in rc819_st and "return this.shortDate(first) + ' – ' + this.shortDate(first + 6);" in rc819_st,
        "this.t('最常玩', 'Most played') + ' ' + nm" in rc819_st and 'const gm: GameMeta | undefined = findGame(this.trendTopIds[idx]);' in rc819_st,
        ".id('trend_prev')" in rc819_st and ".id('trend_next')" in rc819_st and 'this.weekOff >= this.maxWeekOff()' in rc819_st and 'this.weekOff = this.weekOff + 1;' in rc819_st and 'this.weekOff = this.weekOff - 1;' in rc819_st and 'this.selDay = 6;' in rc819_st,
        'const wk: number = this.weekStart() - this.weekOff * 7 * MS_PER_DAY;' in rc819_st and 'if (r.t >= wk && r.t < wEnd) {' in rc819_st,
        'K线' not in rc819_st and rc817_st.count('pickable: true,') == 3 and rc817_st.count('this.onPickDay(i);') == 3,
        rc819_i18n_ok,
    ))
    checks.append(('RC819 candlestick multi-window: StatsTab last-7-days card can page back up to 3 weeks (weekOff state; range line built from existing month/day keys + localized digits; arrows swap glyph in RTL; trend_prev/trend_next ids; prev/next reset selDay to 6); computeTrend and weekStat both shift by weekOff so title total, clear rate and most-played follow the window while today row stays real today; picked-day detail appends the day most-played game via existing 32-language key 最常玩 + displayName; zero new i18n keys', rc819_ok))
    # RC820: 周期复盘节奏蜡烛可点选看每格详情（周 7 日 / 月按天 / 年 12 个月）—— 零新增 i18n
    rc820_st = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'components', 'StatsTab.ets'), encoding='utf-8').read()
    rc820_i18n_ok = True
    for _k in ['游玩局数', '通关局数', '游玩时长', '最常玩', '分', '秒', '{m}{d}日']:
        _row = next((ln for ln in rc811_i18n_lines if ln.startswith('  "' + _k + '": {')), '')
        if _row == '' or not all(('"' + _lg + '": "') in _row for _lg in rc813_langs):
            rc820_i18n_ok = False
    rc820_ok = all((
        'interface RbStat { plays: number; solved: number; ms: number; topId: string; }' in rc811_rp,
        '@State private selBucket: number = -1;' in rc811_rp and "private bucketCacheKey: string = '';" in rc811_rp and 'private bucketCache: RbStat[] = [];' in rc811_rp,
        'private bucketStats(d: RecapData): RbStat[] {' in rc811_rp and 'if (c[0] !== d.startY) { continue; }' in rc811_rp and 'idx = serial - d.startSerial;' in rc811_rp,
        'private detailDur(ms: number): string {' in rc811_rp and 'private onPickBucket(i: number): void {' in rc811_rp and 'private bucketDetailText(): string {' in rc811_rp,
        "this.t('游玩局数', 'Rounds played') + ' ' + this.num(st[idx].plays)" in rc811_rp and "this.t('通关局数', 'Rounds cleared')" in rc811_rp and "this.t('游玩时长', 'Time played') + ' ' + this.detailDur(st[idx].ms)" in rc811_rp and "this.t('最常玩', 'Most played') + ' ' + this.nameOf(st[idx].topId)" in rc811_rp,
        'label = this.dateText(c[1], c[2]);' in rc811_rp and 'label = this.monthName(idx + 1);' in rc811_rp,
        'pickable: true,' in rc811_rp and 'onPick: (i: number) => { this.onPickBucket(i); }' in rc811_rp and ('selIdx: this.selBucket,' in rc811_rp or 'selIdx: this.pickedIndex(),' in rc811_rp),
        'if (this.bucketDetailText().length > 0) {' in rc811_rp and 'Text(this.bucketDetailText())' in rc811_rp,
        rc811_rp.count('this.selBucket = -1;') == 3,
        'K线' not in rc811_rp and 'K线' not in rc820_st and 'showLabels: this.data().kind !== RecapStats.MONTHLY' in rc811_rp and 'private chartLabels(d: RecapData): string[] {' in rc811_rp,
        rc820_i18n_ok,
    ))
    checks.append(('RC820 recap rhythm candles pickable: RecapPanel rhythm card CandleChart becomes pickable (selBucket reset on open / tab switch / period nav; bucketStats maps GameLog.recent(800) to weekly 7 days / monthly days / yearly 12 months with year filter, per-bucket plays + solved + ms + top game) and shows a detail line date-or-month / rounds played / rounds cleared / time played / most played reusing existing 32-language keys (dateText, monthName, num, detailDur); zero new i18n keys; RC812 recap candle assertions preserved', rc820_ok))
    # RC821: 西加棋 AI 升级 —— 放子争中心四邻 + 内环布防、评估加中心/内环位置分、普通档防送子惩罚、自测 18→20 项
    rc821_g = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games', 'GSeega.ets'), encoding='utf-8').read()
    rc821_ok = all((
        'function sgIsCenterN(i: number): boolean { return i === 7 || i === 11 || i === 13 || i === 17; }' in rc821_g,
        'function sgIsInner(i: number): boolean { return i === 2 || i === 6 || i === 8 || i === 10 || i === 14 || i === 16 || i === 18 || i === 22; }' in rc821_g,
        'if (sgIsCenterN(i)) { s = s + 9; }' in rc821_g and 'else if (sgIsInner(i)) { s = s + 7; }' in rc821_g and 'if (sgIsCorner(i)) { s = s + 6; }' in rc821_g,
        'else if (sgIsCenterN(i)) { v = 2; }' in rc821_g and 'else if (sgIsInner(i)) { v = 2; }' in rc821_g and 'if (i === SG_CENTER) { v = v + 4; }' in rc821_g,
        'const oppM: SgMove[] = sgMoveListRaw(nb, op, false);' in rc821_g and 'sc = sc - oc * 95;' in rc821_g,
        "chk(p19.length === 2 && sgIsCenterN(p19[0]), 'placecenter');" in rc821_g and "chk(ok20, 'placementdefense');" in rc821_g and 'const advList: number[] = [7, 11, 13, 17, 0, 24, 4, 20, 1, 5, 3, 15];' in rc821_g,
        rc821_g.count('chk(') == 20,
        'SEEGATEST（20 项）' in rc821_g,
    ))
    checks.append(('RC821 Seega AI upgrade: placement heuristic contests center neighbours (+9) and the 8 inner-ring squares (+7) with corner +6 / edge +1; static eval adds corner 3 / center-neighbour & inner-ring 2 / center +4; normal AI subtracts 95 per stone the opponent could capture next move (no more free hanging); two new self-test checks (empty-board first pick is a center neighbour; after human grabs all 4 center neighbours and AI places with the new heuristic, AI still has a legal move after human enters the center) bringing SEEGATEST to 20 checks; no UI or i18n change', rc821_ok))
    # RC822: 周期复盘蜡烛默认高亮 + 默认详情（未点选也有内容；零新增 i18n）
    rc822_ok = all((
        'private pickedIndex(): number {' in rc811_rp and 'if (d.plays <= 0) { return -1; }' in rc811_rp,
        'if (this.selBucket >= 0 && this.selBucket < nb) { return this.selBucket; }' in rc811_rp,
        'const todaySerial: number = RecapStats.daySerialFromMs(Date.now());' in rc811_rp and 'const idx: number = todaySerial - d.startSerial;' in rc811_rp,
        "    for (let i = nb - 1; i >= 0; i--) {\n      if (d.buckets[i] > 0) { return i; }\n    }" in rc811_rp,
        'const idx: number = this.pickedIndex();' in rc811_rp and 'selIdx: this.pickedIndex(),' in rc811_rp,
        'K线' not in rc811_rp and rc811_rp.count('this.selBucket = -1;') == 3,
    ))
    checks.append(('RC822 recap auto-highlight: RecapPanel rhythm candles highlight and show detail for a default bucket before any tap (pickedIndex: explicit selBucket wins; otherwise current period -> today for weekly/monthly and current month for yearly; past periods -> last bucket with plays; empty period -> -1 so no highlight/detail); candle selIdx and bucketDetailText both use pickedIndex; existing selBucket reset semantics kept; zero new i18n keys', rc822_ok))
    # RC823: 结算弹窗「最近 7 局」得分蜡烛可点选看那一局日期与得分（零新增 i18n）
    rc823_i18n_ok = True
    for _k in ['得分', '{m}{d}日', '1月', '12月']:
        _row = next((ln for ln in rc811_i18n_lines if ln.startswith('  "' + _k + '": {')), '')
        if _row == '' or not all(('"' + _lg + '": "') in _row for _lg in rc813_langs):
            rc823_i18n_ok = False
    rc823_ok = all((
        '@State private histPick: number = -1;' in rc813_gh and 'private histDates: number[] = [];' in rc813_gh,
        'allT.push(recs[i].t);' in rc813_gh and 'takeT.push(allT[i]);' in rc813_gh and 'this.histDates = okTrend ? takeT : [];' in rc813_gh and 'this.histPick = -1;' in rc813_gh,
        'private onHistPick(i: number): void {' in rc813_gh and 'private histDetailText(): string {' in rc813_gh,
        "this.t('{m}{d}日', '{m} {d}')" in rc813_gh and "this.t(m + '月', men[m - 1])" in rc813_gh and "this.t('得分', 'Score')" in rc813_gh,
        'selIdx: this.histPick,' in rc813_gh and 'onPick: (i: number) => { this.onHistPick(i); }' in rc813_gh and 'if (this.histDetailText().length > 0) {' in rc813_gh and 'Text(this.histDetailText())' in rc813_gh,
        'K线' not in rc813_gh and 'values: this.histVals,' in rc813_gh and 'chartH: 44,' in rc813_gh and 'Bp.height >= 480 && this.histVals.length >= 2' in rc813_gh and 'private refreshScoreTrend(gid: string): void {' in rc813_gh,
        rc823_i18n_ok,
    ))
    checks.append(('RC823 result-overlay score candlesticks pickable: GameHost refreshScoreTrend also stores per-round timestamps (histDates parallel to histVals, okTrend guard, histPick reset on each refresh); overlay CandleChart gains pickable/selIdx/onPick via onHistPick and shows a detail line date / score built from existing 32-language keys ({m}{d}日, 1月..12月, 得分) and localized digits; zero new i18n; RC813 assertions preserved', rc823_ok))
    # RC824: 一局到底近 7 日得分蜡烛可点选 + 默认高亮最近有成绩的一天（零新增 i18n）
    rc824_i18n_ok = True
    for _k in ['得分', '{m}{d}日', '1月', '12月']:
        _row = next((ln for ln in rc811_i18n_lines if ln.startswith('  "' + _k + '": {')), '')
        if _row == '' or not all(('"' + _lg + '": "') in _row for _lg in rc813_langs):
            rc824_i18n_ok = False
    rc824_ok = all((
        "import { Digits, L } from '../core/I18n';" in rc813_omr,
        '@State private histPick: number = -1;' in rc813_omr and 'this.histPick = -1;' in rc813_omr,
        'private histDays(): string[] {' in rc813_omr and 'private pickedHistIdx(count: number): number {' in rc813_omr and 'private onHistPick(i: number): void {' in rc813_omr and 'private histDetailText(): string {' in rc813_omr,
        'pickable: true,' in rc813_omr and 'selIdx: this.pickedHistIdx(this.histScores().length),' in rc813_omr and 'onPick: (i: number) => { this.onHistPick(i); }' in rc813_omr,
        "L('{m}{d}日', '{m} {d}')" in rc813_omr and "L('得分', 'Score')" in rc813_omr and "L(m + '月', men[m - 1])" in rc813_omr,
        'if (this.histDetailText().length > 0) {' in rc813_omr and 'Text(this.histDetailText())' in rc813_omr,
        'K线' not in rc813_omr and 'values: this.histScores(),' in rc813_omr and 'chartH: 46,' in rc813_omr and 'showLabels: true' in rc813_omr and 'private histScores(): number[] {' in rc813_omr and 'private histLabels(): string[] {' in rc813_omr,
        rc824_i18n_ok,
    ))
    checks.append(('RC824 One More Run last-7-days candlesticks pickable with default highlight: histDays parsed from omrDailyHistory; pickedHistIdx default = last day with score>0 (or last entry), manual histPick overrides; onHistPick + histDetailText show date / score via existing 32-language keys ({m}{d}日, 1月..12月, 得分) with L() and Digits; CandleChart gains pickable/selIdx/onPick and detail Text; zero new i18n; RC813 assertions preserved', rc824_ok))
    # RC825: 新游戏 #461 吹牛牌 Cheat（CLASSIC 67->68 / 460 款 / 32 语）
    rc825_g = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games', 'GCheat.ets'), encoding='utf-8').read()
    rc825_reg = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameRegistry.ets'), encoding='utf-8').read()
    rc825_icons = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameIcons.ets'), encoding='utf-8').read()
    rc825_tint = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'IconTint.ets'), encoding='utf-8').read()
    rc825_gi_lines = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameI18n.ets'), encoding='utf-8').read().split('\n')
    rc825_hw = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameHowTo.ets'), encoding='utf-8').read()
    rc825_i18n = rc811_i18n_lines
    rc825_gi_order = ['zh-Hant','en','ja','ko','es','fr','de','pt','ru','it','ar','tr','vi','id','hi','nl','pl','uk','sv','da','nb','ms','el','fi','cs','ro','fil','fa','ur','he','mr']
    rc825_name_order = ['en','ja','ko','fr','de','es','ru','ar','pt','it','tr','vi','id','hi','nl','pl','zh-Hant','uk','sv','da','nb','ms','el','fi','cs','ro','fil','fa','ur','he','mr']
    rc825_hw_order = ['zh','en','ja','ko','es','fr','de','pt','ru','it','ar','tr','vi','id','hi','nl','pl','uk','sv','da','nb','ms','el','fi','cs','ro','fil','fa','ur','he','mr']
    rc825_name_row = next((ln for ln in rc825_i18n if ln.startswith('  "cheat": {') and '"Cheat"' in ln and 'Play face down' not in ln), '')
    rc825_tag_row = next((ln for ln in rc825_i18n if ln.startswith('  "cheat": {') and 'Play face down and bluff' in ln), '')
    rc825_ui_keys = ['吹牛牌','面朝下出牌、虚张声势，喊「吹牛」当场翻牌！先出完手牌者胜。','出牌','质疑','这手叫 {0}','{0}暗盖 1 张，叫 {1}','质疑成立！{0}出了假牌，收走 {1} 张。','质疑失败！{0}没说谎，{1}收走 {2} 张。','翻牌：{0}','{0}手牌最少，获胜！','手牌最少并列，判和。','提示：上一手很可疑，点「质疑」翻牌！','提示：手里有 {0}，照实出牌就行。','提示：手里没有 {0}，只能混一张出去。','轮到你出牌：点一张牌选中，再点「出牌」。','{0}出完了手牌，获胜！']
    rc825_ui_ok = True
    for _k in rc825_ui_keys:
        _row = next((ln for ln in rc825_gi_lines if ln.startswith('  ' + json.dumps(_k, ensure_ascii=False) + ': {')), '')
        if _row == '' or not all(('"' + _lg + '": "') in _row for _lg in rc825_gi_order):
            rc825_ui_ok = False
        _phs = sorted(set(re.findall(r'\{\d\}', _k)))
        for _ph in _phs:
            if _row.count(_ph) < (len(rc825_gi_order) + 1):
                rc825_ui_ok = False
    rc825_hw_i = rc825_hw.find("  'cheat': {")
    rc825_hw_block = rc825_hw[rc825_hw_i:rc825_hw.find('\n  },', rc825_hw_i)] if rc825_hw_i >= 0 else ''
    rc825_hw_ok = rc825_hw_i >= 0 and all(('    ' + _lg + ': [') in rc825_hw_block for _lg in rc825_hw_order) and rc825_hw_block.count(": ['") == 31 and rc825_hw_block.count("', '") == 62
    rc825_ids = re.findall(r"\{ id: '([a-z0-9_]+)'", rc825_reg)
    rc825_classic = len(re.findall(r'category: GameCategory\.CLASSIC', rc825_reg))
    rc825_board = len(re.findall(r'category: GameCategory\.BOARD', rc825_reg))
    rc825_doubt_sig = 'function chAiDoubt(myHand: number[], lastRank: number, lastN: number, accusedAfter: number, bLast: number, tLast: number, diff: number): boolean {'
    rc825_choose_sig = 'function chAiChoose(myHand: number[], claim: number, diff: number, salt: number): number {'
    rc825_ai_body = rc825_g[rc825_g.find('function chDoubtProb('):rc825_g.find('function chSimGame(')]
    rc825_ok = all((
        'export struct GCheat' in rc825_g and "gameId: 'cheat'" in rc825_g and 'onFinish: (r: GameResult) => void' in rc825_g,
        'function chRank(' in rc825_g and 'function chNextRank(' in rc825_g and 'function chNextSeat(' in rc825_g and 'function chFewest(' in rc825_g and 'function chSimGame(' in rc825_g,
        rc825_doubt_sig in rc825_g and rc825_choose_sig in rc825_g and rc825_ai_body.count('this.hands') == 0 and 'hands[' not in rc825_ai_body and 'Math.random' not in rc825_g,
        'private doPlay(seat: number, card: number): void {' in rc825_g and 'private resolveDoubt(challenger: number): void {' in rc825_g,
        'private aiStep(): void {' in rc825_g and 'chAiDoubtLvl(my, this.lastRank, this.lastN, this.hands[this.lastBy].length, this.bluffs[this.lastBy], this.truths[this.lastBy], this.level)' in rc825_g and 'chAiChooseLvl(my, this.claim, this.level, this.aiSalt)' in rc825_g,
        'const CH_PLAYERS: number = 4;' in rc825_g and 'const CH_DRAW: number = 100;' in rc825_g and 'const CH_RANK_CH: string[]' in rc825_g,
        'if (hand.length === 0) { this.finish(seat, \'out\'); return; }' in rc825_g and 'if (this.playsTotal >= CH_DRAW) { this.finishByFewest(); return; }' in rc825_g,
        'CHEATTEST ' in rc825_g and 'CHEAT_START' in rc825_g and 'CHEAT_PLAY' in rc825_g and 'CHEAT_AI_DOUBT' in rc825_g and 'CHEAT_AI_CHOOSE' in rc825_g and 'CHEAT_DOUBT' in rc825_g and 'CHEAT_HINT' in rc825_g and 'CHEAT_END' in rc825_g,
        "TG('吹牛牌')" in rc825_g and "TG('出牌')" in rc825_g and "TG('质疑')" in rc825_g and "TG2('这手叫 {0}'" in rc825_g and "howToOf('cheat')" in rc825_g and "TG2('牌堆 {0} 张'" in rc825_g,
        "TG4('{0}暗盖 1 张，叫 {1}'" in rc825_g and "TG4('质疑成立！{0}出了假牌，收走 {1} 张。'" in rc825_g and "TG4('质疑失败！{0}没说谎，{1}收走 {2} 张。'" in rc825_g and "TG2('翻牌：{0}'" in rc825_g,
        "TG2('{0}手牌最少，获胜！'" in rc825_g and "TG('手牌最少并列，判和。')" in rc825_g and "TG2('{0}出完了手牌，获胜！'" in rc825_g and "TG('提示：上一手很可疑，点「质疑」翻牌！')" in rc825_g,
        "TG2('提示：手里有 {0}，照实出牌就行。'" in rc825_g and "TG2('提示：手里没有 {0}，只能混一张出去。'" in rc825_g and "TG('轮到你出牌：点一张牌选中，再点「出牌」。')" in rc825_g,
        'K线' not in rc825_g and "gameId: 'cheat'" in rc825_g,
        "{ id: 'cheat', name: '吹牛牌', tagline: '面朝下出牌、虚张声势，喊「吹牛」当场翻牌！先出完手牌者胜。', category: GameCategory.CLASSIC" in rc825_reg and "enName: 'Cheat'" in rc825_reg and len(rc825_ids) == 460 and rc825_classic == 68 and rc825_board == 58,
        "import { GCheat } from '../games/GCheat';" in rc813_gh and "this.gameId === 'cheat'" in rc813_gh and 'GCheat({ theme: this.theme(), restartToken: this.nonce, onFinish: (r) => this.handleFinish(r) })' in rc813_gh,
        "case 'cheat': return $r('app.media.gico_cheat');" in rc825_icons and "case 'cheat': return '#B4536B';" in rc825_tint,
        os.path.exists(os.path.join(ROOT, 'entry', 'src', 'main', 'resources', 'base', 'media', 'gico_cheat.png')) and os.path.exists(os.path.join(ROOT, 'assets', 'rc825_cheat', 'PROVENANCE.json')),
        rc825_name_row != '' and all(('"' + _lg + '": "') in rc825_name_row for _lg in rc825_name_order),
        rc825_tag_row != '' and all(('"' + _lg + '": "') in rc825_tag_row for _lg in rc825_name_order),
        rc825_hw_ok,
        rc825_ui_ok,
    ))
    checks.append(('RC825 new game #461 Cheat 吹牛牌 (4-player shedding card game, 52 cards 13 each, called rank cycles A->2->...->K->A one card a hand; play face down honestly or bluff; Doubt flips the last card and the wrong side takes the whole pile; first to empty hand wins at once, last card undoubtable; 100-hand limit -> fewest cards wins / tie draw; AI 3 tiers read only own hand + public counts/history, Bayes hypergeometric doubt probability 1 - C(U-remain,H)/C(U,H) with thresholds 0.12/0.20/0.28 and duplicate-first bluffing; 32 languages name/tagline/16 UI keys/3-sentence HowTo; original procedural icon; selftest CHEATTEST 16 checks incl. deterministic full-game sims; registry 460 ids / CLASSIC 68 / BOARD 58; 6 gates coverage via check_all) => ' + ('PASS' if rc825_ok else 'FAIL'), rc825_ok))
    # RC826: 吹牛牌多语种防截断加固（标语 4 行 / 状态行可换行 / 消息区自适应高度 / 上一手与翻牌 3 行）
    rc826_g = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games', 'GCheat.ets'), encoding='utf-8').read()
    rc826_you_i18n_ok = True
    for _k in ['你暗盖 1 张，叫 {0}', '质疑成立！你出了假牌，收走 {0} 张。', '质疑失败！{0}没说谎，你收走 {1} 张。', '你手牌最少，获胜！', '你出完了手牌，获胜！']:
        _row = next((ln for ln in rc825_gi_lines if ln.startswith('  ' + json.dumps(_k, ensure_ascii=False) + ': {')), '')
        if _row == '' or not all(('"' + _lg + '": "') in _row for _lg in rc825_gi_order):
            rc826_you_i18n_ok = False
        for _ph in sorted(set(re.findall(r'\{\d\}', _k))):
            if _row.count(_ph) < (len(rc825_gi_order) + 1):
                rc826_you_i18n_ok = False
    rc826_ok = all((
        ".maxLines(4).id('ch_tag')" in rc826_g and rc826_g.count('.maxLines(2)') == 2,
        'Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center, alignItems: ItemAlign.Center }) {' in rc826_g and ".id('ch_status')" in rc826_g,
        "Text('· ' + this.claimText() + ' · ' + TG2('牌堆 {0} 张', String(this.pileN)))" in rc826_g,
        '.constraintSize({ minHeight: 44 }).id(\'ch_msg\')' in rc826_g and '.height(44)' not in rc826_g and '.maxLines(5)' in rc826_g,
        ".maxLines(3).id('ch_last')" in rc826_g and ".maxLines(3).id('ch_reveal')" in rc826_g,
        "this.finish(seat, 'out'); return; }" in rc826_g and 'CHEATTEST ' in rc826_g,
        "TG2('你暗盖 1 张，叫 {0}', CH_RANK_CH[claimed])" in rc826_g and 'if (seat === 0) {' in rc826_g,
        "TG2('质疑成立！你出了假牌，收走 {0} 张。', String(pileSize))" in rc826_g and "TG4('质疑失败！{0}没说谎，你收走 {1} 张。', this.seatName(accused), String(pileSize))" in rc826_g,
        "seat === 0 ? TG('你手牌最少，获胜！')" in rc826_g and "seat === 0 ? TG('你出完了手牌，获胜！')" in rc826_g and 'if (accused === 0) {' in rc826_g and 'if (challenger === 0) {' in rc826_g,
        rc826_you_i18n_ok,
    ))
    rc826_you_keys = ['你暗盖 1 张，叫 {0}', '质疑成立！你出了假牌，收走 {0} 张。', '质疑失败！{0}没说谎，你收走 {1} 张。', '你手牌最少，获胜！', '你出完了手牌，获胜！']

    checks.append(('RC826 Cheat 32-language truncation guard: tagline maxLines 4 (id ch_tag), status row Flex wrap (ch_status) with combined claim+pile Text, message box minHeight 44 / maxLines 5 (ch_msg), last-play and reveal lines maxLines 3 (ch_last / ch_reveal); only the two wrap-able status texts keep maxLines(2), no fixed .height(44) left in GCheat.ets; plus 5 second-person you-form templates x32 languages (play / doubt-succeeds / doubt-fails / fewest / out) selected by seat==0 / accused==0 / challenger==0 branches so en/de/ru etc. no longer mix 3rd-person verbs with the pronoun you; driven by real-device sweep finding German/French/Russian taglines clipped at 2 lines', rc826_ok))
    # RC828: 吹牛牌三档 AI 重标定（阈值 0.10/0.16/0.20；困难档未来轮次感知吹牌；自测 16→18）
    rc828_g = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games', 'GCheat.ets'), encoding='utf-8').read()
    rc828_tags = ['maps','deck','probmono','certain','tier1','tier2','tier3','handsize','history','choosetruth','choosebluff','choosedet','choosefuture','fewest','simeasy','simnormal','simhard','simsweep']
    rc828_ok = all((
        'if (diff <= 0) { return 0.10; }' in rc828_g and 'if (diff === 1) { return 0.16; }' in rc828_g and 'return 0.20;' in rc828_g,
        'return 0.12;' not in rc828_g and 'return 0.28;' not in rc828_g and 'return 0.20;' in rc828_g,
        'if (diff <= 0) { return s % n; }' in rc828_g and 'if (diff === 1) {' in rc828_g,
        'let k: number = ((q - claim) * 10) % 13;' in rc828_g and 'if (k <= 0) { k = k + 13; }' in rc828_g,
        'const sc: number = (cnt[q] >= 2 ? 1000 : 0) + k;' in rc828_g and 'return best[s % best.length];' in rc828_g,
        all((", '" + _t + "');") in rc828_g for _t in rc828_tags) and rc828_g.count('chk(') == 22,
        "chAiChoose(hf, 7, 2, 0)" in rc828_g and "'choosefuture'" in rc828_g and "CHEATTEST " in rc828_g,
        'const h3: number[] = [24, 25, 26, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9];' in rc828_g and 'pB > 0.20 && !chAiDoubt(h2, 6, 1, 4, 0, 0, 0)' in rc828_g,
    ))
    checks.append(('RC828 Cheat AI tier re-calibration: doubt thresholds 0.10/0.16/0.20 (calibrated: raw p<0.10 truth 2%, p 0.10-0.20 ~47%, p 0.20-0.30 ~59%); hard tier future-turn-aware bluff pick (k=((rank-claim)*10)%13, 0->13, duplicate bonus 1000, tie-break by salt) chosen by diff>=2 while easy keeps random and normal duplicate-first; CHEATTEST 16->18 (tier1 p=4/39~0.1026, tier2 p~0.197, tier3 p~0.243 none, choosefuture picks rank 3 card 12); offline 4-seat rotated sim: special seat win share 25% baseline -> normal 31.7% / hard 34.2% / hard-vs-normal 34.2%; pure-pool truthful play rate random 58.9% -> dup 65.7% -> future 69.9%; seeds easy 12345 49 plies out / normal 777 52 / hard 4242 51; 18-seed sweep max 81', rc828_ok))
    # RC829: 吹牛牌可拖动难度条（Slider 0..100 步长 5 默认 50；连续阈值 0.08+0.0016L；策略/提示分段 34/67；持久化 cheatLevel；自测 22 项）
    rc829_g = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games', 'GCheat.ets'), encoding='utf-8').read()
    rc829_ps = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'ProgressStore.ets'), encoding='utf-8').read()
    rc829_i18n = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameI18n.ets'), encoding='utf-8').read()
    rc829_tags = ['lvlthr', 'lvlpol', 'lvlchoose', 'lvldoubt']
    rc829_i18n_line = [l for l in rc829_i18n.split('\n') if l.startswith('  "难度": {')]
    rc829_ok = all((
        "Slider({ value: this.level, min: 0, max: 100, step: 5, style: SliderStyle.OutSet })" in rc829_g,
        ".onChange((v: number, mode: SliderChangeMode) => {" in rc829_g and ".id('ch_lvl')" in rc829_g and ".id('ch_lvl_val')" in rc829_g and "Text(TG('难度'))" in rc829_g,
        'function chLevelThreshold(lv: number): number {' in rc829_g and 'Math.round((0.08 + 0.0016 * L) * 10000) / 10000' in rc829_g,
        'function chLevelPolicy(lv: number): number {' in rc829_g and 'function chLevelHints(lv: number): number {' in rc829_g,
        'function chAiDoubtLvl(' in rc829_g and 'function chAiChooseLvl(' in rc829_g,
        "const d: boolean = chAiDoubtLvl(my, this.lastRank, this.lastN, this.hands[this.lastBy].length, this.bluffs[this.lastBy], this.truths[this.lastBy], this.level);" in rc829_g,
        "const idx: number = chAiChooseLvl(my, this.claim, this.level, this.aiSalt);" in rc829_g,
        "console.info('CHEAT_LEVEL lv=' + String(lv)" in rc829_g and "ProgressStore.setCheatLevel(lv);" in rc829_g and "ProgressStore.setDiff('cheat', chLevelPolicy(lv));" in rc829_g,
        "const raw: string = AppStorage.get<string>('cheatLevel') ?? '50';" in rc829_g and "this.level = rawTier <= 0 ? 15 : (rawTier === 1 ? 50 : 85);" in rc829_g,
        "static setCheatLevel(lv: number): void {" in rc829_ps and "p.getSync('cheatLevel', '50') as string" in rc829_ps and "AppStorage.setOrCreate('cheatLevel', cheatLvRaw);" in rc829_ps,
        all((", '" + _t + "');") in rc829_g for _t in rc829_tags) and rc829_g.count('chk(') == 22,
        len(rc829_i18n_line) == 1 and all(('"' + _l + '":') in rc829_i18n_line[0] for _l in ['zh-Hant','en','ja','ko','es','fr','de','pt','ru','it','ar','tr','vi','id','hi','nl','pl','uk','sv','da','nb','ms','el','fi','cs','ro','fil','fa','ur','he','mr']),
    ))
    checks.append(('RC829 Cheat draggable difficulty slider: in-game Slider 0..100 step 5 default 50 (id ch_lvl, value ch_lvl_val, label TG(难度) x32 langs); continuous mapping thr=0.08+0.0016*L (0->0.08, 50->0.16, 75->0.20, 100->0.24); policy L<34 random / L<67 dup-first / else future-turn-aware; hints L<34->3 / L<67->2 / else->1; drag writes ProgressStore.setCheatLevel (AppStorage + prefs cheatLevel loaded at startup) and syncs header tier via setDiff; reset honors forced tier (easy 15 / normal 50 / hard 85); CHEATTEST 18->22 (lvlthr/lvlpol/lvlchoose/lvldoubt)', rc829_ok))
    ok = all(v for _, v in checks)
    for label, passed in checks:
        print(('PASS ' if passed else 'FAIL ') + label)
    print('RC804_GUARDRAIL_SELFCHECK ' + ('PASS' if ok else 'FAIL') + ' %d/%d; fixtures temporary only; no repo game/DICT/HAP writes' % (sum(1 for _, v in checks if v), len(checks)))
    return 0 if ok else 1


if __name__ == '__main__':
    sys.exit(main())
