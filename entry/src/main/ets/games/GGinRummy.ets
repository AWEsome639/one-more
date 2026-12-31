/**
 * #452 金拉米 Gin Rummy（双人经典拉米牌，原创 ArkTS 实现）
 *
 * 规则（本应用明确边界）：
 *   · 52 张牌 card=suit*13+(rank-1)，suit 0=♣ 1=♦ 2=♥ 3=♠；rank 1..13（A=1,J=11,Q=12,K=13）；余牌点数 A=1、2..10 面值、J/Q/K=10。
 *   · 开局：洗牌后双方各 10 张（seat 0=你，seat 1=电脑）；剩余 32 张末尾 1 张为弃牌堆初始顶牌，其余 31 张为牌堆（末尾为顶）。
 *   · 每局轮换先手：round 0 你（seat 0）先手，round 1 电脑先手，交替。
 *   · 回合：① 摸牌（牌堆顶或弃牌堆顶）；② 手牌 11 张：弃 1 张结束回合（轮到对方），或敲牌：弃 1 张后其余 10 张最佳分组余牌 ≤10 可敲；
 *     余牌为 0（10 张全部成组）为金拉米（gin），否则普通敲牌（knock）。轮到摸牌时牌堆为空则本局作平局。
 *   · 成组：刻子=同点数 3 或 4 张；顺子=同花色连续 ≥3 张（A 只能当 1，A-2-3 合法，Q-K-A 非法，不绕回）。最佳分组使余牌点数和最小。
 *   · 敲牌结算：普通敲牌时防守方把能接的牌贴到敲牌者牌组（刻子 3 张可补第 4 张；顺子可在低端/高端逐张延长，A 最低、K 最高；每张仅用一次），以最小化贴后自己的余牌（余牌 = 剩余手牌最佳分组的未成组点数；同余牌取贴出点数更大者）。
 *     贴后：敲牌者余牌 < 防守方余牌 → 敲牌者得 防守方余牌 − 敲牌者余牌；防守方余牌 ≤ 敲牌者余牌 → 防守方反敲，得 敲牌者余牌 − 防守方余牌 + 25。
 *     金拉米：防守方不能贴牌；敲牌者得 防守方 10 张手牌最佳分组余牌 + 25。
 *   · 先达到 100 分者赢得整场。提示 3/2/1 次（简单/普通/困难）；胜分 = max(20, 100 − 5×提示次数)，负分 = 20。
 *   · AI：0 简单（随机摸牌堆/弃牌堆与随机弃牌，能敲多数会敲）；1 普通（拿弃牌顶仅当能降低最佳余牌；弃牌取最小余牌；余牌 ≤10 即敲）；
 *     2 困难（拿弃牌顶当且仅当估算余牌点数 < 未见牌摸牌堆期望余牌点数 + 1.5；不能敲时弃牌按 −余牌 + 0.3×潜力值 选最优；余牌 ≤10 或金拉米即敲）。只用公开信息，不偷看对手手牌/牌堆顺序。
 *   · 日志 GIN_START/GIN_ROUND/GIN_DRAW/GIN_DISCARD/GIN_KNOCK/GIN_GIN/GIN_LAYOFF/GIN_ROUNDEND/GIN_HINT/GIN_END/GINTEST。自测 GINTEST t1..t8。
 */
import { FontSize, Space, Palette, Theme } from '../core/Design';
import { Skin } from '../core/Skin';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';

const GR_YOU: number = 0;
const GR_AI: number = 1;
const GR_TARGET: number = 100;
const GR_KNOCK_MAX: number = 10;
const GR_HARD_KNOCK: number = 10;

function grSuit(card: number): number { return Math.floor(card / 13); }
function grRank(card: number): number { return card % 13 + 1; }
function grSuitSym(s: number): string { return s === 0 ? '♣' : (s === 1 ? '♦' : (s === 2 ? '♥' : '♠')); }
function grRankLabel(r: number): string { return r === 1 ? 'A' : (r === 11 ? 'J' : (r === 12 ? 'Q' : (r === 13 ? 'K' : String(r)))); }
function grLabel(card: number): string { return grSuitSym(grSuit(card)) + grRankLabel(grRank(card)); }
function grIsRed(card: number): boolean { const s: number = grSuit(card); return s === 1 || s === 2; }
function grVal(card: number): number { const r: number = grRank(card); return r > 10 ? 10 : r; }
function grHintsOf(diff: number): number { return diff <= 0 ? 3 : (diff === 1 ? 2 : 1); }
function grHas(arr: number[], x: number): boolean { for (let i = 0; i < arr.length; i++) { if (arr[i] === x) { return true; } } return false; }

class GrRng {
  seed: number = 1;
  constructor(seed: number) {
    let s: number = seed % 4294967296;
    if (s < 0) { s += 4294967296; }
    if (s === 0) { s = 1; }
    this.seed = s;
  }
  next(): number { this.seed = (this.seed * 1664525 + 1013904223) % 4294967296; return this.seed; }
  pick(n: number): number { const k: number = Math.floor(this.next() / 4294967296 * n); return k < 0 ? 0 : (k >= n ? n - 1 : k); }
}

function grShuffle(seed: number): number[] {
  const rng: GrRng = new GrRng(seed);
  const cards: number[] = [];
  for (let i = 0; i < 52; i++) { cards.push(i); }
  for (let i = 51; i > 0; i--) {
    const j: number = rng.pick(i + 1);
    const t: number = cards[i]; cards[i] = cards[j]; cards[j] = t;
  }
  return cards;
}

function grSortCards(cards: number[]): number[] {
  const a: number[] = cards.slice();
  for (let i = 1; i < a.length; i++) {
    const v: number = a[i]; let j: number = i - 1;
    while (j >= 0 && a[j] > v) { a[j + 1] = a[j]; j -= 1; }
    a[j + 1] = v;
  }
  return a;
}

function grRmCard(cards: number[], card: number): number[] {
  const out: number[] = []; let removed: boolean = false;
  for (let i = 0; i < cards.length; i++) {
    if (!removed && cards[i] === card) { removed = true; } else { out.push(cards[i]); }
  }
  return out;
}

interface GrMeld { kind: number; cards: number[]; }
interface GrEval { melds: GrMeld[]; deadCards: number[]; dead: number; melded: number; }
interface GrKnockInfo { canKnock: boolean; gin: boolean; dead: number; discard: number; melds: GrMeld[]; deadCards: number[]; }
interface GrRunOpt { cards: number[]; value: number; }
interface GrLayoff { laid: number[]; gained: number; remaining: number; }
interface GrRoundEnd {
  kind: number; knocker: number; addYou: number; addAi: number;
  knockerDead: number; defenderDead: number; discardCard: number; laid: number[];
  melds: GrMeld[]; deadCards: number[]; defHand: number[]; defMelds: GrMeld[]; defDeadCards: number[];
  winner: number; newYou: number; newAi: number;
}
interface GrState {
  hands: number[][]; stock: number[]; discard: number[];
  turn: number; phase: number; round: number; starter: number;
  scoreYou: number; scoreAi: number; winner: number; lastKind: number;
}
interface GrKnockOut { st: GrState; end: GrRoundEnd; }
interface GrAct { knock: boolean; discard: number; }
interface GrHint { kind: number; card: number; dead: number; }
interface GrSimResult { winner: number; rounds: number; you: number; ai: number; knocks: number; gins: number; undercuts: number; draws: number; }

/** 子集是否为合法成组：返回 0 非法、1 刻子(3/4 同点数)、2 顺子(≥3 同花色连续，A 只能低位)；GrMeld.kind 同此约定 */
function grMaskMeld(hand: number[], mask: number): number {
  const cs: number[] = [];
  for (let i = 0; i < hand.length; i++) { if ((mask & (1 << i)) !== 0) { cs.push(hand[i]); } }
  const m: number = cs.length;
  if (m < 3) { return 0; }
  if (m === 3 || m === 4) {
    let same: boolean = true; const r0: number = grRank(cs[0]);
    for (let i = 1; i < m; i++) { if (grRank(cs[i]) !== r0) { same = false; } }
    if (same) { return 1; }
  }
  const s0: number = grSuit(cs[0]); let ok: boolean = true;
  for (let i = 1; i < m; i++) { if (grSuit(cs[i]) !== s0) { ok = false; } }
  if (!ok) { return 0; }
  let prev: number = 0; let first: boolean = true;
  for (let r = 1; r <= 13 && ok; r++) {
    let cnt: number = 0;
    for (let i = 0; i < m; i++) { if (grRank(cs[i]) === r) { cnt += 1; } }
    if (cnt > 1) { ok = false; }
    else if (cnt === 1) {
      if (!first && r !== prev + 1) { ok = false; }
      prev = r; first = false;
    }
  }
  return ok ? 2 : 0;
}

