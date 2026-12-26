/**
 * 红心大战 / Hearts（第 424 款，经典牌类·吃墩；无传牌变体 No-Pass Hearts）
 *
 * 规则：4 人（你 + 3 位电脑），52 张牌每人 13 张，共 13 墩。每墩每人出一张，必须跟出首张的花色；没有该花色可垫任意牌。
 *   红心每张罚 1 分，黑桃 Q 罚 13 分；罚分越低越好。持 ♣2 者首墩先出 ♣2；首墩不能出红心或黑桃 Q（手里只剩罚分牌时除外）；
 *   红心被垫出后「破」，之后才能主动领出红心（只剩红心时除外）。
 *   收齐十三张（Shoot the Moon）：若一人独得全部红心与黑桃 Q（原始 26 分），则他得 0 分，其余三家各得 26 分。
 *   最终罚分最低者胜；过关 solved = 你的罚分 ≤ 三位电脑的罚分（并列最低算过关）；得分 score = max(20, 100 − 5 × 你的最终罚分)。
 * 难度（GameDiff.of('hearts')）：简单 / 提示 3 / AI 随机合法牌；普通 / 提示 2 / AI 跟牌出最小合法牌、无花色垫牌优先甩 Q♠、否则最大红心、否则最大牌；困难 / 提示 1 / AI 跟牌时若当前赢家可被压低，出「低于当前赢家最大牌的最高一张」安全控场；无花色同样先甩 Q♠ / 最大红心 / 最大牌；领出出最小非红心。
 * 公平性：AI 只读取自己的手牌、当前墩、红心是否已破、是否首墩，不读取其他人的手牌。
 * 提示：对玩家手牌套用与困难 AI 相同的逻辑，给出建议牌 + 理由（跟牌/无花色/领出三类）；消耗提示次数；用尽复用旧文案；不自动出牌。
 * 日志：HEARTS_START diff hints seed leader；HEARTS_HAND cards；HEARTS_TURN seat=0 trick lead mustFollow；HEARTS_PLAY seat card suit rank trick heartsBroken；HEARTS_TRICK no leader winner points hearts hasQ raw0..3；HEARTS_HINT card reason hintsLeft；HEARTSEND solved score diff raw0..3 s0..3 hintsUsed shoot。
 * 自测：HEARTSTEST t1..t8。
 */

import { FontSize, Space, Palette, Theme } from '../core/Design';
import { Haptics } from '../core/Haptics';
import { TG, TG2 } from '../core/GameI18n';
import { LangCultureBg } from '../core/LangCultureBg';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { ProgressStore } from '../core/ProgressStore';
import { LanRace } from '../core/LanRace';

@Component
export struct GHearts {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private myHand: number[] = [];
  @State private trickCards: number[] = [];
  @State private trickSeats: number[] = [];
  @State private turn: number = 0;
  @State private trickNo: number = 1;
  @State private heartsBroken: boolean = false;
  @State private myPoints: number = 0;
  @State private hintsMax: number = 2;
  @State private hintsLeft: number = 2;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private tickN: number = 0;
  /** RC719：仅展示状态；首次未读自动展开规则并立即持久记已读，下次默认紧凑，可随时用“怎么玩”重开。不参与AI/计分/日志/存档玩法。 */
  @State private showHelp: boolean = false;

  private aiHands: number[][] = [[], [], []];
  private rawPoints: number[] = [0, 0, 0, 0];
  private diff: number = 1;
  private rngState: number = 1;
  private startedAt: number = 0;
  private testing: boolean = false;
  private aiTimer: number = 0;

  aboutToAppear(): void {
    console.info('LANGBG game=hearts lang=' + LangCultureBg.tag() + ' art=' + LangCultureBg.tag());
    LanRace.noteStart();
    const introSeen: boolean = ProgressStore.introSeen('hearts');
    this.showHelp = !introSeen;
    ProgressStore.markIntroSeen('hearts');
    console.info('RULESINTRO game=hearts plays=' + String(ProgressStore.playsOf('hearts')) + ' introSeen=' + String(introSeen) + ' showHelp=' + String(this.showHelp));
    this.reset();
    setTimeout(() => { this.runSelfTest(); }, 80);
  }

  onRestart(): void { this.reset(); }

  // ───────── 牌面与纯函数 ─────────

  private suitOf(card: number): number { return Math.floor(card / 13); }
  private rankOf(card: number): number { return (card % 13) + 2; }
  private qSpades(): number { return 49; }
  private isPenaltyCard(card: number): boolean { return this.suitOf(card) === 2 || card === 49; }
  private suitSymbol(suit: number): string { return suit === 0 ? '♣' : (suit === 1 ? '♦' : (suit === 2 ? '♥' : '♠')); }
  private rankLabel(rank: number): string { return rank <= 10 ? String(rank) : (rank === 11 ? 'J' : (rank === 12 ? 'Q' : (rank === 13 ? 'K' : 'A'))); }
  private cardLabel(card: number): string { return this.suitSymbol(this.suitOf(card)) + this.rankLabel(this.rankOf(card)); }
  private hintsOf(diff: number): number { return diff <= 0 ? 3 : (diff === 1 ? 2 : 1); }

