/**
 * 竞价战争 / Goofspiel（第 423 款，经典卡牌博弈·纯策略）
 *
 * 规则：双方各有出价牌 1..N；奖赏牌 1..N 打乱顺序逐轮翻出（每轮一张，每张只出现一次）。每轮双方各秘密出一张未用过的出价牌：
 *   出价高者赢得本轮奖赏分；平局双方都不得分；出价牌用过即弃。N 轮后总分高者获胜（平局不算赢）。
 * 难度（GameDiff.of('goofspiel')）：简单 N=5 / 提示 3 / AI 随机合法出价；普通 N=7 / 提示 2 / AI 近值贪心（出最接近本轮奖赏值的剩余牌，平距取小）；困难 N=9 / 提示 1 / AI 比例策略（目标 = 本轮奖赏 × 自己剩余出价牌总和 / 剩余奖赏总和，取最接近的剩余牌，平距取小）。
 * 公平性：aiBidFor(tier, prize, ownBids, remainingPrizeSum) 只依赖公开信息（本轮奖赏、AI 自己的剩余出价牌、剩余奖赏总和），不接收玩家的本轮出价——AI 不会偷看玩家的选择。
 * AI 提示：按玩家自己的剩余牌与剩余奖赏总和给出「本轮最值得出的牌」；提示不揭示电脑将出什么；用尽复用旧文案；等待下一轮/已结束时返回。
 * 计分：solved = playerScore > aiScore；score = playerScore × 10（负或平亦同）；日志 GOOF_START / GOOF_ROUND / GOOF_HINT / GOOF_PLAYER / GOOF_AI / GOOF_RESULT / GOOFEND。
 * 自测 GOOFSPIELTEST t1..t8。
 */

import { FontSize, Space, Palette, Theme } from '../core/Design';
import { Haptics } from '../core/Haptics';
import { TG, TG2, TG4 } from '../core/GameI18n';
import { LangCultureBg } from '../core/LangCultureBg';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { ProgressStore } from '../core/ProgressStore';
import { LanRace } from '../core/LanRace';

@Component
export struct GGoofspiel {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private round: number = 1;
  @State private total: number = 9;
  @State private prize: number = 5;
  @State private prizes: number[] = [];
  @State private remainingPrizeSum: number = 45;
  @State private playerBids: number[] = [];
  @State private aiBids: number[] = [];
  @State private playerScore: number = 0;
  @State private aiScore: number = 0;
  @State private hintsMax: number = 1;
  @State private hintsLeft: number = 1;
  @State private waitNext: boolean = false;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private tickN: number = 0;
  /** RC719：仅展示状态；首次未读自动展开规则并立即持久记已读，下次默认紧凑，可随时用“怎么玩”重开。不参与AI/计分/日志/存档玩法。 */
  @State private showHelp: boolean = false;

  private diff: number = 2;
  private rngState: number = 1;
  private startedAt: number = 0;
  private testing: boolean = false;

  aboutToAppear(): void {
    console.info('LANGBG game=goofspiel lang=' + LangCultureBg.tag() + ' art=' + LangCultureBg.tag());
    LanRace.noteStart();
    const introSeen: boolean = ProgressStore.introSeen('goofspiel');
    this.showHelp = !introSeen;
    ProgressStore.markIntroSeen('goofspiel');
    console.info('RULESINTRO game=goofspiel plays=' + String(ProgressStore.playsOf('goofspiel')) + ' introSeen=' + String(introSeen) + ' showHelp=' + String(this.showHelp));
    this.reset();
    this.runWhyTest();
    setTimeout(() => { this.runSelfTest(); }, 80);
  }

  onRestart(): void { this.reset(); }

  // ───────── 参数与纯函数 ─────────

  private totalOf(diff: number): number { return diff <= 0 ? 5 : (diff === 1 ? 7 : 9); }
  private hintsOf(diff: number): number { return diff <= 0 ? 3 : (diff === 1 ? 2 : 1); }

  private sumOf(arr: number[]): number {
    let s: number = 0;
    for (let i = 0; i < arr.length; i++) { s += arr[i]; }
    return s;
  }