/** 手牌最佳分组（最大化成组点数，其次最大化成组张数），余牌点数最小；直接枚举刻子/顺子成组 + 位掩码 DP */
function grEvalHand(hand: number[]): GrEval {
  const n: number = hand.length;
  const total: number = 1 << n;
  const vals: number[] = [];
  for (let i = 0; i < n; i++) { vals.push(grVal(hand[i])); }
  const mkind: number[] = []; const mval: number[] = []; const mcnt: number[] = [];
  for (let i = 0; i < total; i++) { mkind.push(0); mval.push(0); mcnt.push(0); }
  const byBit: number[][] = [];
  for (let i = 0; i < n; i++) { byBit.push([]); }
  // 注册成组 mask
  // （用局部工具函数避免重复代码；ArkTS 允许箭头函数）
  const reg = (mask: number, kind: number, cnt: number): void => {
    if (mkind[mask] !== 0) { return; }
    mkind[mask] = kind; mcnt[mask] = cnt;
    let v: number = 0; let li: number = -1;
    for (let i = 0; i < n; i++) { if ((mask & (1 << i)) !== 0) { v += vals[i]; if (li < 0) { li = i; } } }
    mval[mask] = v; byBit[li].push(mask);
  };
  // 刻子：同点数 3 或 4 张
  for (let r = 1; r <= 13; r++) {
    const idx: number[] = [];
    for (let i = 0; i < n; i++) { if (grRank(hand[i]) === r) { idx.push(i); } }
    const k: number = idx.length;
    if (k >= 4) { reg((1 << idx[0]) | (1 << idx[1]) | (1 << idx[2]) | (1 << idx[3]), 1, 4); }
    if (k >= 3) {
      for (let x = 0; x < k; x++) { for (let y = x + 1; y < k; y++) { for (let z = y + 1; z < k; z++) { reg((1 << idx[x]) | (1 << idx[y]) | (1 << idx[z]), 1, 3); } } }
    }
  }
  // 顺子：同花色连续 3..13 张（A 最低）
  for (let s = 0; s < 4; s++) {
    const ri: number[] = [];
    for (let r = 0; r <= 13; r++) { ri.push(-1); }
    for (let i = 0; i < n; i++) { if (grSuit(hand[i]) === s) { ri[grRank(hand[i])] = i; } }
    for (let r0 = 1; r0 <= 13; r0++) {
      if (ri[r0] < 0) { continue; }
      let mask: number = 0;
      for (let r1 = r0; r1 <= 13; r1++) {
        if (ri[r1] < 0) { break; }
        mask = mask | (1 << ri[r1]);
        if (r1 - r0 + 1 >= 3) { reg(mask, 2, r1 - r0 + 1); }
      }
    }
  }
  const dp: number[] = []; const choice: number[] = [];
  for (let i = 0; i < total; i++) { dp.push(0); choice.push(0); }
  for (let mask = 1; mask < total; mask++) {
    let low: number = 1; let li: number = 0;
    while ((mask & low) === 0) { low = low << 1; li += 1; }
    let best: number = dp[mask ^ low]; let bm: number = 0;
    const cand: number[] = byBit[li];
    for (let k = 0; k < cand.length; k++) {
      const m: number = cand[k];
      if ((m & mask) === m) {
        const sc: number = mval[m] * 16 + mcnt[m] + dp[mask ^ m];
        if (sc > best) { best = sc; bm = m; }
      }
    }
    dp[mask] = best; choice[mask] = bm;
  }
  const melds: GrMeld[] = [];
  let cur: number = total - 1;
  while (cur > 0) {
    const m: number = choice[cur];
    if (m === 0) { let lb: number = 1; while ((cur & lb) === 0) { lb = lb << 1; } cur = cur ^ lb; }
    else {
      const cards: number[] = [];
      for (let i = 0; i < n; i++) { if ((m & (1 << i)) !== 0) { cards.push(hand[i]); } }
      cards.sort((x: number, y: number) => x - y);
      melds.push({ kind: mkind[m], cards: cards });
      cur = cur ^ m;
    }
  }
  melds.sort((x: GrMeld, y: GrMeld) => x.cards[0] - y.cards[0]);
  const cov: boolean[] = [];
  for (let i = 0; i < 52; i++) { cov.push(false); }
  for (let i = 0; i < melds.length; i++) { for (let j = 0; j < melds[i].cards.length; j++) { cov[melds[i].cards[j]] = true; } }
  const deadCards: number[] = []; let dead: number = 0;
  for (let i = 0; i < n; i++) { if (!cov[hand[i]]) { deadCards.push(hand[i]); dead += vals[i]; } }
  let melded: number = 0; for (let i = 0; i < melds.length; i++) { for (let j = 0; j < melds[i].cards.length; j++) { melded += grVal(melds[i].cards[j]); } }
  return { melds: melds, deadCards: deadCards, dead: dead, melded: melded };
}

/** 弃掉指定牌后 10 张的余牌点数（有重复时只删第一张） */
function grKeptDead(hand: number[], card: number): number {
  return grEvalHand(grRmCard(hand, card)).dead;
}

/** 11 张手牌的最佳敲牌信息：最小余牌弃牌（同余牌弃面值大者，再同弃 card 小者）；可敲 = dead<=10；gin = dead==0 */
function grKnockInfo(hand: number[]): GrKnockInfo {
  const n: number = hand.length;
  let bestDead: number = 999; let bestDiscard: number = -1; let bestVal: number = -1;
  let bestMelds: GrMeld[] = []; let bestDeadCards: number[] = [];
  for (let i = 0; i < n; i++) {
    const card: number = hand[i];
    if (i > 0 && hand[i] === hand[i - 1]) { continue; }
    const kept: number[] = [];
    for (let j = 0; j < n; j++) { if (j !== i) { kept.push(hand[j]); } }
    const ev: GrEval = grEvalHand(kept);
    const v: number = grVal(card);
    let better: boolean = false;
    if (ev.dead < bestDead) { better = true; }
    else if (ev.dead === bestDead) {
      if (v > bestVal) { better = true; }
      else if (v === bestVal && card < bestDiscard) { better = true; }
    }
    if (better) { bestDead = ev.dead; bestDiscard = card; bestVal = v; bestMelds = ev.melds; bestDeadCards = ev.deadCards; }
  }
  return { canKnock: bestDead <= GR_KNOCK_MAX, gin: bestDead === 0, dead: bestDead, discard: bestDiscard, melds: bestMelds, deadCards: bestDeadCards };
}

/** 贴牌求解：防守方把可接的牌贴到敲牌者牌组，以最小化贴后剩余手牌的最佳分组余牌（同余牌取贴出点数更大者） */
function grLayDfs(idx: number, used: boolean[], laid: number[], gain: number, opts: GrRunOpt[][], setMissing: number[], inHand: boolean[], defHand: number[], best: GrBestGain): void {
  if (idx === opts.length) {
    const k: number = setMissing.length;
    const totalMasks: number = 1 << k;
    for (let sm = 0; sm < totalMasks; sm++) {
      let valid: boolean = true;
      const usedNow: boolean[] = [];
      for (let i = 0; i < 52; i++) { usedNow.push(used[i]); }
      let g: number = gain;
      const out: number[] = laid.slice();
      for (let b = 0; b < k; b++) {
        if ((sm & (1 << b)) !== 0) {
          const c: number = setMissing[b];
          if (!inHand[c] || usedNow[c]) { valid = false; break; }
          usedNow[c] = true; out.push(c); g += grVal(c);
        }
      }
      if (!valid) { continue; }
      const rem: number[] = [];
      for (let i = 0; i < defHand.length; i++) { if (!usedNow[defHand[i]]) { rem.push(defHand[i]); } }
      const dead: number = grEvalHand(rem).dead;
      if (dead < best.dead || (dead === best.dead && g > best.gain)) { best.dead = dead; best.gain = g; best.laid = out; }
    }
    return;
  }
  for (let o = 0; o < opts[idx].length; o++) {
    const opt: GrRunOpt = opts[idx][o];
    let ok: boolean = true;
    for (let i = 0; i < opt.cards.length; i++) { if (!inHand[opt.cards[i]] || used[opt.cards[i]]) { ok = false; } }
    if (!ok) { continue; }
    const nUsed: boolean[] = []; for (let i = 0; i < 52; i++) { nUsed.push(used[i]); }
    const nLaid: number[] = laid.slice();
    for (let i = 0; i < opt.cards.length; i++) { nUsed[opt.cards[i]] = true; nLaid.push(opt.cards[i]); }
    grLayDfs(idx + 1, nUsed, nLaid, gain + opt.value, opts, setMissing, inHand, defHand, best);
  }
}