  private nextRand(): number {
    this.rngState = (this.rngState * 1664525 + 1013904223) % 4294967296;
    return this.rngState / 4294967296;
  }

  private without(arr: number[], val: number): number[] {
    const out: number[] = [];
    for (let i = 0; i < arr.length; i++) { if (arr[i] !== val) { out.push(arr[i]); } }
    return out;
  }

  private sortHand(arr: number[]): number[] {
    const out: number[] = arr.slice();
    out.sort((a: number, b: number) => (this.suitOf(a) * 100 + this.rankOf(a)) - (this.suitOf(b) * 100 + this.rankOf(b)));
    return out;
  }

  /** 洗牌并发牌：4 家各 13 张（LCG Fisher–Yates，种子可复现），每家手牌按花色、点数排序 */
  private dealHands(seed: number): number[][] {
    this.rngState = (seed >>> 0) === 0 ? 1 : (seed >>> 0);
    const deck: number[] = [];
    for (let i = 0; i < 52; i++) { deck.push(i); }
    for (let i = 51; i >= 1; i--) {
      let j: number = Math.floor(this.nextRand() * (i + 1));
      if (j < 0) { j = 0; }
      if (j > i) { j = i; }
      const tmp: number = deck[i]; deck[i] = deck[j]; deck[j] = tmp;
    }
    const raw: number[][] = [[], [], [], []];
    for (let i = 0; i < 52; i++) { raw[i % 4].push(deck[i]); }
    const out: number[][] = [];
    for (let s = 0; s < 4; s++) { out.push(this.sortHand(raw[s])); }
    return out;
  }

  /** 合法出牌集合（纯函数）。trickCards 为空表示领出。 */
  private legalCards(hand: number[], trickCards: number[], firstTrick: boolean, heartsBroken: boolean): number[] {
    const out: number[] = [];
    if (hand.length === 0) { return out; }
    if (trickCards.length === 0) {
      // 领出
      if (firstTrick) {
        for (let i = 0; i < hand.length; i++) { if (hand[i] === 0) { out.push(0); } }
        if (out.length > 0) { return out; }
      }
      const nonHeart: number[] = [];
      for (let i = 0; i < hand.length; i++) { if (this.suitOf(hand[i]) !== 2) { nonHeart.push(hand[i]); } }
      if (!heartsBroken && nonHeart.length > 0) { return nonHeart; }
      for (let i = 0; i < hand.length; i++) { out.push(hand[i]); }
      return out;
    }
    const leadSuit: number = this.suitOf(trickCards[0]);
    const same: number[] = [];
    for (let i = 0; i < hand.length; i++) { if (this.suitOf(hand[i]) === leadSuit) { same.push(hand[i]); } }
    if (same.length > 0) { return same; }
    // 无首张花色：可垫任意牌；首墩不能垫红心或 Q♠（除非手里只剩罚分牌）
    if (firstTrick) {
      const safe: number[] = [];
      const pen: number[] = [];
      for (let i = 0; i < hand.length; i++) {
        if (this.isPenaltyCard(hand[i])) { pen.push(hand[i]); } else { safe.push(hand[i]); }
      }
      if (safe.length > 0) { return safe; }
      return pen;
    }
    for (let i = 0; i < hand.length; i++) { out.push(hand[i]); }
    return out;
  }

  private contains(arr: number[], val: number): boolean {
    for (let i = 0; i < arr.length; i++) { if (arr[i] === val) { return true; } }
    return false;
  }

  private trickWinner(seats: number[], cards: number[]): number {
    const leadSuit: number = this.suitOf(cards[0]);
    let bestSeat: number = seats[0];
    let bestRank: number = this.rankOf(cards[0]);
    for (let i = 1; i < cards.length; i++) {
      if (this.suitOf(cards[i]) === leadSuit) {
        const r: number = this.rankOf(cards[i]);
        if (r > bestRank) { bestRank = r; bestSeat = seats[i]; }
      }
    }
    return bestSeat;
  }

  private trickPenalty(cards: number[]): number {
    let pts: number = 0;
    for (let i = 0; i < cards.length; i++) {
      if (this.suitOf(cards[i]) === 2) { pts += 1; }
      if (cards[i] === 49) { pts += 13; }
    }
    return pts;
  }

  private trickHearts(cards: number[]): number {
    let n: number = 0;
    for (let i = 0; i < cards.length; i++) { if (this.suitOf(cards[i]) === 2) { n++; } }
    return n;
  }

