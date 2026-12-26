/**
 * 吹牛骰 / Liar's Dice（#434，CLASSIC 骰子·诈唬叫牌；两人：你 vs 电脑）
 *
 * 规则（本作口径，页脚/HowTo/报告一致）：
 *   双方各从 5 颗骰子开始；每轮开始各自掷出自己剩余的骰子并藏起，只有自己看得到自己的点数；1 不万能（按普通点数计算）。
 *   叫牌 (q,f)：宣称全场所有骰子里至少有 q 颗为 f 点（f=1..6）。新叫必须比上一口更大：q 更大，或 q 相同且 f 更大。
 *   轮到你时二选一：叫一口合法的更大牌，或「开牌」质疑上一口叫牌（仅当上一手是对手叫的）。
 *   开牌：亮出全部骰子，actual = 全场 f 点总颗数。actual >= q → 叫牌成立，挑战者输 1 颗；否则叫牌不成立，叫牌者输 1 颗。
 *   输掉一颗后该玩家剩余骰子数减一；下一轮由上一轮输家先叫。首轮玩家先叫（本作规则）。一方输光骰子即败；无和棋。
 * AI（GameDiff.of('liars_dice')；只读自己的骰子、双方骰子数量与公开叫牌，绝不读取玩家骰子）：
 *   简单(diff<=0, 提示3)：很少质疑（当前叫牌成立概率 <25% 才质疑），加叫在合法候选中带随机；
 *   普通(diff=1, 提示2)：低于约 38% 质疑；加叫选择按自身骰子估计成立概率最高的合法叫牌；
 *   困难(diff=2, 提示1)：低于约 50% 质疑；加叫优先选成立概率≥55% 中数量最大的（施压），否则选概率最高。
 *   无更大合法叫牌时必定质疑。概率：P(Binom(oppDice,1/6) >= q - ownCountF)。
 * 提示：开局建议叫自己最多的点数与其个数；有叫牌时按玩家骰子算当前叫牌成立概率：<50%（或无法加叫）建议开牌，否则建议最高概率的合法加叫并同步步进器；每次 -1，用完复用旧文案。
 * 计分：胜 100，负 20；solved=玩家胜。
 * 日志：LIAR_START diff hints p a；LIAR_ROLL round p=a b=.. starter=player|ai；LIAR_BID who=player|ai q f p a；LIAR_AI diff action=bid|challenge q f ms；
 *   LIAR_CHALLENGE who=challenger bidder bidQ bidF actual bidTrue loser p a round；LIAR_HINT kind=open|challenge|raise ... hintsLeft；LIAR_END solved score diff rounds p a winner hintsUsed reason；LIARTEST self=PASS t1..t8 ms=..。
 * 自测：LIARTEST t1..t8（常量/阶乘组合/概率/比较/步进；掷骰范围确定性；叫牌合法性与开牌条件；二项尾概率精确夹具与单调；开牌成立/不成立/平边界/双方输光终局；
 *   AI 三档开局/质疑阈值/无更大必质疑/只依赖自己骰子与合法确定；提示 open/challenge/raise/用尽与步进器同步；确定性整局模拟终止/轮数上界/无和棋/计分）。
 */

import { FontSize, Space, Palette, Theme } from '../core/Design';
import { Haptics } from '../core/Haptics';
import { TG, TG2, TG4 } from '../core/GameI18n';
import { LangCultureBg } from '../core/LangCultureBg';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { ProgressStore } from '../core/ProgressStore';
import { LanRace } from '../core/LanRace';

const LD_N: number = 5;
const LD_FACES: string[] = ['⚀', '⚁', '⚂', '⚃', '⚄', '⚅'];

/** 组合数 C(n,k)（n 很小，整数精确） */
function ldComb(n: number, k: number): number {
  if (k < 0 || k > n) { return 0; }
  let r: number = 1;
  for (let i = 1; i <= k; i++) { r = r * (n - k + i) / i; }
  return Math.round(r);
}

/** P(Binomial(n, 1/6) >= need)：未知对手 n 颗骰子中至少 need 颗为某个指定点数的概率 */
function ldTail(n: number, need: number): number {
  if (need <= 0) { return 1; }
  if (need > n) { return 0; }
  let p: number = 0;
  for (let k = need; k <= n; k++) {
    p += ldComb(n, k) * Math.pow(1 / 6, k) * Math.pow(5 / 6, n - k);
  }
  return p;
}

/** (q,f) 是否严格大于上一口 (cq,cf)；cq<=0 表示尚无叫牌 */
function ldHigher(q: number, f: number, cq: number, cf: number): boolean {
  if (cq <= 0) { return true; }
  return q > cq || (q === cq && f > cf);
}

/** 统计点数出现次数（返回长度 6 的数组，下标 0=1点 … 5=6点） */
function ldCounts(dice: number[]): number[] {
  const c: number[] = [0, 0, 0, 0, 0, 0];
  for (let i = 0; i < dice.length; i++) {
    const v: number = dice[i];
    if (v >= 1 && v <= 6) { c[v - 1] += 1; }
  }
  return c;
}

/** 比 (cq,cf) 大的最小合法叫牌；无则 [-1,-1]；cq<=0 → [1,1] */
function ldNextBid(cq: number, cf: number, maxQ: number): number[] {
  if (cq <= 0) { return [1, 1]; }
  if (cf < 6) { return cq <= maxQ ? [cq, cf + 1] : [-1, -1]; }
  if (cq + 1 <= maxQ) { return [cq + 1, 1]; }
  return [-1, -1];
}

/** 在合法加叫中选「按 own 骰子估计成立概率最高」的一口（普通档/玩家提示用）；无合法加叫返回 [-1,-1] */
function ldBestRaise(own: number[], oppDiceCount: number, cq: number, cf: number): number[] {
  const maxQ: number = own.length + oppDiceCount;
  const cnt: number[] = ldCounts(own);
  let bq: number = -1; let bf: number = -1; let bp: number = -1;
  for (let q = cq; q <= maxQ; q++) {
    for (let f = 1; f <= 6; f++) {
      if (!ldHigher(q, f, cq, cf)) { continue; }
      const p: number = ldTail(oppDiceCount, q - cnt[f - 1]);
      if (p > bp + 1e-9 || (Math.abs(p - bp) <= 1e-9 && (bq < 0 || q < bq || (q === bq && f > bf)))) {
        bq = q; bf = f; bp = p;
      }
    }
  }
  return [bq, bf];
}