interface GrBestGain { gain: number; laid: number[]; dead: number; }

function grLayoffOptimize(defHand: number[], melds: GrMeld[]): GrLayoff {
  let total: number = 0; const inHand: boolean[] = [];
  for (let i = 0; i < 52; i++) { inHand.push(false); }
  for (let i = 0; i < defHand.length; i++) { total += grVal(defHand[i]); inHand[defHand[i]] = true; }
  const runSuits: number[] = []; const runLo: number[] = []; const runHi: number[] = [];
  const setMissing: number[] = [];
  for (let i = 0; i < melds.length; i++) {
    const m: GrMeld = melds[i];
    if (m.kind === 2) {
      runSuits.push(grSuit(m.cards[0])); runLo.push(grRank(m.cards[0])); runHi.push(grRank(m.cards[m.cards.length - 1]));
    } else if (m.kind === 1 && m.cards.length === 3) {
      const rank: number = grRank(m.cards[0]);
      for (let s = 0; s < 4; s++) {
        const c: number = s * 13 + (rank - 1);
        if (!grHas(m.cards, c)) { setMissing.push(c); }
      }
    }
  }
  const opts: GrRunOpt[][] = [];
  for (let r = 0; r < runSuits.length; r++) {
    const suit: number = runSuits[r]; const lo: number = runLo[r]; const hi: number = runHi[r];
    const lowCards: number[] = []; const highCards: number[] = [];
    for (let rk = lo - 1; rk >= 1; rk--) { const c: number = suit * 13 + (rk - 1); if (inHand[c]) { lowCards.push(c); } else { break; } }
    for (let rk = hi + 1; rk <= 13; rk++) { const c: number = suit * 13 + (rk - 1); if (inHand[c]) { highCards.push(c); } else { break; } }
    const list: GrRunOpt[] = [];
    for (let a = 0; a <= lowCards.length; a++) {
      for (let b = 0; b <= highCards.length; b++) {
        const cards: number[] = []; let v: number = 0;
        for (let i = 0; i < a; i++) { cards.push(lowCards[i]); v += grVal(lowCards[i]); }
        for (let i = 0; i < b; i++) { cards.push(highCards[i]); v += grVal(highCards[i]); }
        list.push({ cards: cards, value: v });
      }
    }
    opts.push(list);
  }
  const best: GrBestGain = { dead: 999, gain: 0, laid: [] };
  const used0: boolean[] = []; for (let i = 0; i < 52; i++) { used0.push(false); }
  grLayDfs(0, used0, [], 0, opts, setMissing, inHand, defHand, best);
  const laid: number[] = grSortCards(best.laid);
  return { laid: laid, gained: best.gain, remaining: best.dead };
}

function grDrawEnd(sy: number, sa: number): GrRoundEnd {
  return { kind: 0, knocker: -1, addYou: 0, addAi: 0, knockerDead: 0, defenderDead: 0, discardCard: -1, laid: [], melds: [], deadCards: [], defHand: [], defMelds: [], defDeadCards: [], winner: -1, newYou: sy, newAi: sa };
}

/** 敲牌结算（hand11 为敲牌者 11 张，discardCard 为敲牌弃出的牌，defHand 为防守方 10 张） */
function grKnockResolve(hand11: number[], discardCard: number, defHand: number[], seat: number, scoreYou: number, scoreAi: number): GrRoundEnd {
  const kept: number[] = grRmCard(hand11, discardCard);
  const ev: GrEval = grEvalHand(kept);
  const dk: number = ev.dead;
  const defEv: GrEval = grEvalHand(defHand);
  let kind: number = 1; let laid: number[] = []; let dd: number = defEv.dead; let addKnocker: number = 0; let addDef: number = 0;
  if (dk === 0) {
    kind = 2; dd = defEv.dead; addKnocker = dd + 25;
  } else {
    const ly: GrLayoff = grLayoffOptimize(defHand, ev.melds);
    laid = ly.laid; dd = ly.remaining;
    if (dd <= dk) { kind = 3; addDef = dk - dd + 25; } else { kind = 1; addKnocker = dd - dk; }
  }
  let addYou: number = 0; let addAi: number = 0;
  if (seat === 0) { addYou = addKnocker; addAi = addDef; } else { addAi = addKnocker; addYou = addDef; }
  const ny: number = scoreYou + addYou; const na: number = scoreAi + addAi;
  let winner: number = -1;
  if (ny >= GR_TARGET) { winner = 0; } else if (na >= GR_TARGET) { winner = 1; }
  return { kind: kind, knocker: seat, addYou: addYou, addAi: addAi, knockerDead: dk, defenderDead: dd, discardCard: discardCard, laid: laid, melds: ev.melds, deadCards: ev.deadCards, defHand: defHand.slice(), defMelds: defEv.melds, defDeadCards: defEv.deadCards, winner: winner, newYou: ny, newAi: na };
}

function grNewGame(seed: number): GrState {
  const sh: number[] = grShuffle(seed);
  const you: number[] = grSortCards(sh.slice(0, 10));
  const ai: number[] = grSortCards(sh.slice(10, 20));
  const rest: number[] = sh.slice(20);
  const disc: number = rest[rest.length - 1];
  const stock: number[] = rest.slice(0, rest.length - 1);
  return { hands: [you, ai], stock: stock, discard: [disc], turn: 0, phase: 0, round: 0, starter: 0, scoreYou: 0, scoreAi: 0, winner: -1, lastKind: -1 };
}

function grNextRound(prev: GrState, seed: number): GrState {
  const sh: number[] = grShuffle(seed);
  const you: number[] = grSortCards(sh.slice(0, 10));
  const ai: number[] = grSortCards(sh.slice(10, 20));
  const rest: number[] = sh.slice(20);
  const disc: number = rest[rest.length - 1];
  const stock: number[] = rest.slice(0, rest.length - 1);
  const starter: number = prev.starter === 0 ? 1 : 0;
  return { hands: [you, ai], stock: stock, discard: [disc], turn: starter, phase: 0, round: prev.round + 1, starter: starter, scoreYou: prev.scoreYou, scoreAi: prev.scoreAi, winner: -1, lastKind: -1 };
}

function grCopyState(st: GrState): GrState {
  return { hands: [st.hands[0].slice(), st.hands[1].slice()], stock: st.stock.slice(), discard: st.discard.slice(), turn: st.turn, phase: st.phase, round: st.round, starter: st.starter, scoreYou: st.scoreYou, scoreAi: st.scoreAi, winner: st.winner, lastKind: st.lastKind };
}

/** 摸牌：from 0=牌堆顶，1=弃牌堆顶；phase 0->1 */
function grTake(st: GrState, from: number): GrState {
  if (st.phase !== 0) { return st; }
  const ns: GrState = grCopyState(st);
  let card: number = -1;
  if (from === 0) {
    if (st.stock.length === 0) { return st; }
    card = st.stock[st.stock.length - 1];
    ns.stock = st.stock.slice(0, st.stock.length - 1);
  } else {
    if (st.discard.length === 0) { return st; }
    card = st.discard[st.discard.length - 1];
    ns.discard = st.discard.slice(0, st.discard.length - 1);
  }
  ns.hands[st.turn] = grSortCards(st.hands[st.turn].concat([card]));
  ns.phase = 1;
  return ns;
}

/** 弃牌：移出弃牌者手牌入弃牌堆，轮到对方；若牌堆已空则本局作平局（phase=2,lastKind=0） */
function grDiscard(st: GrState, card: number): GrState {
  if (st.phase !== 1) { return st; }
  const seat: number = st.turn;
  if (!grHas(st.hands[seat], card)) { return st; }
  const ns: GrState = grCopyState(st);
  ns.hands[seat] = grRmCard(st.hands[seat], card);
  ns.discard = st.discard.concat([card]);
  ns.turn = 1 - seat;
  if (ns.stock.length === 0) { ns.phase = 2; ns.lastKind = 0; } else { ns.phase = 0; }
  return ns;
}

