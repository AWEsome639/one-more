/**
 * #444 克里比奇 Cribbage（经典 2 人算分牌戏，原创原生实现）
 *
 * 规则（依据 Wikipedia / Pagat 六张牌克里比奇规则，本应用明确边界）：
 *   · 52 张牌（♣♦♥♠，A=1，J/Q/K=10 点）。每手各发 6 张，各弃 2 张暗牌进「庄家的 crib」；从牌堆翻 1 张起始牌。
 *     若起始牌是 J，庄家立即得 2 分（heels）。首手电脑坐庄（你是非庄家，先出牌、先计分），之后每手轮换庄家。
 *   · 出牌（pegging）：非庄家先出，轮流打出一张牌把「累计」保持在 31 以内：凑 15 得 2 分；正好 31 得 2 分；
 *     对子 2 分（三张 6 分、四张 12 分）；顺子按张数（双顺/三顺按重数翻倍，如 3-3-4-5 得 6 分）。
 *     无牌可出时喊「Go」，对方继续出牌；双方都出不了时最后出牌者得 1 分并清零续打。双方出完后进入计分。
 *   · 计分（show）：依次为非庄家手牌 → 庄家手牌 → 庄家 crib（每手 4 张 + 起始牌）：
 *     凑 15 每组 +2、对子 +2、顺子 长度 × 重数、同花（手牌 4 张同花得 4，含起始牌 5；crib 只算 5 张同花）、
 *     手牌中有与起始牌同花色的 J 得 1 分（nobs，crib 不计）。计分途中有人到 121 分立即结束。
 *   · 胜负：先达到或超过 121 分者胜，无平局。
 *   · 难度（GameDiff.of('cribbage')；只影响电脑决策与提示次数，AI 只读自己手牌与公开牌，不作弊）：
 *     简单 = 随机合法弃牌/出牌，提示 3 次；普通 = 期望手牌值 + crib 启发式弃牌、贪心凑点，提示 2 次；
 *     困难 = 同普通弃牌 + 对手一手反制风险评估，提示 1 次。提示 = 同困难策略。
 *   · 得分：胜 100 / 负 20，每提示 −5，最低 20。
 *   · 日志：CRIB_START / CRIB_HAND / CRIB_DISCARD / CRIB_CUT / CRIB_PLAY / CRIB_GO / CRIB_GO_POINT / CRIB_SHOW / CRIB_HINT / CRIB_END / CRIBTEST。
 *   · 自测：CRIBTEST t1..t8。参考原型 out/verify/rc790/cribbage_ref.py 与 cribbage_sim.py（300 局闭合）。
 */