/**
 * 电脑决策（纯函数；只接收自己的骰子 own、自己颗数 ownDiceCount、对手颗数 oppDiceCount、公开叫牌与难度/随机种子）
 * 返回 [action, q, f]：action=0 叫牌（q,f），action=1 质疑（q,f 忽略）。
 */
function ldAiChoose(own: number[], ownDiceCount: number, oppDiceCount: number, cq: number, cf: number, diff: number, seed: number): number[] {
  const maxQ: number = ownDiceCount + oppDiceCount;
  const cnt: number[] = ldCounts(own);
  if (cq <= 0) {
    if (diff <= 0) {
      const f: number = (Math.abs(seed) % 6) + 1;
      return [0, 1, f];
    }
    let bf: number = 1; let bc: number = cnt[0];
    for (let f = 2; f <= 6; f++) {
      if (cnt[f - 1] > bc || (cnt[f - 1] === bc && diff >= 2 && f > bf)) { bc = cnt[f - 1]; bf = f; }
    }
    const q: number = Math.max(1, Math.min(maxQ, bc));
    return [0, q, bf];
  }
  const ownC: number = cnt[cf - 1];
  const pTrue: number = ldTail(oppDiceCount, cq - ownC);
  const thr: number = diff <= 0 ? 0.25 : (diff === 1 ? 0.38 : 0.50);
  let anyRaise: boolean = false;
  for (let q = cq; q <= maxQ && !anyRaise; q++) {
    for (let f = 1; f <= 6; f++) {
      if (ldHigher(q, f, cq, cf)) { anyRaise = true; break; }
    }
  }
  if (pTrue < thr || !anyRaise) { return [1, 0, 0]; }
  if (diff <= 0) {
    const qs: number[] = []; const fs2: number[] = [];
    for (let q = cq; q <= maxQ; q++) {
      for (let f = 1; f <= 6; f++) {
        if (ldHigher(q, f, cq, cf)) { qs.push(q); fs2.push(f); }
      }
    }
    const k: number = Math.abs(seed) % qs.length;
    return [0, qs[k], fs2[k]];
  }
  let bq: number = -1; let bf: number = -1; let bp: number = -1;
  for (let q = cq; q <= maxQ; q++) {
    for (let f = 1; f <= 6; f++) {
      if (!ldHigher(q, f, cq, cf)) { continue; }
      const p: number = ldTail(oppDiceCount, q - cnt[f - 1]);
      let take: boolean = false;
      if (diff >= 2) {
        const okNew: boolean = p >= 0.55;
        const okBest: boolean = bp >= 0.55;
        if (bq < 0) { take = true; }
        else if (okNew !== okBest) { take = okNew; }
        else if (okNew) {
          take = q > bq || (q === bq && (p > bp + 1e-9 || (Math.abs(p - bp) <= 1e-9 && f > bf)));
        } else {
          take = p > bp + 1e-9;
        }
      } else {
        take = p > bp + 1e-9 || (Math.abs(p - bp) <= 1e-9 && (bq < 0 || q < bq || (q === bq && f > bf)));
      }
      if (take) { bq = q; bf = f; bp = p; }
    }
  }
  if (bq < 0) { return [1, 0, 0]; }
  return [0, bq, bf];
}

@Component
export struct GLiarsDice {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private pDice: number[] = [];
  @State private aDice: number[] = [];
  @State private pCount: number = LD_N;
  @State private aCount: number = LD_N;
  @State private curQ: number = 0;
  @State private curF: number = 0;
  @State private lastBidder: number = -1;
  @State private turn: number = 0;
  @State private revealed: boolean = false;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private stepQ: number = 1;
  @State private stepF: number = 1;
  @State private hintsMax: number = 2;
  @State private hintsLeft: number = 2;
  /** RC719：仅展示状态；首次未读自动展开规则并立即持久记已读，下次默认紧凑，可随时用“怎么玩”重开。不参与AI/计分/日志/存档玩法。 */
  @State private showHelp: boolean = false;
  @State private round: number = 1;

  private diff: number = 1;
  private starter: number = 0;
  private lastLoser: number = 0;
  private rng: number = 1;
  private aiSeq: number = 0;
  private startedAt: number = 0;
  private testing: boolean = false;
  private testSeed: number = 0;
  private outcome: number = 0;

  aboutToAppear(): void {
    console.info('LANGBG game=liars_dice lang=' + LangCultureBg.tag() + ' art=' + LangCultureBg.tag());
    LanRace.noteStart();
    const introSeen: boolean = ProgressStore.introSeen('liars_dice');
    this.showHelp = !introSeen;
    ProgressStore.markIntroSeen('liars_dice');
    console.info('RULESINTRO game=liars_dice plays=' + String(ProgressStore.playsOf('liars_dice')) + ' introSeen=' + String(introSeen) + ' showHelp=' + String(this.showHelp));
    this.reset();
    setTimeout(() => { this.runSelfTest(); }, 80);
  }

  onRestart(): void { this.reset(); }

  aboutToDisappear(): void { this.aiSeq += 1; }

  // ───────── 基础 / 随机 / 轮次 ─────────

  private hintsOf(diff: number): number { return diff <= 0 ? 3 : (diff === 1 ? 2 : 1); }

  private scoreFor(outcome: number): number { return outcome > 0 ? 100 : 20; }

  /** 布尔读取方法：避免 TS 在同一函数内按赋值把 this.over/this.revealed 收窄成字面量后误报比较无重叠 */
  private overNow(): boolean { return this.over; }

  private revealedNow(): boolean { return this.revealed; }