  private totalPrizeOf(total: number): number { return total * (total + 1) / 2; }

  private nextRand(): number {
    this.rngState = (this.rngState * 1664525 + 1013904223) % 4294967296;
    return this.rngState / 4294967296;
  }

  /** 生成 1..total 的随机排列（LCG Fisher–Yates；同 seed 可复现） */
  private prizesForCount(total: number, seed: number): number[] {
    this.rngState = (seed >>> 0) === 0 ? 1 : (seed >>> 0);
    const arr: number[] = [];
    for (let i = 1; i <= total; i++) { arr.push(i); }
    for (let i = total - 1; i >= 1; i--) {
      let j: number = Math.floor(this.nextRand() * (i + 1));
      if (j < 0) { j = 0; }
      if (j > i) { j = i; }
      const tmp: number = arr[i]; arr[i] = arr[j]; arr[j] = tmp;
    }
    return arr;
  }

  /** 从 bids 中取最接近 target 的一张；距离相同取较小值 */
  private nearestBid(bids: number[], target: number): number {
    if (bids.length === 0) { return 0; }
    let best: number = bids[0];
    let bestDist: number = Math.abs(best - target);
    for (let i = 1; i < bids.length; i++) {
      const b: number = bids[i];
      const d: number = Math.abs(b - target);
      if (d < bestDist || (d === bestDist && b < best)) { best = b; bestDist = d; }
    }
    return best;
  }

  /** AI 出价（仅公开信息）：tier 0 随机 / 1 近值贪心 / 2 按剩余奖赏占比 */
  private aiBidFor(tier: number, prize: number, ownBids: number[], remainingPrizeSum: number): number {
    if (ownBids.length === 0) { return 0; }
    if (tier <= 0) {
      let idx: number = Math.floor(Math.random() * ownBids.length);
      if (idx < 0) { idx = 0; }
      if (idx >= ownBids.length) { idx = ownBids.length - 1; }
      return ownBids[idx];
    }
    if (tier === 1) { return this.nearestBid(ownBids, prize); }
    let target: number = prize;
    if (remainingPrizeSum > 0) { target = prize * this.sumOf(ownBids) / remainingPrizeSum; }
    return this.nearestBid(ownBids, target);
  }

  /**
   * RC595：原比例策略的目标值原样暴露为纯计算，建议函数与“为什么”共用同一结果。
   * 例：奖赏7 × 自己剩余牌和29 ÷ 剩余奖赏和40 = 目标5.075，取最近未用牌6。
   * 只读本轮公开奖赏、玩家自己的剩余牌、公共剩余奖赏总和；不看/不猜电脑本轮暗牌。
   */
  private bidTarget(prize: number, ownBids: number[], remainingPrizeSum: number): number {
    if (ownBids.length === 0) { return 0; }
    if (remainingPrizeSum > 0) { return prize * this.sumOf(ownBids) / remainingPrizeSum; }
    return prize;
  }

  /** 本轮出价建议（玩家自己的视角，与 AI 比例策略同式） */
  private suggestBid(prize: number, ownBids: number[], remainingPrizeSum: number): number {
    if (ownBids.length === 0) { return 0; }
    return this.nearestBid(ownBids, this.bidTarget(prize, ownBids, remainingPrizeSum));
  }

  /**
   * RC595：把同一次建议真正用到的四个数翻成自然语言理由。
   * 这是按剩余奖赏占比分配出价牌的经验启发式，不承诺获胜，也不预测对手暗牌。
   */
  private whyGoof(prize: number, ownBids: number[], remainingPrizeSum: number): string {
    if (ownBids.length === 0 || remainingPrizeSum <= 0) { return ''; }
    const target: number = this.bidTarget(prize, ownBids, remainingPrizeSum);
    return TG4('思路：奖赏 {0} × 你剩余牌总和 {1} ÷ 剩余奖赏总和 {2} ≈ 目标 {3}。选离目标最近的未用牌，平距取小。',
      prize, this.sumOf(ownBids), remainingPrizeSum, target.toFixed(1));
  }