import { FontSize, Space, Palette, Theme } from '../core/Design';
import { Skin } from '../core/Skin';
import { Haptics } from '../core/Haptics';
import { TG, TG2 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';

const CB_TARGET: number = 121;
const CB_DISCARD: string = 'discard';
const CB_PEG: string = 'peg';
const CB_SHOW: string = 'show';
const CB_OVER: string = 'over';

interface CbBd {
  fifteens: number; fifteensPts: number; pairs: number; pairsPts: number;
  runLen: number; runs: number; runsPts: number; flush: number; nobs: number; total: number;
}
interface CbPeg {
  fifteen: number; thirtyone: number; pairs: number; pairsPts: number;
  runLen: number; runMult: number; runPts: number; total: number;
}
interface CbDiscard { keep: number[]; disc: number[]; }
interface CbSim { hands: number; my: number; ai: number; winner: number; ok: boolean; }

/** 花色：0 ♣, 1 ♦, 2 ♥, 3 ♠；牌号 = 花色 × 13 + (点数 − 1)，点数 1..13（A=1, J=11, Q=12, K=13） */
function cbSuit(card: number): number { return Math.floor(card / 13); }
function cbRank(card: number): number { return (card % 13) + 1; }
function cbVal(card: number): number { const r: number = cbRank(card); return r < 10 ? r : 10; }
function cbMake(suit: number, rank: number): number { return suit * 13 + (rank - 1); }
function cbSuitSym(suit: number): string { return suit === 0 ? '♣' : (suit === 1 ? '♦' : (suit === 2 ? '♥' : '♠')); }
function cbRankLabel(r: number): string { return r === 1 ? 'A' : (r === 11 ? 'J' : (r === 12 ? 'Q' : (r === 13 ? 'K' : String(r)))); }
function cbLabel(card: number): string { return cbSuitSym(cbSuit(card)) + cbRankLabel(cbRank(card)); }
function cbWithout(arr: number[], card: number): number[] { const out: number[] = []; for (let i = 0; i < arr.length; i++) { if (arr[i] !== card) { out.push(arr[i]); } } return out; }
function cbContains(arr: number[], card: number): boolean { return arr.indexOf(card) >= 0; }
function cbLegal(hand: number[], count: number): number[] { const out: number[] = []; const room: number = 31 - count; for (let i = 0; i < hand.length; i++) { if (cbVal(hand[i]) <= room) { out.push(hand[i]); } } return out; }
function cbHintsOf(diff: number): number { return diff <= 0 ? 3 : (diff === 1 ? 2 : 1); }
function cbScoreOf(won: boolean, hintsUsed: number): number { const base: number = won ? 100 : 20; const s: number = base - 5 * hintsUsed; return s < 20 ? 20 : s; }

/** 手牌计分（4 张手牌 + 起始牌；isCrib = crib 计分：同花只算 5 张同花，不计 nobs） */
function cbHandBd(hand4: number[], starter: number, isCrib: boolean): CbBd {
  const cards: number[] = hand4.concat([starter]);
  const vals: number[] = [];
  for (let i = 0; i < cards.length; i++) { vals.push(cbVal(cards[i])); }
  let fif: number = 0;
  for (let mask = 1; mask < 32; mask++) {
    let s: number = 0;
    for (let i = 0; i < cards.length; i++) { if ((mask & (1 << i)) !== 0) { s += vals[i]; } }
    if (s === 15) { fif += 1; }
  }
  const freq: number[] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
  for (let i = 0; i < cards.length; i++) { const r: number = cbRank(cards[i]); freq[r] = freq[r] + 1; }
  let pairs: number = 0;
  for (let r = 1; r <= 13; r++) { const n: number = freq[r]; if (n >= 2) { pairs += n * (n - 1) / 2; } }
  let bestLen: number = 0; let bestMult: number = 0;
  for (let a = 1; a <= 12; a++) {
    if (freq[a] === 0) { continue; }
    let L: number = 1;
    while (a + L <= 13 && freq[a + L] > 0) { L += 1; }
    if (L >= 3) {
      let mult: number = 1;
      for (let r = a; r < a + L; r++) { mult *= freq[r]; }
      if (L > bestLen) { bestLen = L; bestMult = mult; } else if (L === bestLen) { bestMult += mult; }
    }
  }
  let flush: number = 0;
  const s0: number = cbSuit(hand4[0]);
  let handAll: boolean = true;
  for (let i = 0; i < hand4.length; i++) { if (cbSuit(hand4[i]) !== s0) { handAll = false; } }
  const starterSame: boolean = cbSuit(starter) === s0;
  if (isCrib) { if (handAll && starterSame) { flush = 5; } } else { if (handAll) { flush = starterSame ? 5 : 4; } }
  let nobs: number = 0;
  if (!isCrib) {
    const ss: number = cbSuit(starter);
    for (let i = 0; i < hand4.length; i++) { if (cbRank(hand4[i]) === 11 && cbSuit(hand4[i]) === ss) { nobs = 1; } }
  }
  const fpts: number = fif * 2; const ppts: number = pairs * 2; const rpts: number = bestLen * bestMult;
  const total: number = fpts + ppts + rpts + flush + nobs;
  return { fifteens: fif, fifteensPts: fpts, pairs: pairs, pairsPts: ppts, runLen: bestLen, runs: bestMult, runsPts: rpts, flush: flush, nobs: nobs, total: total };
}

/** 出牌凑点计分（seq = 本轮清零以来打出的牌，最后一张是刚打的；count = 当前累计） */
function cbPegBd(seq: number[], count: number): CbPeg {
  const n: number = seq.length;
  const last: number = seq[n - 1];
  const fifteen: number = count === 15 ? 1 : 0;
  const thirtyone: number = count === 31 ? 1 : 0;
  let k: number = 1;
  let i: number = n - 2;
  while (i >= 0 && cbRank(seq[i]) === cbRank(last)) { k += 1; i -= 1; }
  let pairsPts: number = 0;
  if (k === 2) { pairsPts = 2; } else if (k === 3) { pairsPts = 6; } else if (k >= 4) { pairsPts = 12; }
  let runLen: number = 0; let runMult: number = 0;
  for (let L = n; L >= 3; L--) {
    const freq: number[] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
    let lo: number = 99; let hi: number = 0; let distinct: number = 0;
    for (let j = n - L; j < n; j++) {
      const r: number = cbRank(seq[j]);
      if (freq[r] === 0) { distinct += 1; if (r < lo) { lo = r; } if (r > hi) { hi = r; } }
      freq[r] = freq[r] + 1;
    }
    if (hi - lo + 1 === distinct) {
      runLen = distinct; runMult = 1;
      for (let r = lo; r <= hi; r++) { runMult *= freq[r]; }
      break;
    }
  }
  if (runLen < 3) { runLen = 0; runMult = 0; }
  const runPts: number = runLen * runMult;
  const total: number = thirtyone * 2 + fifteen * 2 + pairsPts + runPts;
  return { fifteen: fifteen, thirtyone: thirtyone, pairs: k, pairsPts: pairsPts, runLen: runLen, runMult: runMult, runPts: runPts, total: total };
}

class CbRng {
  private s: number = 1;
  constructor(seed: number) {
    let v: number = Math.floor(seed) % 4294967296;
    if (v <= 0) { v = 1; }
    this.s = v;
  }
  next(): number {
    this.s = (this.s * 1664525 + 1013904223) % 4294967296;
    return this.s / 4294967296;
  }
}

function cbShuffle(a: number[], rng: CbRng): void {
  for (let i = a.length - 1; i > 0; i--) {
    const j: number = Math.floor(rng.next() * (i + 1));
    const t: number = a[i]; a[i] = a[j]; a[j] = t;
  }
}
function cbDeckShuffled(rng: CbRng): number[] {
  const a: number[] = [];
  for (let i = 0; i < 52; i++) { a.push(i); }
  cbShuffle(a, rng);
  return a;
}

/** 期望手牌值：保留 4 张 + 起始牌在所有未见牌（52 − 6 = 46 张）上的平均手牌分 × 1000（整数便于确定性比较） */
function cbAvgHandX1000(keep4: number[], excluded6: number[]): number {
  let sum: number = 0; let n: number = 0;
  for (let s = 0; s < 52; s++) {
    if (cbContains(excluded6, s)) { continue; }
    sum += cbHandBd(keep4, s, false).total; n += 1;
  }
  if (n === 0) { return 0; }
  return Math.round(sum * 1000 / n);
}
/** crib 两张弃牌的启发式价值（平均约 4 分） */
function cbCribHeur(d1: number, d2: number): number {
  const r1: number = cbRank(d1); const r2: number = cbRank(d2);
  let v: number = 4.0;
  if (r1 === 5) { v += 1.4; }
  if (r2 === 5) { v += 1.4; }
  if (r1 === r2) { v += 1.8; }
  if (Math.abs(r1 - r2) <= 2) { v += 0.45; }
  if (cbSuit(d1) === cbSuit(d2)) { v += 0.2; }
  if (cbVal(d1) >= 10 && cbVal(d2) >= 10) { v += 0.2; }
  return v;
}
/** 弃牌选择：简单随机；普通/困难 = 期望手牌值 ± crib 启发式（AI 坐庄才加 crib） */
function cbChooseDiscard(hand6: number[], diff: number, dealerAi: boolean, rng: CbRng): CbDiscard {
  if (diff <= 0) {
    const i: number = Math.floor(rng.next() * hand6.length);
    let j: number = Math.floor(rng.next() * (hand6.length - 1));
    if (j >= i) { j += 1; }
    const disc: number[] = [hand6[i], hand6[j]];
    const keep: number[] = [];
    for (let k = 0; k < hand6.length; k++) { if (k !== i && k !== j) { keep.push(hand6[k]); } }
    return { keep: keep, disc: disc };
  }
  let bestKeep: number[] = [];
  let bestDisc: number[] = [];
  let bestScore: number = -1000000000;
  for (let i = 0; i < 6; i++) {
    for (let j = i + 1; j < 6; j++) {
      const keep: number[] = [];
      for (let k = 0; k < 6; k++) { if (k !== i && k !== j) { keep.push(hand6[k]); } }
      const hs: number = cbAvgHandX1000(keep, hand6);
      const ch: number = cbCribHeur(hand6[i], hand6[j]) * 1000;
      const sc: number = hs + (dealerAi ? ch : -ch);
      if (sc > bestScore + 1e-9) { bestScore = sc; bestKeep = keep; bestDisc = [hand6[i], hand6[j]]; }
    }
  }
  return { keep: bestKeep, disc: bestDisc };
}
/** 出牌选择：简单随机；普通/困难 = 即时得分 + 留点惩罚 +（困难）对手一手反制风险 */
function cbPegChoose(hand: number[], seq: number[], count: number, diff: number, rng: CbRng): number {
  const lg: number[] = cbLegal(hand, count);
  if (lg.length === 0) { return -1; }
  if (diff <= 0) { return lg[Math.floor(rng.next() * lg.length)]; }
  let best: number = lg[0]; let bestSc: number = -1000000000;
  for (let idx = 0; idx < lg.length; idx++) {
    const c: number = lg[idx];
    const newc: number = count + cbVal(c);
    const seqC: number[] = seq.concat([c]);
    const p: CbPeg = cbPegBd(seqC, newc);
    let sc: number = p.total * 10.0;
    if (newc === 31) { sc += 1.5; }
    if (diff >= 2 && newc < 31) {
      let worst: number = 0;
      for (let r = 1; r <= 10; r++) {
        if (r <= 31 - newc) {
          const fc: number = cbMake(0, r);
          const pp: CbPeg = cbPegBd(seqC.concat([fc]), newc + r);
          if (pp.total > worst) { worst = pp.total; }
        }
      }
      sc -= worst * 1.2;
    } else if (newc < 31) {
      if (newc === 5 || newc === 15 || newc === 20 || newc === 26) { sc -= 0.4; }
    }
    if (sc > bestSc + 1e-9) { bestSc = sc; best = c; }
  }
  return best;
}

/** 完整对局纯模拟（自测用；与真实引擎同一套纯函数：弃牌/出牌/凑点/show/121 分） */
function cbSimMatch(seed: number, diffAi: number, diffMe: number): CbSim {
  const rng: CbRng = new CbRng(seed);
  let my: number = 0; let ai: number = 0; let dealer: number = 1; let hands: number = 0; let ok: boolean = true;
  while (my < CB_TARGET && ai < CB_TARGET && hands < 40) {
    hands += 1;
    const deck: number[] = cbDeckShuffled(rng);
    const my6: number[] = deck.slice(0, 6);
    const ai6: number[] = deck.slice(6, 12);
    const stock: number[] = deck.slice(12, 52);
    const md: CbDiscard = cbChooseDiscard(my6, diffMe, dealer === 0, rng);
    const ad: CbDiscard = cbChooseDiscard(ai6, diffAi, dealer === 1, rng);
    const crib: number[] = md.disc.concat(ad.disc);
    cbShuffle(stock, rng);
    const starter: number = stock[stock.length - 1];
    if (cbRank(starter) === 11) { if (dealer === 0) { my += 2; } else { ai += 2; } }
    if (my >= CB_TARGET || ai >= CB_TARGET) { break; }
    let myh: number[] = md.keep.slice();
    let aih: number[] = ad.keep.slice();
    let count: number = 0; let seq: number[] = []; let last: number = -1; let turn: number = 1 - dealer; let guard: number = 0;
    while (myh.length > 0 || aih.length > 0) {
      guard += 1;
      if (guard > 200) { ok = false; break; }
      const hand: number[] = turn === 0 ? myh : aih;
      const lg: number[] = cbLegal(hand, count);
      if (lg.length > 0) {
        const c: number = cbPegChoose(hand, seq, count, turn === 0 ? diffMe : diffAi, rng);
        if (lg.indexOf(c) < 0) { ok = false; break; }
        if (turn === 0) { myh = cbWithout(myh, c); } else { aih = cbWithout(aih, c); }
        seq = seq.concat([c]);
        count += cbVal(c);
        last = turn;
        const p: CbPeg = cbPegBd(seq, count);
        if (count > 31) { ok = false; }
        if (turn === 0) { my += p.total; } else { ai += p.total; }
        if (count === 31) { if (p.thirtyone !== 1) { ok = false; } count = 0; seq = []; last = -1; }
        turn = 1 - turn;
        if (my >= CB_TARGET || ai >= CB_TARGET) { break; }
      } else {
        const opp: number = 1 - turn;
        const oph: number[] = opp === 0 ? myh : aih;
        if (cbLegal(oph, count).length > 0) { turn = opp; continue; }
        if (seq.length > 0) { if (last === 0) { my += 1; } else if (last === 1) { ai += 1; } else { ok = false; } }
        const nt: number = last >= 0 ? 1 - last : 1 - turn;
        count = 0; seq = []; last = -1;
        if (my >= CB_TARGET || ai >= CB_TARGET) { break; }
        if (myh.length === 0 && aih.length === 0) { break; }
        turn = nt;
      }
    }
    for (let step = 0; step < 3; step++) {
      if (my >= CB_TARGET || ai >= CB_TARGET) { break; }
      let who: number = 0; let pts: number = 0;
      if (step === 0) { who = 1 - dealer; pts = cbHandBd(who === 0 ? md.keep : ad.keep, starter, false).total; }
      else if (step === 1) { who = dealer; pts = cbHandBd(who === 0 ? md.keep : ad.keep, starter, false).total; }
      else { who = dealer; pts = cbHandBd(crib, starter, true).total; }
      if (who === 0) { my += pts; } else { ai += pts; }
    }
    dealer = 1 - dealer;
    if (!ok) { break; }
  }
  if (hands >= 40) { ok = false; }
  const myWon: boolean = my >= CB_TARGET;
  const aiWon: boolean = ai >= CB_TARGET;
  if (myWon === aiWon) { ok = false; }
  const winner: number = myWon ? 0 : 1;
  return { hands: hands, my: my, ai: ai, winner: winner, ok: ok };
}

@Component
export struct GCribbage {
  @StorageProp('lang') langCode: string = 'zh';
  @StorageProp('skin') private skinRev: string = 'classic';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private myHand: number[] = [];
  @State private aiHand: number[] = [];
  @State private sel: number[] = [];
  @State private starter: number = -1;
  @State private phase: string = CB_DISCARD;
  @State private myScore: number = 0;
  @State private aiScore: number = 0;
  @State private count: number = 0;
  @State private seq: number[] = [];
  @State private turn: number = 0;
  @State private dealer: number = 1;
  @State private handsPlayed: number = 0;
  @State private msg: string = '';
  @State private hintsMax: number = 2;
  @State private hintsLeft: number = 2;
  @State private over: boolean = false;
  @State private showStep: number = 0;
  @State private showWho: number = 0;
  @State private showCards: number[] = [];
  @State private showCrib: boolean = false;
  @State private bd15: number = 0;
  @State private bdPair: number = 0;
  @State private bdRun: number = 0;
  @State private bdFlush: number = 0;
  @State private bdNobs: number = 0;
  @State private bdTotal: number = 0;
  @State private tickN: number = 0;
  @State private showHelp: boolean = false;

  private myKept: number[] = [];
  private aiKept: number[] = [];
  private crib: number[] = [];
  private stock: number[] = [];
  private lastPlayer: number = -1;
  private diff: number = 1;
  private seed: number = 1;
  private rng: CbRng = new CbRng(1);
  private startedAt: number = 0;
  private testing: boolean = false;
  private aiTimer: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();
    this.reset();
    setTimeout(() => { this.runSelfTest(); }, 80);
  }

  aboutToDisappear(): void { this.aiTimer += 1; }

  onRestart(): void { this.aiTimer += 1; this.reset(); }

  // ───────── 皮肤取色 ─────────
  private skSurface(): string { return Skin.surfaceBg(this.theme.surface); }
  private cardsDark(): boolean { return Skin.isDarkBg(this.skSurface()); }
  private skInk(): string { return Skin.inkColor(this.theme.ink); }
  private skSoft(): string { return Skin.inkSoftColor(this.theme.inkSoft); }
  private accentInk(): string { return this.cardsDark() ? '#FDBA74' : '#C2410C'; }
  private cardInk(card: number): string { const s: number = cbSuit(card); return (s === 1 || s === 2) ? '#C62838' : '#1F2328'; }

  // ───────── 流程 ─────────

  private reset(): void {
    this.aiTimer += 1;
    this.diff = GameDiff.of('cribbage');
    this.hintsMax = cbHintsOf(this.diff);
    this.hintsLeft = this.hintsMax;
    const seed: number = Math.floor(Math.random() * 4294967295) + 1;
    this.seed = seed;
    this.rng = new CbRng(seed);
    this.myScore = 0;
    this.aiScore = 0;
    this.handsPlayed = 0;
    this.dealer = 1;
    this.over = false;
    this.startedAt = Date.now();
    console.info('CRIB_START diff=' + String(this.diff) + ' hints=' + String(this.hintsMax) + ' seed=' + String(seed) + ' dealer=' + String(this.dealer));
    this.startHand();
  }

  private startHand(): void {
    const deck: number[] = cbDeckShuffled(this.rng);
    this.myHand = deck.slice(0, 6);
    this.aiHand = deck.slice(6, 12);
    this.stock = deck.slice(12, 52);
    this.myKept = [];
    this.aiKept = [];
    this.crib = [];
    this.sel = [];
    this.starter = -1;
    this.count = 0;
    this.seq = [];
    this.lastPlayer = -1;
    this.turn = 1 - this.dealer;
    this.phase = CB_DISCARD;
    this.showStep = 0;
    this.showCards = [];
    this.bd15 = 0; this.bdPair = 0; this.bdRun = 0; this.bdFlush = 0; this.bdNobs = 0; this.bdTotal = 0;
    this.msg = TG('选 2 张牌丢进 crib');
    this.tickN++;
    console.info('CRIB_HAND n=' + String(this.handsPlayed + 1) + ' dealer=' + String(this.dealer) + ' cards=' + this.myHand.join(',') + ' score=' + String(this.myScore) + '-' + String(this.aiScore));
  }

  private toggleSel(card: number): void {
    if (this.over || this.phase !== CB_DISCARD) { return; }
    Haptics.tap();
    const idx: number = this.sel.indexOf(card);
    if (idx >= 0) {
      const out: number[] = [];
      for (let i = 0; i < this.sel.length; i++) { if (this.sel[i] !== card) { out.push(this.sel[i]); } }
      this.sel = out;
    } else if (this.sel.length >= 2) {
      this.sel = [this.sel[1], card];
    } else {
      this.sel = this.sel.concat([card]);
    }
    if (this.sel.length === 0) {
      this.msg = TG('选 2 张牌丢进 crib');
    } else {
      this.msg = TG2('已选 {0} 张，点「弃牌」', this.sel.length);
    }
    this.tickN++;
  }

  private onDiscard(): void {
    if (this.over || this.phase !== CB_DISCARD || this.sel.length !== 2) { return; }
    Haptics.tap();
    const disc: number[] = this.sel.slice();
    const keep: number[] = [];
    for (let i = 0; i < this.myHand.length; i++) {
      const c: number = this.myHand[i];
      if (!cbContains(disc, c)) { keep.push(c); }
    }
    this.myKept = keep;
    this.myHand = keep.slice();
    this.crib = disc.slice();
    this.sel = [];
    this.aiTimer += 1;
    const tk: number = this.aiTimer;
    console.info('CRIB_DISCARD who=0 cards=' + disc.join(',') + ' keep=' + keep.join(','));
    this.msg = TG('电脑正在弃牌…');
    this.tickN++;
    setTimeout(() => {
      if (tk === this.aiTimer && this.phase === CB_DISCARD && !this.over) { this.aiDiscardCut(); }
    }, 520);
  }

  private aiDiscardCut(): void {
    if (this.over || this.phase !== CB_DISCARD) { return; }
    const d: CbDiscard = cbChooseDiscard(this.aiHand, this.diff, this.dealer === 1, this.rng);
    this.aiKept = d.keep.slice();
    this.aiHand = d.keep.slice();
    this.crib = this.crib.concat(d.disc);
    console.info('CRIB_DISCARD who=1 cards=' + d.disc.join(',') + ' keep=' + d.keep.join(','));
    const st: number = this.stock[this.stock.length - 1];
    this.stock = this.stock.slice(0, this.stock.length - 1);
    this.starter = st;
    const heels: boolean = cbRank(st) === 11;
    console.info('CRIB_CUT card=' + String(st) + ' rank=' + String(cbRank(st)) + ' suit=' + String(cbSuit(st)) + ' heels=' + (heels ? '1' : '0') + ' dealer=' + String(this.dealer));
    this.msg = TG('起始牌') + ' ' + cbLabel(st);
    if (heels) {
      this.addPts(this.dealer, 2);
      this.msg = this.msg + ' — ' + TG('起始牌是 J——庄家得 2 分（heels）！');
      console.info('CRIB_HEELS dealer=' + String(this.dealer) + ' pt=2 my=' + String(this.myScore) + ' ai=' + String(this.aiScore));
    }
    this.phase = CB_PEG;
    this.myHand = this.myKept.slice();
    this.aiHand = this.aiKept.slice();
    this.count = 0;
    this.seq = [];
    this.lastPlayer = -1;
    this.turn = 1 - this.dealer;
    this.tickN++;
    if (this.winCheck()) { return; }
    this.pump();
  }

  private addPts(who: number, pts: number): void {
    if (pts <= 0) { return; }
    if (who === 0) { this.myScore = this.myScore + pts; } else { this.aiScore = this.aiScore + pts; }
  }

  private hasLegal(who: number): boolean {
    const hand: number[] = who === 0 ? this.myHand : this.aiHand;
    return cbLegal(hand, this.count).length > 0;
  }

  private scheduleAi(): void {
    if (this.over || this.phase !== CB_PEG || this.turn !== 1) { return; }
    this.aiTimer += 1;
    const tk: number = this.aiTimer;
    setTimeout(() => {
      if (tk === this.aiTimer && !this.over && this.phase === CB_PEG && this.turn === 1) { this.aiAct(); }
    }, 650);
  }

  private aiAct(): void {
    if (this.over || this.phase !== CB_PEG || this.turn !== 1) { return; }
    const legal: number[] = cbLegal(this.aiHand, this.count);
    if (legal.length === 0) { return; }
    const card: number = cbPegChoose(this.aiHand, this.seq, this.count, this.diff, this.rng);
    if (card < 0) { return; }
    this.applyPlay(1, card);
  }

  private pegDesc(p: CbPeg): string {
    const parts: string[] = [];
    if (p.fifteen === 1) { parts.push(TG('凑十五') + ' +2'); }
    if (p.pairsPts > 0) { parts.push(TG('对子') + ' +' + String(p.pairsPts)); }
    if (p.runPts > 0) { parts.push(TG('顺子') + ' +' + String(p.runPts)); }
    let out: string = '';
    for (let i = 0; i < parts.length; i++) { if (i > 0) { out = out + ' · '; } out = out + parts[i]; }
    return out;
  }

  private applyPlay(actor: number, card: number): void {
    if (actor === 0) {
      Haptics.tap();
      this.myHand = cbWithout(this.myHand, card);
    } else {
      this.aiHand = cbWithout(this.aiHand, card);
    }
    this.seq = this.seq.concat([card]);
    this.count = this.count + cbVal(card);
    const p: CbPeg = cbPegBd(this.seq, this.count);
    this.addPts(actor, p.total);
    this.lastPlayer = actor;
    console.info('CRIB_PLAY who=' + String(actor) + ' card=' + String(card) + ' rank=' + String(cbRank(card)) + ' suit=' + String(cbSuit(card)) + ' count=' + String(this.count) + ' pts=' + String(p.total) + ' fif=' + String(p.fifteen) + ' pair=' + String(p.pairsPts) + ' run=' + String(p.runPts) + ' my=' + String(this.myScore) + ' ai=' + String(this.aiScore));
    const head: string = actor === 0 ? TG2('你出 {0}', cbLabel(card)) : TG2('电脑出 {0}', cbLabel(card));
    this.msg = p.total > 0 ? head + ' · ' + this.pegDesc(p) : head;
    this.tickN++;
    if (this.winCheck()) { return; }
    if (this.count === 31) {
      this.msg = this.msg + ' · ' + TG('正好 31，得 2 分！');
      this.count = 0;
      this.seq = [];
      this.lastPlayer = -1;
      this.turn = 1 - actor;
      this.tickN++;
      this.pump();
      return;
    }
    this.turn = 1 - actor;
    this.pump();
  }

  private pump(): void {
    if (this.over || this.phase !== CB_PEG) { return; }
    if (this.myHand.length === 0 && this.aiHand.length === 0) { this.endPegging(); return; }
    const actor: number = this.turn;
    if (this.hasLegal(actor)) {
      if (actor === 0) { this.tickN++; return; }
      this.scheduleAi();
      return;
    }
    const opp: number = 1 - actor;
    if (this.hasLegal(opp)) {
      console.info('CRIB_GO who=' + String(actor) + ' count=' + String(this.count));
      this.msg = actor === 0 ? TG('你没有能出的牌，喊「Go」——对方继续出牌。') : TG('对方喊「Go」，你继续出牌。');
      this.turn = opp;
      this.tickN++;
      this.pump();
      return;
    }
    if (this.seq.length > 0) {
      const last: number = this.lastPlayer >= 0 ? this.lastPlayer : actor;
      this.addPts(last, 1);
      console.info('CRIB_GO_POINT who=' + String(last) + ' my=' + String(this.myScore) + ' ai=' + String(this.aiScore));
      this.msg = TG('Go！最后出牌的一方得 1 分。');
      this.tickN++;
      if (this.winCheck()) { return; }
      const leader: number = 1 - last;
      this.count = 0;
      this.seq = [];
      this.lastPlayer = -1;
      if (this.myHand.length === 0 && this.aiHand.length === 0) { this.endPegging(); return; }
      this.turn = leader;
      this.pump();
      return;
    }
    this.count = 0;
    this.seq = [];
    this.lastPlayer = -1;
    this.turn = opp;
    this.pump();
  }

  private endPegging(): void {
    console.info('CRIB_PEG_END my=' + String(this.myScore) + ' ai=' + String(this.aiScore));
    this.phase = CB_SHOW;
    this.showStep = 0;
    this.msg = TG('本轮结束，开始计分。');
    this.loadShow();
  }

  private loadShow(): void {
    if (this.showStep >= 3) { return; }
    let who: number = 0;
    let hand4: number[] = [];
    let isCrib: boolean = false;
    if (this.showStep === 0) {
      who = 1 - this.dealer;
      hand4 = who === 0 ? this.myKept : this.aiKept;
    } else if (this.showStep === 1) {
      who = this.dealer;
      hand4 = who === 0 ? this.myKept : this.aiKept;
    } else {
      who = this.dealer;
      hand4 = this.crib;
      isCrib = true;
    }
    const bd: CbBd = cbHandBd(hand4, this.starter, isCrib);
    this.showWho = who;
    this.showCrib = isCrib;
    this.showCards = hand4.slice();
    this.bd15 = bd.fifteensPts;
    this.bdPair = bd.pairsPts;
    this.bdRun = bd.runsPts;
    this.bdFlush = bd.flush;
    this.bdNobs = bd.nobs;
    this.bdTotal = bd.total;
    this.tickN++;
  }

  private scoreShowStep(): void {
    if (this.over || this.phase !== CB_SHOW) { return; }
    if (this.showStep >= 3) { this.nextHand(); return; }
    Haptics.tap();
    let who: number = 0;
    let hand4: number[] = [];
    let isCrib: boolean = false;
    if (this.showStep === 0) { who = 1 - this.dealer; hand4 = who === 0 ? this.myKept : this.aiKept; }
    else if (this.showStep === 1) { who = this.dealer; hand4 = who === 0 ? this.myKept : this.aiKept; }
    else { who = this.dealer; hand4 = this.crib; isCrib = true; }
    const bd: CbBd = cbHandBd(hand4, this.starter, isCrib);
    this.addPts(who, bd.total);
    console.info('CRIB_SHOW step=' + String(this.showStep) + ' who=' + String(who) + ' crib=' + (isCrib ? '1' : '0') + ' pts=' + String(bd.total) + ' fif=' + String(bd.fifteensPts) + ' pair=' + String(bd.pairsPts) + ' run=' + String(bd.runsPts) + ' flush=' + String(bd.flush) + ' nobs=' + String(bd.nobs) + ' my=' + String(this.myScore) + ' ai=' + String(this.aiScore));
    this.tickN++;
    if (this.winCheck()) { return; }
    this.showStep += 1;
    if (this.showStep >= 3) {
      this.msg = TG('本手结束，点「下一局」继续。');
      this.showCards = [];
      this.bdTotal = 0;
      this.tickN++;
    } else {
      this.msg = TG('本轮结束，开始计分。');
      this.loadShow();
    }
  }

  private nextHand(): void {
    if (this.over) { return; }
    this.dealer = 1 - this.dealer;
    this.handsPlayed += 1;
    this.startHand();
  }

  private winCheck(): boolean {
    if (this.myScore >= CB_TARGET) { this.finish(true); return true; }
    if (this.aiScore >= CB_TARGET) { this.finish(false); return true; }
    return false;
  }

  private finish(won: boolean): void {
    if (this.over) { return; }
    this.aiTimer += 1;
    this.over = true;
    this.phase = CB_OVER;
    const hintsUsed: number = this.hintsMax - this.hintsLeft;
    const score: number = cbScoreOf(won, hintsUsed);
    this.msg = won ? TG('你赢了！先到 121 分。🎉') : TG('电脑赢了，再来一局试试？');
    this.tickN++;
    console.info('CRIB_END won=' + (won ? '1' : '0') + ' score=' + String(score) + ' my=' + String(this.myScore) + ' ai=' + String(this.aiScore) + ' hintsUsed=' + String(hintsUsed) + ' hands=' + String(this.handsPlayed + 1) + ' diff=' + String(this.diff));
    if (this.testing) { return; }
    LanRace.noteDone();
    const res: GameResult = { gameId: 'cribbage', solved: won, score: score, durationMs: Date.now() - this.startedAt };
    this.onFinish(res);
  }

  private onCard(card: number): void {
    if (this.over) { return; }
    if (this.phase === CB_DISCARD) { this.toggleSel(card); return; }
    if (this.phase === CB_PEG && this.turn === 0) {
      if (cbLegal(this.myHand, this.count).indexOf(card) < 0) { return; }
      this.applyPlay(0, card);
    }
  }

  private hintTapEnabled(): boolean {
    if (this.over) { return false; }
    if (this.phase === CB_DISCARD) { return true; }
    if (this.phase === CB_PEG && this.turn === 0) { return cbLegal(this.myHand, this.count).length > 0; }
    return false;
  }

  private hint(): void {
    if (this.over) { return; }
    if (this.hintsLeft <= 0) {
      this.msg = TG('提示次数用完了，靠你自己啦！');
      this.tickN++;
      console.info('CRIB_HINT none hintsLeft=0');
      return;
    }
    if (this.phase === CB_DISCARD) {
      Haptics.tap();
      this.hintsLeft -= 1;
      const d: CbDiscard = cbChooseDiscard(this.myHand, 2, this.dealer === 0, this.rng);
      this.msg = TG2('提示：丢 {0} 和 {1}', cbLabel(d.disc[0]), cbLabel(d.disc[1])) + ' ' + TG('想保留更多得分潜力，别把好牌丢进 crib。');
      this.tickN++;
      console.info('CRIB_HINT phase=discard cards=' + d.disc.join(',') + ' hintsLeft=' + String(this.hintsLeft));
      return;
    }
    if (this.phase === CB_PEG && this.turn === 0) {
      const legal: number[] = cbLegal(this.myHand, this.count);
      if (legal.length === 0) { return; }
      Haptics.tap();
      this.hintsLeft -= 1;
      const card: number = cbPegChoose(this.myHand, this.seq, this.count, 2, this.rng);
      this.msg = TG2('提示：出 {0}', cbLabel(card)) + ' ' + TG('先凑 15 或对子，同时小心别让累计点数留给对方 15。');
      this.tickN++;
      console.info('CRIB_HINT phase=peg card=' + String(card) + ' hintsLeft=' + String(this.hintsLeft));
    }
  }

  // ───────── 界面辅助 ─────────

  private range(n: number): number[] { const out: number[] = []; for (let i = 0; i < n; i++) { out.push(i); } return out; }
  private isSel(card: number): boolean { return this.sel.indexOf(card) >= 0; }
  private isPlayable(card: number): boolean {
    if (this.over || this.phase !== CB_PEG || this.turn !== 0) { return false; }
    return cbLegal(this.myHand, this.count).indexOf(card) >= 0;
  }
  private displayHand(): number[] {
    if (this.phase === CB_DISCARD || this.phase === CB_PEG) { return this.myHand; }
    return this.myKept;
  }
  private statusLine(): string {
    if (this.over) { return TG('本手结束，点「下一局」继续。'); }
    if (this.phase === CB_DISCARD) { return TG('选 2 张牌丢进 crib'); }
    if (this.phase === CB_PEG) {
      if (this.turn === 0) { return TG('轮到你出牌'); }
      return TG('电脑正在思考…');
    }
    if (this.phase === CB_SHOW) {
      if (this.showStep >= 3) { return TG('本手结束，点「下一局」继续。'); }
      if (this.showCrib) { return TG('庄家的 crib'); }
      return this.showWho === 0 ? TG('你的手牌') : TG('电脑的手牌');
    }
    return '';
  }
  private bdParts(): string[] {
    const parts: string[] = [];
    if (this.bd15 > 0) { parts.push(TG('凑十五') + ' +' + String(this.bd15)); }
    if (this.bdPair > 0) { parts.push(TG('对子') + ' +' + String(this.bdPair)); }
    if (this.bdRun > 0) { parts.push(TG('顺子') + ' +' + String(this.bdRun)); }
    if (this.bdFlush > 0) { parts.push(TG('同花') + ' +' + String(this.bdFlush)); }
    if (this.bdNobs > 0) { parts.push(TG('J 配起始花色') + ' +' + String(this.bdNobs)); }
    return parts;
  }
  private bdText(): string {
    const parts: string[] = this.bdParts();
    let out: string = '';
    for (let i = 0; i < parts.length; i++) { if (i > 0) { out = out + ' · '; } out = out + parts[i]; }
    if (out.length === 0) { out = '—'; }
    return out;
  }
  private showHandLabel(): string {
    if (this.showCrib) { return TG('庄家的 crib'); }
    return this.showWho === 0 ? TG('你的手牌') : TG('电脑的手牌');
  }

  // ───────── 自测 ─────────

  private runSelfTest(): void {
    this.testing = true;
    const t1: boolean = cbVal(cbMake(0, 1)) === 1 && cbVal(cbMake(0, 10)) === 10 && cbVal(cbMake(0, 11)) === 10 && cbVal(cbMake(0, 13)) === 10
      && cbSuit(cbMake(3, 5)) === 3 && cbRank(cbMake(3, 5)) === 5 && cbLabel(cbMake(0, 1)) === '♣A' && cbLabel(cbMake(3, 11)) === '♠J'
      && cbLabel(cbMake(1, 10)) === '♦10' && cbLabel(cbMake(2, 13)) === '♥K' && cbLabel(cbMake(0, 12)) === '♣Q';
    const b29: CbBd = cbHandBd([cbMake(2, 5), cbMake(1, 5), cbMake(0, 5), cbMake(3, 11)], cbMake(3, 5), false);
    const bdd: CbBd = cbHandBd([cbMake(0, 3), cbMake(1, 3), cbMake(2, 4), cbMake(3, 4)], cbMake(0, 5), false);
    const bq: CbBd = cbHandBd([cbMake(0, 5), cbMake(1, 5), cbMake(2, 5), cbMake(3, 5)], cbMake(0, 6), false);
    const b0: CbBd = cbHandBd([cbMake(0, 1), cbMake(0, 2), cbMake(0, 6), cbMake(1, 10)], cbMake(0, 11), false);
    const v1: CbBd = cbHandBd([cbMake(1, 5), cbMake(3, 1), cbMake(2, 6), cbMake(0, 11)], cbMake(3, 2), false);
    const v2: CbBd = cbHandBd([cbMake(2, 8), cbMake(1, 13), cbMake(3, 3), cbMake(3, 2)], cbMake(0, 13), false);
    const v3: CbBd = cbHandBd([cbMake(2, 2), cbMake(2, 7), cbMake(0, 9), cbMake(0, 5)], cbMake(2, 6), false);
    const t2: boolean = b29.total === 29 && b29.fifteensPts === 16 && b29.pairsPts === 12 && b29.nobs === 1
      && bdd.total === 20 && bdd.runLen === 3 && bdd.runs === 4 && bdd.runsPts === 12 && bdd.pairsPts === 4
      && bq.total === 20 && bq.fifteensPts === 8 && bq.pairsPts === 12 && b0.total === 0
      && v1.total === 2 && v2.total === 6 && v2.fifteensPts === 4 && v2.pairsPts === 2
      && v3.total === 7 && v3.fifteensPts === 4 && v3.runsPts === 3;
    const fh: number[] = [cbMake(0, 2), cbMake(0, 4), cbMake(0, 7), cbMake(0, 9)];
    const bf4: CbBd = cbHandBd(fh, cbMake(1, 12), false);
    const bf5: CbBd = cbHandBd(fh, cbMake(0, 12), false);
    const bcf4: CbBd = cbHandBd(fh, cbMake(1, 12), true);
    const bcf5: CbBd = cbHandBd(fh, cbMake(0, 12), true);
    const bj: CbBd = cbHandBd([cbMake(3, 11), cbMake(0, 2), cbMake(0, 4), cbMake(0, 6)], cbMake(3, 5), false);
    const bjd: CbBd = cbHandBd([cbMake(1, 11), cbMake(0, 2), cbMake(0, 4), cbMake(0, 6)], cbMake(3, 5), false);
    const t3: boolean = bf4.flush === 4 && bf5.flush === 5 && bcf4.flush === 0 && bcf5.flush === 5 && bj.nobs === 1 && bjd.nobs === 0;
    const p15: CbPeg = cbPegBd([cbMake(0, 5), cbMake(1, 10)], 15);
    const p31: CbPeg = cbPegBd([cbMake(0, 10), cbMake(1, 1), cbMake(2, 10), cbMake(3, 10)], 31);
    const pdr: CbPeg = cbPegBd([cbMake(0, 3), cbMake(1, 3), cbMake(2, 4), cbMake(3, 5)], 15);
    const p345: CbPeg = cbPegBd([cbMake(0, 3), cbMake(1, 5), cbMake(2, 4)], 12);
    const p31b: CbPeg = cbPegBd([cbMake(0, 10), cbMake(1, 10), cbMake(2, 10), cbMake(3, 1)], 31);
    const pquad: CbPeg = cbPegBd([cbMake(0, 5), cbMake(1, 5), cbMake(2, 5), cbMake(3, 5)], 20);
    const p9: CbPeg = cbPegBd([cbMake(0, 9), cbMake(1, 3), cbMake(2, 4), cbMake(3, 5)], 21);
    const t4: boolean = p15.fifteen === 1 && p15.total === 2 && p31.thirtyone === 1 && p31.pairsPts === 2 && p31.total === 4
      && pdr.runLen === 3 && pdr.runMult === 2 && pdr.runPts === 6 && pdr.fifteen === 1 && pdr.total === 8
      && p345.runLen === 3 && p345.runPts === 3 && p31b.thirtyone === 1 && p31b.pairsPts === 0 && p31b.total === 2
      && pquad.pairsPts === 12 && pquad.fifteen === 0 && pquad.total === 12 && p9.runLen === 3 && p9.runPts === 3 && p9.total === 3;
    const t5: boolean = cbHintsOf(0) === 3 && cbHintsOf(1) === 2 && cbHintsOf(2) === 1
      && cbScoreOf(true, 0) === 100 && cbScoreOf(true, 2) === 90 && cbScoreOf(false, 0) === 20 && cbScoreOf(false, 5) === 20;
    const rng: CbRng = new CbRng(99);
    const h6: number[] = [cbMake(0, 5), cbMake(1, 5), cbMake(2, 6), cbMake(3, 7), cbMake(0, 11), cbMake(1, 13)];
    const d0: CbDiscard = cbChooseDiscard(h6, 0, true, rng);
    const d2: CbDiscard = cbChooseDiscard(h6, 2, true, rng);
    const d2b: CbDiscard = cbChooseDiscard(h6, 2, true, rng);
    const pegHand: number[] = [cbMake(0, 5), cbMake(1, 10), cbMake(2, 4), cbMake(3, 9)];
    const c0: number = cbPegChoose(pegHand, [], 0, 0, rng);
    const c2: number = cbPegChoose(pegHand, [], 0, 2, rng);
    const c2b: number = cbPegChoose(pegHand, [], 0, 2, rng);
    let subOk: boolean = d0.keep.length === 4 && d0.disc.length === 2 && d2.keep.length === 4 && d2.disc.length === 2;
    for (let i = 0; i < d2.keep.length; i++) { if (!cbContains(h6, d2.keep[i])) { subOk = false; } }
    for (let i = 0; i < d2.disc.length; i++) { if (!cbContains(h6, d2.disc[i])) { subOk = false; } }
    if (cbContains(d2.keep, d2.disc[0]) || cbContains(d2.keep, d2.disc[1])) { subOk = false; }
    const t6: boolean = subOk && cbContains(pegHand, c0) && cbContains(pegHand, c2) && c2 === c2b;
    const seeds: number[] = [12345, 777, 1, 42, 2026];
    let simOk: boolean = true;
    let simTxt: string = '';
    for (let i = 0; i < seeds.length; i++) {
      const r: CbSim = cbSimMatch(seeds[i], 1, 2);
      if (!r.ok || r.hands < 1 || r.hands > 20) { simOk = false; }
      simTxt = simTxt + String(seeds[i]) + ':' + String(r.my) + '-' + String(r.ai) + '@' + String(r.hands) + ' ';
    }
    const t7: boolean = simOk;
    const rA: CbSim = cbSimMatch(31337, 2, 2);
    const rB: CbSim = cbSimMatch(31337, 2, 2);
    const t8: boolean = rA.ok && rB.ok && rA.my === rB.my && rA.ai === rB.ai && rA.hands === rB.hands;
    this.testing = false;
    this.reset();
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8;
    console.info('CRIBTEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4)
      + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8)
      + ' sims=' + simTxt);
  }

  // ───────── 界面 ─────────

  build() {
    Stack() {
      Scroll() {
        Column({ space: Space.xs }) {
          Row({ space: Space.xs }) {
            Image($r('app.media.gico_cribbage')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
            Text(TG('克里比奇')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(1)
            Text(TG2('第 {0} 手', this.handsPlayed + 1)).fontSize(FontSize.xs).fontColor(this.skSoft()).maxLines(1)
          }
          .width('100%').justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)

          Text(TG('凑十五、对子、顺子，先到 121 分！')).fontSize(FontSize.sm).fontColor(this.accentInk()).textAlign(TextAlign.Center).width('100%').maxLines(2)

          Row({ space: Space.xs }) {
            Text(TG('你') + ' ' + String(this.myScore)).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(this.skInk()).layoutWeight(1).maxLines(1)
            Text(TG('目标 121 分')).fontSize(FontSize.xxs).fontColor(this.skSoft()).layoutWeight(1).textAlign(TextAlign.Center).maxLines(1)
            Text(TG('电脑') + ' ' + String(this.aiScore)).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(this.skInk()).layoutWeight(1).textAlign(TextAlign.End).maxLines(1)
          }
          .width('100%')

          Row({ space: Space.xs }) {
            Text(TG('庄家') + ': ' + (this.dealer === 0 ? TG('你') : TG('电脑'))).fontSize(FontSize.xxs).fontColor(this.skSoft()).layoutWeight(1).maxLines(1)
            Text(TG('起始牌') + ': ' + (this.starter >= 0 ? cbLabel(this.starter) : '·')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.starter >= 0 ? this.cardInk(this.starter) : this.skSoft()).layoutWeight(1).textAlign(TextAlign.Center).maxLines(1)
            Text(TG('累计') + ' ' + String(this.count)).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.accentInk()).layoutWeight(1).textAlign(TextAlign.End).maxLines(1)
          }
          .width('100%')

          // 电脑手牌（弃牌/凑点阶段背面；计分阶段揭示对应手牌）
          Row({ space: 3 }) {
            Text(TG('电脑')).fontSize(FontSize.xxs).fontColor(this.skSoft()).maxLines(1)
            if (this.phase === CB_SHOW && this.showStep < 3 && !this.showCrib && this.showWho === 1) {
              ForEach(this.showCards, (card: number) => {
                Text(cbLabel(card)).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.cardInk(card))
                  .padding({ top: 4, bottom: 4, left: 6, right: 6 }).backgroundColor('#FFF8E8').borderRadius(6)
              }, (card: number) => 'sc' + String(card) + '_' + String(this.showStep) + '_' + String(this.tickN))
            } else if (this.phase !== CB_SHOW && this.phase !== CB_OVER) {
              ForEach(this.range(this.aiHand.length), (i: number) => {
                Text('?').fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.skSoft())
                  .padding({ top: 4, bottom: 4, left: 7, right: 7 }).backgroundColor(this.theme.surfaceAlt).borderRadius(6)
              }, (i: number) => 'ab' + String(i) + '_' + String(this.aiHand.length) + '_' + String(this.tickN))
            }
            Text(TG('庄家的 crib') + ' ' + String(this.crib.length)).fontSize(FontSize.xxs).fontColor(this.skSoft()).maxLines(1).margin({ left: 6 })
          }
          .width('100%').justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)

          // 本轮已打出的牌
          if (this.seq.length > 0 && this.phase === CB_PEG) {
            Text(this.seq.map((c: number) => cbLabel(c)).join('  ')).fontSize(FontSize.xs).fontColor(this.skSoft()).maxLines(2).textAlign(TextAlign.Center).width('100%')
          }

          // 计分面板
          if (this.phase === CB_SHOW && this.showStep < 3 && this.showCards.length > 0) {
            Column({ space: 4 }) {
              Text(this.showHandLabel()).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.accentInk()).maxLines(1)
              Row({ space: 4 }) {
                ForEach(this.showCards, (card: number) => {
                  Text(cbLabel(card)).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.cardInk(card))
                    .padding({ top: 4, bottom: 4, left: 6, right: 6 }).backgroundColor('#FFF8E8').borderRadius(6)
                }, (card: number) => 'sh' + String(card) + '_' + String(this.showStep) + '_' + String(this.tickN))
                Text('+ ' + cbLabel(this.starter)).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.cardInk(this.starter))
                  .padding({ top: 4, bottom: 4, left: 6, right: 6 }).backgroundColor('#FFF3D6').borderRadius(6)
              }
              .width('100%').justifyContent(FlexAlign.Center)
              Text(this.bdText()).fontSize(FontSize.xs).fontColor(this.skInk()).textAlign(TextAlign.Center).maxLines(3).width('100%')
              Text('+' + String(this.bdTotal)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.accentInk()).maxLines(1)
            }
            .width('100%').padding({ top: 6, bottom: 6, left: 6, right: 6 })
            .backgroundColor(this.theme.surface).borderRadius(10).border({ width: 1, color: this.accentInk() })
          }

          Text(this.statusLine()).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.accentInk()).textAlign(TextAlign.Center).maxLines(2).width('100%')
          Text(this.msg).fontSize(FontSize.sm).fontColor(this.skInk()).maxLines(4).textAlign(TextAlign.Center).width('100%')

          // 你的手牌
          Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center, alignItems: ItemAlign.Center }) {
            ForEach(this.displayHand(), (card: number) => {
              Button(cbLabel(card)).fontSize(FontSize.sm).fontWeight(FontWeight.Bold)
                .fontColor(this.cardInk(card))
                .backgroundColor(this.phase === CB_DISCARD && this.isSel(card) ? '#FFD9A8' : (this.phase === CB_PEG && !this.isPlayable(card) ? '#C9C2B1' : '#FFF8E8'))
                .border({ width: this.phase === CB_DISCARD && this.isSel(card) ? 3 : (this.phase === CB_PEG && this.isPlayable(card) ? 2 : 0), color: this.phase === CB_DISCARD && this.isSel(card) ? Palette.orange : Palette.violet })
                .height(40).width('30%').margin({ bottom: 4 })
                .enabled(this.phase === CB_DISCARD || this.isPlayable(card))
                .onClick(() => { this.onCard(card); })
            }, (card: number) => 'mh' + String(card) + '_' + String(this.myHand.length) + '_' + String(this.sel.length) + '_' + String(this.tickN))
          }
          .width('100%')

          // 操作按钮
          Row({ space: Space.xs }) {
            if (this.phase === CB_DISCARD) {
              Button(TG('弃牌')).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).padding({ left: 2, right: 2 })
                .backgroundColor(this.accentInk()).fontColor('#FFFFFF').height(38).layoutWeight(1)
                .enabled(this.sel.length === 2).opacity(this.sel.length === 2 ? 1 : 0.45)
                .onClick(() => { this.onDiscard(); })
            } else if (this.phase === CB_SHOW) {
              Button(this.showStep < 3 ? TG('计分') : TG('下一局')).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).padding({ left: 2, right: 2 })
                .backgroundColor(this.accentInk()).fontColor('#FFFFFF').height(38).layoutWeight(1)
                .onClick(() => { this.scoreShowStep(); })
            }
            Button(TG('提示') + ' (' + String(this.hintsLeft) + ')').fontSize(FontSize.sm).fontWeight(FontWeight.Bold).padding({ left: 2, right: 2 })
              .backgroundColor(this.theme.surfaceAlt).fontColor(this.skInk()).height(38).layoutWeight(1)
              .enabled(this.hintTapEnabled())
              .onClick(() => { this.hint(); })
            Button(TG('重开')).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).backgroundColor(this.theme.surfaceAlt).fontColor(this.skInk()).height(38).layoutWeight(1)
              .onClick(() => { Haptics.tap(); this.reset(); })
          }
          .width('100%')

          Button(TG('怎么玩') + (this.showHelp ? ' ▴' : ' ▾')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF').backgroundColor(Palette.violet).height(30).padding({ left: 10, right: 10 })
            .onClick(() => { Haptics.tick(); this.showHelp = !this.showHelp; })

          if (this.showHelp) {
            Text(TG('规则：52 张牌，各发 6 张，各弃 2 张进庄家的 crib，再翻 1 张起始牌。轮流出牌凑点：累计不超过 31，凑 15 得 2 分、对子 2 分、顺子按张数、正好 31 得 2 分。出完牌后依次计分：非庄家手牌 → 庄家手牌 → 庄家的 crib（凑 15、对子、顺子、同花、J 配起始花色）。先到 121 分者胜。'))
              .fontSize(FontSize.xxs).fontColor(this.skSoft()).textAlign(TextAlign.Center).maxLines(12)
          }
        }
        .width('100%')
        .constraintSize({ maxWidth: 430 })
        .padding({ left: Space.md, right: Space.md, top: Space.sm, bottom: Space.lg })
        .alignItems(HorizontalAlign.Center)
      }
      .width('100%')
      .height('100%')
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
      .align(Alignment.Top)
    }
    .width('100%').height('100%')
  }
}