  private minRankOf(cards: number[]): number {
    let best: number = cards[0]; let br: number = this.rankOf(best);
    for (let i = 1; i < cards.length; i++) { const r: number = this.rankOf(cards[i]); if (r < br) { br = r; best = cards[i]; } }
    return best;
  }

  private maxRankOf(cards: number[]): number {
    let best: number = cards[0]; let br: number = this.rankOf(best);
    for (let i = 1; i < cards.length; i++) { const r: number = this.rankOf(cards[i]); if (r > br) { br = r; best = cards[i]; } }
    return best;
  }

  /**
   * AI 出牌（只读自己的手牌、当前墩、是否首墩、红心是否已破；tier 0 随机 / 1 普通 / 2 困难）
   */
  private aiChoose(tier: number, hand: number[], trickCards: number[], firstTrick: boolean, heartsBroken: boolean): number {
    const legal: number[] = this.legalCards(hand, trickCards, firstTrick, heartsBroken);
    if (legal.length === 0) { return -1; }
    if (legal.length === 1) { return legal[0]; }
    if (tier <= 0) {
      let idx: number = Math.floor(Math.random() * legal.length);
      if (idx < 0) { idx = 0; }
      if (idx >= legal.length) { idx = legal.length - 1; }
      return legal[idx];
    }
    if (trickCards.length === 0) {
      // 领出：优先最小的非红心合法牌
      const nonHeart: number[] = [];
      for (let i = 0; i < legal.length; i++) { if (this.suitOf(legal[i]) !== 2) { nonHeart.push(legal[i]); } }
      if (nonHeart.length > 0) { return this.minRankOf(nonHeart); }
      return this.minRankOf(legal);
    }
    const leadSuit: number = this.suitOf(trickCards[0]);
    const same: number[] = [];
    for (let i = 0; i < legal.length; i++) { if (this.suitOf(legal[i]) === leadSuit) { same.push(legal[i]); } }
    if (same.length > 0) {
      if (tier === 1) { return this.minRankOf(same); }
      // 困难：当前首张花色的最大牌
      let winRank: number = 0;
      let currentPen: number = 0;
      for (let i = 0; i < trickCards.length; i++) {
        const c: number = trickCards[i];
        if (this.suitOf(c) === leadSuit) { const r: number = this.rankOf(c); if (r > winRank) { winRank = r; } }
        if (this.isPenaltyCard(c)) { currentPen += this.suitOf(c) === 2 ? 1 : 13; }
      }
      const safe: number[] = [];
      for (let i = 0; i < same.length; i++) { if (this.rankOf(same[i]) < winRank) { safe.push(same[i]); } }
      if (safe.length > 0) { return this.maxRankOf(safe); }
      // 压不过当前赢家：出最小；若本墩干净且还能用最小牌吃下也无妨
      return this.minRankOf(same);
    }
    // 无首张花色
    if (this.contains(legal, 49)) { return 49; }
    const hearts: number[] = [];
    for (let i = 0; i < legal.length; i++) { if (this.suitOf(legal[i]) === 2) { hearts.push(legal[i]); } }
    if (hearts.length > 0) { return this.maxRankOf(hearts); }
    return this.maxRankOf(legal);
  }

  /** 提示理由键：跟牌 / 无花色垫牌 / 领出 */
  private hintReasonKey(): string {
    if (this.trickCards.length === 0) { return '领出时先出小牌；红心没破就不要领红心。'; }
    const leadSuit: number = this.suitOf(this.trickCards[0]);
    for (let i = 0; i < this.myHand.length; i++) { if (this.suitOf(this.myHand[i]) === leadSuit) { return '跟牌时尽量出小牌，别把带罚分的墩赢到手。'; } }
    return '你没有首张花色：垫牌时优先丢掉最大的罚牌（黑桃 Q 或红心）。';
  }

  /** 最终计分：收齐十三张时射手 0 分、其余各 26 分 */
  private finalScores(raw: number[]): number[] {
    let shooter: number = -1;
    for (let i = 0; i < 4; i++) { if (raw[i] === 26) { shooter = i; } }
    const out: number[] = [0, 0, 0, 0];
    for (let i = 0; i < 4; i++) { out[i] = shooter >= 0 ? (i === shooter ? 0 : 26) : raw[i]; }
    return out;
  }

  private isSolvedHand(s0: number, s1: number, s2: number, s3: number): boolean {
    return s0 <= s1 && s0 <= s2 && s0 <= s3;
  }

  private scoreForHand(points: number): number {
    let s: number = 100 - 5 * points;
    if (s < 20) { s = 20; }
    return s;
  }

  // ───────── 流程 ─────────