/** 敲牌：弃出 card（进弃牌堆），结算得分并写回；若达 100 分则 phase=3 */
function grKnock(st: GrState, card: number): GrKnockOut {
  const empty: GrRoundEnd = grDrawEnd(st.scoreYou, st.scoreAi);
  if (st.phase !== 1) { return { st: st, end: empty }; }
  const seat: number = st.turn;
  const hand: number[] = st.hands[seat];
  if (!grHas(hand, card) || hand.length !== 11) { return { st: st, end: empty }; }
  const kept: number[] = grRmCard(hand, card);
  if (grEvalHand(kept).dead > GR_KNOCK_MAX) { return { st: st, end: empty }; }
  const end: GrRoundEnd = grKnockResolve(hand, card, st.hands[1 - seat], seat, st.scoreYou, st.scoreAi);
  const ns: GrState = grCopyState(st);
  ns.hands[seat] = kept;
  ns.discard = st.discard.concat([card]);
  ns.scoreYou = end.newYou; ns.scoreAi = end.newAi;
  ns.winner = end.winner; ns.lastKind = end.kind;
  ns.phase = end.winner >= 0 ? 3 : 2;
  return { st: ns, end: end };
}

/** 潜力值：对子 + 同花色相邻牌（+0.8）/ 隔一张（+0.3）；用于困难档弃牌估值 */
function grPot(hand: number[]): number {
  let p: number = 0;
  for (let i = 0; i < hand.length; i++) {
    for (let j = i + 1; j < hand.length; j++) {
      const ra: number = grRank(hand[i]); const rb: number = grRank(hand[j]);
      if (ra === rb) { p += 1; }
      else if (grSuit(hand[i]) === grSuit(hand[j])) {
        const d: number = Math.abs(ra - rb);
        if (d === 1) { p += 0.8; } else if (d === 2) { p += 0.3; }
      }
    }
  }
  return p;
}

/** 11 张手牌弃掉一张后的大致余牌点数：单次最佳分组后弃最高余牌（全成组则为 0，代表金拉米） */
function grQuickKd(hand11: number[]): number {
  const e: GrEval = grEvalHand(grSortCards(hand11));
  if (e.dead <= 0) { return 0; }
  let mx: number = 0;
  for (let i = 0; i < e.deadCards.length; i++) { const v: number = grVal(e.deadCards[i]); if (v > mx) { mx = v; } }
  return e.dead - mx;
}

/** 摸牌堆期望余牌点数：未见牌（自己手牌与弃牌堆之外）等概率为下一张 */
function grExpectedStockKd(st: GrState, seat: number): number {
  const hand: number[] = st.hands[seat];
  const known: boolean[] = [];
  for (let i = 0; i < 52; i++) { known.push(false); }
  for (let i = 0; i < hand.length; i++) { known[hand[i]] = true; }
  for (let i = 0; i < st.discard.length; i++) { known[st.discard[i]] = true; }
  let sum: number = 0; let cnt: number = 0;
  for (let c = 0; c < 52; c++) {
    if (known[c]) { continue; }
    sum += grQuickKd(hand.concat([c])); cnt += 1;
  }
  return cnt > 0 ? sum / cnt : 999;
}

/** AI 摸牌选择：0=牌堆、1=弃牌堆 */
function grAiDrawChoice(st: GrState, diff: number, salt: number): number {
  const seat: number = st.turn;
  const hasStock: boolean = st.stock.length > 0; const hasDisc: boolean = st.discard.length > 0;
  if (!hasDisc) { return 0; }
  if (!hasStock) { return 1; }
  if (diff <= 0) { return (salt & 1) === 0 ? 0 : 1; }
  const hand: number[] = st.hands[seat];
  const discTop: number = st.discard[st.discard.length - 1];
  const h11: number[] = grSortCards(hand.concat([discTop]));
  if (diff === 1) {
    const base: number = grEvalHand(hand).dead;
    const td: number = grKnockInfo(h11).dead;
    return td < base ? 1 : 0;
  }
  const td: number = grQuickKd(h11);
  const ed: number = grExpectedStockKd(st, seat);
  return td < ed + 1.5 ? 1 : 0;
}

/** AI 行动选择（摸牌后 11 张）：是否敲牌与弃哪张 */
function grAiAct(st: GrState, diff: number, salt: number): GrAct {
  const hand: number[] = st.hands[st.turn];
  const ki: GrKnockInfo = grKnockInfo(hand);
  if (diff <= 0) {
    if (ki.canKnock && (salt % 3) !== 0) { return { knock: true, discard: ki.discard }; }
    const idx: number = (((salt >>> 1) % hand.length) + hand.length) % hand.length;
    return { knock: false, discard: hand[idx] };
  }
  if (diff === 1) { return { knock: ki.canKnock, discard: ki.discard }; }
  const doKnock: boolean = ki.canKnock && (ki.gin || ki.dead <= GR_HARD_KNOCK);
  if (doKnock) { return { knock: true, discard: ki.discard }; }
  let bestCard: number = hand[0]; let bestSc: number = -999;
  for (let i = 0; i < hand.length; i++) {
    const c: number = hand[i];
    if (i > 0 && c === hand[i - 1]) { continue; }
    const kept: number[] = [];
    for (let j = 0; j < hand.length; j++) { if (j !== i) { kept.push(hand[j]); } }
    const ev: GrEval = grEvalHand(kept);
    const sc: number = -ev.dead + 0.3 * grPot(kept) + grVal(c) * 0.001;
    if (sc > bestSc) { bestSc = sc; bestCard = c; }
  }
  return { knock: false, discard: bestCard };
}

/** 玩家提示：kind 0=摸牌堆、1=拿弃牌顶(card)、2=弃牌(card,dead)、3=可敲牌(card,dead) */
function grHintFor(st: GrState, diff: number): GrHint {
  if (st.phase === 0) {
    const hand: number[] = st.hands[0];
    if (st.stock.length === 0) { return { kind: 1, card: st.discard[st.discard.length - 1], dead: 0 }; }
    if (st.discard.length === 0) { return { kind: 0, card: -1, dead: 0 }; }
    const discTop: number = st.discard[st.discard.length - 1];
    const h11: number[] = grSortCards(hand.concat([discTop]));
    const ki: GrKnockInfo = grKnockInfo(h11);
    if (diff <= 0) {
      const base: number = grEvalHand(hand).dead;
      if (ki.dead < base) { return { kind: 1, card: discTop, dead: ki.dead }; }
      return { kind: 0, card: -1, dead: 0 };
    }
    const td: number = grQuickKd(h11);
    const ed: number = grExpectedStockKd(st, 0);
    if (td < ed + 1.5) { return { kind: 1, card: discTop, dead: ki.dead }; }
    return { kind: 0, card: -1, dead: 0 };
  }
  if (st.phase === 1) {
    const ki: GrKnockInfo = grKnockInfo(st.hands[0]);
    if (ki.canKnock) { return { kind: 3, card: ki.discard, dead: ki.dead }; }
    return { kind: 2, card: ki.discard, dead: ki.dead };
  }
  return { kind: -1, card: -1, dead: 0 };
}

/** 纯逻辑整场 AI 自对弈（用于自测/回归；两档难度任意 0/1/2） */
function grPlayAiGame(seed: number, diff0: number, diff1: number): GrSimResult {
  let st: GrState = grNewGame(seed);
  let salt: number = 1; let guard: number = 0;
  let knocks: number = 0; let gins: number = 0; let undercuts: number = 0; let draws: number = 0;
  while (st.phase !== 3 && guard < 3000) {
    guard += 1;
    if (st.phase === 2) {
      const k: number = st.lastKind;
      if (k === 0) { draws += 1; } else if (k === 1) { knocks += 1; } else if (k === 2) { gins += 1; } else if (k === 3) { undercuts += 1; }
      st = grNextRound(st, (seed + (st.round + 1) * 7919) % 2147483646 + 1);
      continue;
    }
    if (st.phase === 0) {
      const seat: number = st.turn;
      const from: number = grAiDrawChoice(st, seat === 0 ? diff0 : diff1, salt); salt += 1;
      st = grTake(st, from);
    } else if (st.phase === 1) {
      const seat: number = st.turn;
      const act: GrAct = grAiAct(st, seat === 0 ? diff0 : diff1, salt); salt += 1;
      if (act.knock) { st = grKnock(st, act.discard).st; } else { st = grDiscard(st, act.discard); }
    }
  }
  const lk: number = st.lastKind;
  if (lk === 0) { draws += 1; } else if (lk === 1) { knocks += 1; } else if (lk === 2) { gins += 1; } else if (lk === 3) { undercuts += 1; }
  return { winner: st.winner, rounds: st.round + 1, you: st.scoreYou, ai: st.scoreAi, knocks: knocks, gins: gins, undercuts: undercuts, draws: draws };
}