  /** 返回 1=玩家赢本轮，-1=电脑赢本轮，0=平局 */
  private roundWinner(playerBid: number, aiBid: number): number {
    if (playerBid > aiBid) { return 1; }
    if (aiBid > playerBid) { return -1; }
    return 0;
  }

  private without(arr: number[], val: number): number[] {
    const out: number[] = [];
    for (let i = 0; i < arr.length; i++) { if (arr[i] !== val) { out.push(arr[i]); } }
    return out;
  }

  // ───────── 流程 ─────────

  private reset(): void {
    this.diff = GameDiff.of('goofspiel');
    this.total = this.totalOf(this.diff);
    this.hintsMax = this.hintsOf(this.diff);
    this.hintsLeft = this.hintsMax;
    const seed: number = Math.floor(Math.random() * 4294967295) + 1;
    this.prizes = this.prizesForCount(this.total, seed);
    this.round = 1;
    this.prize = this.prizes[0];
    this.remainingPrizeSum = this.totalPrizeOf(this.total);
    const p: number[] = [];
    const a: number[] = [];
    for (let i = 1; i <= this.total; i++) { p.push(i); a.push(i); }
    this.playerBids = p;
    this.aiBids = a;
    this.playerScore = 0;
    this.aiScore = 0;
    this.waitNext = false;
    this.over = false;
    this.msg = TG2('双方各有出价牌 1 到 {0}，奖赏牌 1 到 {0} 打乱后逐轮翻出。每轮各秘密出一张未用过的牌：出价高者赢本轮奖赏分，平局无人得分；{0} 轮后总分高者获胜！', this.total);
    this.startedAt = Date.now();
    this.tickN++;
    console.info('GOOF_START total=' + String(this.total) + ' diff=' + String(this.diff) + ' hints=' + String(this.hintsMax) + ' seed=' + String(seed) + ' prizes=' + this.prizes.join(','));
    console.info('GOOF_ROUND round=1 prize=' + String(this.prize) + ' remainingPrizeSum=' + String(this.remainingPrizeSum));
  }

  private chooseBid(b: number): void {
    if (this.waitNext || this.over) { return; }
    let found: boolean = false;
    for (let i = 0; i < this.playerBids.length; i++) { if (this.playerBids[i] === b) { found = true; } }
    if (!found) { return; }
    Haptics.tap();
    // AI 出价：仅使用本轮奖赏、AI 自己的剩余牌、剩余奖赏总和（不接收玩家的本轮出价）
    const aiB: number = this.aiBidFor(this.diff, this.prize, this.aiBids, this.remainingPrizeSum);
    console.info('GOOF_PLAYER round=' + String(this.round) + ' bid=' + String(b) + ' prize=' + String(this.prize));
    console.info('GOOF_AI round=' + String(this.round) + ' bid=' + String(aiB) + ' tier=' + String(this.diff));
    const w: number = this.roundWinner(b, aiB);
    if (w === 1) { this.playerScore += this.prize; }
    else if (w === -1) { this.aiScore += this.prize; }
    this.playerBids = this.without(this.playerBids, b);
    this.aiBids = this.without(this.aiBids, aiB);
    this.roundWinnerLog(b, aiB, w);
    if (w === 1) { this.msg = TG2('你出 {0}，电脑出 {1} → 你赢得奖赏 {2} 分！', b, aiB, this.prize); }
    else if (w === -1) { this.msg = TG2('你出 {0}，电脑出 {1} → 电脑拿走奖赏 {2} 分。', b, aiB, this.prize); }
    else { this.msg = TG2('你出 {0}，电脑也出 {1} → 平局，奖赏 {2} 分无人可得。', b, aiB, this.prize); }
    this.tickN++;
    if (this.round >= this.total) {
      this.over = true;
      this.waitNext = false;
      const solved: boolean = this.playerScore > this.aiScore;
      let tail: string = '';
      if (solved) { tail = TG('你赢了！🎉'); }
      else if (this.playerScore === this.aiScore) { tail = TG('平局——不算赢，再来一局试试？'); }
      else { tail = TG('电脑赢了，再来一局试试？'); }
      this.msg = this.msg + ' · ' + TG2('最终比分：你 {0} : 电脑 {1}。', this.playerScore, this.aiScore) + ' ' + tail;
      this.tickN++;
      const hintsUsed: number = this.hintsMax - this.hintsLeft;
      const score: number = this.playerScore * 10;
      if (this.testing) { return; }
      console.info('GOOFEND solved=' + String(solved) + ' score=' + String(score) + ' playerScore=' + String(this.playerScore) + ' aiScore=' + String(this.aiScore) + ' diff=' + String(this.diff) + ' hintsUsed=' + String(hintsUsed));
      LanRace.noteDone();
      const res: GameResult = { gameId: 'goofspiel', solved: solved, score: score, durationMs: Date.now() - this.startedAt };
      this.onFinish(res);
    } else {
      this.waitNext = true;
    }
  }