  private reset(): void {
    this.aiTimer += 1;
    this.diff = GameDiff.of('hearts');
    this.hintsMax = this.hintsOf(this.diff);
    this.hintsLeft = this.hintsMax;
    const seed: number = Math.floor(Math.random() * 4294967295) + 1;
    const hands: number[][] = this.dealHands(seed);
    this.myHand = hands[0];
    this.aiHands = [hands[1], hands[2], hands[3]];
    this.rawPoints = [0, 0, 0, 0];
    this.myPoints = 0;
    this.trickCards = [];
    this.trickSeats = [];
    this.trickNo = 1;
    this.heartsBroken = false;
    this.over = false;
    let leader: number = 0;
    for (let s = 0; s < 4; s++) { if (this.contains(hands[s], 0)) { leader = s; } }
    this.turn = leader;
    this.msg = TG('红心大战（无传牌）开打！每墩每人出一张，必须跟首张花色；红心每张罚 1 分，黑桃 Q 罚 13 分。持 ♣2 者首墩先出。');
    this.startedAt = Date.now();
    this.tickN++;
    console.info('HEARTS_START diff=' + String(this.diff) + ' hints=' + String(this.hintsMax) + ' seed=' + String(seed) + ' leader=' + String(leader));
    console.info('HEARTS_HAND cards=' + this.myHand.join(',') + ' remaining=' + String(this.myHand.length));
    if (leader === 0) {
      console.info('HEARTS_TURN seat=0 trick=1 lead=1 mustFollow=-1 heartsBroken=0');
    } else {
      this.scheduleAi();
    }
  }

  private scheduleAi(): void {
    if (this.over || this.turn === 0) { return; }
    const seat: number = this.turn;
    const tk: number = this.aiTimer + 1;
    this.aiTimer = tk;
    setTimeout(() => {
      if (tk === this.aiTimer && !this.over && this.turn === seat && seat !== 0) { this.aiPlay(seat); }
    }, 640);
  }

  private aiPlay(seat: number): void {
    if (this.over || this.turn === 0 || seat < 1 || seat > 3) { return; }
    const hand: number[] = this.aiHands[seat - 1];
    if (hand.length === 0) { return; }
    const card: number = this.aiChoose(this.diff, hand, this.trickCards, this.trickNo === 1, this.heartsBroken);
    if (card < 0) { return; }
    this.aiHands[seat - 1] = this.without(hand, card);
    this.applyPlay(seat, card);
  }

  private isPlayable(card: number): boolean {
    if (this.over || this.turn !== 0) { return false; }
    const legal: number[] = this.legalCards(this.myHand, this.trickCards, this.trickNo === 1, this.heartsBroken);
    return this.contains(legal, card);
  }

  private onPlayerCard(card: number): void {
    if (this.over || this.turn !== 0) { return; }
    if (!this.isPlayable(card)) { return; }
    this.myHand = this.without(this.myHand, card);
    this.applyPlay(0, card);
  }

  private turnPrompt(): string {
    if (this.trickNo === 1 && this.trickCards.length === 0) { return TG('首墩必须领出 ♣2。'); }
    if (this.trickCards.length === 0) { return TG('轮到你领出——不能领出红心（除非红心已破或你只剩红心）。'); }
    return TG2('轮到你出牌——请跟出首张花色 {0}（若没有可垫任意牌）。', this.suitSymbol(this.suitOf(this.trickCards[0])));
  }