  private faceGlyph(f: number): string {
    const i: number = Math.max(0, Math.min(5, f - 1));
    return LD_FACES[i];
  }

  private nextRandom(): number {
    this.rng = (this.rng * 16807) % 2147483647;
    return this.rng;
  }

  private rollAll(): void {
    const pd: number[] = [];
    const ad: number[] = [];
    for (let i = 0; i < this.pCount; i++) { pd.push((this.nextRandom() % 6) + 1); }
    for (let i = 0; i < this.aCount; i++) { ad.push((this.nextRandom() % 6) + 1); }
    this.pDice = pd;
    this.aDice = ad;
  }

  private totalDice(): number { return this.pCount + this.aCount; }

  private reset(): void {
    this.aiSeq += 1;
    this.diff = GameDiff.of('liars_dice');
    this.hintsMax = this.hintsOf(this.diff);
    this.hintsLeft = this.hintsMax;
    this.round = 1;
    this.pCount = LD_N;
    this.aCount = LD_N;
    this.starter = 0;
    this.lastLoser = 0;
    this.over = false;
    this.revealed = false;
    this.outcome = 0;
    this.turn = 0;
    this.rng = this.testSeed > 0 ? this.testSeed : ((Date.now() % 2147483646) + 1);
    this.startedAt = Date.now();
    this.startRound();
    if (!this.testing) {
      console.info('LIAR_START diff=' + String(this.diff) + ' hints=' + String(this.hintsMax) + ' p=' + String(this.pCount) + ' a=' + String(this.aCount));
    }
  }

  private startRound(): void {
    this.revealed = false;
    this.curQ = 0;
    this.curF = 0;
    this.lastBidder = -1;
    this.rollAll();
    this.turn = this.starter;
    const nb: number[] = ldNextBid(0, 0, this.totalDice());
    this.stepQ = nb[0];
    this.stepF = nb[1];
    if (!this.testing) {
      console.info('LIAR_ROLL round=' + String(this.round) + ' p=' + this.pDice.join('-') + ' a=' + this.aDice.join('-') + ' starter=' + (this.starter === 0 ? 'player' : 'ai'));
    }
    if (this.starter === 0) {
      this.msg = TG('掷好骰子，开始叫牌吧。');
    } else {
      this.msg = TG('电脑思考中…');
      this.scheduleAi(650);
    }
  }

  /** 把步进器指到比当前叫牌大的最小合法叫牌（若无合法加叫则保持原值，由 canBid 禁用叫牌） */
  private syncAim(): void {
    const nb: number[] = ldNextBid(this.curQ, this.curF, this.totalDice());
    if (nb[0] > 0) {
      this.stepQ = nb[0];
      this.stepF = nb[1];
    }
  }

  // ───────── 玩家操作 ─────────

  private legalPlayerBid(q: number, f: number): boolean {
    if (q < 1 || q > this.totalDice() || f < 1 || f > 6) { return false; }
    return ldHigher(q, f, this.curQ, this.curF);
  }

  private canStep(): boolean { return !this.over && !this.revealed && this.turn === 0; }

  private canBid(): boolean { return this.canStep() && this.legalPlayerBid(this.stepQ, this.stepF); }

  private canChallenge(): boolean {
    return !this.over && !this.revealed && this.turn === 0 && this.curQ > 0 && this.lastBidder === 1;
  }

  private changeQ(delta: number): void {
    if (!this.canStep()) { return; }
    const v: number = this.stepQ + delta;
    this.stepQ = Math.max(1, Math.min(this.totalDice(), v));
    Haptics.tap();
  }

  private changeF(delta: number): void {
    if (!this.canStep()) { return; }
    let v: number = this.stepF + delta;
    if (v < 1) { v = 6; }
    if (v > 6) { v = 1; }
    this.stepF = v;
    Haptics.tap();
  }

  private onPrimary(): void {
    if (this.revealed && !this.over) { this.nextRound(); return; }
    this.onBid();
  }

  private onBid(): void {
    if (!this.canBid()) { return; }
    this.aiSeq += 1;
    const q: number = this.stepQ;
    const f: number = this.stepF;
    this.curQ = q;
    this.curF = f;
    this.lastBidder = 0;
    this.turn = 1;
    this.msg = TG2('你叫了 {0} 个 {1}。', q, this.faceGlyph(f));
    Haptics.tap();
    console.info('LIAR_BID who=player q=' + String(q) + ' f=' + String(f) + ' p=' + String(this.pCount) + ' a=' + String(this.aCount));
    this.scheduleAi(650);
  }

  private onChallenge(): void {
    if (!this.canChallenge()) { return; }
    this.aiSeq += 1;
    this.resolveChallenge(0);
  }

  private nextRound(): void {
    if (!this.revealed || this.over) { return; }
    this.aiSeq += 1;
    this.round += 1;
    this.starter = this.lastLoser;
    Haptics.tap();
    this.startRound();
  }

  private scheduleAi(delay: number): void {
    const tk: number = this.aiSeq + 1;
    this.aiSeq = tk;
    setTimeout(() => {
      if (tk === this.aiSeq && !this.over && !this.testing && !this.revealed && this.turn === 1) { this.aiAct(); }
    }, delay);
  }

  private aiAct(): void {
    if (this.over || this.revealed || this.turn !== 1 || this.testing) { return; }
    const t0: number = Date.now();
    const seed: number = this.nextRandom();
    const dec: number[] = ldAiChoose(this.aDice, this.aCount, this.pCount, this.curQ, this.curF, this.diff, seed);
    const ms: number = Date.now() - t0;
    if (dec[0] === 1) {
      console.info('LIAR_AI diff=' + String(this.diff) + ' action=challenge ms=' + String(ms) + ' bidQ=' + String(this.curQ) + ' bidF=' + String(this.curF));
      this.resolveChallenge(1);
      return;
    }
    const q: number = dec[1];
    const f: number = dec[2];
    this.curQ = q;
    this.curF = f;
    this.lastBidder = 1;
    this.turn = 0;
    this.msg = TG2('电脑叫了 {0} 个 {1}。', q, this.faceGlyph(f));
    this.syncAim();
    Haptics.tap();
    console.info('LIAR_AI diff=' + String(this.diff) + ' action=bid q=' + String(q) + ' f=' + String(f) + ' ms=' + String(ms) + ' p=' + String(this.pCount) + ' a=' + String(this.aCount));
  }