  private roundWinnerLog(b: number, aiB: number, w: number): void {
    const wname: string = w === 1 ? 'player' : (w === -1 ? 'ai' : 'tie');
    console.info('GOOF_RESULT round=' + String(this.round) + ' prize=' + String(this.prize) + ' playerBid=' + String(b) + ' aiBid=' + String(aiB) + ' winner=' + wname + ' playerScore=' + String(this.playerScore) + ' aiScore=' + String(this.aiScore));
  }

  private nextRound(): void {
    if (!this.waitNext || this.over) { return; }
    Haptics.tap();
    this.remainingPrizeSum -= this.prizes[this.round - 1];
    this.round += 1;
    this.prize = this.prizes[this.round - 1];
    this.waitNext = false;
    this.msg = TG2('第 {0} 轮：本轮奖赏 {1} 分。选一张出价牌——出价高者得奖赏，平局无人得分。', this.round, this.prize);
    this.tickN++;
    console.info('GOOF_ROUND round=' + String(this.round) + ' prize=' + String(this.prize) + ' remainingPrizeSum=' + String(this.remainingPrizeSum));
  }

  private hint(): void {
    if (this.over || this.waitNext) { return; }
    if (this.hintsLeft <= 0) {
      this.msg = TG('提示次数用完了，靠你自己啦！');
      this.tickN++;
      return;
    }
    Haptics.tap();
    this.hintsLeft -= 1;
    const sug: number = this.suggestBid(this.prize, this.playerBids, this.remainingPrizeSum);
    const why: string = this.whyGoof(this.prize, this.playerBids, this.remainingPrizeSum);
    this.msg = TG2('建议本轮出 {0}。', sug) + (why.length > 0 ? '\n' + why : '');
    this.tickN++;
    console.info('GOOF_HINT round=' + String(this.round) + ' prize=' + String(this.prize) + ' suggest=' + String(sug) + ' hintsLeft=' + String(this.hintsLeft));
    // RC595：原GOOF_HINT保留；另记公式真实中间量便于复算、不记录AI暗牌。
    const target: number = this.bidTarget(this.prize, this.playerBids, this.remainingPrizeSum);
    console.info('GOOF_WHY self=ADVICE round=' + String(this.round) + ' prize=' + String(this.prize)
      + ' ownSum=' + String(this.sumOf(this.playerBids)) + ' remainingPrizeSum=' + String(this.remainingPrizeSum)
      + ' target=' + target.toFixed(3) + ' displayTarget=' + target.toFixed(1) + ' suggest=' + String(sug)
      + ' hintShown=' + String(why.length > 0) + ' hintsLeft=' + String(this.hintsLeft));
  }