  private applyPlay(seat: number, card: number): void {
    if (seat === 0) { Haptics.tap(); }
    const wasLead: boolean = this.trickCards.length === 0;
    if (!wasLead && this.suitOf(card) === 2) { this.heartsBroken = true; }
    this.trickCards = this.trickCards.concat([card]);
    this.trickSeats = this.trickSeats.concat([seat]);
    console.info('HEARTS_PLAY seat=' + String(seat) + ' card=' + String(card) + ' suit=' + String(this.suitOf(card)) + ' rank=' + String(this.rankOf(card)) + ' trick=' + String(this.trickNo) + ' heartsBroken=' + (this.heartsBroken ? '1' : '0'));
    if (seat === 0) {
      console.info('HEARTS_HAND cards=' + this.myHand.join(',') + ' remaining=' + String(this.myHand.length));
    }
    if (this.trickCards.length < 4) {
      const next: number = (seat + 1) % 4;
      this.turn = next;
      if (next === 0) {
        this.msg = this.turnPrompt();
        console.info('HEARTS_TURN seat=0 trick=' + String(this.trickNo) + ' lead=' + (this.trickCards.length === 0 ? '1' : '0') + ' mustFollow=' + (this.trickCards.length === 0 ? '-1' : String(this.suitOf(this.trickCards[0]))) + ' heartsBroken=' + (this.heartsBroken ? '1' : '0'));
      } else {
        this.scheduleAi();
      }
      this.tickN++;
      return;
    }
    // 一墩结束
    const winner: number = this.trickWinner(this.trickSeats, this.trickCards);
    const pts: number = this.trickPenalty(this.trickCards);
    const hc: number = this.trickHearts(this.trickCards);
    const hasQ: number = this.contains(this.trickCards, 49) ? 1 : 0;
    const doneNo: number = this.trickNo;
    this.rawPoints[winner] += pts;
    if (winner === 0) { this.myPoints = this.rawPoints[0]; }
    console.info('HEARTS_TRICK no=' + String(doneNo) + ' leader=' + String(this.trickSeats[0]) + ' winner=' + String(winner) + ' points=' + String(pts) + ' hearts=' + String(hc) + ' hasQ=' + String(hasQ) + ' raw0=' + String(this.rawPoints[0]) + ' raw1=' + String(this.rawPoints[1]) + ' raw2=' + String(this.rawPoints[2]) + ' raw3=' + String(this.rawPoints[3]));
    this.tickN++;
    if (doneNo >= 13) { this.finishHand(); return; }
    let rmsg: string = '';
    if (winner === 0) {
      rmsg = TG2('第 {0} 墩由你拿走，本墩罚分 {1}。', doneNo, pts);
    } else {
      rmsg = TG2('第 {0} 墩由电脑 {1} 拿走，本墩罚分 {2}。', doneNo, winner, pts);
    }
    this.trickNo = doneNo + 1;
    this.trickCards = [];
    this.trickSeats = [];
    this.turn = winner;
    if (winner === 0) {
      this.msg = rmsg + '\n' + this.turnPrompt();
      console.info('HEARTS_TURN seat=0 trick=' + String(this.trickNo) + ' lead=1 mustFollow=-1 heartsBroken=' + (this.heartsBroken ? '1' : '0'));
    } else {
      this.msg = rmsg;
      this.scheduleAi();
    }
  }

  private finishHand(): void {
    this.over = true;
    this.aiTimer += 1;
    const raw: number[] = this.rawPoints.slice();
    const scores: number[] = this.finalScores(raw);
    const s0: number = scores[0];
    const s1: number = scores[1];
    const s2: number = scores[2];
    const s3: number = scores[3];
    this.myPoints = s0;
    let shooter: number = -1;
    for (let i = 0; i < 4; i++) { if (raw[i] === 26) { shooter = i; } }
    const solved: boolean = this.isSolvedHand(s0, s1, s2, s3);
    const score: number = this.scoreForHand(s0);
    const hintsUsed: number = this.hintsMax - this.hintsLeft;
    let text: string = TG2('本手结束！你的罚分：{0} 分。', s0) + ' ' + TG2('电脑：{0} / {1} / {2} 分。', s1, s2, s3);
    if (shooter >= 0) { text = text + ' ' + TG('有人收齐全部红心与黑桃 Q：他得 0 分，其余三家各得 26 分！'); }
    if (solved) { text = text + ' ' + TG('你过关了！🎉'); } else { text = text + ' ' + TG('电脑赢了，再来一局试试？'); }
    this.msg = text;
    this.tickN++;
    console.info('HEARTSEND solved=' + String(solved) + ' score=' + String(score) + ' diff=' + String(this.diff) + ' raw0=' + String(raw[0]) + ' raw1=' + String(raw[1]) + ' raw2=' + String(raw[2]) + ' raw3=' + String(raw[3]) + ' s0=' + String(s0) + ' s1=' + String(s1) + ' s2=' + String(s2) + ' s3=' + String(s3) + ' hintsUsed=' + String(hintsUsed) + ' shoot=' + String(shooter));
    if (this.testing) { return; }
    LanRace.noteDone();
    const res: GameResult = { gameId: 'hearts', solved: solved, score: score, durationMs: Date.now() - this.startedAt };
    this.onFinish(res);
  }

  private hint(): void {
    if (this.over || this.turn !== 0) { return; }
    if (this.hintsLeft <= 0) {
      this.msg = TG('提示次数用完了，靠你自己啦！');
      this.tickN++;
      return;
    }
    Haptics.tap();
    this.hintsLeft -= 1;
    const card: number = this.aiChoose(2, this.myHand, this.trickCards, this.trickNo === 1, this.heartsBroken);
    const reason: string = this.hintReasonKey();
    this.msg = TG2('提示：建议这一手出 {0}。{1}', this.cardLabel(card), TG(reason));
    this.tickN++;
    const rtag: string = this.trickCards.length === 0 ? 'lead' : (this.trickHearts(this.trickCards) >= 0 && reason.indexOf('垫牌') >= 0 ? 'void' : 'follow');
    console.info('HEARTS_HINT card=' + String(card) + ' reason=' + rtag + ' hintsLeft=' + String(this.hintsLeft));
  }

  // ───────── 自测 ─────────