  /** 开牌：challenger 0=玩家 1=电脑；以全场骰子判定叫牌成立与否并执行输家减一颗/终局 */
  private resolveChallenge(challenger: number): void {
    const bidQ: number = this.curQ;
    const bidF: number = this.curF;
    const bidder: number = this.lastBidder;
    let actual: number = 0;
    for (let i = 0; i < this.pDice.length; i++) { if (this.pDice[i] === bidF) { actual += 1; } }
    for (let i = 0; i < this.aDice.length; i++) { if (this.aDice[i] === bidF) { actual += 1; } }
    const bidTrue: boolean = actual >= bidQ;
    const loser: number = bidTrue ? challenger : bidder;
    if (loser === 0) { this.pCount = Math.max(0, this.pCount - 1); } else { this.aCount = Math.max(0, this.aCount - 1); }
    this.revealed = true;
    this.lastLoser = loser;
    const fact: string = TG4('全场 {0} 个 {1}，叫的是 {2} 个。', actual, this.faceGlyph(bidF), bidQ);
    let res: string = '';
    if (bidTrue) {
      res = challenger === 0 ? TG('叫牌成立，你输掉一颗骰子。') : TG('叫牌成立，电脑输掉一颗骰子。');
    } else {
      res = bidder === 0 ? TG('叫牌不成立，你输掉一颗骰子。') : TG('叫牌不成立，电脑输掉一颗骰子。');
    }
    if (!this.testing) {
      console.info('LIAR_CHALLENGE who=' + (challenger === 0 ? 'player' : 'ai') + ' bidder=' + (bidder === 0 ? 'player' : 'ai') + ' bidQ=' + String(bidQ) + ' bidF=' + String(bidF) + ' actual=' + String(actual) + ' bidTrue=' + String(bidTrue) + ' loser=' + (loser === 0 ? 'player' : 'ai') + ' p=' + String(this.pCount) + ' a=' + String(this.aCount) + ' round=' + String(this.round));
    }
    if (this.pCount <= 0 || this.aCount <= 0) {
      const win: boolean = this.aCount <= 0;
      this.over = true;
      this.msg = fact + ' ' + res + ' ' + (win ? TG('你赢了！🎉') : TG('电脑赢了，再来一局试试？'));
      this.finish(win ? 1 : -1, 'liar');
      return;
    }
    this.msg = fact + ' ' + res;
  }

  private finish(outcome: number, reason: string): void {
    this.aiSeq += 1;
    this.over = true;
    this.outcome = outcome;
    const score: number = this.scoreFor(outcome);
    const solved: boolean = outcome > 0;
    const winner: string = outcome > 0 ? 'player' : 'ai';
    const hintsUsed: number = this.hintsMax - this.hintsLeft;
    if (!this.testing) {
      console.info('LIAR_END solved=' + String(solved) + ' score=' + String(score) + ' diff=' + String(this.diff) + ' rounds=' + String(this.round) + ' p=' + String(this.pCount) + ' a=' + String(this.aCount) + ' winner=' + winner + ' hintsUsed=' + String(hintsUsed) + ' reason=' + reason);
    }
    if (this.testing) { return; }
    LanRace.noteDone();
    const r: GameResult = { gameId: 'liars_dice', solved: solved, score: score, durationMs: Date.now() - this.startedAt };
    this.onFinish(r);
  }

  // ───────── 提示 ─────────

  private hint(): void {
    if (this.over || this.revealed || this.turn !== 0) { return; }
    if (this.hintsLeft <= 0) {
      this.msg = TG('提示次数用完了，靠你自己啦！');
      return;
    }
    Haptics.tap();
    this.hintsLeft -= 1;
    const cnt: number[] = ldCounts(this.pDice);
    if (this.curQ <= 0) {
      let bf: number = 1;
      for (let f = 2; f <= 6; f++) { if (cnt[f - 1] > cnt[bf - 1]) { bf = f; } }
      const bq: number = Math.max(1, Math.min(this.totalDice(), cnt[bf - 1]));
      this.stepQ = bq;
      this.stepF = bf;
      this.msg = TG4('提示：先叫 {0} 个 {1}——你手里有 {2} 颗，先从有把握的点数开口。', bq, this.faceGlyph(bf), cnt[bf - 1]);
      if (!this.testing) {
        console.info('LIAR_HINT kind=open q=' + String(bq) + ' f=' + String(bf) + ' own=' + String(cnt[bf - 1]) + ' hintsLeft=' + String(this.hintsLeft));
      }
      return;
    }
    const ownC: number = cnt[this.curF - 1];
    const p: number = ldTail(this.aCount, this.curQ - ownC);
    const pct: number = Math.round(p * 100);
    const rb: number[] = ldBestRaise(this.pDice, this.aCount, this.curQ, this.curF);
    if (p < 0.5 || rb[0] < 0) {
      this.msg = TG4('提示：开牌！对手叫 {0} 个 {1}，你手里有 {2} 颗；叫牌成立概率只有约 {3}%。', this.curQ, this.faceGlyph(this.curF), ownC, pct);
      if (!this.testing) {
        console.info('LIAR_HINT kind=challenge q=' + String(this.curQ) + ' f=' + String(this.curF) + ' own=' + String(ownC) + ' pct=' + String(pct) + ' hintsLeft=' + String(this.hintsLeft));
      }
    } else {
      this.stepQ = rb[0];
      this.stepF = rb[1];
      this.msg = TG4('提示：别急着开——对手叫牌成立概率约 {0}%；可加叫 {1} 个 {2}。', pct, rb[0], this.faceGlyph(rb[1]));
      if (!this.testing) {
        console.info('LIAR_HINT kind=raise pct=' + String(pct) + ' q=' + String(rb[0]) + ' f=' + String(rb[1]) + ' own=' + String(ownC) + ' hintsLeft=' + String(this.hintsLeft));
      }
    }
  }