@Component
export struct GGinRummy {
  @StorageProp('lang') langCode: string = 'zh';
  @StorageProp('skin') private skinRev: string = 'classic';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private hand: number[] = [];
  @State private aiCount: number = 10;
  @State private stockN: number = 31;
  @State private discardTop: number = -1;
  @State private discardN: number = 1;
  @State private turnV: number = 0;
  @State private phaseV: number = 0;
  @State private sel: number = -1;
  @State private scoreYou: number = 0;
  @State private scoreAi: number = 0;
  @State private roundV: number = 0;
  @State private hintsLeft: number = 2;
  @State private hintsUsed: number = 0;
  @State private over: boolean = false;
  @State private winnerV: number = -1;
  @State private msg: string = '';
  @State private showHelp: boolean = false;
  @State private tickN: number = 0;
  @State private revealMode: boolean = false;
  @State private aiReveal: number[] = [];

  private st: GrState = grNewGame(1);
  private diff: number = 1;
  private seed: number = 1;
  private startedAt: number = 0;
  private aiSalt: number = 1;
  private testing: boolean = false;
  private lastEnd: GrRoundEnd = grDrawEnd(0, 0);

  aboutToAppear(): void {
    LanRace.noteStart();
    this.reset();
    setTimeout(() => { this.runSelfTest(); }, 80);
  }
  onRestart(): void { this.reset(); }

  private skInk(): string { return Skin.inkColor(this.theme.ink); }
  private skSoft(): string { return Skin.inkSoftColor(this.theme.inkSoft); }
  private cardsDark(): boolean { return Skin.isDarkBg(Skin.surfaceBg(this.theme.surface)); }
  private accentInk(): string { return this.cardsDark() ? '#FDBA74' : '#B45309'; }
  private range(n: number): number[] { const out: number[] = []; for (let i = 0; i < n; i++) { out.push(i); } return out; }
  private fill(t: string, a0: string, a1: string, a2: string): string {
    return t.split('{0}').join(a0).split('{1}').join(a1).split('{2}').join(a2);
  }

  private sync(): void {
    this.hand = this.st.hands[0].slice();
    this.aiCount = this.st.hands[1].length;
    this.stockN = this.st.stock.length;
    this.discardN = this.st.discard.length;
    this.discardTop = this.st.discard.length > 0 ? this.st.discard[this.st.discard.length - 1] : -1;
    this.turnV = this.st.turn; this.phaseV = this.st.phase;
    this.scoreYou = this.st.scoreYou; this.scoreAi = this.st.scoreAi;
    this.roundV = this.st.round; this.winnerV = this.st.winner;
    this.over = this.st.phase === 3;
    this.tickN += 1;
  }
  private applyState(ns: GrState): void { this.st = ns; this.sync(); }

  private statusLine(): string {
    if (this.phaseV === 3) { return this.winnerV === 0 ? TG('你赢了！') : TG('你输了'); }
    if (this.phaseV === 2) { return TG('分数') + ' ' + String(this.scoreYou) + ' : ' + String(this.scoreAi); }
    if (this.turnV === 0) { return this.phaseV === 0 ? TG('你的回合：摸一张牌') : TG('你的回合：弃牌或敲牌'); }
    return TG('电脑思考中…');
  }
  private scoreText(): string { return this.fill(TG('你 {0} · 电脑 {1} · 第 {2} 局'), String(this.scoreYou), String(this.scoreAi), String(this.roundV + 1)); }
  private countsText(): string { return this.fill(TG('牌堆 {0} · 弃牌堆 {1}'), String(this.stockN), String(this.discardN), ''); }
  private handDead(): number {
    if (this.hand.length === 11) { return grKnockInfo(this.hand).dead; }
    if (this.hand.length === 10) { return grEvalHand(this.hand).dead; }
    return 0;
  }
  private handTitle(): string { return TG('手牌') + ' · ' + this.fill(TG('余牌点数 {0}'), String(this.handDead()), '', ''); }
  private canTakeStock(): boolean { return !this.over && this.phaseV === 0 && this.turnV === 0 && this.stockN > 0; }
  private canTakeDiscard(): boolean { return !this.over && this.phaseV === 0 && this.turnV === 0 && this.discardN > 0; }
  private canPickCard(): boolean { return !this.over && this.phaseV === 1 && this.turnV === 0; }
  private canDiscard(): boolean { return this.canPickCard() && this.sel >= 0 && grHas(this.hand, this.sel); }
  private canKnock(): boolean { return this.canPickCard(); }

  private reset(): void {
    this.diff = GameDiff.of('gin_rummy');
    let sd: number = Date.now() % 2147483647;
    if (sd <= 0) { sd += 2147483647; }
    this.seed = sd;
    this.aiSalt = (sd % 100000) + 1;
    this.hintsLeft = grHintsOf(this.diff); this.hintsUsed = 0;
    this.sel = -1; this.revealMode = false; this.aiReveal = []; this.showHelp = false;
    this.lastEnd = grDrawEnd(0, 0);
    this.startedAt = Date.now();
    this.applyState(grNewGame(sd));
    this.msg = TG('凑顺子、刻子，余牌不超过 10 点即可敲牌；全部成组就是金拉米！');
    console.info('GIN_START diff=' + String(this.diff) + ' seed=' + String(sd) + ' target=100 hints=' + String(this.hintsLeft));
    if (this.st.turn === 1) { this.aiTurn(); }
  }

  private takeFrom(from: number): void {
    if (this.over || this.phaseV !== 0 || this.turnV !== 0) { return; }
    if (from === 0 && this.stockN <= 0) { return; }
    if (from === 1 && this.discardN <= 0) { return; }
    const card: number = from === 0 ? this.st.stock[this.st.stock.length - 1] : this.st.discard[this.st.discard.length - 1];
    const ns: GrState = grTake(this.st, from);
    if (ns === this.st) { return; }
    this.applyState(ns); this.sel = -1;
    this.msg = this.fill(TG('你摸到了 {0}。'), grLabel(card), '', '');
    console.info('GIN_DRAW who=you from=' + (from === 0 ? 'stock' : 'discard') + ' card=' + grLabel(card) + ' stock=' + String(ns.stock.length) + ' waste=' + String(ns.discard.length));
    Haptics.tap();
  }

  private tapCard(card: number): void {
    if (!this.canPickCard()) { return; }
    if (this.sel === card) { this.sel = -1; this.msg = TG('请选择要弃的牌。'); return; }
    this.sel = card;
    const d: number = grKeptDead(this.hand, card);
    this.msg = this.fill(TG('余牌点数 {0}'), String(d), '', '');
    Haptics.tick();
  }

  private discardSel(): void {
    if (!this.canDiscard()) { return; }
    const card: number = this.sel;
    const keptDead: number = grKeptDead(this.hand, card);
    const ns: GrState = grDiscard(this.st, card);
    this.sel = -1;
    this.applyState(ns);
    this.msg = this.fill(TG('你弃掉了 {0}，余牌 {1} 点。'), grLabel(card), String(keptDead), '');
    console.info('GIN_DISCARD who=you card=' + grLabel(card) + ' dead=' + String(keptDead) + ' stock=' + String(ns.stock.length) + ' waste=' + String(ns.discard.length));
    Haptics.tap();
    if (ns.phase === 2) { this.endDrawRound(); } else { this.aiTurn(); }
  }

  private knockNow(): void {
    if (this.over || this.phaseV !== 1 || this.turnV !== 0) { return; }
    const ki: GrKnockInfo = grKnockInfo(this.hand);
    const card: number = this.sel >= 0 && grHas(this.hand, this.sel) ? this.sel : ki.discard;
    const keptDead: number = grKeptDead(this.hand, card);
    if (keptDead > GR_KNOCK_MAX) { this.msg = TG('余牌超过 10 点，不能敲牌。'); Haptics.tick(); return; }
    const ko: GrKnockOut = grKnock(this.st, card);
    if (ko.end.knocker < 0) { return; }
    this.sel = -1;
    this.applyState(ko.st);
    this.afterKnock(ko.end, 'you', card);
  }

