/**
 * #443 鬼手棋 Onitama（卡牌驱动的 5×5 现代二人抽象棋，原创原生实现）
 *
 * 规则（依据 Onitama 官方规则书与公开规则页，本应用明确边界）：
 *   · 棋盘 5×5 = 25 格（idx = r*5 + c）。棋子码：1 你·学徒，2 你·宗师，3 电脑·学徒，4 电脑·宗师。
 *     你（红方，ME）开局占底线整行：宗师居中（22 号位，即你的「庙门」Temple），学徒在 20/21/23/24；
 *     电脑（蓝方，AI）占顶行：宗师居中（2 号位，敌庙），学徒在 0/1/3/4。宗师与学徒走法完全相同。
 *   · 全副 16 张走法卡（虎/龙/蛙/兔/蟹/象/鹅/鸡/猴/螳螂/马/牛/鹤/猪/鳗/蛇），每张含 2–4 个相对位移（前, 侧）；
 *     「前」朝对手（你向上、电脑向下），「侧」为持牌者右手。每局随机抽 5 张：双方各持 2 张，第 5 张为公开的「换牌」。
 *     换牌的印色决定先手：红印（1）你先走，蓝印（2）电脑先走（红蓝各 8 张）。
 *   · 回合：选一张手牌，按卡面把己方任意一子跳到相对位置（可越子，中间有子不挡路）；不能落己子或出界，
 *     落敌子即吃掉。走完后用过的卡成为新「换牌」，自己拿起旧换牌入入手牌 → 5 张牌在双方间轮转。
 *     若两张牌都无法让任何棋子合法移动，仍必须选一张换出并跳过回合（学名 zugzwang），不能主动停着。
 *   · 胜负：石之道 = 吃掉对方宗师（任何棋子均可）；流之道 = 己方宗师走到对方庙门（对手宗师初始格，学徒到庙不算）；
 *     一步同时吃宗师并踩庙门仍记石之道。无将军提醒。
 *   · 和棋（本应用约定）：完整局面（棋盘 + 双方手牌 + 换牌 + 行棋方）第三次出现判和；连续 40 轮（80 半回合）无吃子判和。
 *   · 难度（只影响电脑搜索与提示次数，AI 只从合法着法里选，不作弊）：
 *     简单 = 1 层静态评估前三随机（60/25/15），提示 3 次；普通 = 迭代加深最多 3 层（800ms），提示 2 次；
 *     困难 = 迭代加深最多 5 层（1500ms），提示 1 次；提示搜索 2/3 层（700ms，确定性窄窗）。
 *   · 计分：胜 100 / 和 40 / 负 20，每提示 −5，最低 20。
 *   · 与 RC780/RC782 同机制：AI 档根节点对使局面第 2/3 次重现的着法施加和棋惩罚（−250 / −50），优先求变。
 * 规则 / 搜索 / 绘制 / 提示 / 自测均为原创原生实现（Python 原型 out/verify/rc784/onitama_ref.py 先行校验）。
 */