  /**
   * RC595 可复算自测：固定奖赏/剩余牌/余奖赏和，覆盖整数、近似、端点与平距取小。
   * 全部调用原 suggestBid 与新 whyGoof；不改 this.msg/分数/提示次数/随机数。
   */
  private runWhyTest(): void {
    const started: number = Date.now();
    const prizes: number[] = [5, 5, 5, 3, 3, 9];
    const hands: number[][] = [
      [1, 2, 3, 4, 5, 6, 7, 8, 9],
      [1, 2, 3, 4, 5],
      [2, 4, 6, 8, 9],
      [2, 4, 6, 8, 9],
      [2, 4, 6, 8, 9],
      [2, 4, 6, 8, 9]
    ];
    const remain: number[] = [45, 15, 25, 10, 29, 25];
    const targets: string[] = ['5.0', '5.0', '5.8', '8.7', '3.0', '10.4'];
    const wants: number[] = [5, 5, 6, 9, 2, 9];
    const sums: number[] = [45, 15, 29, 29, 29, 29];
    const passed: boolean[] = [true, true, true, true, true, true];
    const detail: string[] = [];
    for (let i = 0; i < prizes.length; i++) {
      const target: number = this.bidTarget(prizes[i], hands[i], remain[i]);
      const bid: number = this.suggestBid(prizes[i], hands[i], remain[i]);
      const why: string = this.whyGoof(prizes[i], hands[i], remain[i]);
      passed[i] = target.toFixed(1) === targets[i] && bid === wants[i] && this.sumOf(hands[i]) === sums[i]
        && why.length > 0 && why.indexOf(targets[i]) >= 0;
      detail.push(String(prizes[i]) + '*' + String(sums[i]) + '/' + String(remain[i]) + '=' + targets[i] + '->' + String(bid));
    }
    const edge: boolean = this.suggestBid(5, [], 45) === 0 && this.suggestBid(5, [1, 9], 0) === 1
      && this.whyGoof(5, [], 45) === '' && this.whyGoof(5, [1, 9], 0) === '';
    const t1: boolean = passed[0];
    const t2: boolean = passed[1];
    const t3: boolean = passed[2];
    const t4: boolean = passed[3];
    const t5: boolean = passed[4];
    const t6: boolean = passed[5];
    const t7: boolean = edge;
    const ok: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7;
    console.info('GOOFWHYTEST self=' + (ok ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4)
      + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7)
      + ' ms=' + String(Date.now() - started) + ' refs=' + detail.join('|'));
  }

  // ───────── 自测 ─────────

  private runSelfTest(): void {
    this.testing = true;
    // t1 三档规模与提示次数
    const t1: boolean = this.totalOf(0) === 5 && this.totalOf(1) === 7 && this.totalOf(2) === 9
      && this.hintsOf(0) === 3 && this.hintsOf(1) === 2 && this.hintsOf(2) === 1 && this.totalPrizeOf(9) === 45;
    // t2 奖赏排列：是 1..N 的排列、同 seed 可复现、不同 seed 有差异
    let t2: boolean = true;
    for (let n = 5; n <= 9; n += 2) {
      const a: number[] = this.prizesForCount(n, 12345 + n);
      const b: number[] = this.prizesForCount(n, 12345 + n);
      const sorted: number[] = a.slice().sort((x: number, y: number) => x - y);
      if (a.length !== n) { t2 = false; }
      for (let i = 0; i < n; i++) { if (a[i] !== b[i] || sorted[i] !== i + 1) { t2 = false; } }
      const c: number[] = this.prizesForCount(n, 777 + n);
      let diffCount: number = 0;
      for (let i = 0; i < n; i++) { if (a[i] !== c[i]) { diffCount++; } }
      if (diffCount === 0) { t2 = false; }
    }
    // t3 nearestBid：平距取小、边界取端点
    const t3: boolean = this.nearestBid([1, 3, 7], 3) === 3 && this.nearestBid([1, 3, 7], 4) === 3
      && this.nearestBid([1, 3, 7], 5) === 3 && this.nearestBid([2, 5, 9], 6) === 5
      && this.nearestBid([2, 5, 9], 100) === 9 && this.nearestBid([2, 5, 9], -3) === 2;
    // t4 AI 出价夹具：普通=最接近奖赏值；困难=按剩余奖赏占比取最近；平距取小
    const hOwn: number[] = [2, 4, 6, 8, 9];
    const t4: boolean = this.aiBidFor(1, 5, [1, 2, 3, 4], 10) === 4 && this.aiBidFor(1, 2, [1, 5, 9], 17) === 1
      && this.aiBidFor(2, 5, [1, 2, 3, 4, 5], 15) === 5 && this.aiBidFor(2, 7, hOwn, 40) === 6
      && this.aiBidFor(2, 3, hOwn, 40) === 2 && this.aiBidFor(2, 9, [1, 2, 3, 4, 5, 6, 7, 8, 9], 45) === 9
      && this.aiBidFor(2, 7, hOwn, 20) === 9 && this.aiBidFor(2, 1, [1, 2, 3], 15) === 1;
    // t5 本轮胜负与得分归属
    const t5: boolean = this.roundWinner(5, 3) === 1 && this.roundWinner(2, 6) === -1 && this.roundWinner(4, 4) === 0
      && this.roundWinner(1, 1) === 0 && this.roundWinner(1, 9) === -1 && this.roundWinner(9, 1) === 1;
    // t6 出价牌移除与总和守恒
    const t6: boolean = this.sumOf([1, 2, 3, 4, 5, 6, 7, 8, 9]) === 45 && this.without([1, 3, 5, 7], 5).length === 3
      && this.without([2, 2, 3], 2).length === 1 && this.sumOf([1, 2, 3, 4, 5]) === 15 && this.nearestBid([], 3) === 0;
    // t7 AI 出价始终合法（在自己的剩余牌中）；困难/普通确定性可复算
    let aiOk: boolean = true;
    const states: number[][] = [[1, 2, 3, 4, 5, 6, 7, 8, 9], [2, 4, 6, 8, 9], [1, 9], [5]];
    for (let s = 0; s < states.length; s++) {
      for (let tier = 0; tier <= 2; tier++) {
        for (let it = 0; it < 8; it++) {
          const v: number = this.aiBidFor(tier, 7, states[s], 36);
          let has: boolean = false;
          for (let i = 0; i < states[s].length; i++) { if (states[s][i] === v) { has = true; } }
          if (!has) { aiOk = false; }
        }
      }
    }
    const t7: boolean = aiOk && this.aiBidFor(2, 7, hOwn, 40) === this.aiBidFor(2, 7, hOwn, 40) && this.aiBidFor(1, 5, [1, 2, 3, 4], 10) === 4;
    // t8 整局模拟（困难 AI 对「预判 AI 比例出价并压一档/否则弃小」策略；5 个奖赏顺序种子全胜，双方出价牌各恰好用一次、奖赏守恒）
    let simOk: boolean = true;
    for (let seed = 1; seed <= 5; seed++) {
      const n: number = 5;
      const prizes: number[] = this.prizesForCount(n, seed);
      let pb: number[] = [1, 2, 3, 4, 5];
      let ab: number[] = [1, 2, 3, 4, 5];
      let ps: number = 0;
      let as: number = 0;
      let remSum: number = this.totalPrizeOf(n);
      for (let r = 0; r < n; r++) {
        const prize: number = prizes[r];
        const aiB: number = this.aiBidFor(2, prize, ab, remSum);
        let choice: number = 0;
        const bigger: number[] = [];
        for (let i = 0; i < pb.length; i++) { if (pb[i] > aiB) { bigger.push(pb[i]); } }
        if (bigger.length > 0) { choice = this.nearestBid(bigger, 0); }
        else { choice = this.nearestBid(pb, 0); }
        const w: number = this.roundWinner(choice, aiB);
        if (w === 1) { ps += prize; } else if (w === -1) { as += prize; }
        pb = this.without(pb, choice); ab = this.without(ab, aiB);
        remSum -= prize;
      }
      if (!(ps > as) || ps + as > 15 || pb.length !== 0 || ab.length !== 0 || remSum !== 0) { simOk = false; }
    }
    const t8: boolean = simOk;
    this.testing = false;
    this.reset();
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8;
    console.info('GOOFSPIELTEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4)
      + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8));
  }

  // ───────── 界面 ─────────

  private bidLabel(b: number): string { return TG2('出 {0}', b); }

  private bidList(): number[] { return this.playerBids; }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      // RC752：语言文化背景推广批次2——背景层改接 LangCultureBg.art(...)，按当前 App 语言切换 18 语专属淡色文化背景（文化图已预淡化，故透明度改深 0.16 / 浅 0.62）；纯展示，不改玩法/判定/计分。
      // RC745：奥森反馈「底部小插画构图太丑」——原底部小插画改为铺满游戏区的淡色背景（低透明度纯装饰，不拦截触摸；展开规则时隐藏，不参与玩法/判定/计分）。
      // RC727：豆包CLI原生原创水粉插画《双猫举空白牌争星形奖牌》。仅已读紧凑态放按钮下作纯装饰；无文字/点击/判定，展开规则时隐藏，不改变玩法/计分/AI/存档。
      if (!this.showHelp) {
        Image(LangCultureBg.art($r('app.media.goofspiel_cat_bidders_art')))
          .width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
      }
      Scroll() {
      // RC741：旧候选全18语浅/深实拍像素核验发现，紧凑态长文案语言把底部124vp原生双猫图挤出视口硬裁（最差45px）。仅把纵向Column间距由6vp收到2vp，保留所有字号、按钮尺寸/间距、出价布局、插画372×372px与全部逻辑。
      Column({ space: Space.xxs }) {
      Row({ space: Space.sm }) {
        Text(TG('竞价战争')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).layoutWeight(1)
        Text(TG2('第 {0} / {1} 轮', this.round, this.total)).fontSize(FontSize.sm).fontColor(Palette.violet)
      }
      .width('100%')

      Row({ space: Space.sm }) {
        Text('🏆 ' + TG2('你 {0} : 电脑 {1}', this.playerScore, this.aiScore)).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(Palette.emerald).layoutWeight(1)
        Button(TG('怎么玩') + (this.showHelp ? ' ▴' : ' ▾')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF').backgroundColor(Palette.violet).height(32).padding({ left: 10, right: 10 })
          .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .onClick(() => { Haptics.tick(); this.showHelp = !this.showHelp; })
      }
      .width('100%')

      Column({ space: 2 }) {
        Text(TG('本轮奖赏')).fontSize(FontSize.xs).fontColor(this.theme.inkSoft)
        Text(String(this.prize)).fontSize(44).fontWeight(FontWeight.Bold).fontColor(Palette.amber)
      }
      .width('100%').padding({ top: 4, bottom: 6 }).backgroundColor(this.theme.surfaceAlt).borderRadius(14)

      Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).maxLines(7)
        .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%').textAlign(TextAlign.Center)

      if (!this.waitNext && !this.over) {
        Text(TG('选择你的出价牌（出价后亮牌）：')).fontSize(FontSize.xs).fontColor(this.theme.inkSoft).width('100%').textAlign(TextAlign.Center)
        Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
          ForEach(this.bidList(), (b: number) => {
            Button(this.bidLabel(b)).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
              .backgroundColor(Palette.violet).height(40).width('31%').margin({ bottom: 4 }).padding({ left: 2, right: 2 })
              .enabled(!this.waitNext && !this.over)
              .onClick(() => { this.chooseBid(b); })
          }, (b: number) => 'bid' + String(b) + '_' + String(this.round))
        }
        .width('100%')
      }

      if (this.waitNext && !this.over) {
        Button(TG('下一轮')).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
          .backgroundColor(Palette.violet).height(42).width('100%').padding({ left: 2, right: 2 })
          .onClick(() => { this.nextRound(); })
      }

      Row({ space: Space.xs }) {
        Button(TG('提示') + ' (' + String(this.hintsLeft) + ')').fontSize(FontSize.sm).fontWeight(FontWeight.Bold)
          .padding({ left: 2, right: 2 })
          .backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(38).layoutWeight(1)
          .enabled(!this.over && !this.waitNext)
          .onClick(() => { this.hint(); })
        Button(TG('重开')).fontSize(FontSize.sm).backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(38).layoutWeight(1)
          .onClick(() => { Haptics.tap(); this.reset(); })
      }
      .width('100%')

      if (this.showHelp) {
        Text(TG('规则：双方各有出价牌 1..N，奖赏牌 1..N 逐轮翻出。每轮各秘密出一张未用过的牌：出价高者得本轮奖赏分，平局无人得分；N 轮后总分高者胜（平局不算赢）。出价牌用过即弃；电脑只凭公开信息出价，不会偷看你的选择。'))
          .fontSize(FontSize.xxs).fontColor(this.theme.inkSoft).textAlign(TextAlign.Center).maxLines(7)
      }


          }
    .width('100%')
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