  private afterKnock(end: GrRoundEnd, who: string, card: number): void {
    if (end.kind === 2) {
      console.info('GIN_GIN who=' + who + ' card=' + grLabel(card) + ' dead=0');
    } else {
      console.info('GIN_KNOCK who=' + who + ' card=' + grLabel(card) + ' dead=' + String(end.knockerDead));
    }
    if (end.laid.length > 0) {
      let gained: number = 0; for (let i = 0; i < end.laid.length; i++) { gained += grVal(end.laid[i]); }
      console.info('GIN_LAYOFF n=' + String(end.laid.length) + ' gained=' + String(gained) + ' defenderDead=' + String(end.defenderDead));
    }
    console.info('GIN_ROUNDEND kind=' + (end.kind === 2 ? 'gin' : (end.kind === 3 ? 'undercut' : 'knock')) + ' knocker=' + (end.knocker === 0 ? 'you' : 'ai') + ' addYou=' + String(end.addYou) + ' addAi=' + String(end.addAi) + ' you=' + String(end.newYou) + ' ai=' + String(end.newAi) + ' round=' + String(this.st.round + 1) + ' winner=' + (end.winner === 0 ? 'you' : (end.winner === 1 ? 'ai' : '-')));
    this.finishRound(end);
  }

  private endDrawRound(): void {
    const end: GrRoundEnd = grDrawEnd(this.st.scoreYou, this.st.scoreAi);
    console.info('GIN_ROUNDEND kind=draw knocker=- addYou=0 addAi=0 you=' + String(this.st.scoreYou) + ' ai=' + String(this.st.scoreAi) + ' round=' + String(this.st.round + 1) + ' winner=-');
    this.finishRound(end);
  }

  private finishRound(end: GrRoundEnd): void {
    this.lastEnd = end;
    let rv: number[] = [];
    if (end.kind !== 0) {
      if (end.knocker === 1) {
        for (let i = 0; i < end.melds.length; i++) { for (let j = 0; j < end.melds[i].cards.length; j++) { rv.push(end.melds[i].cards[j]); } }
        for (let i = 0; i < end.deadCards.length; i++) { rv.push(end.deadCards[i]); }
      } else {
        rv = end.defHand.slice();
      }
      rv = grSortCards(rv);
    }
    this.aiReveal = rv;
    this.revealMode = end.kind !== 0;
    if (end.kind === 0) {
      this.msg = TG('牌堆摸完了，本局作平局。');
    } else if (end.kind === 2) {
      this.msg = end.knocker === 0 ? this.fill(TG('金拉米！全部成组，你得 {0} 分。'), String(end.addYou), '', '') : this.fill(TG('电脑金拉米！全部成组，电脑得 {0} 分。'), String(end.addAi), '', '');
    } else if (end.kind === 3) {
      if (end.knocker === 1) { this.msg = this.fill(TG('反敲成功！你 +{0} 分。'), String(end.addYou), '', ''); }
      else { this.msg = this.fill(TG('被反敲！电脑 +{0} 分。'), String(end.addAi), '', ''); }
    } else {
      this.msg = end.knocker === 0 ? this.fill(TG('本局你 +{0} 分。'), String(end.addYou), '', '') : this.fill(TG('本局电脑 +{0} 分。'), String(end.addAi), '', '');
    }
    if (end.winner >= 0) {
      this.msg = end.winner === 0 ? this.fill(TG('你赢了整场！{0} : {1}'), String(end.newYou), String(end.newAi), '') : this.fill(TG('电脑赢了整场。{0} : {1}'), String(end.newYou), String(end.newAi), '');
      LanRace.noteDone();
      const score: number = end.winner === 0 ? Math.max(20, 100 - 5 * this.hintsUsed) : 20;
      console.info('GIN_END winner=' + (end.winner === 0 ? 'you' : 'ai') + ' you=' + String(end.newYou) + ' ai=' + String(end.newAi) + ' hints=' + String(this.hintsUsed) + ' moves=' + String(this.st.round + 1) + ' diff=' + String(this.diff));
      if (!this.testing) { this.onFinish({ gameId: 'gin_rummy', solved: end.winner === 0, score: score, durationMs: Date.now() - this.startedAt }); }
    }
    Haptics.tap();
  }

  private aiTurn(): void {
    if (this.over || this.st.phase !== 0 || this.st.turn !== 1) { return; }
    this.msg = TG('电脑思考中…');
    setTimeout(() => {
      if (!this.over && this.st.phase === 0 && this.st.turn === 1) { this.aiStep(); }
    }, 650);
  }

  private aiStep(): void {
    const salt: number = this.aiSalt; this.aiSalt += 1;
    const from: number = grAiDrawChoice(this.st, this.diff, salt);
    const drawCard: number = from === 0 ? this.st.stock[this.st.stock.length - 1] : this.st.discard[this.st.discard.length - 1];
    const ns0: GrState = grTake(this.st, from);
    this.applyState(ns0);
    console.info('GIN_DRAW who=ai from=' + (from === 0 ? 'stock' : 'discard') + ' card=' + grLabel(drawCard) + ' stock=' + String(ns0.stock.length) + ' waste=' + String(ns0.discard.length));
    const act: GrAct = grAiAct(ns0, this.diff, salt + 1);
    if (act.knock) {
      const ko: GrKnockOut = grKnock(ns0, act.discard);
      if (ko.end.knocker < 0) {
        const nsx: GrState = grDiscard(ns0, act.discard);
        this.applyState(nsx);
        this.msg = this.fill(TG('电脑弃掉了 {0}。'), grLabel(act.discard), '', '');
        if (nsx.phase === 2) { this.endDrawRound(); }
        return;
      }
      this.applyState(ko.st);
      this.afterKnock(ko.end, 'ai', act.discard);
    } else {
      const keptDead: number = grKeptDead(ns0.hands[1], act.discard);
      const ns1: GrState = grDiscard(ns0, act.discard);
      this.applyState(ns1);
      console.info('GIN_DISCARD who=ai card=' + grLabel(act.discard) + ' dead=' + String(keptDead) + ' stock=' + String(ns1.stock.length) + ' waste=' + String(ns1.discard.length));
      this.msg = this.fill(TG('电脑弃掉了 {0}。'), grLabel(act.discard), '', '');
      if (ns1.phase === 2) { this.endDrawRound(); }
      Haptics.tick();
    }
  }

  private nextRound(): void {
    if (this.over || this.phaseV !== 2) { return; }
    let sd: number = (Date.now() % 2147483647) + this.roundV * 13 + 7;
    if (sd <= 0) { sd += 2147483647; }
    const ns: GrState = grNextRound(this.st, sd);
    this.sel = -1; this.revealMode = false; this.aiReveal = [];
    this.applyState(ns);
    this.msg = TG('凑顺子、刻子，余牌不超过 10 点即可敲牌；全部成组就是金拉米！');
    console.info('GIN_ROUND n=' + String(ns.round + 1) + ' starter=' + (ns.starter === 0 ? 'you' : 'ai') + ' you=' + String(ns.scoreYou) + ' ai=' + String(ns.scoreAi));
    Haptics.tap();
    if (ns.turn === 1) { this.aiTurn(); }
  }

  private hintNow(): void {
    if (this.over || this.turnV !== 0 || (this.phaseV !== 0 && this.phaseV !== 1)) { return; }
    if (this.hintsLeft <= 0) { this.msg = TG('提示次数用完了，靠你自己啦！'); this.tickN += 1; Haptics.tick(); return; }
    this.hintsLeft -= 1; this.hintsUsed += 1;
    const h: GrHint = grHintFor(this.st, this.diff);
    if (h.kind === 0) { this.msg = TG('提示：从牌堆摸一张。'); }
    else if (h.kind === 1) { this.msg = this.fill(TG('提示：拿走弃牌堆的 {0}。'), grLabel(h.card), '', ''); }
    else if (h.kind === 2) { this.sel = h.card; this.msg = this.fill(TG('提示：弃掉 {0}（余牌 {1} 点）。'), grLabel(h.card), String(h.dead), ''); }
    else if (h.kind === 3) { this.sel = h.card; this.msg = this.fill(TG('提示：可以敲牌，弃掉 {0}（余牌 {1} 点）。'), grLabel(h.card), String(h.dead), ''); }
    console.info('GIN_HINT kind=' + (h.kind === 0 ? 'stock' : (h.kind === 1 ? 'discard' : (h.kind === 2 ? 'discard_card' : 'knock'))) + ' card=' + (h.card >= 0 ? grLabel(h.card) : '-') + ' dead=' + String(h.dead) + ' hintsLeft=' + String(this.hintsLeft));
    Haptics.tick();
  }