  // ───────── 自测 ─────────

  /** 纯逻辑整局模拟（与真实对局同规则/同 AI 决策）：返回 胜者|轮数|p余|a余 */
  private simMatch(diff: number, seed: number): string {
    let st: number = seed;
    let pc: number = LD_N; let ac: number = LD_N; let starter: number = 0; let rounds: number = 0;
    while (pc > 0 && ac > 0 && rounds < 40) {
      rounds += 1;
      const pd: number[] = []; const ad: number[] = [];
      for (let i = 0; i < pc; i++) { st = (st * 16807) % 2147483647; pd.push((st % 6) + 1); }
      for (let i = 0; i < ac; i++) { st = (st * 16807) % 2147483647; ad.push((st % 6) + 1); }
      let cq: number = 0; let cf: number = 0; let last: number = -1; let turn: number = starter; let guard: number = 0;
      while (guard < 300) {
        guard += 1;
        if (turn === 1) {
          st = (st * 16807) % 2147483647;
          const dec: number[] = ldAiChoose(ad, ac, pc, cq, cf, diff, st);
          if (dec[0] === 1) {
            let act: number = 0;
            for (let i = 0; i < pd.length; i++) { if (pd[i] === cf) { act += 1; } }
            for (let i = 0; i < ad.length; i++) { if (ad[i] === cf) { act += 1; } }
            const loser: number = act >= cq ? 1 : last;
            if (loser === 1) { ac -= 1; } else { pc -= 1; }
            starter = loser;
            break;
          }
          cq = dec[1]; cf = dec[2]; last = 1; turn = 0;
        } else {
          if (cq <= 0) {
            const c: number[] = ldCounts(pd);
            let bf: number = 1;
            for (let f = 2; f <= 6; f++) { if (c[f - 1] > c[bf - 1]) { bf = f; } }
            cq = Math.max(1, Math.min(pc + ac, c[bf - 1])); cf = bf; last = 0; turn = 1;
            continue;
          }
          const cc: number[] = ldCounts(pd);
          const ownC: number = cc[cf - 1];
          const p: number = ldTail(ac, cq - ownC);
          const rb: number[] = ldBestRaise(pd, ac, cq, cf);
          if (p < 0.5 || rb[0] < 0) {
            let act: number = 0;
            for (let i = 0; i < pd.length; i++) { if (pd[i] === cf) { act += 1; } }
            for (let i = 0; i < ad.length; i++) { if (ad[i] === cf) { act += 1; } }
            const loser: number = act >= cq ? 0 : last;
            if (loser === 0) { pc -= 1; } else { ac -= 1; }
            starter = loser;
            break;
          }
          cq = rb[0]; cf = rb[1]; last = 0; turn = 1;
        }
      }
    }
    const w: string = ac <= 0 ? 'P' : 'A';
    return w + '|' + String(rounds) + '|' + String(pc) + '|' + String(ac);
  }