  private runSelfTest(): void {
    this.testing = true;
    // t1 三档提示次数与牌面编码
    const t1: boolean = this.hintsOf(0) === 3 && this.hintsOf(1) === 2 && this.hintsOf(2) === 1
      && this.suitOf(0) === 0 && this.rankOf(0) === 2 && this.cardLabel(0) === '♣2'
      && this.suitOf(12) === 0 && this.rankOf(12) === 14 && this.cardLabel(12) === '♣A'
      && this.suitOf(26) === 2 && this.rankOf(26) === 2 && this.cardLabel(26) === '♥2'
      && this.qSpades() === 49 && this.cardLabel(49) === '♠Q' && this.suitOf(49) === 3 && this.rankOf(49) === 12
      && this.cardLabel(51) === '♠A' && this.isPenaltyCard(49) && this.isPenaltyCard(26) && !this.isPenaltyCard(3);
    // t2 跟牌合法性：必须跟首张花色；无该花色可垫任意（非首墩）；首墩无该花色禁罚牌，仅剩罚牌时允许
    const c5: number = 3; // ♣5
    const ck: number = 11; // ♣K
    const dA: number = 25; // ♦A
    const h3: number = 27; // ♥3
    const hA: number = 38; // ♥A
    const sQ: number = 49;
    const hand1: number[] = [c5, ck, dA, h3, sQ];
    const l2: number[] = this.legalCards(hand1, [c5], false, false);
    const t2a: boolean = l2.length === 2 && this.contains(l2, c5) && this.contains(l2, ck);
    const lVoid: number[] = this.legalCards([ck, h3, hA, sQ], [13], false, false);
    const t2b: boolean = lVoid.length === 4;
    const hand2: number[] = [dA, h3, hA, sQ];
    const lFirstVoid: number[] = this.legalCards(hand2, [ck], true, false);
    const t2c: boolean = lFirstVoid.length === 1 && lFirstVoid[0] === dA;
    const hand3: number[] = [h3, hA, sQ];
    const lFirstPen: number[] = this.legalCards(hand3, [ck], true, false);
    const t2d: boolean = lFirstPen.length === 3;
    const t2: boolean = t2a && t2b && t2c && t2d;
    // t3 领出合法性：首墩只能领 ♣2；红心未破不能领红心（只剩红心除外）；已破可领红心
    const lFirstLead: number[] = this.legalCards([0, ck, dA, h3], [], true, false);
    const leadClosed: number[] = this.legalCards([dA, h3, hA, sQ], [], false, false);
    const leadOnlyHearts: number[] = this.legalCards([h3, hA], [], false, false);
    const leadBroken: number[] = this.legalCards([dA, h3, hA, sQ], [], false, true);
    const t3: boolean = lFirstLead.length === 1 && lFirstLead[0] === 0 && leadClosed.length === 2 && this.contains(leadClosed, dA) && this.contains(leadClosed, sQ)
      && !this.contains(leadClosed, h3) && leadOnlyHearts.length === 2 && leadBroken.length === 4;
    // t4 一墩胜负：首张花色最大者赢；垫出的 Q♠ 或红心不能赢
    const w1: number = this.trickWinner([0, 1, 2, 3], [0, ck, dA, 51]);
    const w2: number = this.trickWinner([0, 1, 2, 3], [sQ, 50, 51, 39]);
    const w3: number = this.trickWinner([0, 1, 2, 3], [h3, 27 + 0 + 5, hA, 30]);
    const t4: boolean = w1 === 1 && w2 === 2 && w3 === 2;
    // t5 一墩罚分：红心每张 1、Q♠ 13
    const t5: boolean = this.trickPenalty([c5, sQ, h3, dA]) === 14 && this.trickPenalty([h3, 28, hA, 29]) === 4
      && this.trickPenalty([c5, ck, dA, 25 - 12]) === 0 && this.trickPenalty([sQ, dA, c5, ck]) === 13;
    // t6 AI 夹具：普通/困难都合法；困难跟牌 = 低于当前赢家的最高安全牌、普通 = 最小；无花色先甩 Q♠，再最大红心，再最大牌；领出最小非红心；简单随机始终合法
    const sameHand: number[] = [4, 8, 10, h3]; // ♣6, ♣10, ♣Q, ♥3 ; trick [♣5(3), ♣K(11)] => ♣Q(10) is highest safe card < K
    const nrm: number = this.aiChoose(1, sameHand, [c5, ck], false, false);
    const hrd: number = this.aiChoose(2, sameHand, [c5, ck], false, false);
    const voidHand: number[] = [dA, h3, hA, sQ];
    const vN: number = this.aiChoose(1, voidHand, [ck], false, false);
    const vH: number = this.aiChoose(2, voidHand, [ck], false, false);
    const voidNoQ: number[] = [dA, h3, hA, 24 - 13 + 12]; // dA,♥3,♥A,♦K(23)
    const v2: number = this.aiChoose(2, voidNoQ, [ck], false, false);
    const leadHand: number[] = [dA, h3, hA, 0];
    const ld: number = this.aiChoose(2, leadHand, [], true, false);
    let easyOk: boolean = true;
    for (let it = 0; it < 20; it++) {
      const ec: number = this.aiChoose(0, sameHand, [c5, ck], false, false);
      if (!this.contains([4, 8, 10], ec)) { easyOk = false; }
    }
    const t6: boolean = nrm === 4 && hrd === 10 && vN === 49 && vH === 49 && v2 === hA && ld === 0 && easyOk;
    // t7 收齐十三张计分、过关判定与得分公式
    const sh0: number[] = this.finalScores([26, 0, 0, 0]);
    const sh1: number[] = this.finalScores([3, 26, 0, 0]);
    const noSh: number[] = this.finalScores([5, 8, 3, 10]);
    const tieSh: number[] = this.finalScores([13, 13, 0, 0]);
    const t7: boolean = sh0[0] === 0 && sh0[1] === 26 && sh0[2] === 26 && sh0[3] === 26
      && sh1[0] === 26 && sh1[1] === 0 && sh1[2] === 26 && sh1[3] === 26
      && noSh[0] === 5 && noSh[1] === 8 && noSh[2] === 3 && noSh[3] === 10 && tieSh[0] === 13 && tieSh[1] === 13
      && this.isSolvedHand(3, 5, 8, 10) && this.isSolvedHand(3, 3, 8, 10) && !this.isSolvedHand(4, 3, 8, 10)
      && this.scoreForHand(0) === 100 && this.scoreForHand(5) === 75 && this.scoreForHand(13) === 35 && this.scoreForHand(20) === 20 && this.scoreForHand(26) === 20;
    // t8 整局模拟（种子 12345 与 777，四家都由困难策略出牌）：52 张恰好出完、每家 13 张、每手都合法、每墩 4 张、原始罚分和 = 26；结算分数和 26 或收齐 78
    let simOk: boolean = true;
    const simSeeds: number[] = [12345, 777];
    for (let si = 0; si < simSeeds.length; si++) {
      const hands: number[][] = this.dealHands(simSeeds[si]);
      let totalCards: number = 0;
      for (let s = 0; s < 4; s++) { totalCards += hands[s].length; }
      if (totalCards !== 52) { simOk = false; }
      let leader: number = 0;
      for (let s = 0; s < 4; s++) { if (this.contains(hands[s], 0)) { leader = s; } }
      const rp: number[] = [0, 0, 0, 0];
      let hb: boolean = false;
      let simTrick: number = 0;
      for (let t = 0; t < 13; t++) {
        const tc: number[] = [];
        const ts: number[] = [];
        let seat: number = leader;
        for (let k = 0; k < 4; k++) {
          const legal: number[] = this.legalCards(hands[seat], tc, t === 0, hb);
          if (legal.length === 0) { simOk = false; }
          const card: number = this.aiChoose(2, hands[seat], tc, t === 0, hb);
          if (!this.contains(legal, card)) { simOk = false; }
          if (tc.length > 0 && this.suitOf(card) === 2) { hb = true; }
          hands[seat] = this.without(hands[seat], card);
          tc.push(card); ts.push(seat);
          seat = (seat + 1) % 4;
        }
        if (tc.length !== 4) { simOk = false; }
        const w: number = this.trickWinner(ts, tc);
        rp[w] += this.trickPenalty(tc);
        simTrick++;
        leader = w;
      }
      if (simTrick !== 13) { simOk = false; }
      for (let s = 0; s < 4; s++) { if (hands[s].length !== 0) { simOk = false; } }
      let rawSum: number = 0;
      for (let s = 0; s < 4; s++) { rawSum += rp[s]; }
      if (rawSum !== 26) { simOk = false; }
      const fin: number[] = this.finalScores(rp);
      let sum: number = 0;
      for (let s = 0; s < 4; s++) { sum += fin[s]; }
      if (sum !== 26 && sum !== 78) { simOk = false; }
    }
    const t8: boolean = simOk;
    this.testing = false;
    this.reset();
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8;
    console.info('HEARTSTEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4)
      + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8));
  }

  // ───────── 界面 ─────────

  private slots(): number[] { return [0, 1, 2, 3]; }

  /** 牌面墨色（象牙白牌底上）：红心 / 黑桃 Q 绯红，其余深墨；两主题一致，避免深色模式下黑花色字形不可读 */
  private cardInk(card: number): string {
    if (this.suitOf(card) === 2 || card === 49) { return '#C62838'; }
    return '#1F2328';
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      // RC752：语言文化背景推广批次2——背景层改接 LangCultureBg.art(...)，按当前 App 语言切换 18 语专属淡色文化背景（文化图已预淡化，故透明度改深 0.16 / 浅 0.62）；纯展示，不改玩法/判定/计分。
      // RC745：奥森反馈「底部小插画构图太丑」——原底部小插画改为铺满游戏区的淡色背景（低透明度纯装饰，不拦截触摸；展开规则时隐藏，不参与玩法/判定/计分）。
      // RC727：豆包CLI原生原创水粉插画《紫兔与暖橙小熊共捧爱心气球》。仅已读紧凑态放按钮下作纯装饰；无文字/点击/判定，展开规则时隐藏，不改变玩法/计分/AI/存档。
      if (!this.showHelp) {
        Image(LangCultureBg.art($r('app.media.hearts_bunny_bear_hearts_art')))
          .width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
      }
      Scroll() {
      Column({ space: Space.xs }) {
      Row({ space: Space.sm }) {
        Text(TG('红心大战')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).layoutWeight(1)
        Text(TG2('第 {0} / {1} 墩', this.trickNo, 13)).fontSize(FontSize.sm).fontColor(Palette.rose)
      }
      .width('100%')

      Row({ space: Space.sm }) {
        Text('♥ ' + TG2('你的罚分 {0}', this.myPoints)).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(Palette.rose).layoutWeight(1)
        Button(TG('怎么玩') + (this.showHelp ? ' ▴' : ' ▾')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF').backgroundColor(Palette.violet).height(32).padding({ left: 10, right: 10 })
          .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .onClick(() => { Haptics.tick(); this.showHelp = !this.showHelp; })
      }
      .width('100%')

      Row({ space: Space.xs }) {
        ForEach(this.slots(), (slot: number) => {
          Column({ space: 1 }) {
            Text(this.trickCards.length > slot ? this.cardLabel(this.trickCards[slot]) : '·').fontSize(FontSize.md).fontWeight(FontWeight.Bold)
              .fontColor(this.trickCards.length > slot ? this.cardInk(this.trickCards[slot]) : this.theme.inkSoft)
            Text(this.trickSeats.length > slot ? (this.trickSeats[slot] === 0 ? '🙂' : '🤖') : ' ').fontSize(FontSize.xxs).fontColor(this.theme.inkSoft)
          }
          .width('23%').height(46).justifyContent(FlexAlign.Center).backgroundColor(this.trickCards.length > slot ? '#FFF8E8' : this.theme.surfaceAlt).borderRadius(8)
        }, (slot: number) => 'slot' + String(slot) + '_' + String(this.tickN))
      }
      .width('100%')

      Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).maxLines(7)
        .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%').textAlign(TextAlign.Center)

      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
        ForEach(this.myHand, (card: number) => {
          Button(this.cardLabel(card)).fontSize(FontSize.sm).fontWeight(FontWeight.Bold)
            .fontColor(this.isPlayable(card) ? this.cardInk(card) : '#5E584D')
            .backgroundColor(this.isPlayable(card) ? '#FFF8E8' : '#C9C2B1')
            .border({ width: this.isPlayable(card) ? 2 : 0, color: Palette.violet })
            .height(38).width('23%').margin({ bottom: 4 }).padding({ left: 2, right: 2 })
            .enabled(this.isPlayable(card))
            .onClick(() => { this.onPlayerCard(card); })
        }, (card: number) => 'h' + String(card) + '_' + String(this.myHand.length) + '_' + String(this.tickN))
      }
      .width('100%')

      Row({ space: Space.xs }) {
        Button(TG('提示') + ' (' + String(this.hintsLeft) + ')').fontSize(FontSize.sm).fontWeight(FontWeight.Bold)
          .padding({ left: 2, right: 2 })
          .backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(38).layoutWeight(1)
          .enabled(!this.over && this.turn === 0)
          .onClick(() => { this.hint(); })
        Button(TG('重开')).fontSize(FontSize.sm).backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(38).layoutWeight(1)
          .onClick(() => { Haptics.tap(); this.reset(); })
      }
      .width('100%')

      if (this.showHelp) {
        Text(TG('规则（无传牌）：4 人各 13 张、共 13 墩；每墩出一张并必须跟首张花色，无该花色可垫任意牌。红心每张罚 1 分，黑桃 Q 罚 13 分，罚分越低越好；持 ♣2 者首墩先出 ♣2，首墩不能出红心或黑桃 Q（手里只剩罚分牌除外）；红心被垫出后「破」才能领出红心（只剩红心除外）。一人收齐全部红心与黑桃 Q（26 分）则他得 0 分、其余三家各得 26 分。最低罚分胜，并列最低算过关；得分 = max(20, 100 − 5 × 你的罚分)。'))
          .fontSize(FontSize.xxs).fontColor(this.theme.inkSoft).textAlign(TextAlign.Center).maxLines(10)
      }


          }
      .width('100%')
      .constraintSize({ maxWidth: 420 })
      .padding({ left: Space.md, right: Space.md, top: Space.sm, bottom: Space.lg })
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
    .align(Alignment.Center)
    }
    .width('100%').height('100%')
  }
}
