/**
 * #460 西加棋 Seega（古埃及双人夹吃棋，原创 ArkTS 实现）
 *
 * 规则来源与边界（英文维基 Seega (game)；1836 年 Lane 记载的 5×5「khamsáwee seega」）：
 *   · 棋盘 5×5，中央格（第 3 行第 3 列，索引 12）在放子阶段留空；双方各 12 枚棋子，你执深色先手，电脑执浅色。
 *   · 放子阶段：双方轮流在空格各放 2 枚棋子（中央格不能放），直到 12 枚全部放完。
 *   · 走子阶段：你先走，第一手必须把中心旁的己方棋子走进中央格（若中心旁没有己方棋子则任意走一步）；
 *     之后双方轮流沿横竖把一枚棋子走一格到相邻空格，不能斜走、不能跳过棋子。
 *   · 夹吃：走完后若对手的棋子在横或竖上被两枚己方棋子夹住（刚走动的这枚 + 另一枚），该对手棋子被吃掉；
 *     自己把棋子走进两枚对手棋子之间不会被吃（只有主动夹才吃）。一次最多夹吃 2 枚。
 *   · 连吃：吃子后同一方接着再走一手；若这手再吃子就继续连走，直到某一手没有吃子才轮到对手。
 *   · 胜负：对手只剩 1 枚或更少，或轮到对手时无合法走子（困毙），你获胜；连续 50 手没有吃子判和棋（双方各走一次算两手）。
 *     若你首手进中心后电脑无子可动，电脑过一手由你继续走；若放子结束时你中心旁没有己方棋子，改由电脑先走一步。
 *   · 计分：胜 = max(20, 100 − 5×提示次数 − 10×撤销次数)，负或和 = 20。提示次数：简单 3 / 普通 2 / 困难 1。
 *   · AI 三档（只用公开棋盘，不偷看/不作弊）：0 简单 = 合法走子带盐随机；1 普通 = 一步评分（夹吃优先 + 局面评估 + RC821 防送子惩罚）；
 *     2 困难 = 负极大值 + α-β 剪枝，向前看三步（含连吃）。RC821：放子争中心四邻 + 内环布防、评估加中心/内环位置分（旧版会被人类占满中心四邻后一步困毙）。
 *   · 撤销：回退到上一个你的回合开始（连电脑的应手与连吃一并回退），每撤销一次 −10 分；进入走子阶段时清空历史。
 *   · 日志 SEEGA_START / SEEGA_PLACE / SEEGA_AI_PLACE / SEEGA_PHASE / SEEGA_MOVE / SEEGA_AI / SEEGA_PASS / SEEGA_HINT / SEEGA_UNDO / SEEGA_END / SEEGATEST（20 项）。
 */