  build() {
    Stack() {
      Scroll() {
        Column({ space: Space.xs }) {
          Row({ space: Space.xs }) {
            Image($r('app.media.gico_gin_rummy')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
            Text(TG('金拉米')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(1)
          }.width('100%').justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)

          Text(TG('顺子、刻子、低余牌——敲牌抢先拿到 100 分！')).fontSize(FontSize.sm).fontColor(this.accentInk()).textAlign(TextAlign.Center).width('100%').maxLines(2)

          Text(this.scoreText()).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.accentInk()).maxLines(1)

          Row({ space: 6 }) {
            Text(this.statusLine()).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.accentInk()).maxLines(1)
            Text('·').fontSize(FontSize.xs).fontColor(this.skSoft()).maxLines(1)
            Text(this.countsText()).fontSize(FontSize.xs).fontColor(this.skSoft()).maxLines(1)
          }.width('100%').justifyContent(FlexAlign.Center)

          Text(this.msg).fontSize(FontSize.sm).fontColor(this.skInk()).maxLines(2).textAlign(TextAlign.Center).width('100%').height(44)

          Row({ space: 4 }) {
            Button(TG('提示') + ' (' + String(this.hintsLeft) + ')').fontSize(FontSize.xs).fontWeight(FontWeight.Bold).padding({ left: 0, right: 0 })
              .backgroundColor(this.theme.surfaceAlt).fontColor(this.skInk()).height(34).layoutWeight(1)
              .enabled(!this.over && this.turnV === 0 && (this.phaseV === 0 || this.phaseV === 1)).onClick(() => { this.hintNow(); })
            Button(TG('重开')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).padding({ left: 0, right: 0 })
              .backgroundColor(this.theme.surfaceAlt).fontColor(this.skInk()).height(34).layoutWeight(1)
              .onClick(() => { Haptics.tap(); this.reset(); })
            Button(TG('怎么玩') + (this.showHelp ? ' ▴' : ' ▾')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).padding({ left: 0, right: 0 })
              .fontColor('#FFFFFF').backgroundColor(Palette.violet).height(34).layoutWeight(1)
              .onClick(() => { Haptics.tick(); this.showHelp = !this.showHelp; })
          }.width('100%')

          Row({ space: 4 }) {
            Text(TG('电脑')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.skSoft()).maxLines(1)
            if (this.revealMode && this.aiReveal.length > 0) {
              ForEach(this.aiReveal, (c: number, i: number) => {
                Text(grLabel(c)).fontSize(10).fontWeight(FontWeight.Bold).fontColor(grIsRed(c) ? '#DC2626' : '#1F2937')
                  .backgroundColor('#FFF7E6').padding({ left: 3, right: 3, top: 2, bottom: 2 }).borderRadius(4)
              }, (c: number, i: number) => 'ar' + String(c) + '_' + String(i) + '_' + String(this.tickN))
            } else {
              ForEach(this.range(this.aiCount), (i: number) => {
                Row().width(15).height(21).backgroundColor('#334155').borderRadius(3)
              }, (i: number) => 'ab' + String(i) + '_' + String(this.tickN))
            }
          }.width('100%').justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center).direction(Direction.Ltr).padding({ top: 2, bottom: 2 })

          Row({ space: 24 }) {
            Column({ space: 2 }) {
              Button(TG('摸牌')).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.skInk()).backgroundColor(this.theme.surfaceAlt)
                .height(46).width(104).borderRadius(10).border({ width: 1, color: '#00000022' })
                .enabled(this.canTakeStock()).onClick(() => { this.takeFrom(0); })
              Text(TG('牌堆') + ' ' + String(this.stockN)).fontSize(FontSize.xxs).fontColor(this.skSoft()).maxLines(1)
            }
            Column({ space: 2 }) {
              if (this.discardTop >= 0) {
                Button(grLabel(this.discardTop)).fontSize(FontSize.md).fontWeight(FontWeight.Bold).padding(0).height(46).width(68).borderRadius(8)
                  .fontColor(grIsRed(this.discardTop) ? '#DC2626' : '#1F2937').backgroundColor('#FFF7E6')
                  .border({ width: 2, color: '#00000033' })
                  .enabled(this.canTakeDiscard()).onClick(() => { this.takeFrom(1); })
              } else {
                Row().width(68).height(46).borderRadius(8).backgroundColor(this.theme.surfaceAlt).border({ width: 1, color: '#00000022' })
              }
              Text(TG('拿弃牌')).fontSize(FontSize.xxs).fontColor(this.skSoft()).maxLines(1)
            }
          }.width('100%').justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center).direction(Direction.Ltr)