import { FontSize, Space, Theme } from '../core/Design';
import { Skin } from '../core/Skin';
import { Haptics } from '../core/Haptics';
import { TG, TG2, TG4 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';

const ON_N: number = 25;
const ON_ME: number = 1;
const ON_AI: number = 2;
const ON_MATE: number = 100000;
const ON_INF: number = 1000000000;
const ON_MAXPLY: number = 80;
const ON_W: number = 312;
const ON_H: number = 384;
const ON_X0: number = 10;
const ON_Y0: number = 88;
const ON_CELL: number = 40;
/** 卡牌几何：电脑手牌 2 张（上方）、换牌 1 张（棋盘右侧）、你的手牌 2 张（下方，可点选） */
const ON_AI_CY: number = 16;
const ON_AI_CH: number = 60;
const ON_AI_CW: number = 78;
const ON_AI_CX0: number = 75;
const ON_AI_CX1: number = 159;
const ON_SIDE_CX: number = 224;
const ON_SIDE_CY: number = 152;
const ON_SIDE_CW: number = 76;
const ON_SIDE_CH: number = 64;
const ON_MY_CY: number = 306;
const ON_MY_CH: number = 70;
const ON_MY_CW: number = 96;
const ON_MY_CX0: number = 48;
const ON_MY_CX1: number = 168;

/** 走法卡：id / 文案 key / 印色（1=红方你，2=蓝方电脑；换牌的印色决定先手）/ 位移（前, 侧）交替 */
interface OnCard { id: number; key: string; stamp: number; mv: number[]; }
const ON_CARDS: OnCard[] = [
  { id: 0, key: '走法卡·虎', stamp: 2, mv: [2, 0, -1, 0] },
  { id: 1, key: '走法卡·龙', stamp: 1, mv: [1, -2, 1, 2, -1, -1, -1, 1] },
  { id: 2, key: '走法卡·蛙', stamp: 1, mv: [0, -2, 1, -1, -1, 1] },
  { id: 3, key: '走法卡·兔', stamp: 2, mv: [0, 2, 1, 1, -1, -1] },
  { id: 4, key: '走法卡·蟹', stamp: 2, mv: [1, 0, 0, -2, 0, 2] },
  { id: 5, key: '走法卡·象', stamp: 1, mv: [1, -1, 1, 1, 0, -1, 0, 1] },
  { id: 6, key: '走法卡·鹅', stamp: 2, mv: [1, -1, 0, -1, 0, 1, -1, 1] },
  { id: 7, key: '走法卡·鸡', stamp: 1, mv: [1, 1, 0, 1, 0, -1, -1, -1] },
  { id: 8, key: '走法卡·猴', stamp: 2, mv: [1, -1, 1, 1, -1, -1, -1, 1] },
  { id: 9, key: '走法卡·螳螂', stamp: 1, mv: [1, -1, 1, 1, -1, 0] },
  { id: 10, key: '走法卡·马', stamp: 1, mv: [1, 0, 0, -1, -1, 0] },
  { id: 11, key: '走法卡·牛', stamp: 2, mv: [1, 0, 0, 1, -1, 0] },
  { id: 12, key: '走法卡·鹤', stamp: 2, mv: [1, 0, -1, -1, -1, 1] },
  { id: 13, key: '走法卡·猪', stamp: 1, mv: [1, 0, 0, -1, 0, 1] },
  { id: 14, key: '走法卡·鳗', stamp: 2, mv: [1, -1, -1, -1, 0, 1] },
  { id: 15, key: '走法卡·蛇', stamp: 1, mv: [1, 1, -1, 1, 0, -1] },
];

interface OnState { b: number[]; mh: number[]; ah: number[]; side: number; turn: number; }
interface OnMove { card: number; from: number; to: number; cap: number; }
interface OnPick { mv: OnMove; value: number; nodes: number; depth: number; }
interface OnSc { nodes: number; t0: number; limit: number; aborted: boolean; }

let onRepKeys: string[] = [];

function onWho(v: number): number { return v === 1 || v === 2 ? ON_ME : (v === 3 || v === 4 ? ON_AI : 0); }
function onIsMaster(v: number): boolean { return v === 2 || v === 4; }

function onEmpty(): number[] {
  const b: number[] = [];
  for (let i = 0; i < ON_N; i++) { b.push(0); }
  return b;
}

function onInitBoard(): number[] {
  const b: number[] = onEmpty();
  b[20] = 1; b[21] = 1; b[22] = 2; b[23] = 1; b[24] = 1;
  b[0] = 3; b[1] = 3; b[2] = 4; b[3] = 3; b[4] = 3;
  return b;
}

function onCount(b: number[], who: number): number {
  let n: number = 0;
  for (let i = 0; i < ON_N; i++) { if (onWho(b[i]) === who) { n += 1; } }
  return n;
}

function onSt(b: number[], mh: number[], ah: number[], side: number, turn: number): OnState {
  return { b: b, mh: mh, ah: ah, side: side, turn: turn };
}

/** 随机发 5 张：你的 2 张 / 电脑的 2 张 / 换牌 1 张 */
function onDeal(): number[] {
  const pool: number[] = [];
  for (let i = 0; i < 16; i++) { pool.push(i); }
  for (let i = 15; i > 0; i--) {
    const j: number = Math.floor(Math.random() * (i + 1));
    const t: number = pool[i]; pool[i] = pool[j]; pool[j] = t;
  }
  return [pool[0], pool[1], pool[2], pool[3], pool[4]];
}

/** 按卡面求某子落点（不含己子格；可越子） */
function onTargets(st: OnState, who: number, card: number, frm: number): number[] {
  const out: number[] = [];
  if (frm < 0 || frm >= ON_N) { return out; }
  const v: number = st.b[frm];
  if (v === 0 || onWho(v) !== who) { return out; }
  const d: number = who === ON_ME ? 1 : -1;
  const r: number = Math.floor(frm / 5);
  const c: number = frm % 5;
  const mv: number[] = ON_CARDS[card].mv;
  for (let j = 0; j < mv.length; j += 2) {
    const rr: number = r - mv[j] * d;
    const cc: number = c + mv[j + 1] * d;
    if (rr < 0 || rr > 4 || cc < 0 || cc > 4) { continue; }
    const t: number = rr * 5 + cc;
    if (onWho(st.b[t]) === who) { continue; }
    out.push(t);
  }
  return out;
}

/** 某张手牌在当前局面的全部常规着法（供自动选牌 / 无子可动判定） */
function onCardMoves(st: OnState, card: number): OnMove[] {
  const out: OnMove[] = [];
  const who: number = st.turn;
  for (let i = 0; i < ON_N; i++) {
    if (onWho(st.b[i]) !== who) { continue; }
    const ts: number[] = onTargets(st, who, card, i);
    for (let k = 0; k < ts.length; k++) { out.push({ card: card, from: i, to: ts[k], cap: st.b[ts[k]] }); }
  }
  return out;
}

/** 全部合法着法；若两张牌都动不了任何棋子 → 返回两张「换牌跳过」（from=-1,to=-1） */
function onGenMoves(st: OnState): OnMove[] {
  const out: OnMove[] = [];
  const hand: number[] = st.turn === ON_ME ? st.mh : st.ah;
  for (let h = 0; h < hand.length; h++) {
    const cm: OnMove[] = onCardMoves(st, hand[h]);
    for (let k = 0; k < cm.length; k++) { out.push(cm[k]); }
  }
  if (out.length === 0) {
    for (let h = 0; h < hand.length; h++) { out.push({ card: hand[h], from: -1, to: -1, cap: 0 }); }
  }
  return out;
}

/** 走一步（或用换牌跳过）后的新状态：棋盘更新 + 卡牌轮转（用过的牌成为换牌，旧换牌入手牌） */
function onApply(st: OnState, mv: OnMove): OnState {
  const nb: number[] = st.b.slice();
  if (mv.from >= 0) { nb[mv.to] = nb[mv.from]; nb[mv.from] = 0; }
  let mh: number[] = st.mh.slice();
  let ah: number[] = st.ah.slice();
  let side: number = st.side;
  let turn: number = st.turn;
  if (turn === ON_ME) {
    const other: number = mh[0] === mv.card ? mh[1] : mh[0];
    mh = [other, side];
    side = mv.card;
    turn = ON_AI;
  } else {
    const other: number = ah[0] === mv.card ? ah[1] : ah[0];
    ah = [other, side];
    side = mv.card;
    turn = ON_ME;
  }
  return { b: nb, mh: mh, ah: ah, side: side, turn: turn };
}

/** 走后是否立即获胜：1 石之道（吃对方宗师）；2 流之道（己方宗师入敌庙）；0 未结束 */
function onWinAfter(st: OnState, mv: OnMove): number {
  if (mv.from < 0) { return 0; }
  const who: number = st.turn;
  if (mv.cap === (who === ON_ME ? 4 : 2)) { return 1; }
  if (st.b[mv.from] === (who === ON_ME ? 2 : 4) && mv.to === (who === ON_ME ? 2 : 22)) { return 2; }
  return 0;
}

function onPosKey(st: OnState): string {
  let s: string = '';
  for (let i = 0; i < ON_N; i++) { s += String(st.b[i]); }
  const m0: number = Math.min(st.mh[0], st.mh[1]);
  const m1: number = Math.max(st.mh[0], st.mh[1]);
  const a0: number = Math.min(st.ah[0], st.ah[1]);
  const a1: number = Math.max(st.ah[0], st.ah[1]);
  return s + '|' + String(st.turn) + '|' + String(m0) + ',' + String(m1) + '|' + String(a0) + ',' + String(a1) + '|' + String(st.side);
}

/** 静态评估（返回相对于 st.turn 的分值）：学徒 100 + 前进步数×3 + 中路 2；宗师靠近敌庙每步 6 */
function onEval(st: OnState): number {
  const b: number[] = st.b;
  let adv: number = 0;
  for (let i = 0; i < ON_N; i++) {
    const v: number = b[i];
    if (v === 0) { continue; }
    const r: number = Math.floor(i / 5);
    const c: number = i % 5;
    const mid: number = c >= 1 && c <= 3 ? 2 : 0;
    if (v === 1) { adv += 100 + (4 - r) * 3 + mid; }
    else if (v === 3) { adv -= 100 + r * 3 + mid; }
    else if (v === 2) { adv += (4 - Math.max(r, Math.abs(c - 2))) * 6; }
    else { adv -= (4 - Math.max(4 - r, Math.abs(c - 2))) * 6; }
  }
  return st.turn === ON_ME ? adv : -adv;
}

function onOrderKey(mv: OnMove): number {
  if (mv.cap === 2 || mv.cap === 4) { return 3; }
  if (mv.cap !== 0) { return 2; }
  return 0;
}

function onSortMoves(ms: OnMove[]): OnMove[] {
  const out: OnMove[] = ms.slice();
  for (let i = 1; i < out.length; i++) {
    const cur: OnMove = out[i];
    let j: number = i - 1;
    while (j >= 0 && onOrderKey(out[j]) < onOrderKey(cur)) { out[j + 1] = out[j]; j -= 1; }
    out[j + 1] = cur;
  }
  return out;
}

function onOrderFirst(moves: OnMove[], first: OnMove, jitterTie: boolean): OnMove[] {
  const out: OnMove[] = [];
  out.push(first);
  for (let i = 0; i < moves.length; i++) {
    if (moves[i].card !== first.card || moves[i].from !== first.from || moves[i].to !== first.to) { out.push(moves[i]); }
  }
  for (let i = 2; i < out.length; i++) {
    const cur: OnMove = out[i];
    let j: number = i - 1;
    while (j >= 1 && onOrderKey(out[j]) < onOrderKey(cur)) { out[j + 1] = out[j]; j -= 1; }
    out[j + 1] = cur;
  }
  if (jitterTie) {
    for (let k = out.length - 1; k > 1; k--) {
      const j2: number = 1 + Math.floor(Math.random() * k);
      const tmp: OnMove = out[k]; out[k] = out[j2]; out[j2] = tmp;
    }
  }
  return out;
}

function onNegamax(st: OnState, depth: number, alphaIn: number, betaIn: number, sc: OnSc): number {
  sc.nodes += 1;
  if ((sc.nodes & 31) === 0 && Date.now() - sc.t0 > sc.limit) { sc.aborted = true; return 0; }
  if (depth <= 0) { return onEval(st); }
  const ms: OnMove[] = onSortMoves(onGenMoves(st));
  let alpha: number = alphaIn;
  let best: number = -ON_INF;
  for (let i = 0; i < ms.length; i++) {
    const mv: OnMove = ms[i];
    const w: number = onWinAfter(st, mv);
    let v: number = 0;
    if (w > 0) { v = ON_MATE - depth; }
    else { v = -onNegamax(onApply(st, mv), depth - 1, -betaIn, -alpha, sc); }
    if (sc.aborted) { return best > -ON_INF ? best : 0; }
    if (v > best) { best = v; }
    if (best > alpha) { alpha = best; }
    if (alpha >= betaIn) { break; }
  }
  return best;
}

/** 迭代加深（根层全窗口精确值 + 同分随机）：提示走 jitterTie=false（确定性窄窗）；AI 走 jitterTie=true + 重复惩罚 */
function onIterDeep(st: OnState, maxd: number, limitMs: number, jitterTie: boolean): OnPick {
  const moves: OnMove[] = onGenMoves(st);
  if (moves.length === 0) { return { mv: { card: -1, from: -1, to: -1, cap: 0 }, value: -ON_MATE, nodes: 0, depth: 0 }; }
  let ordered: OnMove[] = onSortMoves(moves);
  if (jitterTie) {
    for (let k = ordered.length - 1; k > 1; k--) {
      const j: number = 1 + Math.floor(Math.random() * k);
      const tmp: OnMove = ordered[k]; ordered[k] = ordered[j]; ordered[j] = tmp;
    }
  }
  const sc: OnSc = { nodes: 0, t0: Date.now(), limit: limitMs, aborted: false };
  let best: OnMove = ordered[0];
  let bestV: number = -ON_INF;
  let reached: number = 0;
  for (let d = 1; d <= maxd; d++) {
    let alpha: number = -ON_INF;
    let localBest: OnMove = ordered[0];
    let localV: number = -ON_INF;
    let complete: boolean = true;
    for (let i = 0; i < ordered.length; i++) {
      const mv: OnMove = ordered[i];
      const w: number = onWinAfter(st, mv);
      const nb: OnState = onApply(st, mv);
      let v: number = 0;
      if (w > 0) { v = ON_MATE - d; }
      else { v = -onNegamax(nb, d - 1, -ON_INF, jitterTie ? ON_INF : -alpha, sc); }
      if (sc.aborted) { complete = false; break; }
      if (jitterTie && onRepKeys.length > 0 && v < ON_MATE - 1000) {
        const childKey: string = onPosKey(nb);
        let seen: number = 0;
        for (let q = 0; q < onRepKeys.length; q++) { if (onRepKeys[q] === childKey) { seen += 1; } }
        if (seen >= 2) { v = -250; } else if (seen === 1) { v = v - 50; }
      }
      if (v > localV || (jitterTie && v === localV && v > -ON_INF && Math.random() < 0.5)) { localV = v; localBest = mv; }
      if (v > alpha) { alpha = v; }
    }
    if (complete) {
      best = localBest; bestV = localV; reached = d;
      ordered = onOrderFirst(moves, best, jitterTie);
      if (bestV >= ON_MATE - 100) { break; }
    } else { break; }
  }
  return { mv: best, value: bestV, nodes: sc.nodes, depth: reached };
}

/** 简单档：1 层静态评估，前三名按 60/25/15 随机 */
function onEasyPick(st: OnState): OnPick {
  const moves: OnMove[] = onGenMoves(st);
  if (moves.length === 0) { return { mv: { card: -1, from: -1, to: -1, cap: 0 }, value: -ON_MATE, nodes: 0, depth: 0 }; }
  const idx: number[] = [];
  const vals: number[] = [];
  for (let i = 0; i < moves.length; i++) {
    const mv: OnMove = moves[i];
    const w: number = onWinAfter(st, mv);
    const v: number = w > 0 ? ON_MATE - 1 : -onEval(onApply(st, mv));
    idx.push(i); vals.push(v);
    let j: number = idx.length - 1;
    while (j > 0 && vals[j] > vals[j - 1]) {
      const ti: number = idx[j - 1]; idx[j - 1] = idx[j]; idx[j] = ti;
      const tv: number = vals[j - 1]; vals[j - 1] = vals[j]; vals[j] = tv;
      j -= 1;
    }
  }
  const top: number = Math.min(3, idx.length);
  let slot: number = 0;
  if (top >= 3) { const r: number = Math.random(); slot = r < 0.6 ? 0 : (r < 0.85 ? 1 : 2); }
  else if (top === 2) { slot = Math.random() < 0.75 ? 0 : 1; }
  return { mv: moves[idx[slot]], value: vals[slot], nodes: moves.length, depth: 1 };
}

function onChooseAi(st: OnState, level: number): OnPick {
  if (level <= 0) { return onEasyPick(st); }
  if (level === 1) { return onIterDeep(st, 3, 800, true); }
  return onIterDeep(st, 5, 1500, true);
}

function onHasMove(ms: OnMove[], mv: OnMove): boolean {
  for (let i = 0; i < ms.length; i++) {
    if (ms[i].card === mv.card && ms[i].from === mv.from && ms[i].to === mv.to) { return true; }
  }
  return false;
}

@Component
export struct GOnitama {
  @StorageProp('lang') langCode: string = 'zh';
  @StorageProp('skin') private skinRev: string = 'classic';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private board: number[] = onInitBoard();
  @State private myHand: number[] = [0, 5];
  @State private aiHand: number[] = [1, 2];
  @State private sideCard: number = 3;
  @State private turn: number = ON_ME;
  @State private selectedCard: number = -1;
  @State private selectedPiece: number = -1;
  @State private hintCard: number = -1;
  @State private hintFrom: number = -1;
  @State private hintTo: number = -1;
  @State private hintsMax: number = 2;
  @State private hintsLeft: number = 2;
  @State private over: boolean = false;
  @State private outcome: number = 0;
  @State private msgKey: string = '';
  @State private msgCard: number = -1;
  @State private msgN: number = 0;
  @State private whyKey: string = '';
  @State private whyDepth: number = 0;
  @State private whyMy: number = 0;
  @State private whyAi: number = 0;

  private diff: number = 1;
  private startedAt: number = 0;
  private testing: boolean = false;
  private seq: number = 0;
  private movesPlayed: number = 0;
  private posSeen: string[] = [];
  private noCap: number = 0;
  private ready: boolean = false;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));

  aboutToAppear(): void {
    LanRace.noteStart();
    this.reset();
    setTimeout(() => { this.runSelfTest(); }, 80);
  }

  aboutToDisappear(): void { this.seq += 1; }

  onRestart(): void { this.seq += 1; this.reset(); }

  // ───────── 配置 / 计分 ─────────

  private hintsOf(diff: number): number { return diff <= 0 ? 3 : (diff === 1 ? 2 : 1); }
  private hintDepth(): number { return this.diff >= 2 ? 3 : 2; }
  private scoreNow(): number { return Math.max(20, 100 - 5 * (this.hintsMax - this.hintsLeft)); }
  private scoreFor(outcome: number, hintsUsed: number): number {
    const base: number = outcome === 1 ? 100 : (outcome === 0 ? 40 : 20);
    return Math.max(20, base - 5 * hintsUsed);
  }
  private myPieces(): number { return onCount(this.board, ON_ME); }
  private aiPieces(): number { return onCount(this.board, ON_AI); }
  private st(): OnState { return { b: this.board, mh: this.myHand, ah: this.aiHand, side: this.sideCard, turn: this.turn }; }

  // ───────── 皮肤取色 ─────────

  private skSurface(): string { return Skin.surfaceBg(this.theme.surface); }
  private skPanel(): string { return Skin.altBg(this.theme.surfaceAlt); }
  private cardsDark(): boolean { return Skin.isDarkBg(this.skSurface()); }
  private skInk(): string { return Skin.inkColor(this.theme.ink); }
  private skSoft(): string { return Skin.inkSoftColor(this.theme.inkSoft); }
  private accentInk(): string { return this.cardsDark() ? '#C4B5FD' : '#6D28D9'; }
  private youColor(): string { return this.cardsDark() ? '#F87171' : '#DC2626'; }
  private youInner(): string { return this.cardsDark() ? '#FECACA' : '#FEE2E2'; }
  private aiColor(): string { return this.cardsDark() ? '#60A5FA' : '#2563EB'; }
  private aiInner(): string { return this.cardsDark() ? '#BFDBFE' : '#DBEAFE'; }
  private selColor(): string { return this.cardsDark() ? '#34D399' : '#059669'; }
  private stepColor(): string { return this.cardsDark() ? '#38BDF8' : '#0284C7'; }
  private capColor(): string { return this.cardsDark() ? '#FB7185' : '#E11D48'; }
  private hintFromColor(): string { return this.cardsDark() ? '#22D3EE' : '#0891B2'; }
  private lineColor(): string { return this.cardsDark() ? '#4B5A78' : '#C9B79C'; }
  private dotColor(): string { return this.cardsDark() ? '#64748B' : '#B9A88C'; }

  // ───────── 文案（只存语义 key，build 时实时本地化） ─────────

  private say(key: string, card: number = -1, n: number = 0): void { this.msgKey = key; this.msgCard = card; this.msgN = n; this.clearWhy(); }
  private clearWhy(): void { this.whyKey = ''; this.whyDepth = 0; this.whyMy = 0; this.whyAi = 0; }
  private clearHint(): void { this.hintCard = -1; this.hintFrom = -1; this.hintTo = -1; }
  /** 卡名/画布标签的本地化文案：zh 的 DICT key 带「走法卡·」前缀（避撞键），显示时剥掉；其它语言译文本就是纯词 */
  private plainKey(key: string): string {
    const n: string = TG(key);
    if (n.length > 4 && n.substring(0, 4) === '走法卡·') { return n.substring(4); }
    return n;
  }
  private cardName(cardId: number): string { return this.plainKey(ON_CARDS[cardId].key); }
  private sayText(): string {
    const hasCard: boolean = this.msgCard >= 0 && this.msgKey.indexOf('{0}') >= 0;
    const hasN: boolean = this.msgN > 0 && this.msgKey.indexOf('{1}') >= 0;
    if (hasCard && hasN) { return TG2(this.msgKey, this.cardName(this.msgCard), this.msgN); }
    if (hasCard) { return TG2(this.msgKey, this.cardName(this.msgCard)); }
    if (hasN) { return TG2(this.msgKey, this.msgN); }
    return TG(this.msgKey);
  }
  private passLabel(card: number): string { return TG2('换出「{0}」并跳过', this.cardName(card)); }

  /** 人类回合且两张手牌都动不了任何棋子 → 必须换牌跳过（zugzwang） */
  private passMode(): boolean {
    if (this.over || this.testing || this.turn !== ON_ME) { return false; }
    const st: OnState = this.st();
    if (onCardMoves(st, this.myHand[0]).length > 0) { return false; }
    if (onCardMoves(st, this.myHand[1]).length > 0) { return false; }
    return true;
  }
  private hintUsable(): boolean {
    if (this.over || this.testing || this.turn !== ON_ME || this.hintsLeft <= 0) { return false; }
    return !this.passMode();
  }
  private statusText(): string {
    if (this.over) { return TG('对局结束'); }
    if (this.turn === ON_AI) { return TG('电脑思考中…'); }
    return TG('你的回合');
  }

  // ───────── 生命周期 / 回合 ─────────

  private reset(): void {
    this.diff = this.testing ? 1 : GameDiff.of('onitama');
    this.hintsMax = this.hintsOf(this.diff);
    this.hintsLeft = this.hintsMax;
    const d: number[] = onDeal();
    this.myHand = [d[0], d[1]];
    this.aiHand = [d[2], d[3]];
    this.sideCard = d[4];
    this.turn = ON_CARDS[this.sideCard].stamp;
    this.board = onInitBoard();
    this.selectedCard = -1;
    this.selectedPiece = -1;
    this.clearHint();
    this.over = false;
    this.outcome = 0;
    this.msgKey = '选一张走法卡，再点棋子与落点。';
    this.msgCard = -1;
    this.msgN = 0;
    this.clearWhy();
    this.movesPlayed = 0;
    this.posSeen = [onPosKey(this.st())];
    this.noCap = 0;
    this.startedAt = Date.now();
    this.seq += 1;
    this.drawBoard();
    if (!this.testing) {
      console.info('ONITAMA_START diff=' + String(this.diff) + ' hints=' + String(this.hintsMax) + ' side=' + String(this.sideCard) + ' starter=' + (this.turn === ON_ME ? 'me' : 'ai') + ' cards=' + String(this.myHand[0]) + ',' + String(this.myHand[1]) + '/' + String(this.aiHand[0]) + ',' + String(this.aiHand[1]));
      if (this.turn === ON_AI) { this.scheduleAi(); }
    }
  }

  private restartNow(): void {
    Haptics.tap();
    this.seq += 1;
    this.reset();
  }

  private scheduleAi(): void {
    const s: number = this.seq;
    setTimeout(() => { this.aiTurn(s); }, 380);
  }

  private applyState(ns: OnState): void {
    this.board = ns.b;
    this.myHand = ns.mh;
    this.aiHand = ns.ah;
    this.sideCard = ns.side;
    this.turn = ns.turn;
  }

  /** 人类回车：判胜负 → 记局面（三次重复 / 80 半回合无吃子）→ 交给电脑 */
  private endHumanTurn(): void {
    if (this.over) { return; }
    this.selectedCard = -1;
    this.selectedPiece = -1;
    this.turn = ON_AI;
    this.seq += 1;
    if (this.recordDraw()) { return; }
    this.drawBoard();
    if (!this.testing) { this.scheduleAi(); }
  }

  private aiTurn(s: number): void {
    if (s !== this.seq || this.testing || this.over || this.turn !== ON_AI) { return; }
    const t0: number = Date.now();
    onRepKeys = this.posSeen.slice();
    const p: OnPick = onChooseAi(this.st(), this.diff);
    onRepKeys = [];
    if (p.mv.card < 0) { return; }
    const st: OnState = this.st();
    const w: number = onWinAfter(st, p.mv);
    const capN: number = p.mv.cap !== 0 ? 1 : 0;
    const ns: OnState = onApply(st, p.mv);
    this.applyState(ns);
    this.movesPlayed += 1;
    this.noCap = capN > 0 ? 0 : this.noCap + 1;
    this.selectedCard = -1;
    this.selectedPiece = -1;
    this.clearHint();
    if (!this.testing) {
      console.info('ONITAMA_AI' + (p.mv.from < 0 ? ' pass' : '') + ' cardId=' + String(p.mv.card) + ' card=' + ON_CARDS[p.mv.card].key + ' from=' + String(p.mv.from) + ' to=' + String(p.mv.to) + ' caps=' + String(capN) + ' depth=' + String(p.depth) + ' nodes=' + String(p.nodes) + ' ms=' + String(Date.now() - t0) + ' value=' + String(p.value) + ' my=' + String(this.myPieces()) + ' ai=' + String(this.aiPieces()) + ' noCap=' + String(this.noCap));
    }
    if (w === 1) { this.finish(-1, 'stone'); return; }
    if (w === 2) { this.finish(-1, 'stream'); return; }
    if (p.mv.from < 0) { this.say('电脑无子可动，换牌跳过。'); }
    else if (capN > 0) { this.say('电脑用「{0}」吃掉了你的 {1} 子。', p.mv.card, 1); }
    else { this.say('电脑用「{0}」走了一步。', p.mv.card); }
    if (this.recordDraw()) { return; }
    this.beginHumanTurn();
  }

  /** 人类回合开始：若只有一张手牌能动，自动选中它；两张都不能动则提示换牌跳过 */
  private beginHumanTurn(): void {
    this.selectedCard = -1;
    this.selectedPiece = -1;
    const st: OnState = this.st();
    const m0: number = onCardMoves(st, this.myHand[0]).length;
    const m1: number = onCardMoves(st, this.myHand[1]).length;
    if (m0 === 0 && m1 === 0) { this.say('无子可动：选一张牌换出并跳过回合。'); }
    else if (m0 > 0 && m1 === 0) { this.selectedCard = this.myHand[0]; }
    else if (m0 === 0 && m1 > 0) { this.selectedCard = this.myHand[1]; }
    this.drawBoard();
  }

  /** 记录当前局面：完整局面第三次出现判和；连续 80 半回合无吃子判和 */
  private recordDraw(): boolean {
    const key: string = onPosKey(this.st());
    let c: number = 1;
    for (let i = 0; i < this.posSeen.length; i++) { if (this.posSeen[i] === key) { c += 1; } }
    this.posSeen.push(key);
    if (c >= 3) { this.finish(0, 'repeat'); return true; }
    if (this.noCap >= ON_MAXPLY) { this.finish(0, 'draw40'); return true; }
    return false;
  }

  private finish(outcome: number, reason: string): void {
    if (this.over) { return; }
    this.over = true;
    this.outcome = outcome;
    this.selectedCard = -1;
    this.selectedPiece = -1;
    this.clearHint();
    this.clearWhy();
    this.msgCard = -1;
    this.msgN = 0;
    this.seq += 1;
    const hintsUsed: number = this.hintsMax - this.hintsLeft;
    const sc: number = this.scoreFor(outcome, hintsUsed);
    if (outcome === 1) {
      this.msgKey = reason === 'stone' ? '你吃掉了电脑的宗师，赢了！' : '你的宗师走进了敌庙，赢了！';
    } else if (outcome === 0) {
      this.msgKey = reason === 'repeat' ? '三次重复局面：和棋。' : '连续 40 轮无吃子：和棋。';
    } else {
      this.msgKey = reason === 'stone' ? '电脑吃掉了你的宗师，输了。' : '电脑的宗师走进了你的庙，输了。';
    }
    if (!this.testing) {
      console.info('ONITAMA_END outcome=' + (outcome === 1 ? 'win' : (outcome === 0 ? 'draw' : 'lose')) + ' reason=' + reason + ' score=' + String(sc) + ' my=' + String(this.myPieces()) + ' ai=' + String(this.aiPieces()) + ' hintsUsed=' + String(hintsUsed) + ' moves=' + String(this.movesPlayed) + ' noCap=' + String(this.noCap));
      Haptics.tap();
      LanRace.noteDone();
      const r: GameResult = { gameId: 'onitama', solved: outcome === 1, score: sc, durationMs: Date.now() - this.startedAt };
      this.onFinish(r);
    }
    this.drawBoard();
  }

  // ───────── 交互 ─────────

  private pickCard(card: number): void {
    if (this.over || this.testing || this.turn !== ON_ME) { return; }
    this.selectedCard = card;
    this.selectedPiece = -1;
    this.clearHint();
    this.say('已选「{0}」：点自己的棋子。', card);
    this.drawBoard();
  }

  private onTap(x: number, y: number): void {
    if (this.over || this.testing || this.turn !== ON_ME) { return; }
    // 手牌点选
    if (y >= ON_MY_CY && y <= ON_MY_CY + ON_MY_CH) {
      if (x >= ON_MY_CX0 && x <= ON_MY_CX0 + ON_MY_CW) { this.pickCard(this.myHand[0]); return; }
      if (x >= ON_MY_CX1 && x <= ON_MY_CX1 + ON_MY_CW) { this.pickCard(this.myHand[1]); return; }
    }
    // 棋盘
    if (x < ON_X0 || x >= ON_X0 + 5 * ON_CELL || y < ON_Y0 || y >= ON_Y0 + 5 * ON_CELL) { return; }
    const c: number = Math.floor((x - ON_X0) / ON_CELL);
    const r: number = Math.floor((y - ON_Y0) / ON_CELL);
    this.onPoint(r * 5 + c);
  }

  private onPoint(idx: number): void {
    if (this.over || this.testing || this.turn !== ON_ME) { return; }
    if (this.passMode()) { return; }
    const mine: boolean = onWho(this.board[idx]) === ON_ME;
    if (this.selectedCard < 0) {
      if (mine) { this.say('先选一张走法卡。'); this.drawBoard(); }
      return;
    }
    if (mine) {
      if (this.selectedPiece === idx) { this.selectedPiece = -1; this.say('已选「{0}」：点自己的棋子。', this.selectedCard); }
      else { this.selectedPiece = idx; this.clearHint(); this.say('已选中：点高亮落点。'); }
      this.drawBoard();
      return;
    }
    if (this.selectedPiece < 0) { this.say('已选「{0}」：点自己的棋子。', this.selectedCard); this.drawBoard(); return; }
    const ts: number[] = onTargets(this.st(), ON_ME, this.selectedCard, this.selectedPiece);
    let ok: boolean = false;
    for (let i = 0; i < ts.length; i++) { if (ts[i] === idx) { ok = true; } }
    if (!ok) { this.say('这张卡走不到那里。'); this.drawBoard(); return; }
    this.doHumanMove(this.selectedCard, this.selectedPiece, idx);
  }

  private doHumanMove(card: number, from: number, to: number): void {
    const st: OnState = this.st();
    const mv: OnMove = { card: card, from: from, to: to, cap: this.board[to] };
    const w: number = onWinAfter(st, mv);
    const capN: number = mv.cap !== 0 ? 1 : 0;
    const ns: OnState = onApply(st, mv);
    this.applyState(ns);
    this.movesPlayed += 1;
    this.noCap = capN > 0 ? 0 : this.noCap + 1;
    this.selectedCard = -1;
    this.selectedPiece = -1;
    this.clearHint();
    if (!this.testing) {
      Haptics.tap();
      console.info('ONITAMA_MOVE who=me cardId=' + String(card) + ' card=' + ON_CARDS[card].key + ' from=' + String(from) + ' to=' + String(to) + ' caps=' + String(capN) + ' my=' + String(this.myPieces()) + ' ai=' + String(this.aiPieces()));
    }
    if (w === 1) { this.finish(1, 'stone'); return; }
    if (w === 2) { this.finish(1, 'stream'); return; }
    if (capN > 0) { this.say('你用「{0}」吃掉了电脑的 {1} 子。', card, 1); }
    else { this.say('你用「{0}」走了一步。', card); }
    this.endHumanTurn();
  }

  private passPick(card: number): void {
    if (this.over || this.testing || this.turn !== ON_ME || !this.passMode()) { return; }
    if (card !== this.myHand[0] && card !== this.myHand[1]) { return; }
    const st: OnState = this.st();
    const mv: OnMove = { card: card, from: -1, to: -1, cap: 0 };
    const ns: OnState = onApply(st, mv);
    this.applyState(ns);
    this.movesPlayed += 1;
    this.noCap += 1;
    this.selectedCard = -1;
    this.selectedPiece = -1;
    this.clearHint();
    if (!this.testing) {
      Haptics.tap();
      console.info('ONITAMA_MOVE who=me pass cardId=' + String(card) + ' card=' + ON_CARDS[card].key + ' from=-1 to=-1 caps=0 my=' + String(this.myPieces()) + ' ai=' + String(this.aiPieces()));
    }
    this.say('你换出「{0}」并跳过回合。', card);
    this.turn = ON_AI;
    this.seq += 1;
    if (this.recordDraw()) { return; }
    this.drawBoard();
    if (!this.testing) { this.scheduleAi(); }
  }

  private hint(): void {
    if (this.over || this.testing || this.turn !== ON_ME || this.passMode()) { return; }
    if (this.hintsLeft <= 0) { this.msgKey = '提示已用完'; this.msgCard = -1; this.msgN = 0; this.clearWhy(); this.clearHint(); this.drawBoard(); return; }
    const t0: number = Date.now();
    const depth: number = this.hintDepth();
    const p: OnPick = onIterDeep(this.st(), depth, 700, false);
    if (p.mv.card < 0 || p.mv.from < 0) { return; }
    this.hintsLeft -= 1;
    this.selectedCard = -1;
    this.selectedPiece = -1;
    this.hintCard = p.mv.card;
    this.hintFrom = p.mv.from;
    this.hintTo = p.mv.to;
    const nb: number[] = onApply(this.st(), p.mv).b;
    const myAfter: number = onCount(nb, ON_ME);
    const aiAfter: number = onCount(nb, ON_AI);
    this.msgKey = '提示：用「{0}」把青圈棋子走到绿圈。';
    this.msgCard = p.mv.card;
    this.msgN = 0;
    this.whyKey = '为什么：往后看 {0} 层，这步最稳；走完你 {1} 子、电脑 {2} 子。';
    this.whyDepth = p.depth;
    this.whyMy = myAfter;
    this.whyAi = aiAfter;
    if (!this.testing) {
      Haptics.tap();
      console.info('ONITAMA_HINT cardId=' + String(p.mv.card) + ' card=' + ON_CARDS[p.mv.card].key + ' from=' + String(p.mv.from) + ' to=' + String(p.mv.to) + ' caps=' + String(p.mv.cap !== 0 ? 1 : 0) + ' depth=' + String(p.depth) + ' nodes=' + String(p.nodes) + ' ms=' + String(Date.now() - t0) + ' value=' + String(p.value) + ' hintsLeft=' + String(this.hintsLeft) + ' my=' + String(myAfter) + ' ai=' + String(aiAfter) + ' score=' + String(this.scoreNow()));
    }
    this.drawBoard();
  }

  // ───────── 自测（aboutToAppear 后 80ms 运行；纯函数，不改存档/对局） ─────────

  private runSelfTest(): void {
    this.testing = true;
    const t0: number = Date.now();
    // t1 开局：底线整行 5 子，宗师居中（你 22 号位 / 电脑 2 号位），学徒各 4
    const e0: number[] = onInitBoard();
    const t1: boolean = e0.length === 25 && e0[20] === 1 && e0[21] === 1 && e0[22] === 2 && e0[23] === 1 && e0[24] === 1 && e0[0] === 3 && e0[1] === 3 && e0[2] === 4 && e0[3] === 3 && e0[4] === 3 && onCount(e0, ON_ME) === 5 && onCount(e0, ON_AI) === 5;
    // t2 16 张卡：每张位移数正确、红蓝印各 8、id 连续
    const exp: number[] = [2, 4, 3, 3, 3, 4, 4, 4, 4, 3, 3, 3, 3, 3, 3, 3];
    let t2: boolean = ON_CARDS.length === 16;
    let reds: number = 0; let blues: number = 0;
    for (let i = 0; i < ON_CARDS.length; i++) {
      if (ON_CARDS[i].id !== i || ON_CARDS[i].mv.length / 2 !== exp[i]) { t2 = false; }
      if (ON_CARDS[i].stamp === 1) { reds += 1; } else if (ON_CARDS[i].stamp === 2) { blues += 1; } else { t2 = false; }
    }
    t2 = t2 && reds === 8 && blues === 8;
    const ini: OnState = onSt(e0, [0, 5], [1, 2], 3, ON_ME);
    // t3 虎：你 22 号位 2 格向前到 12（后退越界）；电脑 2 号位 2 格向前也到 12
    const t3m: number[] = onTargets(ini, ON_ME, 0, 22);
    const aiSt: OnState = onSt(e0, [0, 5], [0, 5], 3, ON_AI);
    const t3a: number[] = onTargets(aiSt, ON_AI, 0, 2);
    const t3: boolean = t3m.length === 1 && t3m[0] === 12 && t3a.length === 1 && t3a[0] === 12;
    // t4 越子：虎从 21 号位越过 16 号位的己子落到 11
    const t4m: number[] = onTargets(ini, ON_ME, 0, 21);
    const t4: boolean = t4m.length === 1 && t4m[0] === 11;
    // t5 蟹：1 前（17）+ 左右各 2 格（20/24 被己子占，排除）
    const t5m: number[] = onTargets(ini, ON_ME, 4, 22);
    const t5: boolean = t5m.length === 1 && t5m[0] === 17;
    // t6 石之道：猪（13）从 12 右移到 13 吃电脑宗师（4）→ win=1
    const b6: number[] = onEmpty();
    b6[12] = 1; b6[13] = 4; b6[22] = 2;
    const s6: OnState = onSt(b6, [13, 0], [1, 2], 5, ON_ME);
    const m6: OnMove[] = onGenMoves(s6);
    let t6: boolean = false;
    for (let i = 0; i < m6.length; i++) {
      if (m6[i].card === 13 && m6[i].from === 12 && m6[i].to === 13 && m6[i].cap === 4 && onWinAfter(s6, m6[i]) === 1) { t6 = true; }
    }
    // t7 流之道：你的宗师（2）在 12 用虎前进 2 格到 2 号位（敌庙）→ win=2
    const b7: number[] = onEmpty();
    b7[12] = 2; b7[22] = 2;
    const s7: OnState = onSt(b7, [0, 1], [1, 2], 5, ON_ME);
    const m7: OnMove[] = onGenMoves(s7);
    let t7: boolean = false;
    for (let i = 0; i < m7.length; i++) {
      if (m7[i].card === 0 && m7[i].from === 12 && m7[i].to === 2 && onWinAfter(s7, m7[i]) === 2) { t7 = true; }
    }
    // t8 学徒走到敌庙不算赢：学徒（1）12→2 → 着法存在且 win=0
    const b8: number[] = onEmpty();
    b8[12] = 1; b8[22] = 2; b8[4] = 4; b8[0] = 3;
    const s8: OnState = onSt(b8, [0, 1], [1, 2], 5, ON_ME);
    const m8: OnMove[] = onGenMoves(s8);
    let t8m: boolean = false; let t8w: boolean = true;
    for (let i = 0; i < m8.length; i++) {
      if (m8[i].card === 0 && m8[i].from === 12 && m8[i].to === 2) {
        t8m = true;
        if (onWinAfter(s8, m8[i]) !== 0) { t8w = false; }
      }
      if (m8[i].from === 12 && m8[i].to === 2 && onWinAfter(s8, m8[i]) !== 0) { t8w = false; }
    }
    const t8: boolean = t8m && t8w;
    // t9 卡牌轮转：打出 mh[0] → 它成为换牌，旧换牌 + 另一张成为新手牌，电脑手牌不变，轮到电脑
    const m9: OnMove[] = onGenMoves(ini);
    const ns9: OnState = onApply(ini, m9[0]);
    const other9: number = ini.mh[0] === m9[0].card ? ini.mh[1] : ini.mh[0];
    const t9: boolean = ns9.turn === ON_AI && ns9.side === m9[0].card && ns9.mh[0] === other9 && ns9.mh[1] === ini.side && ns9.ah[0] === ini.ah[0] && ns9.ah[1] === ini.ah[1];
    // t10 无子可动：棋盘上没有你的棋子 → 只返回 2 个换牌跳过；跳过后换牌轮转、棋盘不动、轮到电脑
    const b10: number[] = onInitBoard();
    b10[20] = 0; b10[21] = 0; b10[22] = 0; b10[23] = 0; b10[24] = 0;
    const s10: OnState = onSt(b10, [0, 1], [2, 3], 5, ON_ME);
    const m10: OnMove[] = onGenMoves(s10);
    let t10: boolean = m10.length === 2 && m10[0].from === -1 && m10[0].to === -1 && m10[1].from === -1 && m10[1].to === -1;
    const ns10: OnState = onApply(s10, m10[0]);
    let b10same: boolean = true;
    for (let i = 0; i < ON_N; i++) { if (ns10.b[i] !== b10[i]) { b10same = false; } }
    t10 = t10 && ns10.turn === ON_AI && ns10.side === m10[0].card && b10same && ns10.mh[1] === 5;
    // t11 局面键：行棋方/手牌/换牌不同则键不同
    const t11: boolean = onPosKey(ini) !== onPosKey(ns9) && onPosKey(ini).length > 30 && onPosKey(ini) !== onPosKey(aiSt);
    // t12 AI 冒烟：三档 + 提示均走合法着法、节点 > 0、深度在 1..上限内
    const s12: OnState = onSt(onInitBoard(), [0, 1], [2, 3], 4, ON_ME);
    const ms12: OnMove[] = onGenMoves(s12);
    const e12: OnPick = onEasyPick(s12);
    const n12: OnPick = onIterDeep(s12, 3, 800, true);
    const h12: OnPick = onIterDeep(s12, 5, 500, true);
    const hi12: OnPick = onIterDeep(s12, 2, 700, false);
    const t12: boolean = onHasMove(ms12, e12.mv) && onHasMove(ms12, n12.mv) && onHasMove(ms12, h12.mv) && onHasMove(ms12, hi12.mv) &&
      e12.nodes > 0 && n12.nodes > 0 && h12.nodes > 0 && hi12.nodes > 0 &&
      n12.depth >= 1 && n12.depth <= 3 && h12.depth >= 1 && h12.depth <= 5 && hi12.depth >= 1 && hi12.depth <= 2 && e12.depth === 1;
    const ok: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8 && t9 && t10 && t11 && t12;
    this.testing = false;
    console.info('ONITAMATEST ' + (ok ? 'PASS' : 'FAIL') + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4) + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8) + ' t9=' + String(t9) + ' t10=' + String(t10) + ' t11=' + String(t11) + ' t12=' + String(t12) + ' ms=' + String(Date.now() - t0) + ' nodes=' + String(e12.nodes + n12.nodes + h12.nodes + hi12.nodes) + ' hintDepth=' + String(hi12.depth) + ' hardDepth=' + String(h12.depth));
    this.reset();
  }

  // ───────── 绘制 ─────────

  private bx(c: number): number { return ON_X0 + c * ON_CELL + ON_CELL / 2; }
  private by(r: number): number { return ON_Y0 + r * ON_CELL + ON_CELL / 2; }

  private drawRing(ctx: CanvasRenderingContext2D, x: number, y: number, rad: number, color: string, lw: number): void {
    ctx.beginPath();
    ctx.arc(x, y, rad, 0, Math.PI * 2);
    ctx.lineWidth = lw;
    ctx.strokeStyle = color;
    ctx.stroke();
  }

  private panelPath(ctx: CanvasRenderingContext2D, x0: number, y0: number, w: number, h: number, rad: number): void {
    ctx.beginPath();
    ctx.moveTo(x0 + rad, y0);
    ctx.lineTo(x0 + w - rad, y0);
    ctx.arc(x0 + w - rad, y0 + rad, rad, -Math.PI / 2, 0);
    ctx.lineTo(x0 + w, y0 + h - rad);
    ctx.arc(x0 + w - rad, y0 + h - rad, rad, 0, Math.PI / 2);
    ctx.lineTo(x0 + rad, y0 + h);
    ctx.arc(x0 + rad, y0 + h - rad, rad, Math.PI / 2, Math.PI);
    ctx.lineTo(x0, y0 + rad);
    ctx.arc(x0 + rad, y0 + rad, rad, Math.PI, Math.PI * 1.5);
    ctx.closePath();
  }

  /** 画一张走法卡：圆角卡面 + 本地化卡名 + 5×5 迷你步法图（电脑手牌按电脑视角倒转 180°） */
  private drawCard(ctx: CanvasRenderingContext2D, x: number, y: number, w: number, h: number, cardId: number, forAi: boolean, hi: boolean, sel: boolean): void {
    if (cardId < 0 || cardId > 15) { return; }
    this.panelPath(ctx, x, y, w, h, 9);
    ctx.fillStyle = this.skSurface();
    ctx.fill();
    ctx.lineWidth = hi || sel ? 2.6 : 1.1;
    ctx.strokeStyle = hi ? this.hintFromColor() : (sel ? this.selColor() : this.lineColor());
    ctx.stroke();
    ctx.fillStyle = hi ? this.hintFromColor() : (sel ? this.selColor() : this.skInk());
    ctx.font = 'bold ' + String(Math.round(vp2px(9.5))) + 'px sans-serif';
    ctx.textAlign = 'center';
    ctx.fillText(this.cardName(cardId), x + w / 2, y + 11, w - 8);
    const g: number = 7;
    const gx: number = x + (w - g * 5) / 2;
    const gy: number = y + h / 2 + 6 - (g * 5) / 2;
    const dir: number = forAi ? -1 : 1;
    const mv: number[] = ON_CARDS[cardId].mv;
    ctx.fillStyle = this.capColor();
    for (let j = 0; j < mv.length; j += 2) {
      const gr: number = 2 - mv[j] * dir;
      const gc: number = 2 + mv[j + 1] * dir;
      ctx.beginPath();
      ctx.arc(gx + gc * g + g / 2, gy + gr * g + g / 2, 2.9, 0, Math.PI * 2);
      ctx.fill();
    }
    ctx.beginPath();
    ctx.arc(gx + 2 * g + g / 2, gy + 2 * g + g / 2, 3.4, 0, Math.PI * 2);
    ctx.fillStyle = this.skInk();
    ctx.fill();
  }

  private drawBoard(): void {
    if (!this.ready) { return; }
    const ctx: CanvasRenderingContext2D = this.ctx;
    ctx.clearRect(0, 0, ON_W, ON_H);
    ctx.textBaseline = 'middle';
    // 电脑手牌
    ctx.font = String(Math.round(vp2px(9.5))) + 'px sans-serif';
    ctx.textAlign = 'left';
    ctx.fillStyle = this.skSoft();
    ctx.fillText(this.plainKey('走法卡·电脑手牌'), 8, 10);
    this.drawCard(ctx, ON_AI_CX0, ON_AI_CY, ON_AI_CW, ON_AI_CH, this.aiHand[0], true, false, false);
    this.drawCard(ctx, ON_AI_CX1, ON_AI_CY, ON_AI_CW, ON_AI_CH, this.aiHand[1], true, false, false);
    // 棋盘底板 + 网格
    this.panelPath(ctx, 4, 82, 212, 212, 12);
    ctx.fillStyle = this.skPanel();
    ctx.fill();
    ctx.strokeStyle = this.lineColor();
    ctx.lineWidth = 1.0;
    for (let i = 0; i < 6; i++) {
      ctx.beginPath();
      ctx.moveTo(ON_X0, ON_Y0 + i * ON_CELL);
      ctx.lineTo(ON_X0 + 5 * ON_CELL, ON_Y0 + i * ON_CELL);
      ctx.stroke();
      ctx.beginPath();
      ctx.moveTo(ON_X0 + i * ON_CELL, ON_Y0);
      ctx.lineTo(ON_X0 + i * ON_CELL, ON_Y0 + 5 * ON_CELL);
      ctx.stroke();
    }
    // 庙门标记（顶行中路 2 = 敌庙 / 底线中路 22 = 你的庙）
    ctx.lineWidth = 1.6;
    ctx.strokeStyle = this.accentInk();
    for (let t = 0; t < 2; t++) {
      const ti: number = t === 0 ? 2 : 22;
      const tx: number = this.bx(ti % 5);
      const ty: number = this.by(Math.floor(ti / 5));
      ctx.beginPath();
      ctx.moveTo(tx, ty - 7);
      ctx.lineTo(tx + 7, ty);
      ctx.lineTo(tx, ty + 7);
      ctx.lineTo(tx - 7, ty);
      ctx.closePath();
      ctx.stroke();
    }
    // 棋子：你=朱红 / 电脑=靛蓝；宗师更大并带内环
    for (let i = 0; i < ON_N; i++) {
      const v: number = this.board[i];
      if (v === 0) { continue; }
      const x: number = this.bx(i % 5);
      const y: number = this.by(Math.floor(i / 5));
      const mine: boolean = onWho(v) === ON_ME;
      const outer: string = mine ? this.youColor() : this.aiColor();
      const inner: string = mine ? this.youInner() : this.aiInner();
      if (onIsMaster(v)) {
        ctx.beginPath(); ctx.arc(x, y, 15.0, 0, Math.PI * 2); ctx.fillStyle = outer; ctx.fill();
        ctx.beginPath(); ctx.arc(x, y, 10.4, 0, Math.PI * 2); ctx.fillStyle = inner; ctx.fill();
        ctx.beginPath(); ctx.arc(x, y, 4.2, 0, Math.PI * 2); ctx.fillStyle = outer; ctx.fill();
      } else {
        ctx.beginPath(); ctx.arc(x, y, 11.2, 0, Math.PI * 2); ctx.fillStyle = outer; ctx.fill();
        ctx.beginPath(); ctx.arc(x, y, 6.4, 0, Math.PI * 2); ctx.fillStyle = inner; ctx.fill();
        ctx.beginPath(); ctx.arc(x, y, 2.4, 0, Math.PI * 2); ctx.fillStyle = outer; ctx.fill();
      }
    }
    // 已选卡牌的可走落点：空位天蓝圈、可吃敌子玫红圈
    if (!this.over && this.turn === ON_ME && this.selectedCard >= 0 && this.selectedPiece >= 0 && onWho(this.board[this.selectedPiece]) === ON_ME) {
      const ts: number[] = onTargets(this.st(), ON_ME, this.selectedCard, this.selectedPiece);
      for (let i = 0; i < ts.length; i++) {
        const t: number = ts[i];
        const tx: number = this.bx(t % 5);
        const ty: number = this.by(Math.floor(t / 5));
        if (this.board[t] !== 0) { this.drawRing(ctx, tx, ty, 17.2, this.capColor(), 2.8); }
        else { this.drawRing(ctx, tx, ty, 13.6, this.stepColor(), 2.5); }
      }
    }
    // 提示：起点青圈、落点绿圈
    if (this.hintFrom >= 0 && this.hintTo >= 0) {
      this.drawRing(ctx, this.bx(this.hintFrom % 5), this.by(Math.floor(this.hintFrom / 5)), 17.4, this.hintFromColor(), 3.2);
      this.drawRing(ctx, this.bx(this.hintTo % 5), this.by(Math.floor(this.hintTo / 5)), 17.4, this.selColor(), 3.2);
    }
    // 选中的棋子
    if (this.selectedPiece >= 0 && onWho(this.board[this.selectedPiece]) === ON_ME) {
      this.drawRing(ctx, this.bx(this.selectedPiece % 5), this.by(Math.floor(this.selectedPiece / 5)), 17.4, this.selColor(), 2.8);
    }
    // 换牌
    ctx.font = 'bold ' + String(Math.round(vp2px(9.5))) + 'px sans-serif';
    ctx.textAlign = 'center';
    ctx.fillStyle = this.accentInk();
    ctx.fillText(this.plainKey('走法卡·换牌'), ON_SIDE_CX + ON_SIDE_CW / 2, 142);
    this.drawCard(ctx, ON_SIDE_CX, ON_SIDE_CY, ON_SIDE_CW, ON_SIDE_CH, this.sideCard, false, false, false);
    // 你的手牌
    ctx.font = String(Math.round(vp2px(9.5))) + 'px sans-serif';
    ctx.textAlign = 'left';
    ctx.fillStyle = this.skSoft();
    ctx.fillText(this.plainKey('走法卡·你的手牌'), 8, 300);
    this.drawCard(ctx, ON_MY_CX0, ON_MY_CY, ON_MY_CW, ON_MY_CH, this.myHand[0], false, this.hintCard === this.myHand[0], this.selectedCard === this.myHand[0]);
    this.drawCard(ctx, ON_MY_CX1, ON_MY_CY, ON_MY_CW, ON_MY_CH, this.myHand[1], false, this.hintCard === this.myHand[1], this.selectedCard === this.myHand[1]);
  }

  // ───────── 界面 ─────────

  build() {
    Stack() {
      Scroll() {
        Column() {
          Column({ space: 8 }) {
            Row({ space: Space.xs }) {
              Image($r('app.media.gico_onitama')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
              Text(TG('鬼手棋')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(1)
            }
            .width('100%').justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)

            Text(TG('走法卡轮转，吃王或直入敌庙！')).fontSize(FontSize.sm).fontColor(this.accentInk()).textAlign(TextAlign.Center).width('100%').maxLines(2)

            Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center, alignItems: ItemAlign.Center }) {
              Text(TG2('你 {0} 子', this.myPieces())).fontSize(FontSize.xxs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).textAlign(TextAlign.Center).maxLines(1).padding({ top: 4, bottom: 4, left: 10, right: 10 }).margin({ left: 3, right: 3, top: 2, bottom: 2 }).backgroundColor(this.skSurface()).border({ width: 1, color: Skin.def().line }).borderRadius(12)
              Text(TG2('电脑 {0} 子', this.aiPieces())).fontSize(FontSize.xxs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).textAlign(TextAlign.Center).maxLines(1).padding({ top: 4, bottom: 4, left: 10, right: 10 }).margin({ left: 3, right: 3, top: 2, bottom: 2 }).backgroundColor(this.skSurface()).border({ width: 1, color: Skin.def().line }).borderRadius(12)
              Text(TG2('提示 {0}/{1}', this.hintsLeft, this.hintsMax)).fontSize(FontSize.xxs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).textAlign(TextAlign.Center).maxLines(1).padding({ top: 4, bottom: 4, left: 10, right: 10 }).margin({ left: 3, right: 3, top: 2, bottom: 2 }).backgroundColor(this.skSurface()).border({ width: 1, color: Skin.def().line }).borderRadius(12)
            }
            .width('100%')

            Row({ space: Space.xs }) {
              Text(this.statusText()).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.skInk()).layoutWeight(1).maxLines(1)
              Text('5 × 5').fontSize(FontSize.xs).fontColor(this.skSoft()).maxLines(1)
            }
            .width('100%')

            Canvas(this.ctx)
              .width(ON_W)
              .height(ON_H)
              .onReady(() => { this.ready = true; this.drawBoard(); })
              .onTouch((e: TouchEvent) => {
                if (e.type !== TouchType.Down || this.over || this.testing || this.turn !== ON_ME) { return; }
                this.onTap(e.touches[0].x, e.touches[0].y);
              })

            Text(this.sayText()).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.skInk()).textAlign(TextAlign.Center).maxLines(4).width('100%')
            if (this.whyKey.length > 0) {
              Text(TG4(this.whyKey, this.whyDepth, this.whyMy, this.whyAi)).fontSize(FontSize.xs).fontColor(this.skSoft()).textAlign(TextAlign.Center).maxLines(5).width('100%')
            }

            if (this.passMode()) {
              Row({ space: Space.sm }) {
                Button(this.passLabel(this.myHand[0])).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).backgroundColor(this.skSurface()).borderRadius(19).border({ width: 1.6, color: this.capColor() }).height(38).padding({ left: 4, right: 4 }).layoutWeight(1)
                  .onClick(() => { this.passPick(this.myHand[0]); })
                Button(this.passLabel(this.myHand[1])).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).backgroundColor(this.skSurface()).borderRadius(19).border({ width: 1.6, color: this.hintFromColor() }).height(38).padding({ left: 4, right: 4 }).layoutWeight(1)
                  .onClick(() => { this.passPick(this.myHand[1]); })
              }
              .width('100%')
            }

            Row({ space: Space.sm }) {
              Button(TG('提示')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).backgroundColor(this.skSurface()).borderRadius(19).border({ width: 1, color: Skin.def().line }).height(38).padding({ left: 2, right: 2 }).layoutWeight(1)
                .enabled(this.hintUsable()).opacity(this.hintUsable() ? 1 : 0.45).onClick(() => { this.hint(); })
              Button(TG('重开')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).backgroundColor(this.skSurface()).borderRadius(19).border({ width: 1, color: Skin.def().line }).height(38).padding({ left: 2, right: 2 }).layoutWeight(1)
                .onClick(() => { this.restartNow(); })
            }
            .width('100%')
          }
          .width('100%')
          .constraintSize({ maxWidth: 420 })
          .padding({ left: Space.md, right: Space.md, top: 4 })
          .alignItems(HorizontalAlign.Center)
        }
        .width('100%')
        .constraintSize({ minHeight: '100%' })
        .padding({ top: 2, bottom: 10 })
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      }
      .width('100%')
      .height('100%')
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
    }
    .width('100%').height('100%')
  }
}