import { FontSize, Space, Radius, Palette, Theme } from '../core/Design';
import { Skin } from '../core/Skin';
import { Haptics } from '../core/Haptics';
import { TG, TG2 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';
import { howToOf, HowTo } from '../core/GameHowTo';
import { toTrad } from '../core/I18n';

const SG_N: number = 5;
const SG_CELLS: number = 25;
const SG_CENTER: number = 12;
const SG_DRAW: number = 50;
const SG_WIN: number = 1000000;
const SG_DIRS: number[][] = [[-1, 0], [1, 0], [0, -1], [0, 1]];

interface SgMove { from: number; to: number; caps: number; }
interface SgHint { kind: string; cells: number[]; n: number; }
interface SgSnap { board: number[]; phase: number; left: number; centerFirst: boolean; passAvail: boolean; noCap: number; moves: number; }

function sgRow(i: number): number { return Math.floor(i / SG_N); }
function sgCol(i: number): number { return i % SG_N; }
function sgIsCorner(i: number): boolean { return i === 0 || i === 4 || i === 20 || i === 24; }
function sgIsEdge(i: number): boolean { return i < 5 || i >= 20 || i % 5 === 0 || i % 5 === 4; }
/** RC821：中心四邻（7/11/13/17）与内环 8 格（2/6/8/10/14/16/18/22）—— 西加棋的兵家必争之地 */
function sgIsCenterN(i: number): boolean { return i === 7 || i === 11 || i === 13 || i === 17; }
function sgIsInner(i: number): boolean { return i === 2 || i === 6 || i === 8 || i === 10 || i === 14 || i === 16 || i === 18 || i === 22; }

function sgAdj(i: number): number[] {
  const out: number[] = [];
  const r: number = sgRow(i);
  const c: number = sgCol(i);
  if (r > 0) { out.push(i - SG_N); }
  if (r < SG_N - 1) { out.push(i + SG_N); }
  if (c > 0) { out.push(i - 1); }
  if (c < SG_N - 1) { out.push(i + 1); }
  return out;
}

function sgCount(board: number[], who: number): number {
  let n: number = 0;
  for (let i = 0; i < SG_CELLS; i++) {
    if (board[i] === who) { n++; }
  }
  return n;
}

/** 放子阶段可选空点：所有空位，但排除中央格 */
function sgPlaceCells(board: number[]): number[] {
  const out: number[] = [];
  for (let i = 0; i < SG_CELLS; i++) {
    if (i !== SG_CENTER && board[i] === 0) { out.push(i); }
  }
  return out;
}

/** 走 who 的 from→to 后，to 处新形成的夹吃数量（from 已空出，故也排除 from） */
function sgCapsCount(board: number[], who: number, from: number, to: number): number {
  const tr: number = sgRow(to);
  const tc: number = sgCol(to);
  let n: number = 0;
  for (let d = 0; d < 4; d++) {
    const r1: number = tr + SG_DIRS[d][0];
    const c1: number = tc + SG_DIRS[d][1];
    const r2: number = r1 + SG_DIRS[d][0];
    const c2: number = c1 + SG_DIRS[d][1];
    if (r2 < 0 || r2 >= SG_N || c2 < 0 || c2 >= SG_N) { continue; }
    const i1: number = r1 * SG_N + c1;
    const i2: number = r2 * SG_N + c2;
    if (i1 === from || i2 === from) { continue; }
    if (board[i1] === (3 - who) && board[i2] === who) { n++; }
  }
  return n;
}

/** 被夹吃的对手棋子格索引列表（与 sgCapsCount 同一判据） */
function sgCapsAt(board: number[], who: number, from: number, to: number): number[] {
  const out: number[] = [];
  const tr: number = sgRow(to);
  const tc: number = sgCol(to);
  for (let d = 0; d < 4; d++) {
    const r1: number = tr + SG_DIRS[d][0];
    const c1: number = tc + SG_DIRS[d][1];
    const r2: number = r1 + SG_DIRS[d][0];
    const c2: number = c1 + SG_DIRS[d][1];
    if (r2 < 0 || r2 >= SG_N || c2 < 0 || c2 >= SG_N) { continue; }
    const i1: number = r1 * SG_N + c1;
    const i2: number = r2 * SG_N + c2;
    if (i1 === from || i2 === from) { continue; }
    if (board[i1] === (3 - who) && board[i2] === who) { out.push(i1); }
  }
  return out;
}

/** 走一手并移除被夹吃的棋子（返回新棋盘，不改原数组） */
function sgApplyMove(board: number[], who: number, from: number, to: number): number[] {
  const nb: number[] = board.slice();
  nb[from] = 0;
  nb[to] = who;
  const caps: number[] = sgCapsAt(board, who, from, to);
  for (let i = 0; i < caps.length; i++) { nb[caps[i]] = 0; }
  return nb;
}

function sgMoveListRaw(board: number[], who: number, onlyCenter: boolean): SgMove[] {
  const out: SgMove[] = [];
  for (let i = 0; i < SG_CELLS; i++) {
    if (board[i] !== who) { continue; }
    const adj: number[] = sgAdj(i);
    for (let k = 0; k < adj.length; k++) {
      const j: number = adj[k];
      if (board[j] !== 0) { continue; }
      if (onlyCenter && j !== SG_CENTER) { continue; }
      out.push({ from: i, to: j, caps: sgCapsCount(board, who, i, j) });
    }
  }
  return out;
}

/** 合法走法：centerFirst 时只允许走进中央格；若没有这种走法则自动放宽为全部合法走法 */
function sgLegalMoves(board: number[], who: number, centerFirst: boolean): SgMove[] {
  if (centerFirst) {
    const cf: SgMove[] = sgMoveListRaw(board, who, true);
    if (cf.length > 0) { return cf; }
  }
  return sgMoveListRaw(board, who, false);
}

function sgTopMoves(ms: SgMove[], lim: number): SgMove[] {
  const out: SgMove[] = [];
  const used: boolean[] = [];
  for (let i = 0; i < ms.length; i++) { used.push(false); }
  const n: number = ms.length < lim ? ms.length : lim;
  for (let k = 0; k < n; k++) {
    let bi: number = -1;
    let bc: number = -1;
    for (let i = 0; i < ms.length; i++) {
      if (used[i]) { continue; }
      if (ms[i].caps > bc) { bc = ms[i].caps; bi = i; }
    }
    if (bi < 0) { break; }
    used[bi] = true;
    out.push(ms[bi]);
  }
  return out;
}

function sgTopIdx(scores: number[], lim: number): number[] {
  const out: number[] = [];
  const used: boolean[] = [];
  for (let i = 0; i < scores.length; i++) { used.push(false); }
  const n: number = scores.length < lim ? scores.length : lim;
  for (let k = 0; k < n; k++) {
    let bi: number = -1;
    let bs: number = -999999;
    for (let i = 0; i < scores.length; i++) {
      if (used[i]) { continue; }
      if (scores[i] > bs) { bs = scores[i]; bi = i; }
    }
    if (bi < 0) { break; }
    used[bi] = true;
    out.push(bi);
  }
  return out;
}

/** 静态局面分（从 who 视角，越大越好）：子力差×100 + 机动性×2 + 角位 ±4 */
function sgEval(board: number[], who: number): number {
  const op: number = 3 - who;
  let s: number = (sgCount(board, who) - sgCount(board, op)) * 100;
  const mv: SgMove[] = sgMoveListRaw(board, who, false);
  const om: SgMove[] = sgMoveListRaw(board, op, false);
  s = s + (mv.length - om.length) * 2;
  // RC821：位置分 —— 角 3、中心四邻与内环各 2、中心格 +4（中心四邻/内环是进中心与防困毙的要点）
  for (let i = 0; i < SG_CELLS; i++) {
    const w: number = board[i];
    if (w !== who && w !== op) { continue; }
    let v: number = 0;
    if (sgIsCorner(i)) { v = 3; }
    else if (sgIsCenterN(i)) { v = 2; }
    else if (sgIsInner(i)) { v = 2; }
    if (i === SG_CENTER) { v = v + 4; }
    if (w === who) { s = s + v; } else { s = s - v; }
  }
  return s;
}

/** 放子阶段的单格位置分：贴己方 ×10、贴对手 ×-2、角 +8、边 +2 */
function sgPlaceScore(board: number[], i: number, who: number): number {
  const op: number = 3 - who;
  const adj: number[] = sgAdj(i);
  let own: number = 0;
  let their: number = 0;
  for (let k = 0; k < adj.length; k++) {
    if (board[adj[k]] === who) { own++; }
    else if (board[adj[k]] === op) { their++; }
  }
  let s: number = own * 10 - their * 2;
  // RC821：角 +6、边 +1、中心四邻 +9、内环 8 格 +7（放子先争中心与内环，避免被人类占满中心四邻后一步困毙）
  if (sgIsCorner(i)) { s = s + 6; }
  else if (sgIsEdge(i)) { s = s + 1; }
  if (sgIsCenterN(i)) { s = s + 9; }
  else if (sgIsInner(i)) { s = s + 7; }
  return s;
}

/** 放子阶段选 n 枚（n=1 或 2）：简单随机 / 普通贪心位置分 / 困难贪心 + 两两组合看局面评估 */
function sgPickPlace(board: number[], who: number, diff: number, salt: number, n: number): number[] {
  const cells: number[] = sgPlaceCells(board);
  if (cells.length === 0) { return []; }
  const take: number = cells.length < n ? cells.length : n;
  if (diff <= 0) {
    const out: number[] = [];
    let seed: number = ((salt * 2654435761) + 1013904223) & 0x7fffffff;
    const pool: number[] = cells.slice();
    for (let k = 0; k < take; k++) {
      seed = (seed * 1103515245 + 12345) & 0x7fffffff;
      const idx: number = seed % pool.length;
      out.push(pool[idx]);
      pool.splice(idx, 1);
    }
    return out;
  }
  if (diff === 1) {
    const out: number[] = [];
    const tb: number[] = board.slice();
    for (let k = 0; k < take; k++) {
      const cs: number[] = sgPlaceCells(tb);
      let bi: number = cs[0];
      let bs: number = -99999;
      for (let i = 0; i < cs.length; i++) {
        const sc: number = sgPlaceScore(tb, cs[i], who) * 10 + ((salt + cs[i] * 3 + k * 5) % 4);
        if (sc > bs) { bs = sc; bi = cs[i]; }
      }
      out.push(bi);
      tb[bi] = who;
    }
    return out;
  }
  const sc1: number[] = [];
  for (let i = 0; i < cells.length; i++) {
    sc1.push(sgPlaceScore(board, cells[i], who) * 10 + ((salt + cells[i]) % 3));
  }
  if (take < 2) {
    return [cells[sgTopIdx(sc1, 1)[0]]];
  }
  const top1: number[] = sgTopIdx(sc1, 9);
  let bestA: number = cells[top1[0]];
  let bestB: number = -1;
  let bestS: number = -999999;
  for (let a = 0; a < top1.length; a++) {
    const ci: number = top1[a];
    const c1: number = cells[ci];
    const b1: number[] = board.slice();
    b1[c1] = who;
    const cs2: number[] = sgPlaceCells(b1);
    const sc2: number[] = [];
    for (let i = 0; i < cs2.length; i++) {
      sc2.push(sgPlaceScore(b1, cs2[i], who) * 10 + ((salt + cs2[i] * 5 + a) % 3));
    }
    const top2: number[] = sgTopIdx(sc2, 7);
    for (let b = 0; b < top2.length; b++) {
      const c2v: number = cs2[top2[b]];
      const b2: number[] = b1.slice();
      b2[c2v] = who;
      const s: number = sc1[ci] + sc2[top2[b]] + sgPlaceScore(b2, c2v, who) * 4;
      if (s > bestS) { bestS = s; bestA = c1; bestB = c2v; }
    }
  }
  return bestB >= 0 ? [bestA, bestB] : [bestA];
}

/** 负极大值 + α-β 剪枝（含连吃：吃子后同一方继续走，不换视角） */
function sgSearch(board: number[], who: number, centerFirst: boolean, passAvail: boolean, depth: number, alpha0: number, beta0: number): number {
  const op: number = 3 - who;
  if (sgCount(board, op) <= 1) { return SG_WIN + depth; }
  if (sgCount(board, who) <= 1) { return -SG_WIN - depth; }
  if (depth <= 0) { return sgEval(board, who); }
  let alpha: number = alpha0;
  const beta: number = beta0;
  const all: SgMove[] = sgLegalMoves(board, who, centerFirst);
  if (all.length === 0) {
    if (passAvail) {
      return -sgSearch(board, op, false, false, depth - 1, -beta, -alpha);
    }
    return -SG_WIN + (10 - depth) * 100;
  }
  const ms: SgMove[] = sgTopMoves(all, depth >= 2 ? 10 : 8);
  let best: number = -SG_WIN * 2;
  const cf2: boolean = who === 1 ? false : centerFirst;
  for (let k = 0; k < ms.length; k++) {
    const m: SgMove = ms[k];
    const nb: number[] = sgApplyMove(board, who, m.from, m.to);
    let val: number;
    if (m.caps > 0) {
      val = sgSearch(nb, who, cf2, false, depth - 1, alpha, beta);
    } else {
      val = -sgSearch(nb, op, cf2, false, depth - 1, -beta, -alpha);
    }
    if (val > best) { best = val; }
    if (best > alpha) { alpha = best; }
    if (alpha >= beta) { break; }
  }
  return best;
}

/** 电脑走子（走子阶段）：diff 0 随机 / 1 一步评分 / 2 根节点 + 深度 2 搜索（共三步） */
function sgAiMove(board: number[], who: number, diff: number, centerFirst: boolean, salt: number): SgMove | null {
  const ms: SgMove[] = sgLegalMoves(board, who, centerFirst);
  if (ms.length === 0) { return null; }
  const op: number = 3 - who;
  if (diff <= 0) {
    let seed: number = ((salt * 7919) + 12345) & 0x7fffffff;
    seed = (seed * 1103515245 + 12345) & 0x7fffffff;
    return ms[seed % ms.length];
  }
  const cf2: boolean = who === 1 ? false : centerFirst;
  if (diff === 1) {
    let bestScore: number = -SG_WIN * 4;
    let best: SgMove = ms[0];
    for (let i = 0; i < ms.length; i++) {
      const m: SgMove = ms[i];
      const nb: number[] = sgApplyMove(board, who, m.from, m.to);
      let sc: number = sgEval(nb, who);
      if (m.caps > 0) {
        sc = sc + 60;
      } else {
        // RC821：防送子 —— 不吃子的走法要扣掉对手下一手能夹吃的最大子数（普通档不再随手把子送到夹口）
        let oc: number = 0;
        const oppM: SgMove[] = sgMoveListRaw(nb, op, false);
        for (let k = 0; k < oppM.length; k++) {
          if (oppM[k].caps > oc) { oc = oppM[k].caps; }
        }
        sc = sc - oc * 95;
      }
      sc = sc + ((salt + i * 13) % 3);
      if (sc > bestScore) { bestScore = sc; best = m; }
    }
    return best;
  }
  const ord: SgMove[] = sgTopMoves(ms, 14);
  let bestScore: number = -SG_WIN * 4;
  let best: SgMove = ord[0];
  let alpha: number = -SG_WIN * 2;
  const beta: number = SG_WIN * 2;
  for (let i = 0; i < ord.length; i++) {
    const m: SgMove = ord[i];
    const nb: number[] = sgApplyMove(board, who, m.from, m.to);
    let val: number;
    if (m.caps > 0) {
      val = sgSearch(nb, who, cf2, false, 2, alpha, beta);
    } else {
      val = -sgSearch(nb, op, cf2, false, 2, -beta, -alpha);
    }
    val = val + ((salt + i * 7) % 5);
    if (val > bestScore) { bestScore = val; best = m; }
    if (val > alpha) { alpha = val; }
  }
  return best;
}

/** 提示：放子阶段推荐 2 格（corner/link/setup）；走子阶段推荐一手（cap/block/center/setup） */
function sgHintFor(board: number[], phase: number, who: number, left: number, centerFirst: boolean): SgHint {
  if (phase === 0) {
    const cells: number[] = sgPickPlace(board, who, 1, 7, left);
    let hasCorner: boolean = false;
    let linked: boolean = false;
    for (let i = 0; i < cells.length; i++) {
      if (sgIsCorner(cells[i])) { hasCorner = true; }
      if (i > 0) {
        const a: number = cells[i];
        const b: number = cells[i - 1];
        if (Math.abs(sgRow(a) - sgRow(b)) + Math.abs(sgCol(a) - sgCol(b)) === 1) { linked = true; }
      }
    }
    const kind: string = hasCorner ? 'corner' : (linked ? 'link' : 'setup');
    return { kind: kind, cells: cells, n: 0 };
  }
  const ms: SgMove[] = sgLegalMoves(board, who, centerFirst);
  if (ms.length === 0) { return { kind: 'none', cells: [], n: 0 }; }
  const op: number = 3 - who;
  let bestM: SgMove | null = null;
  let bestV: number = -999999;
  for (let i = 0; i < ms.length; i++) {
    const m: SgMove = ms[i];
    if (m.caps <= 0) { continue; }
    const nb: number[] = sgApplyMove(board, who, m.from, m.to);
    const v: number = m.caps * 1000 + sgEval(nb, who);
    if (v > bestV) { bestV = v; bestM = m; }
  }
  if (bestM !== null) { return { kind: 'cap', cells: [bestM.from, bestM.to], n: bestM.caps }; }
  let safe: SgMove | null = null;
  let safeV: number = -999999;
  let anyM: SgMove = ms[0];
  let anyV: number = -999999;
  for (let i = 0; i < ms.length; i++) {
    const m: SgMove = ms[i];
    const nb: number[] = sgApplyMove(board, who, m.from, m.to);
    const oppMoves: SgMove[] = sgLegalMoves(nb, op, false);
    let oppCap: number = 0;
    for (let k = 0; k < oppMoves.length; k++) {
      if (oppMoves[k].caps > oppCap) { oppCap = oppMoves[k].caps; }
    }
    const v: number = sgEval(nb, who);
    if (v > anyV) { anyV = v; anyM = m; }
    if (oppCap === 0 && v > safeV) { safeV = v; safe = m; }
  }
  if (safe !== null) {
    return { kind: safe.to === SG_CENTER ? 'center' : 'setup', cells: [safe.from, safe.to], n: 0 };
  }
  return { kind: 'block', cells: [anyM.from, anyM.to], n: 0 };
}


@Component
export struct GSeega {
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  @StorageProp('lang') langCode: string = 'zh';
  onFinish: (r: GameResult) => void = () => {};

  @State private board: number[] = [];
  @State private phase: number = 0;      // 0 = 放子阶段, 1 = 走子阶段
  @State private turn: number = 1;       // 1 = 你（深色） 2 = 电脑（浅色）
  @State private left: number = 2;       // 放子阶段本回合还可放几枚
  @State private over: boolean = false;
  @State private winner: number = -1;    // 0 你 / 1 电脑 / 2 和棋
  @State private msg: string = '';
  @State private lastCell: number = -1;
  @State private sel: number = -1;       // 走子阶段选中的己方棋子
  @State private targets: number[] = []; // 选中棋子可走的格子
  @State private hintCells: number[] = [];
  @State private hintsLeft: number = 2;
  @State private hintsUsed: number = 0;
  @State private undos: number = 0;
  @State private canUndo: boolean = false;
  @State private showHelp: boolean = false;
  @State private tickN: number = 0;

  private diff: number = 1;
  private centerFirst: boolean = false;
  private passAvail: boolean = false;
  private noCap: number = 0;
  private moves: number = 0;
  private startedAt: number = 0;
  private testing: boolean = false;
  private aiSalt: number = 1;
  private aiTimer: number = -1;
  private turnStack: SgSnap[] = [];
  private turnTook: boolean = false;

  aboutToAppear(): void {
    this.runSelfTest();
    this.reset();
  }

  aboutToDisappear(): void {
    this.clearTimer();
  }

  onRestart(): void {
    this.reset();
  }

  private clearTimer(): void {
    if (this.aiTimer >= 0) { clearTimeout(this.aiTimer); this.aiTimer = -1; }
  }

  private fresh(): number[] {
    const a: number[] = [];
    for (let i = 0; i < SG_CELLS; i++) { a.push(0); }
    return a;
  }

  private range(n: number): number[] {
    const a: number[] = [];
    for (let i = 0; i < n; i++) { a.push(i); }
    return a;
  }

  private reset(): void {
    this.clearTimer();
    LanRace.noteStart();
    this.diff = GameDiff.of('seega');
    this.hintsLeft = this.diff <= 0 ? 3 : (this.diff === 1 ? 2 : 1);
    this.hintsUsed = 0;
    this.undos = 0;
    this.moves = 0;
    this.noCap = 0;
    this.centerFirst = false;
    this.passAvail = false;
    this.turnStack = [];
    this.turnTook = false;
    this.canUndo = false;
    this.aiSalt = (Date.now() % 100000) + 1;
    this.startedAt = Date.now();
    this.board = this.fresh();
    this.phase = 0;
    this.turn = 1;
    this.left = 2;
    this.over = false;
    this.winner = -1;
    this.lastCell = -1;
    this.sel = -1;
    this.targets = [];
    this.hintCells = [];
    this.showHelp = false;
    this.msg = TG('请放第一颗子');
    this.tickN = this.tickN + 1;
    console.info('SEEGA_START diff=' + String(this.diff) + ' hints=' + String(this.hintsLeft) + ' starter=you');
  }

  private snap(): void {
    if (this.turnStack.length >= 80) { this.turnStack.shift(); }
    this.turnStack.push({ board: this.board.slice(), phase: this.phase, left: this.left, centerFirst: this.centerFirst, passAvail: this.passAvail, noCap: this.noCap, moves: this.moves });
    this.turnTook = true;
    this.canUndo = false;
  }

  private statusText(): string {
    if (this.over) { return TG('已结束'); }
    return this.turn === 1 ? TG('轮到你了') : TG('电脑思考中…');
  }

  private countsText(): string {
    return TG2('你 {0} 子 · 电脑 {1} 子', String(sgCount(this.board, 1)), String(sgCount(this.board, 2)));
  }

  private isHint(idx: number): boolean {
    for (let i = 0; i < this.hintCells.length; i++) { if (this.hintCells[i] === idx) { return true; } }
    return false;
  }

  private isTarget(idx: number): boolean {
    for (let i = 0; i < this.targets.length; i++) { if (this.targets[i] === idx) { return true; } }
    return false;
  }

  private cellBg(r: number, c: number): string {
    const even: boolean = ((r + c) % 2) === 0;
    if (this.theme.isDark) { return even ? '#2C3648' : '#263041'; }
    return even ? '#EDDDB6' : '#E4CF9F';
  }
  private gridColor(): string { return this.theme.isDark ? '#56627A' : '#B6966A'; }
  private stoneDark(): string { return '#1B1F2A'; }
  private stoneDarkEdge(): string { return this.theme.isDark ? '#8793A8' : '#0B0D12'; }
  private stoneLight(): string { return '#F7F4EC'; }
  private stoneLightEdge(): string { return this.theme.isDark ? '#AEB8C8' : '#9AA4B4'; }
  private skInk(): string { return Skin.inkColor(this.theme.ink); }
  private skSoft(): string { return Skin.inkSoftColor(Skin.inkSoftColor(this.theme.inkSoft)); }
  private accentInk(): string { return Skin.inkSoftColor(Palette.primary); }

  private targetsFor(idx: number): number[] {
    const out: number[] = [];
    const ms: SgMove[] = sgLegalMoves(this.board, 1, this.centerFirst);
    for (let i = 0; i < ms.length; i++) {
      if (ms[i].from === idx) { out.push(ms[i].to); }
    }
    return out;
  }

  private onCellTap(idx: number): void {
    if (this.over || this.turn !== 1) { return; }
    if (this.phase === 0) { this.tapPlace(idx); return; }
    this.tapMove(idx);
  }

  private tapPlace(idx: number): void {
    if (idx === SG_CENTER) {
      this.msg = TG('中心格要留到最后，不能放子');
      this.tickN = this.tickN + 1;
      Haptics.tick();
      return;
    }
    if (this.board[idx] !== 0) { return; }
    if (!this.turnTook) { this.snap(); }
    const nb: number[] = this.board.slice();
    nb[idx] = 1;
    this.board = nb;
    this.moves = this.moves + 1;
    this.lastCell = idx;
    this.hintCells = [];
    this.tickN = this.tickN + 1;
    Haptics.tap();
    const rest: number = this.left - 1;
    console.info('SEEGA_PLACE who=you cell=' + String(idx) + ' left=' + String(rest));
    if (rest > 0) {
      this.left = rest;
      this.msg = TG('请放第二颗子');
      return;
    }
    this.left = 2;
    this.turn = 2;
    this.startAi();
  }

  private tapMove(idx: number): void {
    if (this.sel < 0) {
      if (this.board[idx] !== 1) { return; }
      const tg: number[] = this.targetsFor(idx);
      if (tg.length === 0) {
        this.msg = TG('这枚棋子现在走不了。');
        this.tickN = this.tickN + 1;
        Haptics.tick();
        return;
      }
      this.sel = idx;
      this.targets = tg;
      this.hintCells = [];
      this.msg = TG('请点高亮的格子');
      this.tickN = this.tickN + 1;
      Haptics.tick();
      return;
    }
    if (idx === this.sel) {
      this.sel = -1;
      this.targets = [];
      this.msg = TG('请选一枚棋子');
      this.tickN = this.tickN + 1;
      return;
    }
    if (this.board[idx] === 1) {
      const tg2: number[] = this.targetsFor(idx);
      if (tg2.length === 0) {
        this.msg = TG('这枚棋子现在走不了。');
      } else {
        this.sel = idx;
        this.targets = tg2;
        this.msg = TG('请点高亮的格子');
      }
      this.hintCells = [];
      this.tickN = this.tickN + 1;
      return;
    }
    if (!this.isTarget(idx)) { return; }
    if (!this.turnTook) { this.snap(); }
    const from: number = this.sel;
    const cfWas: boolean = this.centerFirst;
    const caps: number = sgCapsCount(this.board, 1, from, idx);
    const nb: number[] = sgApplyMove(this.board, 1, from, idx);
    this.board = nb;
    this.moves = this.moves + 1;
    this.lastCell = idx;
    this.sel = -1;
    this.targets = [];
    this.hintCells = [];
    this.centerFirst = false;
    this.passAvail = cfWas;
    this.noCap = caps > 0 ? 0 : this.noCap + 1;
    this.tickN = this.tickN + 1;
    Haptics.tap();
    console.info('SEEGA_MOVE who=you from=' + String(from) + ' to=' + String(idx) + ' caps=' + String(caps) + ' extra=' + (caps > 0 ? '1' : '0'));
    if (sgCount(this.board, 2) <= 1) { this.finish(0, 'stones'); return; }
    if (this.noCap >= SG_DRAW) { this.finish(2, 'draw'); return; }
    if (caps > 0) {
      this.msg = TG2('你夹吃了 {0} 子！', String(caps));
      if (sgLegalMoves(this.board, 1, false).length === 0) { this.finish(1, 'blocked'); return; }
      return;
    }
    this.turn = 2;
    this.startAi();
  }

  private startAi(): void {
    if (this.over) { return; }
    this.msg = TG('电脑思考中…');
    this.tickN = this.tickN + 1;
    this.clearTimer();
    this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiStep(); }, 360);
  }

  private aiStep(): void {
    if (this.over || this.turn !== 2) { return; }
    if (this.phase === 0) { this.aiPlace(); return; }
    this.aiMove();
  }

  private aiPlace(): void {
    this.aiSalt = this.aiSalt + 1;
    const cells: number[] = sgPickPlace(this.board, 2, this.diff, this.aiSalt, 1);
    if (cells.length === 0) { this.enterMovePhase(); return; }
    const c: number = cells[0];
    const nb: number[] = this.board.slice();
    nb[c] = 2;
    this.board = nb;
    this.moves = this.moves + 1;
    this.lastCell = c;
    this.tickN = this.tickN + 1;
    Haptics.tick();
    const rest: number = this.left - 1;
    console.info('SEEGA_AI_PLACE cell=' + String(c) + ' left=' + String(rest));
    if (rest > 0) {
      this.left = rest;
      this.clearTimer();
      this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiStep(); }, 360);
      return;
    }
    if (sgCount(this.board, 1) === 12 && sgCount(this.board, 2) === 12) {
      this.enterMovePhase();
      return;
    }
    this.left = 2;
    this.turn = 1;
    this.turnTook = false;
    this.canUndo = this.turnStack.length > 0;
    this.sel = -1;
    this.targets = [];
    this.msg = TG('请放第一颗子');
    this.tickN = this.tickN + 1;
  }

  private enterMovePhase(): void {
    this.phase = 1;
    this.turn = 1;
    this.left = 2;
    this.centerFirst = true;
    this.passAvail = false;
    this.noCap = 0;
    this.turnStack = [];
    this.turnTook = false;
    this.canUndo = false;
    this.sel = -1;
    this.targets = [];
    this.lastCell = -1;
    this.hintCells = [];
    Haptics.tick();
    const cf: SgMove[] = sgMoveListRaw(this.board, 1, true);
    if (cf.length === 0) {
      // 中心旁没有己方棋子：首手无法进中心，改由电脑先走一步（更公平的边界）
      this.centerFirst = false;
      this.turn = 2;
      console.info('SEEGA_PHASE move centerFirst=0 humanStuck=1');
      this.startAi();
      return;
    }
    console.info('SEEGA_PHASE move centerFirst=1 humanStuck=0');
    this.msg = TG('放子结束，开始走子！');
    this.tickN = this.tickN + 1;
  }

  private aiMove(): void {
    const all: SgMove[] = sgLegalMoves(this.board, 2, false);
    if (all.length === 0) {
      if (this.passAvail) {
        this.passAvail = false;
        this.noCap = this.noCap + 1;
        this.turn = 1;
        this.turnTook = false;
        this.canUndo = this.turnStack.length > 0;
        this.sel = -1;
        this.targets = [];
        this.msg = TG('请选一枚棋子');
        this.tickN = this.tickN + 1;
        console.info('SEEGA_PASS who=ai noCap=' + String(this.noCap));
        if (this.noCap >= SG_DRAW) { this.finish(2, 'draw'); }
        return;
      }
      this.finish(0, 'blocked');
      return;
    }
    this.aiSalt = this.aiSalt + 1;
    const mv: SgMove | null = sgAiMove(this.board, 2, this.diff, false, this.aiSalt);
    if (mv === null) { this.finish(0, 'blocked'); return; }
    const caps: number = mv.caps;
    const nb: number[] = sgApplyMove(this.board, 2, mv.from, mv.to);
    this.board = nb;
    this.moves = this.moves + 1;
    this.lastCell = mv.to;
    this.passAvail = false;
    this.noCap = caps > 0 ? 0 : this.noCap + 1;
    this.tickN = this.tickN + 1;
    Haptics.tick();
    console.info('SEEGA_AI from=' + String(mv.from) + ' to=' + String(mv.to) + ' caps=' + String(caps) + ' extra=' + (caps > 0 ? '1' : '0'));
    if (sgCount(this.board, 1) <= 1) { this.finish(1, 'stones'); return; }
    if (this.noCap >= SG_DRAW) { this.finish(2, 'draw'); return; }
    if (caps > 0) {
      this.msg = TG2('电脑夹吃了 {0} 子。', String(caps));
      this.clearTimer();
      this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiStep(); }, 420);
      return;
    }
    this.turn = 1;
    this.turnTook = false;
    this.canUndo = this.turnStack.length > 0;
    this.sel = -1;
    this.targets = [];
    if (sgLegalMoves(this.board, 1, this.centerFirst).length === 0) { this.finish(1, 'blocked'); return; }
    this.msg = TG('请选一枚棋子');
    this.tickN = this.tickN + 1;
  }

  private finish(w: number, reason: string): void {
    this.clearTimer();
    this.over = true;
    this.winner = w;
    this.turn = 1;
    this.hintCells = [];
    this.sel = -1;
    this.targets = [];
    this.msg = w === 0 ? TG('你赢了') : (w === 1 ? TG('你输了') : TG('平局'));
    this.tickN = this.tickN + 1;
    console.info('SEEGA_END winner=' + (w === 0 ? 'you' : (w === 1 ? 'ai' : 'draw')) + ' reason=' + reason + ' moves=' + String(this.moves) + ' hints=' + String(this.hintsUsed) + ' undos=' + String(this.undos));
    LanRace.noteDone();
    if (!this.testing) {
      const score: number = w === 0 ? Math.max(20, 100 - 5 * this.hintsUsed - 10 * this.undos) : 20;
      this.onFinish({ gameId: 'seega', solved: w === 0, score: score, durationMs: Date.now() - this.startedAt });
    }
  }

  private undo(): void {
    if (this.over || this.turn !== 1 || !this.canUndo || this.turnStack.length === 0) { return; }
    this.clearTimer();
    const snap: SgSnap = this.turnStack.pop() as SgSnap;
    this.board = snap.board.slice();
    this.phase = snap.phase;
    this.left = snap.left;
    this.centerFirst = snap.centerFirst;
    this.passAvail = snap.passAvail;
    this.noCap = snap.noCap;
    this.moves = snap.moves;
    this.turn = 1;
    this.turnTook = false;
    this.undos = this.undos + 1;
    this.canUndo = this.turnStack.length > 0;
    this.lastCell = -1;
    this.sel = -1;
    this.targets = [];
    this.hintCells = [];
    this.msg = TG('已撤销');
    this.tickN = this.tickN + 1;
    Haptics.tick();
    console.info('SEEGA_UNDO undos=' + String(this.undos) + ' left=' + String(this.turnStack.length));
  }

  private hintNow(): void {
    if (this.over || this.turn !== 1) { return; }
    if (this.hintsLeft <= 0) {
      this.msg = TG('提示次数用完了，靠你自己啦！');
      this.tickN = this.tickN + 1;
      Haptics.tick();
      return;
    }
    this.hintsLeft = this.hintsLeft - 1;
    this.hintsUsed = this.hintsUsed + 1;
    const h: SgHint = sgHintFor(this.board, this.phase, 1, this.left, this.centerFirst);
    this.hintCells = h.cells.slice();
    if (h.kind === 'cap') { this.msg = TG2('这一手能夹吃 {0} 子！', String(h.n)); }
    else if (h.kind === 'block') { this.msg = TG('先挡住，对手下一步就要夹吃。'); }
    else if (h.kind === 'center') { this.msg = TG('走到中心，抢住要道。'); }
    else if (h.kind === 'corner') { this.msg = TG('角上最稳，先占个角。'); }
    else if (h.kind === 'link') { this.msg = TG('贴着己方棋子，连成防线。'); }
    else if (h.kind === 'setup') { this.msg = TG('先占住这里，为夹吃做准备。'); }
    else { this.msg = TG('这枚棋子现在走不了。'); }
    this.tickN = this.tickN + 1;
    console.info('SEEGA_HINT kind=' + h.kind + ' cells=' + h.cells.join(',') + ' hintsLeft=' + String(this.hintsLeft));
    Haptics.tick();
  }

  private helpLines(): string[] {
    const h: HowTo | null = howToOf('seega');
    if (h === null) { return []; }
    const lg: string = this.langCode;
    if (lg === 'zh') { return h.zh; }
    if (lg === 'zh-Hant') {
      const out: string[] = [];
      for (let i = 0; i < h.zh.length; i++) { out.push(toTrad(h.zh[i])); }
      return out;
    }
    if (lg === 'en') { return h.en; }
    if (lg === 'ja' && h.ja !== undefined) { return h.ja; }
    if (lg === 'ko' && h.ko !== undefined) { return h.ko; }
    if (lg === 'es' && h.es !== undefined) { return h.es; }
    if (lg === 'fr' && h.fr !== undefined) { return h.fr; }
    if (lg === 'de' && h.de !== undefined) { return h.de; }
    if (lg === 'pt' && h.pt !== undefined) { return h.pt; }
    if (lg === 'ru' && h.ru !== undefined) { return h.ru; }
    if (lg === 'it' && h.it !== undefined) { return h.it; }
    if (lg === 'ar' && h.ar !== undefined) { return h.ar; }
    if (lg === 'tr' && h.tr !== undefined) { return h.tr; }
    if (lg === 'vi' && h.vi !== undefined) { return h.vi; }
    if (lg === 'id' && h.id !== undefined) { return h.id; }
    if (lg === 'hi' && h.hi !== undefined) { return h.hi; }
    if (lg === 'nl' && h.nl !== undefined) { return h.nl; }
    if (lg === 'pl' && h.pl !== undefined) { return h.pl; }
    if (lg === 'uk' && h.uk !== undefined) { return h.uk; }
    if (lg === 'sv' && h.sv !== undefined) { return h.sv; }
    if (lg === 'da' && h.da !== undefined) { return h.da; }
    if (lg === 'nb' && h.nb !== undefined) { return h.nb; }
    if (lg === 'ms' && h.ms !== undefined) { return h.ms; }
    if (lg === 'el' && h.el !== undefined) { return h.el; }
    if (lg === 'fi' && h.fi !== undefined) { return h.fi; }
    if (lg === 'cs' && h.cs !== undefined) { return h.cs; }
    if (lg === 'ro' && h.ro !== undefined) { return h.ro; }
    if (lg === 'fil' && h.fil !== undefined) { return h.fil; }
    if (lg === 'fa' && h.fa !== undefined) { return h.fa; }
    if (lg === 'ur' && h.ur !== undefined) { return h.ur; }
    if (lg === 'he' && h.he !== undefined) { return h.he; }
    if (lg === 'mr' && h.mr !== undefined) { return h.mr; }
    return h.en;
  }

  private runSelfTest(): void {
    this.testing = true;
    let pass: number = 0;
    let total: number = 0;
    const chk = (ok: boolean, tag: string): void => {
      total = total + 1;
      if (ok) { pass = pass + 1; } else { console.info('SEEGATEST FAIL ' + tag); }
    };
    // 1 横向夹吃
    const b1: number[] = this.fresh();
    b1[2] = 2; b1[3] = 1; b1[6] = 1;
    chk(sgCapsCount(b1, 1, 6, 1) === 1 && sgCapsAt(b1, 1, 6, 1)[0] === 2, 'hcap');
    // 2 起点是远端时不成立（走走后原点已空）
    const b2: number[] = this.fresh();
    b2[1] = 1; b2[2] = 2; b2[3] = 1;
    chk(sgCapsCount(b2, 1, 3, 1) === 0, 'origin');
    // 3 一子同时夹吃上下两枚
    const b3: number[] = this.fresh();
    b3[5] = 2; b3[15] = 2; b3[0] = 1; b3[20] = 1; b3[11] = 1;
    chk(sgCapsCount(b3, 1, 11, 10) === 2, 'double');
    // 4 落子并移除被夹吃的棋子
    const nb3: number[] = sgApplyMove(b3, 1, 11, 10);
    chk(nb3[5] === 0 && nb3[15] === 0 && nb3[10] === 1 && nb3[11] === 0 && sgCount(nb3, 1) === 3 && sgCount(nb3, 2) === 0, 'apply');
    // 5 自己走进两敌之间不被吃（无远端己方子）
    const b4: number[] = this.fresh();
    b4[5] = 2; b4[15] = 2; b4[11] = 1;
    const nb4: number[] = sgApplyMove(b4, 1, 11, 10);
    chk(sgCapsCount(b4, 1, 11, 10) === 0 && sgCount(nb4, 2) === 2 && nb4[10] === 1, 'suicide');
    // 6 走法只沿正交四邻
    const b5: number[] = this.fresh();
    b5[12] = 1;
    const mv5: SgMove[] = sgLegalMoves(b5, 1, false);
    let ok5: boolean = mv5.length === 4;
    for (let i = 0; i < mv5.length; i++) {
      const d: number = Math.abs(mv5[i].to - 12);
      if (d !== 1 && d !== 5) { ok5 = false; }
    }
    chk(ok5, 'ortho');
    // 7 首手必须进中心（centerFirst）
    const b6: number[] = this.fresh();
    b6[11] = 1; b6[6] = 1;
    const mv6: SgMove[] = sgLegalMoves(b6, 1, true);
    chk(mv6.length === 1 && mv6[0].from === 11 && mv6[0].to === 12, 'centerfirst');
    // 8 中心旁无己方子时自动放宽
    const b7: number[] = this.fresh();
    b7[0] = 1;
    const mv7: SgMove[] = sgLegalMoves(b7, 1, true);
    chk(mv7.length === 2 && (mv7[0].to !== 12 || mv7[1].to !== 12), 'fallback');
    // 9 放子候选不含中央格
    const pc: number[] = sgPlaceCells(this.fresh());
    chk(pc.length === 24 && pc.indexOf(12) < 0, 'place24');
    // 10 放子 AI 三档：合法、确定、不落中心
    const b9: number[] = this.fresh();
    b9[0] = 1; b9[1] = 2; b9[24] = 1; b9[5] = 2;
    let ok10: boolean = true;
    for (let df = 0; df < 3; df++) {
      const p1: number[] = sgPickPlace(b9, 2, df, 11, 2);
      const p2: number[] = sgPickPlace(b9, 2, df, 11, 2);
      if (p1.length !== 2 || p1[0] === p1[1]) { ok10 = false; }
      if (p1[0] !== p2[0] || p1[1] !== p2[1]) { ok10 = false; }
      for (let k = 0; k < p1.length; k++) {
        if (p1[k] === 12 || b9[p1[k]] !== 0) { ok10 = false; }
      }
    }
    chk(ok10, 'placeai');
    // 11 走子 AI 三档：合法且确定
    const b10: number[] = this.fresh();
    b10[12] = 2; b10[11] = 1; b10[10] = 1; b10[14] = 1; b10[2] = 1;
    let ok11: boolean = true;
    for (let df = 0; df < 3; df++) {
      const m1: SgMove | null = sgAiMove(b10, 2, df, false, 21);
      const m2: SgMove | null = sgAiMove(b10, 2, df, false, 21);
      if (m1 === null || m2 === null) { ok11 = false; continue; }
      if (m1.from !== m2.from || m1.to !== m2.to) { ok11 = false; }
      if (b10[m1.from] !== 2 || b10[m1.to] !== 0) { ok11 = false; }
      const d: number = Math.abs(m1.to - m1.from);
      if (d !== 1 && d !== 5) { ok11 = false; }
    }
    chk(ok11, 'moveai');
    // 12 普通 AI 见夹吃就吃
    const b11: number[] = this.fresh();
    b11[2] = 1; b11[22] = 1; b11[3] = 2; b11[6] = 2;
    const m12: SgMove | null = sgAiMove(b11, 2, 1, false, 3);
    chk(m12 !== null && m12.from === 6 && m12.to === 1 && m12.caps === 1, 'eaty');
    // 13 困难 AI 同样先吃
    const m13: SgMove | null = sgAiMove(b11, 2, 2, false, 3);
    chk(m13 !== null && m13.caps === 1, 'eath');
    // 14 深度 0 的搜索就是静态评估
    const b13: number[] = this.fresh();
    b13[0] = 1; b13[2] = 2; b13[3] = 2; b13[5] = 1;
    chk(sgSearch(b13, 2, false, false, 0, -SG_WIN * 2, SG_WIN * 2) === sgEval(b13, 2), 'depth0');
    // 15 对手只剩 1 枚 → 搜索直接判胜
    const b14: number[] = this.fresh();
    b14[0] = 1; b14[2] = 2; b14[3] = 2;
    chk(sgSearch(b14, 2, false, false, 2, -SG_WIN * 2, SG_WIN * 2) >= SG_WIN, 'termwin');
    // 16 提示：放子阶段给 2 个合法格 + 类别
    const h16: SgHint = sgHintFor(b9, 0, 1, 2, false);
    let ok16: boolean = (h16.kind === 'corner' || h16.kind === 'link' || h16.kind === 'setup') && h16.cells.length === 2;
    for (let k = 0; k < h16.cells.length; k++) {
      if (h16.cells[k] === 12 || b9[h16.cells[k]] !== 0) { ok16 = false; }
    }
    chk(ok16, 'hintplace');
    // 17 提示：走子阶段能夹吃时 kind=cap，且给的是合法走法
    const b15: number[] = this.fresh();
    b15[0] = 1; b15[2] = 2; b15[3] = 1; b15[5] = 1;
    const h17: SgHint = sgHintFor(b15, 1, 1, 2, false);
    chk(h17.kind === 'cap' && h17.cells.length === 2 && h17.n === 1 && ((h17.cells[0] === 5 && h17.cells[1] === 1) || (h17.cells[0] === 0 && h17.cells[1] === 1)), 'hintcap');
    // 18 满盘放子后三档 AI 连续 24 手走子都合法（含首手进中心、连吃换手）
    let bad: number = 0;
    for (let df = 0; df < 3; df++) {
      const bb: number[] = this.fresh();
      const hCells: number[] = [0, 1, 2, 3, 5, 6, 7, 8, 10, 11, 13, 15];
      for (let k = 0; k < 25; k++) {
        if (k === 12) { continue; }
        bb[k] = hCells.indexOf(k) >= 0 ? 1 : 2;
      }
      let who: number = 1;
      let cf: boolean = true;
      for (let ply = 0; ply < 24; ply++) {
        if (sgCount(bb, 1) <= 1 || sgCount(bb, 2) <= 1) { break; }
        const mm: SgMove | null = sgAiMove(bb, who, df, cf, df * 100 + ply + 1);
        if (mm === null) { break; }
        if (bb[mm.from] !== who || bb[mm.to] !== 0) { bad++; break; }
        const dd: number = Math.abs(mm.to - mm.from);
        if (dd !== 1 && dd !== 5) { bad++; break; }
        if (cf && who === 1 && mm.to !== 12) { bad++; break; }
        const nbb: number[] = sgApplyMove(bb, who, mm.from, mm.to);
        for (let k = 0; k < 25; k++) { bb[k] = nbb[k]; }
        if (who === 1 && cf) { cf = false; }
        if (mm.caps <= 0) { who = 3 - who; }
      }
    }
    chk(bad === 0, 'playout');
    // 19 RC821 放子（普通档）空盘首选必是中心四邻之一（争中心）
    const p19: number[] = sgPickPlace(this.fresh(), 2, 1, 3, 2);
    chk(p19.length === 2 && sgIsCenterN(p19[0]), 'placecenter');
    // 20 RC821 布防：人类抢走中心四邻、AI 新启发式放满后，人类 11→12 进中心时 AI 仍有合法走子（不会被三下困毙）
    const advList: number[] = [7, 11, 13, 17, 0, 24, 4, 20, 1, 5, 3, 15];
    let ok20: boolean = true;
    for (let df = 1; df <= 2; df++) {
      const pb: number[] = this.fresh();
      let hi: number = 0;
      for (let tn = 0; tn < 6; tn++) {
        for (let k = 0; k < 2; k++) { pb[advList[hi]] = 1; hi++; }
        for (let k = 0; k < 2; k++) {
          const pp: number[] = sgPickPlace(pb, 2, df, 7 + tn * 2 + k, 1);
          if (pp.length > 0) { pb[pp[0]] = 2; }
        }
      }
      const afterMove: number[] = sgApplyMove(pb, 1, 11, 12);
      if (sgLegalMoves(afterMove, 2, false).length === 0) { ok20 = false; }
    }
    chk(ok20, 'placementdefense');
    console.info('SEEGATEST ' + (pass === total ? 'PASS ' : 'FAIL ') + String(pass) + '/' + String(total));
    this.testing = false;
  }

  build() {
    Stack() {
      Scroll() {
        Column({ space: Space.xs }) {
          Row({ space: Space.xs }) {
            Image($r('app.media.gico_seega')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
            Text(TG('西加棋')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(1)
          }.width('100%').justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)

          Text(TG('古埃及夹吃棋：两子一夹就吃掉，吃光或困死对手！')).fontSize(FontSize.sm).fontColor(this.accentInk()).textAlign(TextAlign.Center).width('100%').maxLines(2)

          Row({ space: 6 }) {
            Text(this.statusText()).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.accentInk()).maxLines(1)
            Text('·').fontSize(FontSize.xs).fontColor(this.skSoft()).maxLines(1)
            Text(this.countsText()).fontSize(FontSize.xs).fontColor(this.skSoft()).maxLines(1)
          }.width('100%').justifyContent(FlexAlign.Center)

          Text(this.msg).fontSize(FontSize.sm).fontColor(this.skInk()).maxLines(2).textAlign(TextAlign.Center).width('100%').height(40)

          Row({ space: 4 }) {
            Button(TG('提示') + ' (' + String(this.hintsLeft) + ')').fontSize(FontSize.xxs).fontWeight(FontWeight.Bold).padding({ left: 0, right: 0 })
              .backgroundColor(this.theme.surfaceAlt).fontColor(this.skInk()).height(34).layoutWeight(1)
              .enabled(!this.over && this.turn === 1).onClick(() => { this.hintNow(); })
            Button(TG('撤销')).fontSize(FontSize.xxs).fontWeight(FontWeight.Bold).padding({ left: 0, right: 0 })
              .backgroundColor(this.theme.surfaceAlt).fontColor(this.skInk()).height(34).layoutWeight(0.85)
              .enabled(!this.over && this.turn === 1 && this.canUndo).onClick(() => { this.undo(); })
            Button(TG('重开')).fontSize(FontSize.xxs).fontWeight(FontWeight.Bold).padding({ left: 0, right: 0 })
              .backgroundColor(this.theme.surfaceAlt).fontColor(this.skInk()).height(34).layoutWeight(0.9)
              .onClick(() => { Haptics.tap(); this.reset(); })
            Button(TG('怎么玩') + (this.showHelp ? ' ▴' : ' ▾')).fontSize(FontSize.xxs).fontWeight(FontWeight.Bold).padding({ left: 0, right: 0 })
              .fontColor('#FFFFFF').backgroundColor(Palette.violet).height(34).layoutWeight(1.25)
              .onClick(() => { Haptics.tick(); this.showHelp = !this.showHelp; })
          }.width('100%')

          Column({ space: 0 }) {
            ForEach(this.range(SG_N), (r: number) => {
              Row({ space: 0 }) {
                ForEach(this.range(SG_N), (c: number) => {
                  Stack() {
                    if (c * 1 + r * SG_N === SG_CENTER && this.board[SG_CENTER] === 0) {
                      Text('✕').fontSize(22).fontWeight(FontWeight.Bold).fontColor(this.gridColor())
                    }
                    if (this.board[r * SG_N + c] !== 0) {
                      Column()
                        .width('74%').height('74%').borderRadius(999)
                        .backgroundColor(this.board[r * SG_N + c] === 1 ? this.stoneDark() : this.stoneLight())
                        .border({ width: 1, color: this.board[r * SG_N + c] === 1 ? this.stoneDarkEdge() : this.stoneLightEdge() })
                      if (this.lastCell === r * SG_N + c) {
                        Column().width('24%').height('24%').borderRadius(999)
                          .backgroundColor(this.board[r * SG_N + c] === 1 ? '#FFD166' : '#4F46E5')
                      }
                    }
                    if (this.sel === r * SG_N + c) {
                      Column().width('90%').height('90%').borderRadius(999).border({ width: 2.5, color: Palette.violet })
                    }
                    if (this.isTarget(r * SG_N + c)) {
                      Column().width('26%').height('26%').borderRadius(999).backgroundColor(Palette.violet)
                    }
                    if (this.isHint(r * SG_N + c)) {
                      Column().width('84%').height('84%').borderRadius(999).border({ width: 2.5, color: Palette.amber })
                    }
                  }
                  .layoutWeight(1)
                  .aspectRatio(1)
                  .backgroundColor(this.cellBg(r, c))
                  .borderWidth({ right: 0.6, bottom: 0.6 })
                  .borderColor(this.gridColor())
                  .onClick(() => { this.onCellTap(r * SG_N + c); })
                  .id('sg_' + String(r) + '_' + String(c))
                  .accessibilityLevel('no')
                }, (c: number) => 'c' + String(r) + '_' + String(c) + '_' + String(this.tickN))
              }.width('100%')
            }, (r: number) => 'r' + String(r) + '_' + String(this.tickN))
          }
          .width('100%')
          .constraintSize({ maxWidth: 420 })
          .borderRadius(Radius.sm)
          .clip(true)
          .border({ width: 0.8, color: this.gridColor() })
          .direction(Direction.Ltr)

          if (this.over) {
            Button(TG('重开')).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor('#FFFFFF').backgroundColor('#2563EB').height(40).width('100%').borderRadius(10)
              .onClick(() => { Haptics.tap(); this.reset(); })
          }

          if (this.showHelp) {
            Column({ space: 4 }) {
              ForEach(this.helpLines(), (ln: string, i: number) => {
                Text(ln).fontSize(FontSize.xxs).fontColor(this.skSoft()).width('100%').textAlign(TextAlign.Center)
              }, (ln: string, i: number) => 'h' + String(i) + '_' + this.langCode)
            }.width('100%')
          }
        }
        .width('100%')
        .constraintSize({ maxWidth: 460 })
        .padding({ left: Space.md, right: Space.md, top: Space.sm, bottom: Space.xl })
        .alignItems(HorizontalAlign.Center)
      }
      .width('100%').height('100%').scrollBar(BarState.Off)
    }
    .width('100%').height('100%')
    .backgroundColor(Skin.pageBg(this.theme.bg))
    .alignContent(Alignment.Top)
  }
}