          Text(this.handTitle()).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.skSoft()).maxLines(1)

          Column({ space: 4 }) {
            Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center }) {
              ForEach(this.hand, (c: number) => {
                Button(grLabel(c)).fontSize(12).fontWeight(FontWeight.Bold).padding(0).margin(3).height(62).width(45).borderRadius(8)
                  .fontColor(grIsRed(c) ? '#DC2626' : '#1F2937')
                  .backgroundColor(this.sel === c ? '#FDE68A' : '#FFF7E6')
                  .border({ width: this.sel === c ? 2 : 1, color: this.sel === c ? '#F59E0B' : '#00000033' })
                  .enabled(this.canPickCard()).onClick(() => { this.tapCard(c); })
              }, (c: number, i: number) => 'h' + String(c) + '_' + String(i) + '_' + String(this.tickN))
            }.width('100%').direction(Direction.Ltr)
          }.width('100%').padding({ top: 4, bottom: 4 }).backgroundColor(this.theme.surface).borderRadius(12)

          if (this.phaseV === 2 && !this.over) {
            Button(TG('下一局')).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor('#FFFFFF').backgroundColor('#2563EB').height(46).width('100%').borderRadius(10)
              .onClick(() => { this.nextRound(); })
          } else {
            Row({ space: 8 }) {
              Button(TG('弃牌')).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor('#FFFFFF').backgroundColor('#475569').height(46).layoutWeight(1).borderRadius(10)
                .enabled(this.canDiscard()).onClick(() => { this.discardSel(); })
              Button(TG('敲牌')).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor('#FFFFFF').backgroundColor('#B45309').height(46).layoutWeight(1).borderRadius(10)
                .enabled(this.canKnock()).onClick(() => { this.knockNow(); })
            }.width('100%')
          }

          if (this.over) {
            Button(TG('重开')).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.skInk()).backgroundColor(this.theme.surfaceAlt).height(38).width('100%').borderRadius(10)
              .onClick(() => { Haptics.tap(); this.reset(); })
          }

          if (this.showHelp) {
            Text(TG('规则：52 张牌，双方各 10 张，牌堆 31 张，弃牌堆 1 张。每回合先摸一张（牌堆顶，或弃牌堆顶），再弃一张。同花色连续的顺子或同点数的刻子可成组（顺子至少三张，A 只能当 1；刻子三张或四张）。敲牌：弃掉一张后余牌点数不超过 10 点即可敲牌；A 算 1 点，J、Q、K 都算 10 点。敲牌后电脑能把可接的牌贴到你的牌组上，再比较余牌：你的余牌更少则你得分 = 电脑余牌 − 你的余牌；电脑余牌更少或相同则反敲，电脑得分 = 你的余牌 − 电脑余牌 + 25。若敲牌后余牌为 0（全部成组）即金拉米：电脑不能贴牌，你得分 = 电脑余牌 + 25。先达到 100 分者赢得整场。轮到摸牌时牌堆为空则本局作平局。每局轮换先手。每用一次提示 −5 分；胜 = max(20, 100 − 5 × 提示次数)，负 = 20。'))
              .fontSize(FontSize.xxs).fontColor(this.skSoft()).textAlign(TextAlign.Center).maxLines(22)
          }
        }
        .width('100%').constraintSize({ maxWidth: 430 })
        .padding({ left: Space.md, right: Space.md, top: Space.xs, bottom: Space.sm })
        .alignItems(HorizontalAlign.Center)
      }
      .width('100%').height('100%').scrollBar(BarState.Off).edgeEffect(EdgeEffect.Spring).align(Alignment.Top)
    }
    .width('100%').height('100%')
  }

  // ───────── 自测 ─────────

  private runSelfTest(): void {
    this.testing = true;
    const t0: number = Date.now();
    // t1 牌编码/标签/牌值
    const t1: boolean = grLabel(0) === '♣A' && grLabel(12) === '♣K' && grLabel(37) === '♥Q' && grLabel(39) === '♠A' && grLabel(51) === '♠K' && grVal(0) === 1 && grVal(8) === 9 && grVal(9) === 10 && grVal(10) === 10 && grVal(12) === 10 && grSuit(22) === 1 && grRank(22) === 10 && grIsRed(13) && !grIsRed(0);
    // t2 最佳分组：顺子 ♣5-6-7 + 刻子 K，余牌 ♠2 ♠9 = 11
    const e2: GrEval = grEvalHand([4, 5, 6, 25, 38, 51, 40, 47]);
    const t2: boolean = e2.melds.length === 2 && e2.dead === 11 && e2.deadCards.length === 2 && e2.deadCards[0] === 40 && e2.deadCards[1] === 47 && e2.melds[0].kind === 2 && e2.melds[1].kind === 1;
    // t3 顺子边界：A-2-3 合法、Q-K-A 非法、J-Q-K 合法、K-A-2 非法
    const e3a: GrEval = grEvalHand([0, 1, 2]);
    const e3b: GrEval = grEvalHand([37, 38, 26]);
    const e3c: GrEval = grEvalHand([36, 37, 38]);
    const e3d: GrEval = grEvalHand([51, 39, 40]);
    const t3: boolean = e3a.dead === 0 && e3a.melds.length === 1 && e3b.dead === 21 && e3b.melds.length === 0 && e3c.dead === 0 && e3c.melds.length === 1 && e3d.dead === 13 && e3d.melds.length === 0;
    // t4 敲牌资格：金拉米手、恰 10 点可敲、不可敲手
    const ki4a: GrKnockInfo = grKnockInfo([0, 1, 2, 17, 18, 19, 20, 21, 34, 47, 51]);
    const ki4b: GrKnockInfo = grKnockInfo([4, 5, 6, 15, 25, 27, 37, 38, 39, 42, 51]);
    const ki4c: GrKnockInfo = grKnockInfo([1, 4, 5, 13, 21, 22, 29, 37, 41, 43, 44]);
    const t4: boolean = ki4a.gin === true && ki4a.dead === 0 && ki4a.discard === 51 && ki4a.canKnock === true && ki4b.gin === false && ki4b.dead === 10 && ki4b.discard === 37 && ki4b.canKnock === true && ki4c.canKnock === false && ki4c.dead === 51 && ki4c.discard === 22;
    // t5 贴牌：♣4、♣8 延长 ♣5-6-7；♣K 补刻子；余 ♦5 ♠2 = 7
    const m5: GrMeld[] = [{ kind: 2, cards: [4, 5, 6] }, { kind: 1, cards: [25, 38, 51] }];
    const ly5: GrLayoff = grLayoffOptimize([3, 7, 12, 17, 40], m5);
    const t5: boolean = ly5.gained === 22 && ly5.remaining === 7 && ly5.laid.length === 3 && ly5.laid[0] === 3 && ly5.laid[1] === 7 && ly5.laid[2] === 12;
    // t6 seed 12345 发牌
    const g6: GrState = grNewGame(12345);
    let yh: string = ''; for (let i = 0; i < g6.hands[0].length; i++) { yh += (i > 0 ? ' ' : '') + grLabel(g6.hands[0][i]); }
    let ah: string = ''; for (let i = 0; i < g6.hands[1].length; i++) { ah += (i > 0 ? ' ' : '') + grLabel(g6.hands[1][i]); }
    const t6: boolean = g6.stock.length === 31 && g6.discard.length === 1 && g6.turn === 0 && g6.starter === 0 && grLabel(g6.discard[0]) === '♣2' && grLabel(g6.stock[30]) === '♣A' && yh === '♣8 ♦3 ♦6 ♦J ♦K ♥4 ♠3 ♠6 ♠7 ♠J' && ah === '♣5 ♣10 ♣J ♦4 ♦9 ♥3 ♥9 ♥Q ♠2 ♠8';
    // t7 结算：普通敲牌 / 贴牌后普通 / 反敲 / 金拉米 / 到线
    const r7a: GrRoundEnd = grKnockResolve([4, 5, 6, 15, 25, 27, 37, 38, 39, 42, 51], 37, [2, 12, 19, 22, 28, 33, 35, 43, 47, 48], 0, 0, 0);
    const r7b: GrRoundEnd = grKnockResolve([4, 5, 6, 34, 35, 36, 2, 15, 41, 25, 40], 25, [7, 8, 9, 18, 19, 20, 39, 26, 13, 51], 0, 0, 0);
    const r7c: GrRoundEnd = grKnockResolve([4, 5, 6, 15, 25, 27, 37, 38, 39, 42, 51], 37, [3, 2, 1, 0, 7, 8, 9, 10, 40, 14], 0, 0, 0);
    const r7d: GrRoundEnd = grKnockResolve([0, 1, 2, 17, 18, 19, 20, 21, 34, 47, 51], 51, [7, 8, 9, 25, 27, 38, 40, 43, 44, 50], 0, 0, 0);
    const r7e: GrRoundEnd = grKnockResolve([4, 5, 6, 15, 25, 27, 37, 38, 39, 42, 51], 37, [2, 12, 19, 22, 28, 33, 35, 43, 47, 48], 0, 95, 0);
    const t7: boolean = r7a.kind === 1 && r7a.addYou === 25 && r7a.addAi === 0 && r7a.knockerDead === 10 && r7a.defenderDead === 35 && r7a.laid.length === 1 && r7b.kind === 1 && r7b.addYou === 8 && r7b.addAi === 0 && r7b.laid.length === 3 && r7c.kind === 3 && r7c.addYou === 0 && r7c.addAi === 34 && r7d.kind === 2 && r7d.addYou === 70 && r7d.addAi === 0 && r7e.newYou === 120 && r7e.winner === 0;
    // t8 AI 单步决策（轻量：不做整局模拟，避免 UI 线程被长计算阻塞）
    const stA: GrState = { hands: [[], [4, 5, 6, 15, 25, 27, 37, 38, 39, 42, 51]], stock: [0], discard: [], turn: 1, phase: 1, round: 0, starter: 0, scoreYou: 0, scoreAi: 0, winner: -1, lastKind: -1 };
    const a8n: GrAct = grAiAct(stA, 1, 1);
    const a8h: GrAct = grAiAct(stA, 2, 1);
    const a8e: GrAct = grAiAct(stA, 0, 1);
    const stB: GrState = { hands: [[], [1, 4, 5, 13, 21, 22, 29, 37, 41, 43, 44]], stock: [0], discard: [], turn: 1, phase: 1, round: 0, starter: 0, scoreYou: 0, scoreAi: 0, winner: -1, lastKind: -1 };
    const b8n: GrAct = grAiAct(stB, 1, 1);
    const b8h: GrAct = grAiAct(stB, 2, 1);
    const stC: GrState = { hands: [[], [4, 5, 6, 15, 25, 27, 38, 41, 42, 51]], stock: [0], discard: [3], turn: 1, phase: 0, round: 0, starter: 0, scoreYou: 0, scoreAi: 0, winner: -1, lastKind: -1 };
    const c8n: number = grAiDrawChoice(stC, 1, 1);
    const c8h: number = grAiDrawChoice(stC, 2, 1);
    const stD: GrState = { hands: [[], [4, 5, 6, 25, 38, 51, 27, 15, 39, 42]], stock: [0], discard: [37], turn: 1, phase: 0, round: 0, starter: 0, scoreYou: 0, scoreAi: 0, winner: -1, lastKind: -1 };
    const d8n: number = grAiDrawChoice(stD, 1, 1);
    const d8h: number = grAiDrawChoice(stD, 2, 1);
    let t8: boolean = a8n.knock === true && a8n.discard === 37 && a8h.knock === true && a8h.discard === 37 && a8e.knock === true && a8e.discard === 37 && b8n.knock === false && b8n.discard === 22 && b8h.knock === false && b8h.discard === 37 && c8n === 1 && c8h === 1 && d8n === 0 && d8h === 1;
    const ok: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8;
    console.info('GINTEST self=' + (ok ? 'PASS' : 'FAIL') + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4) + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8) + ' ms=' + String(Date.now() - t0));
    this.testing = false;
  }
}