  private runSelfTest(): void {
    this.testing = true;
    const t0: number = Date.now();
    // t1 常量/概率/比较/步进
    const t1: boolean = LD_N === 5 && LD_FACES.length === 6 && ldComb(5, 2) === 10 && ldComb(6, 3) === 20
      && Math.abs(ldTail(0, 0) - 1) < 1e-12 && Math.abs(ldTail(5, 0) - 1) < 1e-12 && ldTail(5, 6) === 0
      && ldHigher(2, 1, 1, 6) === true && ldHigher(1, 6, 1, 6) === false && ldHigher(1, 5, 1, 4) === true && ldHigher(1, 5, 1, 6) === false && ldHigher(2, 5, 1, 6) === true
      && ldNextBid(0, 0, 10)[0] === 1 && ldNextBid(0, 0, 10)[1] === 1 && ldNextBid(1, 4, 10)[0] === 1 && ldNextBid(1, 4, 10)[1] === 5
      && ldNextBid(3, 6, 10)[0] === 4 && ldNextBid(3, 6, 10)[1] === 1 && ldNextBid(10, 6, 10)[0] === -1 && this.hintsOf(0) === 3 && this.hintsOf(1) === 2 && this.hintsOf(2) === 1
      && this.scoreFor(1) === 100 && this.scoreFor(-1) === 20;
    // t2 掷骰：范围/长度/确定性
    this.rng = 424242; this.pCount = 5; this.aCount = 3; this.rollAll();
    const pd1: number[] = this.pDice.slice(); const ad1: number[] = this.aDice.slice();
    let t2: boolean = pd1.length === 5 && ad1.length === 3;
    for (let i = 0; i < pd1.length; i++) { if (pd1[i] < 1 || pd1[i] > 6) { t2 = false; } }
    for (let i = 0; i < ad1.length; i++) { if (ad1[i] < 1 || ad1[i] > 6) { t2 = false; } }
    this.rng = 424242; this.rollAll();
    for (let i = 0; i < 5; i++) { if (this.pDice[i] !== pd1[i]) { t2 = false; } }
    for (let i = 0; i < 3; i++) { if (this.aDice[i] !== ad1[i]) { t2 = false; } }
    // t3 叫牌合法性与开牌条件
    this.pCount = 5; this.aCount = 5; this.curQ = 0; this.curF = 0; this.lastBidder = -1; this.turn = 0; this.over = false; this.revealed = false;
    const t3a: boolean = this.legalPlayerBid(1, 1) === true && this.legalPlayerBid(10, 6) === true && this.legalPlayerBid(11, 1) === false && this.legalPlayerBid(1, 0) === false && this.legalPlayerBid(0, 3) === false && this.canChallenge() === false;
    this.curQ = 2; this.curF = 4; this.lastBidder = 1;
    const t3b: boolean = this.legalPlayerBid(2, 4) === false && this.legalPlayerBid(2, 5) === true && this.legalPlayerBid(3, 1) === true && this.legalPlayerBid(1, 6) === false && this.legalPlayerBid(2, 3) === false && this.canChallenge() === true;
    this.lastBidder = 0;
    const t3c: boolean = this.canChallenge() === false;
    const t3: boolean = t3a && t3b && t3c;
    // t4 二项尾概率夹具
    const e1: number = 1 - 3125 / 7776; const e2: number = 1526 / 7776; const e3: number = 16 / 216; const e4: number = 276 / 7776;
    const t4: boolean = Math.abs(ldTail(5, 1) - e1) < 1e-9 && Math.abs(ldTail(5, 2) - e2) < 1e-9 && Math.abs(ldTail(3, 2) - e3) < 1e-9 && Math.abs(ldTail(5, 3) - e4) < 1e-9
      && ldTail(5, 1) > ldTail(5, 2) && ldTail(5, 2) > ldTail(5, 3) && ldTail(5, 3) > ldTail(5, 4) && Math.abs(ldTail(5, 5) - 1 / 7776) < 1e-12;
    // t5 开牌结算：成立/不成立/边界/输光终局
    this.pCount = 5; this.aCount = 5; this.pDice = [6, 6, 6, 1, 1]; this.aDice = [6, 6, 2, 2, 2]; this.curQ = 4; this.curF = 6; this.lastBidder = 1; this.turn = 0; this.over = false; this.revealed = false; this.lastLoser = -1; this.round = 1; this.testSeed = 777; this.startedAt = Date.now();
    this.resolveChallenge(0);
    const t5a: boolean = this.pCount === 4 && this.aCount === 5 && this.revealedNow() === true && this.overNow() === false && this.lastLoser === 0;
    this.pCount = 5; this.aCount = 5; this.pDice = [6, 6, 6, 1, 1]; this.aDice = [6, 6, 2, 2, 2]; this.curQ = 6; this.curF = 6; this.lastBidder = 1; this.turn = 0; this.over = false; this.revealed = false; this.lastLoser = -1;
    this.resolveChallenge(0);
    const t5b: boolean = this.pCount === 5 && this.aCount === 4 && this.revealedNow() === true && this.overNow() === false && this.lastLoser === 1;
    // 边界 actual == bidQ 成立；AI 质疑玩家 → AI 输
    this.pCount = 3; this.aCount = 3; this.pDice = [2, 2, 5]; this.aDice = [2, 3, 4]; this.curQ = 3; this.curF = 2; this.lastBidder = 0; this.turn = 1; this.over = false; this.revealed = false; this.lastLoser = -1;
    this.resolveChallenge(1);
    const t5c: boolean = this.aCount === 2 && this.pCount === 3 && this.lastLoser === 1 && this.overNow() === false;
    // AI 叫牌不成立 → AI 输光 → 玩家胜
    this.pCount = 4; this.aCount = 1; this.pDice = [1, 1, 1, 2]; this.aDice = [2]; this.curQ = 4; this.curF = 1; this.lastBidder = 1; this.turn = 0; this.over = false; this.revealed = false; this.lastLoser = -1;
    this.resolveChallenge(0);
    const t5d: boolean = this.aCount === 0 && this.overNow() === true && this.outcome === 1 && this.lastLoser === 1;
    // 玩家叫牌不成立 → 玩家输光 → 电脑胜
    this.pCount = 1; this.aCount = 4; this.pDice = [2]; this.aDice = [1, 1, 1, 1]; this.curQ = 5; this.curF = 1; this.lastBidder = 0; this.turn = 1; this.over = false; this.revealed = false; this.lastLoser = -1;
    this.resolveChallenge(1);
    const t5e: boolean = this.pCount === 0 && this.overNow() === true && this.outcome === -1 && this.lastLoser === 0;
    const t5: boolean = t5a && t5b && t5c && t5d && t5e;
    // t6 AI：开局/阈值/无更大必质疑/只依赖自己骰子/合法确定
    const o1: number[] = [4, 4, 4, 2, 1];
    const opnN: number[] = ldAiChoose(o1, 5, 5, 0, 0, 1, 7); const opnH: number[] = ldAiChoose(o1, 5, 5, 0, 0, 2, 7); const opnE: number[] = ldAiChoose(o1, 5, 5, 0, 0, 0, 7);
    const t6a: boolean = opnN[0] === 0 && opnN[1] === 3 && opnN[2] === 4 && opnH[0] === 0 && opnH[1] === 3 && opnH[2] === 4 && opnE[0] === 0 && opnE[1] === 1 && opnE[2] >= 1 && opnE[2] <= 6;
    const o2: number[] = [5, 2, 2, 1]; // 无 4 点；对手 3 颗未知，叫 2 个 5：own=1 → need1 → tail(3,1)=91/216≈0.4213
    const decNor: number[] = ldAiChoose(o2, 4, 3, 2, 5, 1, 9); const decHar: number[] = ldAiChoose(o2, 4, 3, 2, 5, 2, 9); const decEas: number[] = ldAiChoose(o2, 4, 3, 2, 5, 0, 9);
    const t6b: boolean = decNor[0] === 0 && ldHigher(decNor[1], decNor[2], 2, 5) && decNor[1] <= 7
      && decHar[0] === 1 && decEas[0] === 0 && ldHigher(decEas[1], decEas[2], 2, 5) && decEas[1] <= 7;
    const decImp: number[] = ldAiChoose([1, 2, 3, 4, 6], 5, 5, 5, 5, 1, 11);
    const decNoRaise: number[] = ldAiChoose([6, 6, 6, 6, 6], 5, 0, 5, 6, 2, 13);
    const decD1: number[] = ldAiChoose(o2, 4, 3, 2, 5, 2, 9); const decD2: number[] = ldAiChoose(o2.slice(), 4, 3, 2, 5, 2, 9);
    const decRaise: number[] = ldAiChoose([6, 6, 6, 4, 4], 5, 5, 1, 4, 1, 21);
    const t6c: boolean = decImp[0] === 1 && decNoRaise[0] === 1 && decD1[0] === decD2[0] && decD1[1] === decD2[1] && decD1[2] === decD2[2]
      && decRaise[0] === 0 && ldHigher(decRaise[1], decRaise[2], 1, 4) && decRaise[1] <= 10;
    const t6: boolean = t6a && t6b && t6c;
    // t7 提示：open / challenge / raise / 用尽 + 步进器同步
    this.testing = true; this.over = false; this.revealed = false; this.turn = 0; this.pCount = 5; this.aCount = 5;
    this.hintsMax = 2; this.hintsLeft = 2; this.msg = ''; this.curQ = 0; this.curF = 0; this.pDice = [3, 3, 3, 1, 6]; this.aDice = [2, 4, 5, 6, 1]; this.stepQ = 1; this.stepF = 1;
    this.hint();
    const t7a: boolean = this.hintsLeft === 1 && this.stepQ === 3 && this.stepF === 3 && this.msg.length > 5;
    this.curQ = 4; this.curF = 2; this.lastBidder = 1; this.turn = 0; this.revealed = false; this.pDice = [1, 3, 4, 5, 6]; this.aDice = [2, 2, 3, 4, 5]; this.hintsLeft = 1; this.msg = '';
    this.hint();
    const hl1: number = this.hintsLeft; const msgCh: string = this.msg;
    this.hint(); const hl2: number = this.hintsLeft; const msgEx: string = this.msg;
    const t7b: boolean = hl1 === 0 && hl2 === 0 && msgCh.length > 5 && msgEx.length > 0 && msgCh !== msgEx;
    this.curQ = 1; this.curF = 3; this.lastBidder = 1; this.turn = 0; this.revealed = false; this.pDice = [3, 3, 3, 4, 5]; this.hintsLeft = 2; this.msg = ''; this.stepQ = 2; this.stepF = 4;
    this.hint();
    const t7c: boolean = this.hintsLeft === 1 && ldHigher(this.stepQ, this.stepF, 1, 3) && this.stepQ <= 10 && this.msg.length > 5;
    const t7: boolean = t7a && t7b && t7c;
    // t8 确定性整局模拟：终止/轮数上界/无和棋/计分
    const s1: string = this.simMatch(1, 20261218); const s1b: string = this.simMatch(1, 20261218); const s2: string = this.simMatch(2, 20261218); const s3: string = this.simMatch(0, 777);
    const p1: string[] = s1.split('|'); const p2: string[] = s2.split('|'); const p3: string[] = s3.split('|');
    const t8: boolean = s1 === s1b && p1.length === 4 && p2.length === 4 && p3.length === 4
      && (p1[0] === 'P' ? (Number(p1[3]) === 0 && Number(p1[2]) > 0) : (p1[0] === 'A' && Number(p1[2]) === 0 && Number(p1[3]) > 0))
      && (p2[0] === 'P' ? (Number(p2[3]) === 0 && Number(p2[2]) > 0) : (p2[0] === 'A' && Number(p2[2]) === 0 && Number(p2[3]) > 0))
      && (p3[0] === 'P' ? (Number(p3[3]) === 0 && Number(p3[2]) > 0) : (p3[0] === 'A' && Number(p3[2]) === 0 && Number(p3[3]) > 0))
      && Number(p1[1]) >= 1 && Number(p1[1]) <= 9 && Number(p2[1]) >= 1 && Number(p2[1]) <= 9 && Number(p3[1]) >= 1 && Number(p3[1]) <= 9;
    const ok: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8;
    const ms: number = Date.now() - t0;
    this.testing = false;
    this.testSeed = 0;
    this.reset();
    console.log('LIARTEST ' + (ok ? 'PASS' : 'FAIL') + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4) + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8) + ' ms=' + String(ms) + ' sim=' + s1 + '/' + s2 + '/' + s3);
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      // RC752：语言文化背景推广批次2——背景层改接 LangCultureBg.art(...)，按当前 App 语言切换 18 语专属淡色文化背景（文化图已预淡化，故透明度改深 0.16 / 浅 0.62）；纯展示，不改玩法/判定/计分。
      // RC745：奥森反馈「底部小插画构图太丑」——原底部小插画改为铺满游戏区的淡色背景（低透明度纯装饰，不拦截触摸；展开规则时隐藏，不参与玩法/判定/计分）。
      // RC728：豆包CLI原生原创水粉插画《星杯骰子小浣熊》。只在已读紧凑态置于操作区下方作无字纯装饰；不参与规则/判定/点击，展开长规则时隐藏。
      if (!this.showHelp) {
        Image(LangCultureBg.art($r('app.media.liars_dice_raccoon_star_cups_art')))
          .width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
      }
      Scroll() {
      Column({ space: 6 }) {
      Row({ space: Space.sm }) {
        Text(TG('吹牛骰')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).maxLines(1)
        Text(TG('藏起骰子、叫牌诈唬，敢开牌吗？')).fontSize(FontSize.sm).fontColor(Palette.violet).textAlign(TextAlign.End).layoutWeight(1).maxLines(3)
      }
      .width('100%')

      Row({ space: Space.xs }) {
        Text(TG2('你 · {0} 颗', this.pCount)).fontSize(FontSize.xxs).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
          .textAlign(TextAlign.Center).layoutWeight(1).padding({ top: 4, bottom: 4 }).backgroundColor(this.theme.surfaceAlt).borderRadius(12)
        Text(TG2('电脑 · {0} 颗', this.aCount)).fontSize(FontSize.xxs).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
          .textAlign(TextAlign.Center).layoutWeight(1).padding({ top: 4, bottom: 4 }).backgroundColor(this.theme.surfaceAlt).borderRadius(12)
      }
      .width('100%')

      Row({ space: Space.sm }) {
        Text(this.over ? TG('本局结束') : (this.revealed ? TG('开牌揭晓') : (this.turn === 0 ? TG('你的回合') : TG('电脑思考中…'))))
          .fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).layoutWeight(1)
        Button(TG('怎么玩') + (this.showHelp ? ' ▴' : ' ▾')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF').backgroundColor(Palette.violet).height(32).padding({ left: 10, right: 10 })
          .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .onClick(() => { Haptics.tick(); this.showHelp = !this.showHelp; })
      }
      .width('100%')

      Row({ space: Space.sm }) {
        Column({ space: 3 }) {
          Text(TG('你的骰子')).fontSize(FontSize.xxs).fontColor(this.theme.inkSoft)
          Row({ space: 2 }) {
            ForEach(this.pDice, (v: number, i: number) => {
              Text(this.faceGlyph(v)).fontSize(32).fontColor(this.theme.ink).fontWeight(FontWeight.Bold)
            }, (v: number, i: number) => 'p' + String(i) + ':' + String(v))
          }
          .height(40)
        }
        .layoutWeight(1).alignItems(HorizontalAlign.Center)

        Column({ space: 3 }) {
          Text(TG('电脑骰子')).fontSize(FontSize.xxs).fontColor(this.theme.inkSoft)
          if (this.revealed) {
            Row({ space: 2 }) {
              ForEach(this.aDice, (v: number, i: number) => {
                Text(this.faceGlyph(v)).fontSize(32).fontColor(this.theme.ink).fontWeight(FontWeight.Bold)
              }, (v: number, i: number) => 'a' + String(i) + ':' + String(v))
            }
            .height(40)
          } else {
            Text('🎲 × ' + String(this.aCount)).fontSize(FontSize.md).fontColor(this.theme.inkSoft).height(40)
          }
        }
        .layoutWeight(1).alignItems(HorizontalAlign.Center)
      }
      .width('100%').padding({ top: 8, bottom: 8 }).backgroundColor(this.theme.surfaceAlt).borderRadius(14)

      Column({ space: 1 }) {
        Text(TG('当前叫牌')).fontSize(FontSize.xxs).fontColor(this.theme.inkSoft)
        Text(this.curQ <= 0 ? TG('还没人叫牌，先叫一口吧。') : TG2('{0} 个 {1}', this.curQ, this.faceGlyph(this.curF)))
          .fontSize(22).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).maxLines(2).textAlign(TextAlign.Center)
      }
      .width('100%').padding({ top: 6, bottom: 6 }).backgroundColor(this.theme.surfaceAlt).borderRadius(14).alignItems(HorizontalAlign.Center)

      Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).maxLines(4).textAlign(TextAlign.Center).width('100%')

      Row({ space: Space.sm }) {
        Row({ space: 4 }) {
          Text(TG('数量')).fontSize(FontSize.xs).fontColor(this.theme.inkSoft)
          Button('−').fontSize(FontSize.md).fontColor(this.theme.ink).backgroundColor(this.theme.surfaceAlt).width(36).height(32).padding(0)
            .enabled(this.canStep()).onClick(() => { this.changeQ(-1); })
          Text(String(this.stepQ)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).width(28).textAlign(TextAlign.Center)
          Button('＋').fontSize(FontSize.md).fontColor(this.theme.ink).backgroundColor(this.theme.surfaceAlt).width(36).height(32).padding(0)
            .enabled(this.canStep()).onClick(() => { this.changeQ(1); })
        }
        .layoutWeight(1).justifyContent(FlexAlign.Center)
        Row({ space: 4 }) {
          Text(TG('点数')).fontSize(FontSize.xs).fontColor(this.theme.inkSoft)
          Button('−').fontSize(FontSize.md).fontColor(this.theme.ink).backgroundColor(this.theme.surfaceAlt).width(36).height(32).padding(0)
            .enabled(this.canStep()).onClick(() => { this.changeF(-1); })
          Text(this.faceGlyph(this.stepF)).fontSize(26).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).width(28).textAlign(TextAlign.Center)
          Button('＋').fontSize(FontSize.md).fontColor(this.theme.ink).backgroundColor(this.theme.surfaceAlt).width(36).height(32).padding(0)
            .enabled(this.canStep()).onClick(() => { this.changeF(1); })
        }
        .layoutWeight(1).justifyContent(FlexAlign.Center)
      }
      .width('100%')

      // RC724：四按钮同排时意大利语 Suggerimento 被视觉省略；通用改成两行各两枚等宽，主操作/次操作分层，所有语言标签保持完整。
      Row({ space: Space.xs }) {
        Button(this.revealed && !this.over ? TG('继续') : TG('叫牌')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
          .backgroundColor(this.theme.surfaceAlt).height(38).padding({ left: 2, right: 2 }).layoutWeight(1)
          .enabled((this.revealed && !this.over) || this.canBid()).onClick(() => { this.onPrimary(); })
        Button(TG('开牌')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
          .backgroundColor(this.theme.surfaceAlt).height(38).padding({ left: 2, right: 2 }).layoutWeight(1)
          .enabled(this.canChallenge()).onClick(() => { this.onChallenge(); })
      }
      .width('100%')
      Row({ space: Space.xs }) {
        Button(TG('提示')).fontSize(FontSize.xs).fontColor(this.theme.ink).backgroundColor(this.theme.surfaceAlt).height(38).padding({ left: 2, right: 2 }).layoutWeight(1)
          .enabled(!this.over && !this.revealed && this.turn === 0).onClick(() => { this.hint(); })
        Button(TG('重开')).fontSize(FontSize.xs).fontColor(this.theme.ink).backgroundColor(this.theme.surfaceAlt).height(38).padding({ left: 2, right: 2 }).layoutWeight(1)
          .onClick(() => { Haptics.tap(); this.reset(); })
      }
      .width('100%')

      if (this.showHelp) {
        Text(TG('规则：各 5 颗骰子，1 不万能；叫牌须更大（数量更多，或同数量点数更大）；开牌数全场：达标挑战者输 1 颗，否则叫牌者输 1 颗；首轮你先叫，之后输家先叫；输光者败。'))
          .fontSize(FontSize.xxs).fontColor(this.theme.inkSoft).textAlign(TextAlign.Center).maxLines(8)
      }


          }
      .width('100%')
      .constraintSize({ maxWidth: 420 })
      .padding({ left: Space.md, right: Space.md, top: 4, bottom: Space.lg })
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
