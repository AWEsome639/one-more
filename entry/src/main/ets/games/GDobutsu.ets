/**
 * #441 动物将棋 Dobutsu Shogi（どうぶつしょうぎ，3 列 × 4 行迷你将棋）
 *
 * 规则（依据 Moddable Rules「Dobutsu Shogi」规则页、Vancouver Shogi Club「Animal Shogi」页面，以及本项目选品调研
 * out/artscale/candidate_games.md；本应用在此基础上明确边界。玩法为公有领域传统棋规，动物棋子与全部代码/绘制为原创）：
 *   · 棋盘：3 列 × 4 行 = 12 格（idx = r*3 + c，r=0 为电脑（后手）底线，r=3 为你的底线；你先手）。
 *   · 棋子：每方 4 枚 —— 狮子（王，八方向各走 1 格）、长颈鹿（上下左右各走 1 格）、大象（斜四方向各走 1 格）、小鸡（向前 1 格）。
 *     开局：电脑底线一排「长颈鹿—狮子—大象」，电脑小鸡在狮子正前方；你的底线一排「大象—狮子—长颈鹿」，你的小鸡在狮子正前方。
 *   · 每回合把一枚己子走到相邻 1 格（按各自走法），目标格为空或为敌子（吃掉它）；任何走法都不得让己方狮子处于被吃状态。
 *   · 持驹与打入：吃掉的敌子进入你的「持驹」（母鸡被吃后降回小鸡）；之后可花一手把持驹打到任意空格。
 *     小鸡直接打在对方底线不升变，且因无法前进而不能再动；本作不设二雏同列等限制（与 3×4 迷你将棋通行规则一致）。
 *   · 升变：小鸡走到对方底线（你的小鸡到 r=0、电脑小鸡到 r=3）必须升变为「母鸡」；母鸡可走除斜后方外的任意相邻 1 格（6 方向）。
 *   · 胜利（两条）：① 吃掉对方的狮子；② 己方狮子安全走到对方底线（你到 r=0、电脑到 r=3）——即「入阵胜」。
 *   · 无子可动（将死或困毙）：轮到某方却没有任何合法着法，该方判负。
 *   · 和棋（本应用约定）：同一局面（棋盘 + 双方持驹 + 行棋方）第三次出现，判和（含循环将军）。
 *   · 难度（只影响电脑搜索与提示次数，AI 只从合法走法里选，不作弊）：
 *     简单 = 1 层静态评估前三随机（60/25/15 权重），有立即获胜步必走，提示 3 次；
 *     普通 = 迭代加深 αβ 至 6 层（限时 800ms），提示 2 次；困难 = 迭代加深至 10 层（限时 1500ms），提示 1 次。
 *     提示搜索 2/3 层（限时 700ms，确定性）。
 *   · RC778 起：普通/困难档根节点用全窗口求精确值，对「同分最优步」随机选取并打乱非首选顺序（与 RC777 苏拉卡尔塔棋/达拉棋同一思路，
 *     且避免收窄窗口上界被误判为同分）；提示保持确定性。
 *   · 计分：胜 100 / 和 40 / 负 20，每提示 −5，最低 20。
 * 规则 / 搜索 / 绘制 / 提示 / 自测均为原创原生实现（Python 原型 out/verify/rc778/dobutsu_ref.py 先行校验，探针 21/21）。
 */
import { FontSize, Space, Theme } from '../core/Design';
import { Skin } from '../core/Skin';
import { Haptics } from '../core/Haptics';
import { TG, TG2, TG4 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';

const DB_ROWS: number = 4;
const DB_COLS: number = 3;
const DB_N: number = 12;
const DB_ME: number = 1;
const DB_AI: number = 2;
const DB_LION: number = 1;
const DB_GIRAFFE: number = 2;
const DB_ELEPHANT: number = 3;
const DB_CHICK: number = 4;
const DB_HEN: number = 5;
const DB_MATE: number = 100000;
const DB_INF: number = 1000000000;
const DB_W: number = 270;
const DB_H: number = 348;
const DB_M: number = 18;
const DB_CELL: number = 78;

interface DbMove { from: number; to: number; drop: number; }
interface DbState { b: number[]; hm: number[]; ha: number[]; }
interface DbSearchCtx { nodes: number; t0: number; limit: number; aborted: boolean; }
interface DbPick { move: DbMove; value: number; nodes: number; depth: number; }

// 棋子编码：value = (who << 3) | kind（你 9..13，电脑 17..21）；owner = v >> 3，kind = v & 7
function dbMk(who: number, k: number): number { return (who << 3) | k; }
function dbOwner(v: number): number { return v >> 3; }
function dbKind(v: number): number { return v & 7; }
function dbRow(i: number): number { return Math.floor(i / DB_COLS); }
function dbCol(i: number): number { return i % DB_COLS; }
function dbLastRow(who: number): number { return who === DB_ME ? 0 : 3; }
function dbHand0(): number[] { return [0, 0, 0, 0, 0, 0]; }

const DB_LION_DIRS: number[][] = [[-1, -1], [-1, 0], [-1, 1], [0, -1], [0, 1], [1, -1], [1, 0], [1, 1]];
const DB_GIRAFFE_DIRS: number[][] = [[-1, 0], [1, 0], [0, -1], [0, 1]];
const DB_ELEPHANT_DIRS: number[][] = [[-1, -1], [-1, 1], [1, -1], [1, 1]];
const DB_HEN_ME_DIRS: number[][] = [[-1, -1], [-1, 0], [-1, 1], [0, -1], [0, 1], [1, 0]];
const DB_HEN_AI_DIRS: number[][] = [[1, -1], [1, 0], [1, 1], [0, -1], [0, 1], [-1, 0]];
const DB_CHICK_ME_DIRS: number[][] = [[-1, 0]];
const DB_CHICK_AI_DIRS: number[][] = [[1, 0]];

function dbDirs(k: number, who: number): number[][] {
  if (k === DB_CHICK) { return who === DB_ME ? DB_CHICK_ME_DIRS : DB_CHICK_AI_DIRS; }
  if (k === DB_HEN) { return who === DB_ME ? DB_HEN_ME_DIRS : DB_HEN_AI_DIRS; }
  if (k === DB_GIRAFFE) { return DB_GIRAFFE_DIRS; }
  if (k === DB_ELEPHANT) { return DB_ELEPHANT_DIRS; }
  if (k === DB_LION) { return DB_LION_DIRS; }
  return [];
}

function dbInitBoard(): number[] {
  const b: number[] = [];
  for (let i = 0; i < DB_N; i++) { b.push(0); }
  b[0] = dbMk(DB_AI, DB_GIRAFFE); b[1] = dbMk(DB_AI, DB_LION); b[2] = dbMk(DB_AI, DB_ELEPHANT); b[4] = dbMk(DB_AI, DB_CHICK);
  b[7] = dbMk(DB_ME, DB_CHICK); b[9] = dbMk(DB_ME, DB_ELEPHANT); b[10] = dbMk(DB_ME, DB_LION); b[11] = dbMk(DB_ME, DB_GIRAFFE);
  return b;
}

function dbCount(b: number[], who: number): number {
  let n: number = 0;
  for (let i = 0; i < DB_N; i++) { if (b[i] !== 0 && dbOwner(b[i]) === who) { n += 1; } }
  return n;
}

function dbLionSq(b: number[], who: number): number {
  for (let i = 0; i < DB_N; i++) {
    if (b[i] !== 0 && dbOwner(b[i]) === who && dbKind(b[i]) === DB_LION) { return i; }
  }
  return -1;
}

function dbAttacked(b: number[], sq: number, by: number): boolean {
  const r0: number = dbRow(sq);
  const c0: number = dbCol(sq);
  for (let i = 0; i < DB_N; i++) {
    const v: number = b[i];
    if (v === 0 || dbOwner(v) !== by) { continue; }
    const r: number = dbRow(i);
    const c: number = dbCol(i);
    const ds: number[][] = dbDirs(dbKind(v), by);
    for (let j = 0; j < ds.length; j++) {
      if (r + ds[j][0] === r0 && c + ds[j][1] === c0) { return true; }
    }
  }
  return false;
}

function dbInCheck(b: number[], who: number): boolean {
  const sq: number = dbLionSq(b, who);
  if (sq < 0) { return false; }
  return dbAttacked(b, sq, 3 - who);
}

/** 伪合法着法：己方棋子一步走子 + 持驹打入任意空格（未做己方狮子安全检查） */
function dbPseudo(st: DbState, who: number): DbMove[] {
  const b: number[] = st.b;
  const out: DbMove[] = [];
  for (let s = 0; s < DB_N; s++) {
    const v: number = b[s];
    if (v === 0 || dbOwner(v) !== who) { continue; }
    const r: number = dbRow(s);
    const c: number = dbCol(s);
    const ds: number[][] = dbDirs(dbKind(v), who);
    for (let j = 0; j < ds.length; j++) {
      const nr: number = r + ds[j][0];
      const nc: number = c + ds[j][1];
      if (nr < 0 || nr >= DB_ROWS || nc < 0 || nc >= DB_COLS) { continue; }
      const t: number = nr * DB_COLS + nc;
      if (b[t] === 0 || dbOwner(b[t]) !== who) { out.push({ from: s, to: t, drop: 0 }); }
    }
  }
  const hand: number[] = who === DB_ME ? st.hm : st.ha;
  const kinds: number[] = [DB_GIRAFFE, DB_ELEPHANT, DB_CHICK];
  for (let k = 0; k < kinds.length; k++) {
    if (hand[kinds[k]] > 0) {
      for (let t = 0; t < DB_N; t++) {
        if (b[t] === 0) { out.push({ from: -1, to: t, drop: kinds[k] }); }
      }
    }
  }
  return out;
}

function dbApply(st: DbState, who: number, m: DbMove): DbState {
  const nb: number[] = st.b.slice();
  const nhm: number[] = st.hm.slice();
  const nha: number[] = st.ha.slice();
  const hand: number[] = who === DB_ME ? nhm : nha;
  if (m.from < 0) {
    hand[m.drop] -= 1;
    nb[m.to] = dbMk(who, m.drop);
    return { b: nb, hm: nhm, ha: nha };
  }
  const k: number = dbKind(nb[m.from]);
  nb[m.from] = 0;
  if (nb[m.to] !== 0) {
    let ck: number = dbKind(nb[m.to]);
    if (ck === DB_HEN) { ck = DB_CHICK; }
    if (ck !== DB_LION) { hand[ck] += 1; }
  }
  let nk: number = k;
  if (k === DB_CHICK && dbRow(m.to) === dbLastRow(who)) { nk = DB_HEN; }
  nb[m.to] = dbMk(who, nk);
  return { b: nb, hm: nhm, ha: nha };
}

/** 立即获胜的着法：吃掉对方狮子；或己方狮子走到对方底线（入阵胜；是否安全由 dbLegal 过滤） */
function dbWinMove(st: DbState, who: number, m: DbMove): boolean {
  if (m.from < 0) { return false; }
  const b: number[] = st.b;
  if (dbKind(b[m.from]) === DB_LION && dbRow(m.to) === dbLastRow(who)) { return true; }
  if (b[m.to] !== 0 && dbKind(b[m.to]) === DB_LION) { return true; }
  return false;
}

/** 全部合法着法：过滤掉走后己方狮子被吃 / 入阵落点被守护的着法 */
function dbLegal(st: DbState, who: number): DbMove[] {
  const b: number[] = st.b;
  const ms: DbMove[] = dbPseudo(st, who);
  const out: DbMove[] = [];
  for (let i = 0; i < ms.length; i++) {
    const m: DbMove = ms[i];
    const isLionStep: boolean = m.from >= 0 && dbKind(b[m.from]) === DB_LION;
    if (dbWinMove(st, who, m)) {
      if (isLionStep) {
        if (!dbInCheck(dbApply(st, who, m).b, who)) { out.push(m); }
      } else {
        out.push(m);
      }
    } else if (!dbInCheck(dbApply(st, who, m).b, who)) {
      out.push(m);
    }
  }
  return out;
}

function dbPieceVal(k: number): number {
  if (k === DB_GIRAFFE) { return 400; }
  if (k === DB_ELEPHANT) { return 350; }
  if (k === DB_CHICK) { return 150; }
  if (k === DB_HEN) { return 430; }
  return 0;
}

function dbSideEval(st: DbState, side: number): number {
  const b: number[] = st.b;
  const hand: number[] = side === DB_ME ? st.hm : st.ha;
  let s: number = hand[DB_GIRAFFE] * 400 + hand[DB_ELEPHANT] * 350 + hand[DB_CHICK] * 150;
  for (let i = 0; i < DB_N; i++) {
    const v: number = b[i];
    if (v === 0 || dbOwner(v) !== side) { continue; }
    const k: number = dbKind(v);
    const r: number = dbRow(i);
    s += dbPieceVal(k);
    if (k === DB_LION) {
      if (side === DB_ME) { s += r === 1 ? 30 : (r === 2 ? 8 : 0); }
      else { s += r === 2 ? 30 : (r === 1 ? 8 : 0); }
    } else if (k === DB_CHICK) {
      if (side === DB_ME) { s += r === 1 ? 24 : (r === 2 ? 8 : 0); }
      else { s += r === 2 ? 24 : (r === 1 ? 8 : 0); }
    } else if (k === DB_HEN) {
      if (dbCol(i) === 1) { s += 8; }
    }
  }
  return s;
}

/** 叶子静态评估（行棋方视角）：子力 + 持驹 + 狮子/小鸡推进 + 母鸡中路 */
function dbEval(st: DbState, who: number): number { return dbSideEval(st, who) - dbSideEval(st, 3 - who); }

function dbNegamax(st: DbState, who: number, depth: number, alphaIn: number, betaIn: number, sc: DbSearchCtx): number {
  sc.nodes += 1;
  if ((sc.nodes & 127) === 0 && Date.now() - sc.t0 > sc.limit) { sc.aborted = true; }
  if (sc.aborted) { return alphaIn; }
  if (dbLionSq(st.b, who) < 0) { return -(DB_MATE + depth); }
  if (dbLionSq(st.b, 3 - who) < 0) { return DB_MATE + depth; }
  if (depth <= 0) {
    // 叶子末端检查：无合法着法判负；有立即获胜着法（吃狮 / 入阵胜）直接取胜分，避免地平线效应漏看一步杀
    const ms0: DbMove[] = dbLegal(st, who);
    if (ms0.length === 0) { return -(DB_MATE + depth); }
    for (let i = 0; i < ms0.length; i++) { if (dbWinMove(st, who, ms0[i])) { return DB_MATE + depth; } }
    return dbEval(st, who);
  }
  const ms: DbMove[] = dbLegal(st, who);
  if (ms.length === 0) { return -(DB_MATE + depth); }
  let alpha: number = alphaIn;
  const beta: number = betaIn;
  let best: number = -DB_INF;
  for (let i = 0; i < ms.length; i++) {
    let v: number = 0;
    if (dbWinMove(st, who, ms[i])) {
      v = DB_MATE + depth;
    } else {
      v = -dbNegamax(dbApply(st, who, ms[i]), 3 - who, depth - 1, -beta, -alpha, sc);
      if (sc.aborted) { return alpha; }
    }
    if (v > best) { best = v; }
    if (best > alpha) { alpha = best; }
    if (alpha >= beta) { break; }
  }
  return best;
}

// RC780：AI 档的重复局面规避。aiTurn 选步前把当前对局已出现过的局面键（posSeen）暂存到模块级表；
// 根节点对「走完后局面将第 2 次 / 第 3 次重现」的着法施加和棋惩罚（第 3 次即判和 → 重罚；第 2 次 → 轻罚），
// 让 AI 档优先求变、不轻易把对局拖进三次重复和棋。提示档（jitterTie=false）与简单档不读该表。
let dbRepKeys: string[] = [];

function dbPosKey(st: DbState, turn: number): string {
  return st.b.join(',') + '|' + st.hm.join('') + '|' + st.ha.join('') + '|' + String(turn);
}

function dbNone(): DbMove { return { from: -2, to: -2, drop: -2 }; }
function dbSame(a: DbMove, b: DbMove): boolean { return a.from === b.from && a.to === b.to && a.drop === b.drop; }
function dbPick(move: DbMove, value: number, nodes: number, depth: number): DbPick { return { move: move, value: value, nodes: nodes, depth: depth }; }

function dbOrderFirst(moves: DbMove[], first: DbMove): DbMove[] {
  const out: DbMove[] = [];
  if (first.from !== -2) { out.push(first); }
  for (let i = 0; i < moves.length; i++) {
    if (first.from !== -2 && dbSame(moves[i], first)) { continue; }
    out.push(moves[i]);
  }
  return out;
}

/** 迭代加深 αβ：depthMax 层、limitMs 限时；超时丢弃未完成层并取上一层最优合法步 */
function dbIterDeep(st: DbState, who: number, depthMax: number, limitMs: number): DbPick {
  const moves: DbMove[] = dbLegal(st, who);
  if (moves.length === 0) { return dbPick(dbNone(), -DB_MATE, 0, 0); }
  const sc: DbSearchCtx = { nodes: 0, t0: Date.now(), limit: limitMs, aborted: false };
  let best: DbMove = moves[0];
  let bestV: number = 0;
  let reached: number = 0;
  for (let d = 1; d <= depthMax; d++) {
    // RC778：AI 档（普通 800ms / 困难 1500ms）根节点全窗口求精确值，对同分最优步随机选取并打乱非首选顺序；提示（700ms）保持确定性（窄窗 αβ）。
    const jitterTie: boolean = limitMs > 700;
    const ordered: DbMove[] = dbOrderFirst(moves, reached > 0 ? best : dbNone());
    if (jitterTie) {
      for (let k = ordered.length - 1; k > 1; k--) {
        const j: number = 1 + Math.floor(Math.random() * k);
        const tmp: DbMove = ordered[k];
        ordered[k] = ordered[j];
        ordered[j] = tmp;
      }
    }
    let alpha: number = -DB_INF;
    let localBest: DbMove = ordered[0];
    let localV: number = -DB_INF;
    let complete: boolean = true;
    for (let i = 0; i < ordered.length; i++) {
      let v: number = 0;
      if (dbWinMove(st, who, ordered[i])) {
        v = DB_MATE + d;
      } else {
        const child: DbState = dbApply(st, who, ordered[i]);
        v = -dbNegamax(child, 3 - who, d - 1, -DB_INF, jitterTie ? DB_INF : -alpha, sc);
        if (sc.aborted) { complete = false; break; }
        // RC780：AI 档重复局面规避（只罚非胜分着法；提示 700ms 的 jitterTie=false 路径不进入）。
        if (jitterTie && dbRepKeys.length > 0 && v < DB_MATE - 1000) {
          const childKey: string = dbPosKey(child, 3 - who);
          let seen: number = 0;
          for (let q = 0; q < dbRepKeys.length; q++) { if (dbRepKeys[q] === childKey) { seen += 1; } }
          if (seen >= 2) { v = -250; } else if (seen === 1) { v = v - 50; }
        }
      }
      if (v > localV || (jitterTie && v === localV && v > -DB_INF && Math.random() < 0.5)) { localV = v; localBest = ordered[i]; }
      if (v > alpha) { alpha = v; }
    }
    if (complete) { best = localBest; bestV = localV; reached = d; }
    else { break; }
  }
  return dbPick(best, bestV, sc.nodes, reached);
}

/** 简单档：1 层静态评估（有立即获胜步必走）；在接近最优的前三名里按 60/25/15 随机 */
function dbEasyPick(st: DbState, who: number): DbPick {
  const moves: DbMove[] = dbLegal(st, who);
  if (moves.length === 0) { return dbPick(dbNone(), -DB_MATE, 0, 0); }
  const wins: number[] = [];
  for (let i = 0; i < moves.length; i++) { if (dbWinMove(st, who, moves[i])) { wins.push(i); } }
  if (wins.length > 0) {
    const wi: number = wins[Math.floor(Math.random() * wins.length)];
    return dbPick(moves[wi], DB_MATE, moves.length, 1);
  }
  const idx: number[] = [];
  const vals: number[] = [];
  for (let i = 0; i < moves.length; i++) {
    const nb: DbState = dbApply(st, who, moves[i]);
    const v: number = -dbEval(nb, 3 - who);
    idx.push(i);
    vals.push(v);
    let j: number = idx.length - 1;
    while (j > 0 && vals[j] > vals[j - 1]) {
      const ti: number = idx[j - 1]; idx[j - 1] = idx[j]; idx[j] = ti;
      const tv: number = vals[j - 1]; vals[j - 1] = vals[j]; vals[j] = tv;
      j -= 1;
    }
  }
  const top: number = Math.min(3, idx.length);
  let slot: number = 0;
  if (top >= 3) {
    const r: number = Math.random();
    slot = r < 0.6 ? 0 : (r < 0.85 ? 1 : 2);
  } else if (top === 2) {
    slot = Math.random() < 0.75 ? 0 : 1;
  }
  return dbPick(moves[idx[slot]], vals[slot], moves.length, 1);
}

function dbChooseAi(st: DbState, who: number, level: number): DbPick {
  if (level <= 0) { return dbEasyPick(st, who); }
  if (level === 1) { return dbIterDeep(st, who, 6, 800); }
  return dbIterDeep(st, who, 10, 1500);
}

function dbHint(st: DbState, who: number, depth: number): DbPick {
  return dbIterDeep(st, who, depth, 700);
}

@Component
export struct GDobutsu {
  @StorageProp('lang') langCode: string = 'zh';
  @StorageProp('skin') private skinRev: string = 'classic';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private board: number[] = dbInitBoard();
  @State private handMe: number[] = dbHand0();
  @State private handAi: number[] = dbHand0();
  @State private turn: number = DB_ME;
  @State private selected: number = -1;
  @State private selHand: number = 0;
  @State private hintFrom: number = -1;
  @State private hintTo: number = -1;
  @State private hintKind: number = 0;
  @State private hintsMax: number = 2;
  @State private hintsLeft: number = 2;
  @State private over: boolean = false;
  @State private outcome: number = 0;
  @State private msgKey: string = '';
  @State private msgArg: string = '';
  @State private msgSuffix: string = '';
  @State private msgSuffix2: string = '';
  @State private whyKey: string = '';
  @State private whyA: number = 0;
  @State private whyB: number = 0;
  @State private whyC: number = 0;

  private diff: number = 1;
  private startedAt: number = 0;
  private testing: boolean = false;
  private seq: number = 0;
  private movesPlayed: number = 0;
  private posSeen: string[] = [];
  private ready: boolean = false;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));

  aboutToAppear(): void {
    LanRace.noteStart();
    this.reset();
    const s0: number = this.seq;
    setTimeout(() => { if (s0 === this.seq) { this.runSelfTest(); } }, 80);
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
  private myCount(): number { return dbCount(this.board, DB_ME); }
  private aiCount(): number { return dbCount(this.board, DB_AI); }
  private st(): DbState { return { b: this.board, hm: this.handMe, ha: this.handAi }; }

  private pieceNameKey(k: number): string {
    if (k === DB_LION) { return '狮子'; }
    if (k === DB_GIRAFFE) { return '长颈鹿'; }
    if (k === DB_ELEPHANT) { return '大象'; }
    if (k === DB_CHICK) { return '小鸡'; }
    return '母鸡';
  }

  private handDigits(who: number): string {
    const h: number[] = who === DB_ME ? this.handMe : this.handAi;
    return String(h[DB_GIRAFFE]) + String(h[DB_ELEPHANT]) + String(h[DB_CHICK]);
  }

  private handText(who: number): string {
    const h: number[] = who === DB_ME ? this.handMe : this.handAi;
    let s: string = '';
    const kinds: number[] = [DB_GIRAFFE, DB_ELEPHANT, DB_CHICK];
    for (let i = 0; i < kinds.length; i++) {
      const n: number = h[kinds[i]];
      if (n > 0) {
        if (s.length > 0) { s += '  '; }
        s += TG(this.pieceNameKey(kinds[i])) + ' ×' + String(n);
      }
    }
    return s.length > 0 ? s : '—';
  }

  private aiHandLine(): string {
    return TG('电脑的持驹：{0}').replace('{0}', this.handText(DB_AI));
  }

  private currentMsg(): string {
    let s: string = TG(this.msgKey);
    if (this.msgArg.length > 0) { s = s.replace('{0}', TG(this.msgArg)); }
    if (this.msgSuffix.length > 0) { s = s + ' ' + TG(this.msgSuffix); }
    if (this.msgSuffix2.length > 0) { s = s + ' ' + TG(this.msgSuffix2); }
    return s;
  }

  // ───────── 皮肤取色 ─────────

  private skSurface(): string { return Skin.surfaceBg(this.theme.surface); }
  private skPanel(): string { return Skin.altBg(this.theme.surfaceAlt); }
  private cardsDark(): boolean { return Skin.isDarkBg(this.skSurface()); }
  private skInk(): string { return Skin.inkColor(this.theme.ink); }
  private skSoft(): string { return Skin.inkSoftColor(this.theme.inkSoft); }
  private accentInk(): string { return this.cardsDark() ? '#A7F3D0' : '#047857'; }
  private youTileFill(): string { return this.cardsDark() ? '#FDE68A' : '#FFF7E6'; }
  private youTileEdge(): string { return this.cardsDark() ? '#FBBF24' : '#D97706'; }
  private aiTileFill(): string { return this.cardsDark() ? '#E0E7FF' : '#EEF2FF'; }
  private aiTileEdge(): string { return this.cardsDark() ? '#A5B4FC' : '#6366F1'; }
  private youInk(): string { return this.cardsDark() ? '#78350F' : '#B45309'; }
  private aiInk(): string { return this.cardsDark() ? '#312E81' : '#4338CA'; }
  private combColor(): string { return '#E11D48'; }
  private selColor(): string { return this.cardsDark() ? '#34D399' : '#059669'; }
  private stepColor(): string { return this.cardsDark() ? '#38BDF8' : '#0284C7'; }
  private capColor(): string { return this.cardsDark() ? '#FB7185' : '#E11D48'; }
  private hintFromColor(): string { return this.cardsDark() ? '#22D3EE' : '#0891B2'; }
  private cellColor(): string { return this.cardsDark() ? '#20283A' : '#FFFFFF'; }
  private cellLine(): string { return this.cardsDark() ? '#3A4763' : '#D9DEE8'; }
  private chipActiveBg(): string { return this.cardsDark() ? '#064E3B' : '#D1FAE5'; }

  // ───────── 文案（只存语义 key，build 时实时本地化） ─────────

  private say(key: string, arg: string, suffix: string): void {
    this.msgKey = key; this.msgArg = arg; this.msgSuffix = suffix; this.msgSuffix2 = ''; this.clearWhy();
  }
  private clearWhy(): void { this.whyKey = ''; this.whyA = 0; this.whyB = 0; this.whyC = 0; }
  private clearHint(): void { this.hintFrom = -1; this.hintTo = -1; this.hintKind = 0; }
  private hintUsable(): boolean { return !this.over && !this.testing && this.turn === DB_ME && this.hintsLeft > 0; }
  private statusText(): string {
    if (this.over) { return TG('对局结束'); }
    if (this.turn === DB_AI) { return TG('电脑思考中…'); }
    return TG('你的回合');
  }

  // ───────── 生命周期 / 回合 ─────────

  private reset(): void {
    this.diff = this.testing ? 1 : GameDiff.of('dobutsu_shogi');
    this.hintsMax = this.hintsOf(this.diff);
    this.hintsLeft = this.hintsMax;
    this.board = dbInitBoard();
    this.handMe = dbHand0();
    this.handAi = dbHand0();
    this.turn = DB_ME;
    this.selected = -1;
    this.selHand = 0;
    this.hintFrom = -1;
    this.hintTo = -1;
    this.hintKind = 0;
    this.over = false;
    this.outcome = 0;
    this.msgKey = '点你的棋子，或点持驹打入。';
    this.msgArg = '';
    this.msgSuffix = '';
    this.msgSuffix2 = '';
    this.clearWhy();
    this.movesPlayed = 0;
    this.posSeen = [this.posKey()];
    this.startedAt = Date.now();
    this.seq += 1;
    this.drawBoard();
    if (!this.testing) {
      console.info('DOBUTSU_START diff=' + String(this.diff) + ' hints=' + String(this.hintsMax) + ' turn=me');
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

  private posKey(): string {
    return dbPosKey(this.st(), this.turn);
  }

  /** 记录当前局面（棋盘 + 双方持驹 + 行棋方）：第三次出现判和 */
  private recordDraw(): boolean {
    const key: string = this.posKey();
    let c: number = 1;
    for (let i = 0; i < this.posSeen.length; i++) { if (this.posSeen[i] === key) { c += 1; } }
    this.posSeen.push(key);
    if (c >= 3) { this.finish(0, 'repeat'); return true; }
    return false;
  }

  /** 人类一回合彻底结束后的统一收尾：轮到电脑前先看电脑是否已无合法着法 */
  private endHumanTurn(): void {
    if (this.over) { return; }
    if (dbLegal(this.st(), DB_AI).length === 0) { this.finish(1, 'stuck_ai'); return; }
    this.turn = DB_AI;
    this.selHand = 0;
    if (this.recordDraw()) { return; }
    this.seq += 1;
    this.drawBoard();
    if (!this.testing) { this.scheduleAi(); }
  }

  private aiTurn(s: number): void {
    if (s !== this.seq || this.testing || this.over || this.turn !== DB_AI) { return; }
    const t0: number = Date.now();
    const st: DbState = this.st();
    dbRepKeys = this.posSeen.slice();
    const p: DbPick = dbChooseAi(st, DB_AI, this.diff);
    dbRepKeys = [];
    if (p.move.from === -2) { this.finish(1, 'stuck_ai'); return; }
    const m: DbMove = p.move;
    const win: boolean = dbWinMove(st, DB_AI, m);
    const movedKind: number = m.from >= 0 ? dbKind(this.board[m.from]) : 0;
    const capV: number = m.from >= 0 ? this.board[m.to] : 0;
    const capKind: number = capV !== 0 ? dbKind(capV) : 0;
    const st2: DbState = dbApply(st, DB_AI, m);
    const promoted: boolean = m.from >= 0 && movedKind === DB_CHICK && dbKind(st2.b[m.to]) === DB_HEN;
    this.board = st2.b; this.handMe = st2.hm; this.handAi = st2.ha;
    this.movesPlayed += 1;
    this.turn = DB_ME;
    this.selected = -1;
    this.selHand = 0;
    this.clearHint();
    this.clearWhy();
    this.msgArg = '';
    this.msgSuffix = '';
    this.msgSuffix2 = '';
    let kindTxt: string = 'move';
    if (win) {
      if (capKind === DB_LION) { kindTxt = 'lion'; } else { kindTxt = 'try'; }
    } else if (m.from < 0) {
      kindTxt = 'drop';
      this.msgKey = '电脑打入了{0}。'; this.msgArg = this.pieceNameKey(m.drop);
    } else if (capKind !== 0) {
      kindTxt = promoted ? 'capture_promote' : 'capture';
      this.msgKey = '电脑吃掉了你的{0}。'; this.msgArg = this.pieceNameKey(capKind);
      if (promoted) { this.msgSuffix = '电脑的小鸡升变为母鸡！'; }
    } else if (promoted) {
      kindTxt = 'promote';
      this.msgKey = '电脑的小鸡升变为母鸡！';
    } else {
      this.msgKey = '电脑走了一步。';
    }
    if (!win && dbInCheck(this.board, DB_ME)) {
      if (this.msgSuffix.length > 0) { this.msgSuffix2 = '你被将军了！'; } else { this.msgSuffix = '你被将军了！'; }
    }
    if (!this.testing) {
      console.info('DOBUTSU_AI kind=' + kindTxt + ' from=' + String(m.from) + ' to=' + String(m.to) + ' drop=' + String(m.drop) + ' depth=' + String(p.depth) + ' nodes=' + String(p.nodes) + ' ms=' + String(Date.now() - t0) + ' value=' + String(p.value) + ' my=' + String(this.myCount()) + ' ai=' + String(this.aiCount()) + ' hm=' + this.handDigits(DB_ME) + ' ha=' + this.handDigits(DB_AI));
    }
    if (win) { this.finish(-1, capKind === DB_LION ? 'lion' : 'try'); return; }
    if (dbLegal(st2, DB_ME).length === 0) { this.finish(-1, 'stuck_me'); return; }
    if (this.recordDraw()) { return; }
    this.drawBoard();
  }

  private finish(outcome: number, reason: string): void {
    if (this.over) { return; }
    this.over = true;
    this.outcome = outcome;
    this.selected = -1;
    this.selHand = 0;
    this.clearHint();
    this.clearWhy();
    this.seq += 1;
    const hintsUsed: number = this.hintsMax - this.hintsLeft;
    const sc: number = this.scoreFor(outcome, hintsUsed);
    let key: string = '';
    if (outcome === 1) {
      if (reason === 'lion') { key = '你抓住了对手的狮子，赢了！'; }
      else if (reason === 'try') { key = '你的狮子冲到对方底线，赢了！'; }
      else { key = '电脑无子可走，你赢了！'; }
    } else if (outcome === 0) {
      key = '三次重复局面：和棋。';
    } else {
      if (reason === 'lion') { key = '你的狮子被抓住了，输了。'; }
      else if (reason === 'try') { key = '电脑的狮子冲到你的底线，你输了。'; }
      else { key = '你无子可走，输了。'; }
    }
    this.msgKey = key; this.msgArg = ''; this.msgSuffix = ''; this.msgSuffix2 = '';
    if (!this.testing) {
      console.info('DOBUTSU_END outcome=' + (outcome === 1 ? 'win' : (outcome === 0 ? 'draw' : 'lose')) + ' reason=' + reason + ' score=' + String(sc) + ' my=' + String(this.myCount()) + ' ai=' + String(this.aiCount()) + ' hintsUsed=' + String(hintsUsed) + ' moves=' + String(this.movesPlayed) + ' hm=' + this.handDigits(DB_ME) + ' ha=' + this.handDigits(DB_AI));
      Haptics.tap();
      LanRace.noteDone();
      const r: GameResult = { gameId: 'dobutsu_shogi', solved: outcome === 1, score: sc, durationMs: Date.now() - this.startedAt };
      this.onFinish(r);
    }
    this.drawBoard();
  }

  // ───────── 交互 ─────────

  private findMove(ms: DbMove[], from: number, to: number, drop: number): boolean {
    for (let i = 0; i < ms.length; i++) {
      if (ms[i].from === from && ms[i].to === to && ms[i].drop === drop) { return true; }
    }
    return false;
  }

  private selectPiece(idx: number): void {
    this.selected = idx;
    this.selHand = 0;
    this.clearHint();
    this.say('已选中，点天蓝圈走一步。', '', '');
    this.drawBoard();
  }

  private onHand(kind: number): void {
    if (this.over || this.testing || this.turn !== DB_ME) { return; }
    if (this.handMe[kind] <= 0) { return; }
    if (this.selHand === kind) {
      this.selHand = 0;
      this.say('点你的棋子，或点持驹打入。', '', '');
      this.drawBoard();
      return;
    }
    this.selHand = kind;
    this.selected = -1;
    this.clearHint();
    this.say('已选中，点高亮空格打入。', '', '');
    this.drawBoard();
  }

  private onPoint(idx: number): void {
    if (this.over || this.testing || this.turn !== DB_ME || idx < 0 || idx >= DB_N) { return; }
    const v: number = this.board[idx];
    // 1) 已选持驹：点空格打入
    if (this.selHand > 0) {
      if (v !== 0) {
        if (dbOwner(v) === DB_ME) { this.selectPiece(idx); return; }
        this.say('这里不能走。', '', ''); this.drawBoard(); return;
      }
      const legal: DbMove[] = dbLegal(this.st(), DB_ME);
      if (!this.findMove(legal, -1, idx, this.selHand)) { this.say('这里不能走。', '', ''); this.drawBoard(); return; }
      this.applyHuman({ from: -1, to: idx, drop: this.selHand }, legal);
      return;
    }
    // 2) 点己方棋子：选中 / 取消选中
    if (v !== 0 && dbOwner(v) === DB_ME) {
      if (this.selected === idx) {
        this.selected = -1;
        this.say('点你的棋子，或点持驹打入。', '', '');
        this.drawBoard();
        return;
      }
      this.selectPiece(idx);
      return;
    }
    if (this.selected < 0) {
      if (v !== 0) { this.say('这里不能走。', '', ''); } else { this.say('先点自己的棋子。', '', ''); }
      this.drawBoard();
      return;
    }
    // 3) 已选己子：点高亮目标
    const legal: DbMove[] = dbLegal(this.st(), DB_ME);
    if (!this.findMove(legal, this.selected, idx, 0)) { this.say('这里不能走。', '', ''); this.drawBoard(); return; }
    this.applyHuman({ from: this.selected, to: idx, drop: 0 }, legal);
  }

  private applyHuman(m: DbMove, legal: DbMove[]): void {
    if (this.over || this.testing) { return; }
    const st: DbState = this.st();
    const win: boolean = dbWinMove(st, DB_ME, m);
    const movedKind: number = m.from >= 0 ? dbKind(this.board[m.from]) : 0;
    const capV: number = m.from >= 0 ? this.board[m.to] : 0;
    const capKind: number = capV !== 0 ? dbKind(capV) : 0;
    const st2: DbState = dbApply(st, DB_ME, m);
    const promoted: boolean = m.from >= 0 && movedKind === DB_CHICK && dbKind(st2.b[m.to]) === DB_HEN;
    this.board = st2.b; this.handMe = st2.hm; this.handAi = st2.ha;
    this.movesPlayed += 1;
    this.selected = -1;
    this.selHand = 0;
    this.clearHint();
    let kindTxt: string = 'move';
    if (win) {
      if (capKind === DB_LION) {
        kindTxt = 'lion';
        this.say('你抓住了对手的狮子，赢了！', '', '');
      } else {
        kindTxt = 'try';
        this.say('你的狮子冲到对方底线，赢了！', '', '');
      }
    } else if (m.from < 0) {
      kindTxt = 'drop';
      this.say('打入了{0}。', this.pieceNameKey(m.drop), '');
    } else if (capKind !== 0) {
      kindTxt = promoted ? 'capture_promote' : 'capture';
      this.say('吃掉了对方的{0}！', this.pieceNameKey(capKind), promoted ? '小鸡升变为母鸡！' : '');
    } else if (promoted) {
      kindTxt = 'promote';
      this.say('小鸡升变为母鸡！', '', '');
    } else {
      this.say('走了一步。', '', '');
    }
    if (!win && dbInCheck(this.board, DB_AI)) {
      if (this.msgSuffix.length > 0) { this.msgSuffix2 = '将军！'; } else { this.msgSuffix = '将军！'; }
    }
    if (!this.testing) {
      Haptics.tap();
      console.info('DOBUTSU_MOVE who=me kind=' + kindTxt + ' from=' + String(m.from) + ' to=' + String(m.to) + ' drop=' + String(m.drop) + ' my=' + String(this.myCount()) + ' ai=' + String(this.aiCount()) + ' hm=' + this.handDigits(DB_ME) + ' ha=' + this.handDigits(DB_AI));
    }
    if (win) { this.finish(1, capKind === DB_LION ? 'lion' : 'try'); return; }
    this.endHumanTurn();
  }

  private hint(): void {
    if (this.over || this.testing || this.turn !== DB_ME) { return; }
    if (this.hintsLeft <= 0) {
      this.msgKey = '提示已用完'; this.msgArg = ''; this.msgSuffix = ''; this.msgSuffix2 = '';
      this.clearWhy(); this.clearHint(); this.drawBoard(); return;
    }
    const t0: number = Date.now();
    const depth: number = this.hintDepth();
    const st: DbState = this.st();
    const p: DbPick = dbHint(st, DB_ME, depth);
    if (p.move.from === -2) { return; }
    this.hintsLeft -= 1;
    this.selected = -1;
    this.selHand = 0;
    this.hintFrom = p.move.from;
    this.hintTo = p.move.to;
    this.hintKind = p.move.from < 0 ? p.move.drop : 0;
    const st2: DbState = dbApply(st, DB_ME, p.move);
    const myAfter: number = dbCount(st2.b, DB_ME);
    const aiAfter: number = dbCount(st2.b, DB_AI);
    this.whyKey = '为什么：往后看 {0} 层，这步最稳；走完你 {1} 子、电脑 {2} 子。';
    this.whyA = p.depth;
    this.whyB = myAfter;
    this.whyC = aiAfter;
    this.msgSuffix = '';
    this.msgSuffix2 = '';
    if (p.move.from < 0) {
      this.msgKey = '提示：从持驹把{0}打入绿圈。';
      this.msgArg = this.pieceNameKey(p.move.drop);
    } else {
      this.msgKey = '提示：移动青圈的棋子到绿圈。';
      this.msgArg = '';
    }
    if (!this.testing) {
      Haptics.tap();
      console.info('DOBUTSU_HINT kind=' + (p.move.from < 0 ? 'drop' : 'move') + ' from=' + String(p.move.from) + ' to=' + String(p.move.to) + ' drop=' + String(p.move.drop) + ' depth=' + String(p.depth) + ' nodes=' + String(p.nodes) + ' ms=' + String(Date.now() - t0) + ' value=' + String(p.value) + ' hintsLeft=' + String(this.hintsLeft) + ' my=' + String(myAfter) + ' ai=' + String(aiAfter) + ' score=' + String(this.scoreNow()));
    }
    this.drawBoard();
  }

  // ───────── 自测（aboutToAppear 后 80ms 运行；纯函数，不改存档/对局） ─────────

  private runSelfTest(): void {
    this.testing = true;
    const t0: number = Date.now();
    // t1 开局：12 格、双方各 4 子、各 4 种合法着法、无将军
    const e0: DbState = { b: dbInitBoard(), hm: dbHand0(), ha: dbHand0() };
    const lm0: DbMove[] = dbLegal(e0, DB_ME);
    const la0: DbMove[] = dbLegal(e0, DB_AI);
    const t1: boolean = e0.b.length === 12 && dbCount(e0.b, DB_ME) === 4 && dbCount(e0.b, DB_AI) === 4 && lm0.length === 4 && la0.length === 4 &&
      !dbInCheck(e0.b, DB_ME) && !dbInCheck(e0.b, DB_AI) && e0.b[1] === dbMk(DB_AI, DB_LION) && e0.b[10] === dbMk(DB_ME, DB_LION) &&
      e0.b[0] === dbMk(DB_AI, DB_GIRAFFE) && e0.b[2] === dbMk(DB_AI, DB_ELEPHANT) && e0.b[4] === dbMk(DB_AI, DB_CHICK) &&
      e0.b[9] === dbMk(DB_ME, DB_ELEPHANT) && e0.b[11] === dbMk(DB_ME, DB_GIRAFFE) && e0.b[7] === dbMk(DB_ME, DB_CHICK);
    // t2 小鸡升变：你的小鸡 4->1 变母鸡；电脑小鸡 7->10 变母鸡
    const st2: DbState = { b: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], hm: dbHand0(), ha: dbHand0() };
    st2.b[11] = dbMk(DB_ME, DB_LION); st2.b[0] = dbMk(DB_AI, DB_LION); st2.b[4] = dbMk(DB_ME, DB_CHICK);
    const st2b: DbState = dbApply(st2, DB_ME, { from: 4, to: 1, drop: 0 });
    const st2c: DbState = { b: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], hm: dbHand0(), ha: dbHand0() };
    st2c.b[11] = dbMk(DB_ME, DB_LION); st2c.b[0] = dbMk(DB_AI, DB_LION); st2c.b[7] = dbMk(DB_AI, DB_CHICK);
    const st2d: DbState = dbApply(st2c, DB_AI, { from: 7, to: 10, drop: 0 });
    const t2: boolean = dbKind(st2b.b[1]) === DB_HEN && dbOwner(st2b.b[1]) === DB_ME && st2b.b[4] === 0 && this.findMove(dbLegal(st2, DB_ME), 4, 1, 0) &&
      dbKind(st2d.b[10]) === DB_HEN && dbOwner(st2d.b[10]) === DB_AI && st2d.b[7] === 0 && this.findMove(dbLegal(st2c, DB_AI), 7, 10, 0);
    // t3 小鸡打在底线：不升变、停留在小鸡、不能再动
    const st3: DbState = { b: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], hm: dbHand0(), ha: dbHand0() };
    st3.b[11] = dbMk(DB_ME, DB_LION); st3.b[0] = dbMk(DB_AI, DB_LION); st3.hm[DB_CHICK] = 1;
    const lm3: DbMove[] = dbLegal(st3, DB_ME);
    const st3b: DbState = dbApply(st3, DB_ME, { from: -1, to: 1, drop: DB_CHICK });
    const lm3b: DbMove[] = dbLegal(st3b, DB_ME);
    let chickCanMove: boolean = false;
    for (let i = 0; i < lm3b.length; i++) { if (lm3b[i].from === 1) { chickCanMove = true; } }
    const t3: boolean = this.findMove(lm3, -1, 1, DB_CHICK) && st3b.b[1] === dbMk(DB_ME, DB_CHICK) && st3b.hm[DB_CHICK] === 0 && !chickCanMove;
    // t4 吃子入持驹：长颈鹿吃母鸡 → 持驹得小鸡（母鸡降回小鸡）；大象吃长颈鹿 → 持驹得长颈鹿
    const st4: DbState = { b: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], hm: dbHand0(), ha: dbHand0() };
    st4.b[11] = dbMk(DB_ME, DB_LION); st4.b[2] = dbMk(DB_AI, DB_LION); st4.b[3] = dbMk(DB_ME, DB_GIRAFFE); st4.b[0] = dbMk(DB_AI, DB_HEN);
    const st4b: DbState = dbApply(st4, DB_ME, { from: 3, to: 0, drop: 0 });
    const st4c: DbState = { b: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], hm: dbHand0(), ha: dbHand0() };
    st4c.b[11] = dbMk(DB_ME, DB_LION); st4c.b[2] = dbMk(DB_AI, DB_LION); st4c.b[3] = dbMk(DB_ME, DB_ELEPHANT); st4c.b[1] = dbMk(DB_AI, DB_GIRAFFE);
    const st4d: DbState = dbApply(st4c, DB_ME, { from: 3, to: 1, drop: 0 });
    const t4: boolean = this.findMove(dbLegal(st4, DB_ME), 3, 0, 0) && st4b.hm[DB_CHICK] === 1 && st4b.hm[DB_HEN] === 0 && st4b.b[0] === dbMk(DB_ME, DB_GIRAFFE) && st4b.b[3] === 0 &&
      this.findMove(dbLegal(st4c, DB_ME), 3, 1, 0) && st4d.hm[DB_GIRAFFE] === 1 && st4d.hm[DB_CHICK] === 0 && st4d.b[1] === dbMk(DB_ME, DB_ELEPHANT) && st4d.b[3] === 0;
    // t5 吃对方狮子：立即获胜着法且合法
    const st5: DbState = { b: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], hm: dbHand0(), ha: dbHand0() };
    st5.b[11] = dbMk(DB_ME, DB_LION); st5.b[0] = dbMk(DB_AI, DB_LION); st5.b[3] = dbMk(DB_ME, DB_GIRAFFE);
    const m5: DbMove = { from: 3, to: 0, drop: 0 };
    const t5: boolean = dbWinMove(st5, DB_ME, m5) && this.findMove(dbLegal(st5, DB_ME), 3, 0, 0);
    // t6 入阵胜：你的狮子 4->1 安全 = 胜且合法；若 0 号被电脑狮子守护则非法；电脑狮子 7->10 安全 = 胜且合法
    const st6: DbState = { b: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], hm: dbHand0(), ha: dbHand0() };
    st6.b[4] = dbMk(DB_ME, DB_LION); st6.b[11] = dbMk(DB_AI, DB_LION);
    const m6: DbMove = { from: 4, to: 1, drop: 0 };
    const st6b: DbState = { b: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], hm: dbHand0(), ha: dbHand0() };
    st6b.b[4] = dbMk(DB_ME, DB_LION); st6b.b[0] = dbMk(DB_AI, DB_LION);
    const st6c: DbState = { b: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], hm: dbHand0(), ha: dbHand0() };
    st6c.b[0] = dbMk(DB_ME, DB_LION); st6c.b[7] = dbMk(DB_AI, DB_LION);
    const t6: boolean = dbWinMove(st6, DB_ME, m6) && this.findMove(dbLegal(st6, DB_ME), 4, 1, 0) && !dbInCheck(dbApply(st6, DB_ME, m6).b, DB_ME) &&
      dbWinMove(st6b, DB_ME, m6) && !this.findMove(dbLegal(st6b, DB_ME), 4, 1, 0) &&
      dbWinMove(st6c, DB_AI, { from: 7, to: 10, drop: 0 }) && this.findMove(dbLegal(st6c, DB_AI), 7, 10, 0);
    // t7 被将军时只有能吃回将军子的着法合法（9->7 大象吃、10->7 狮子吃）
    const st7: DbState = { b: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], hm: dbHand0(), ha: dbHand0() };
    st7.b[10] = dbMk(DB_ME, DB_LION); st7.b[7] = dbMk(DB_AI, DB_GIRAFFE); st7.b[9] = dbMk(DB_ME, DB_ELEPHANT); st7.b[11] = dbMk(DB_ME, DB_GIRAFFE); st7.b[0] = dbMk(DB_AI, DB_LION);
    const lm7: DbMove[] = dbLegal(st7, DB_ME);
    const t7: boolean = dbInCheck(st7.b, DB_ME) && lm7.length === 2 && this.findMove(lm7, 9, 7, 0) && this.findMove(lm7, 10, 7, 0);
    // t8 将死：被将军且无合法着法
    const st8: DbState = { b: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], hm: dbHand0(), ha: dbHand0() };
    st8.b[10] = dbMk(DB_ME, DB_LION); st8.b[7] = dbMk(DB_AI, DB_LION); st8.b[4] = dbMk(DB_AI, DB_GIRAFFE);
    const t8: boolean = dbInCheck(st8.b, DB_ME) && dbLegal(st8, DB_ME).length === 0;
    // t9 困毙：未被将军但无合法着法（同样判负）
    const st9: DbState = { b: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], hm: dbHand0(), ha: dbHand0() };
    st9.b[0] = dbMk(DB_ME, DB_LION); st9.b[6] = dbMk(DB_AI, DB_LION); st9.b[4] = dbMk(DB_AI, DB_GIRAFFE);
    const t9: boolean = !dbInCheck(st9.b, DB_ME) && dbLegal(st9, DB_ME).length === 0;
    // t10 AI 三档与提示冒烟：合法着法、节点数 > 0、深度达标；搜索能找到立即获胜步
    const e10: DbPick = dbEasyPick(e0, DB_AI);
    const n10: DbPick = dbIterDeep(e0, DB_AI, 2, 300);
    const h10: DbPick = dbIterDeep(e0, DB_AI, 4, 400);
    const hi10: DbPick = dbHint(e0, DB_ME, 2);
    const w10: DbPick = dbIterDeep(st6, DB_ME, 4, 800);
    const t10: boolean = this.findMove(la0, e10.move.from, e10.move.to, e10.move.drop) && this.findMove(la0, n10.move.from, n10.move.to, n10.move.drop) &&
      this.findMove(la0, h10.move.from, h10.move.to, h10.move.drop) && this.findMove(lm0, hi10.move.from, hi10.move.to, hi10.move.drop) &&
      e10.nodes > 0 && n10.nodes > 0 && h10.nodes > 0 && n10.depth === 2 && h10.depth >= 1 && hi10.nodes > 0 && hi10.depth === 2 &&
      w10.depth >= 1 && w10.value >= DB_MATE && dbWinMove(st6, DB_ME, w10.move);
    // t11 计分：胜 100 / 和 40 / 负 20，每提示 -5，下限 20
    const t11: boolean = this.scoreFor(1, 0) === 100 && this.scoreFor(0, 0) === 40 && this.scoreFor(-1, 0) === 20 && this.scoreFor(1, 2) === 90 && this.scoreFor(1, 20) === 20;
    const ok: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8 && t9 && t10 && t11;
    this.testing = false;
    console.info('DOBUTSUTEST ' + (ok ? 'PASS' : 'FAIL') + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4) + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8) + ' t9=' + String(t9) + ' t10=' + String(t10) + ' t11=' + String(t11) + ' ms=' + String(Date.now() - t0) + ' nodes=' + String(e10.nodes + n10.nodes + h10.nodes + hi10.nodes + w10.nodes) + ' hintDepth=' + String(hi10.depth) + ' hardDepth=' + String(h10.depth));
    this.reset();
  }

  // ───────── 绘制 ─────────

  private cx(c: number): number { return DB_M + c * DB_CELL + DB_CELL / 2; }
  private cy(r: number): number { return DB_M + r * DB_CELL + DB_CELL / 2; }

  private roundPath(ctx: CanvasRenderingContext2D, x0: number, y0: number, w: number, h: number, rad: number): void {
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

  private drawFrame(ctx: CanvasRenderingContext2D, x: number, y: number, half: number, rad: number, color: string, lw: number): void {
    this.roundPath(ctx, x - half, y - half, half * 2, half * 2, rad);
    ctx.lineWidth = lw;
    ctx.strokeStyle = color;
    ctx.stroke();
  }

  private dot(ctx: CanvasRenderingContext2D, x: number, y: number, r: number, color: string): void {
    ctx.beginPath();
    ctx.arc(x, y, r, 0, Math.PI * 2);
    ctx.fillStyle = color;
    ctx.fill();
  }

  private disc(ctx: CanvasRenderingContext2D, x: number, y: number, r: number, fill: string, stroke: string, lw: number): void {
    ctx.beginPath();
    ctx.arc(x, y, r, 0, Math.PI * 2);
    ctx.fillStyle = fill;
    ctx.fill();
    ctx.lineWidth = lw;
    ctx.strokeStyle = stroke;
    ctx.stroke();
  }

  /** 原创动物棋子：狮子 = 鬃毛环 + 脸 + 三角鼻；长颈鹿 = 长颈 + 高点小头 + 双角；大象 = 大耳 + 头 + 鼻；小鸡/母鸡 = 圆身 + 头 + 喙（母鸡有红冠与大尾羽） */
  private drawAnimal(ctx: CanvasRenderingContext2D, x: number, y: number, kind: number, ink: string, fill: string, edge: string): void {
    if (kind === DB_LION) {
      this.dot(ctx, x, y - 1, 18.5, ink);
      this.dot(ctx, x - 13, y - 13, 5, ink);
      this.dot(ctx, x + 13, y - 13, 5, ink);
      this.dot(ctx, x, y - 1, 11.8, fill);
      this.dot(ctx, x - 4.6, y - 3.2, 1.9, ink);
      this.dot(ctx, x + 4.6, y - 3.2, 1.9, ink);
      ctx.beginPath();
      ctx.moveTo(x - 2.8, y + 2.2);
      ctx.lineTo(x + 2.8, y + 2.2);
      ctx.lineTo(x, y + 5.4);
      ctx.closePath();
      ctx.fillStyle = ink;
      ctx.fill();
      return;
    }
    if (kind === DB_GIRAFFE) {
      this.roundPath(ctx, x - 5.5, y - 2, 11, 25, 5.5);
      ctx.fillStyle = ink;
      ctx.fill();
      this.dot(ctx, x - 1.8, y + 5.5, 1.9, fill);
      this.dot(ctx, x + 1.8, y + 12.5, 1.7, fill);
      ctx.beginPath();
      ctx.moveTo(x - 3, y - 15);
      ctx.lineTo(x - 4.8, y - 22.5);
      ctx.moveTo(x + 3, y - 15);
      ctx.lineTo(x + 4.8, y - 22.5);
      ctx.lineWidth = 2.4;
      ctx.strokeStyle = ink;
      ctx.lineCap = 'round';
      ctx.stroke();
      this.dot(ctx, x - 4.8, y - 23, 2.2, ink);
      this.dot(ctx, x + 4.8, y - 23, 2.2, ink);
      this.disc(ctx, x, y - 8, 9.6, fill, ink, 2.4);
      this.dot(ctx, x - 3.4, y - 9, 1.6, ink);
      this.dot(ctx, x + 3.4, y - 9, 1.6, ink);
      return;
    }
    if (kind === DB_ELEPHANT) {
      this.dot(ctx, x - 13, y - 3, 10, ink);
      this.dot(ctx, x + 13, y - 3, 10, ink);
      this.roundPath(ctx, x - 3.6, y + 6, 7.2, 18, 3.6);
      ctx.fillStyle = ink;
      ctx.fill();
      this.disc(ctx, x, y - 2, 12, fill, ink, 2.4);
      this.dot(ctx, x - 4.6, y - 3.5, 1.9, ink);
      this.dot(ctx, x + 4.6, y - 3.5, 1.9, ink);
      return;
    }
    // 小鸡（kind === DB_CHICK）与母鸡（DB_HEN）
    const isHen: boolean = kind === DB_HEN;
    const br: number = isHen ? 14 : 13;
    const hr: number = isHen ? 10.4 : 9.6;
    const hy: number = isHen ? y - 9 : y - 8;
    if (isHen) {
      this.dot(ctx, x + 14.5, y + 4, 4.6, ink);
      this.dot(ctx, x + 17, y + 11, 4, ink);
    }
    this.disc(ctx, x, y + 6, br, fill, ink, 2.4);
    this.dot(ctx, x - 6, y + 8, 3.2, ink);
    this.disc(ctx, x, hy, hr, fill, ink, 2.4);
    if (isHen) {
      this.dot(ctx, x - 4.6, hy - hr + 1.5, 2.9, this.combColor());
      this.dot(ctx, x, hy - hr - 0.5, 3.3, this.combColor());
      this.dot(ctx, x + 4.6, hy - hr + 1.5, 2.9, this.combColor());
    }
    ctx.beginPath();
    ctx.moveTo(x - 4.8, hy);
    ctx.lineTo(x + 4.8, hy);
    ctx.lineTo(x, hy + 4.8);
    ctx.closePath();
    ctx.fillStyle = '#F59E0B';
    ctx.fill();
    this.dot(ctx, x - 3.4, hy - 2.6, 1.6, ink);
    this.dot(ctx, x + 3.4, hy - 2.6, 1.6, ink);
  }

  private drawTile(ctx: CanvasRenderingContext2D, x: number, y: number, v: number): void {
    const mine: boolean = dbOwner(v) === DB_ME;
    const fill: string = mine ? this.youTileFill() : this.aiTileFill();
    const edge: string = mine ? this.youTileEdge() : this.aiTileEdge();
    const ink: string = mine ? this.youInk() : this.aiInk();
    this.roundPath(ctx, x - 28, y - 30, 56, 60, 12);
    ctx.fillStyle = fill;
    ctx.fill();
    ctx.lineWidth = 2.6;
    ctx.strokeStyle = edge;
    ctx.stroke();
    this.drawAnimal(ctx, x, y, dbKind(v), ink, fill, edge);
  }

  private drawBoard(): void {
    if (!this.ready) { return; }
    const ctx: CanvasRenderingContext2D = this.ctx;
    ctx.clearRect(0, 0, DB_W, DB_H);
    ctx.lineCap = 'round';
    // 圆角棋盘底板（皮肤 altBg）
    this.roundPath(ctx, 0, 0, DB_W, DB_H, 20);
    ctx.fillStyle = this.skPanel();
    ctx.fill();
    // 12 个圆角格
    for (let r = 0; r < DB_ROWS; r++) {
      for (let c = 0; c < DB_COLS; c++) {
        const x0: number = DB_M + c * DB_CELL + 2;
        const y0: number = DB_M + r * DB_CELL + 2;
        this.roundPath(ctx, x0, y0, DB_CELL - 4, DB_CELL - 4, 10);
        ctx.fillStyle = this.cellColor();
        ctx.fill();
        ctx.lineWidth = 1;
        ctx.strokeStyle = this.cellLine();
        ctx.stroke();
      }
    }
    // 选中棋子：天蓝框标出全部合法落点（含可吃的敌子）
    if (this.selHand === 0 && this.selected >= 0 && this.turn === DB_ME && !this.over) {
      const ms: DbMove[] = dbLegal(this.st(), DB_ME);
      const drawn: boolean[] = [];
      for (let i = 0; i < DB_N; i++) { drawn.push(false); }
      for (let i = 0; i < ms.length; i++) {
        if (ms[i].from === this.selected && !drawn[ms[i].to]) {
          drawn[ms[i].to] = true;
          this.drawFrame(ctx, this.cx(dbCol(ms[i].to)), this.cy(dbRow(ms[i].to)), 35, 14, this.stepColor(), 3.0);
        }
      }
    }
    // 选中持驹：高亮全部可打入空格（天蓝框）
    if (this.selHand > 0 && this.turn === DB_ME && !this.over) {
      const msH: DbMove[] = dbLegal(this.st(), DB_ME);
      for (let i = 0; i < msH.length; i++) {
        if (msH[i].from === -1 && msH[i].drop === this.selHand) {
          this.drawFrame(ctx, this.cx(dbCol(msH[i].to)), this.cy(dbRow(msH[i].to)), 35, 14, this.stepColor(), 3.0);
        }
      }
    }
    // 提示框：起点青框（走子提示才有）；落点绿框（打入/走子）；提示持驹时为该手驹对应的格子加绿框
    if (this.hintFrom >= 0) { this.drawFrame(ctx, this.cx(dbCol(this.hintFrom)), this.cy(dbRow(this.hintFrom)), 35, 14, this.hintFromColor(), 3.4); }
    if (this.hintTo >= 0) { this.drawFrame(ctx, this.cx(dbCol(this.hintTo)), this.cy(dbRow(this.hintTo)), 35, 14, this.selColor(), 3.6); }
    // 棋子
    for (let i = 0; i < DB_N; i++) {
      const v: number = this.board[i];
      if (v === 0) { continue; }
      this.drawTile(ctx, this.cx(dbCol(i)), this.cy(dbRow(i)), v);
    }
    // 选中棋子的绿框（画在棋子上方）
    if (this.selHand === 0 && this.selected >= 0 && this.board[this.selected] !== 0) {
      this.drawFrame(ctx, this.cx(dbCol(this.selected)), this.cy(dbRow(this.selected)), 35, 14, this.selColor(), 3.4);
    }
    // 被将军的一方：狮子外加玫红框
    if (!this.over && this.turn === DB_ME && dbInCheck(this.board, DB_ME)) {
      const sq: number = dbLionSq(this.board, DB_ME);
      if (sq >= 0) { this.drawFrame(ctx, this.cx(dbCol(sq)), this.cy(dbRow(sq)), 36, 15, this.capColor(), 3.6); }
    }
    if (!this.over && this.turn === DB_AI && dbInCheck(this.board, DB_AI)) {
      const sq2: number = dbLionSq(this.board, DB_AI);
      if (sq2 >= 0) { this.drawFrame(ctx, this.cx(dbCol(sq2)), this.cy(dbRow(sq2)), 36, 15, this.capColor(), 3.6); }
    }
  }

  // ───────── 界面 ─────────

  build() {
    Stack() {
      Scroll() {
        Column() {
          Column({ space: 4 }) {
            Row({ space: Space.xs }) {
              Image($r('app.media.gico_dobutsu_shogi')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
              Text(TG('动物将棋')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(1)
            }
            .width('100%').justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)

            Text(TG('3×4 迷你将棋：吃子入持驹，抓住对手的狮子！')).fontSize(FontSize.sm).fontColor(this.accentInk()).textAlign(TextAlign.Center).width('100%').maxLines(2)

            Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center, alignItems: ItemAlign.Center }) {
              Text(TG2('你 {0} 子', this.myCount())).fontSize(FontSize.xxs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).textAlign(TextAlign.Center).maxLines(1).padding({ top: 4, bottom: 4, left: 10, right: 10 }).margin({ left: 3, right: 3, top: 2, bottom: 2 }).backgroundColor(this.skSurface()).border({ width: 1, color: Skin.def().line }).borderRadius(12)
              Text(TG2('电脑 {0} 子', this.aiCount())).fontSize(FontSize.xxs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).textAlign(TextAlign.Center).maxLines(1).padding({ top: 4, bottom: 4, left: 10, right: 10 }).margin({ left: 3, right: 3, top: 2, bottom: 2 }).backgroundColor(this.skSurface()).border({ width: 1, color: Skin.def().line }).borderRadius(12)
              Text(TG2('提示 {0}/{1}', this.hintsLeft, this.hintsMax)).fontSize(FontSize.xxs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).textAlign(TextAlign.Center).maxLines(1).padding({ top: 4, bottom: 4, left: 10, right: 10 }).margin({ left: 3, right: 3, top: 2, bottom: 2 }).backgroundColor(this.skSurface()).border({ width: 1, color: Skin.def().line }).borderRadius(12)
            }
            .width('100%')

            Row({ space: Space.xs }) {
              Text(this.statusText()).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.skInk()).layoutWeight(1).maxLines(1)
            }
            .width('100%')

            Canvas(this.ctx)
              .width(DB_W)
              .height(DB_H)
              .onReady(() => { this.ready = true; this.drawBoard(); })
              .onTouch((e: TouchEvent) => {
                if (e.type !== TouchType.Down || this.over || this.testing || this.turn !== DB_ME) { return; }
                const x: number = e.touches[0].x;
                const y: number = e.touches[0].y;
                const c: number = Math.floor((x - DB_M) / DB_CELL);
                const r: number = Math.floor((y - DB_M) / DB_CELL);
                if (c < 0 || c > 2 || r < 0 || r > 3) { return; }
                const dx: number = x - this.cx(c);
                const dy: number = y - this.cy(r);
                if (dx * dx + dy * dy > 39 * 39) { return; }
                this.onPoint(r * DB_COLS + c);
              })

            // 你的持驹（点手驹选中后点空格打入）
            Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center, alignItems: ItemAlign.Center }) {
              Text(TG('你的持驹：')).fontSize(FontSize.xxs).fontWeight(FontWeight.Bold).fontColor(this.skSoft()).maxLines(1).margin({ left: 3, right: 3, top: 2, bottom: 2 })
              if (this.handMe[DB_GIRAFFE] > 0) {
                Text(TG('长颈鹿') + ' ×' + String(this.handMe[DB_GIRAFFE])).fontSize(FontSize.xxs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(1).padding({ top: 4, bottom: 4, left: 10, right: 10 }).margin({ left: 3, right: 3, top: 2, bottom: 2 }).backgroundColor((this.selHand === DB_GIRAFFE || this.hintKind === DB_GIRAFFE) ? this.chipActiveBg() : this.skSurface()).border({ width: (this.selHand === DB_GIRAFFE || this.hintKind === DB_GIRAFFE) ? 2 : 1, color: (this.selHand === DB_GIRAFFE || this.hintKind === DB_GIRAFFE) ? this.selColor() : Skin.def().line }).borderRadius(12).onClick(() => { this.onHand(DB_GIRAFFE); })
              }
              if (this.handMe[DB_ELEPHANT] > 0) {
                Text(TG('大象') + ' ×' + String(this.handMe[DB_ELEPHANT])).fontSize(FontSize.xxs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(1).padding({ top: 4, bottom: 4, left: 10, right: 10 }).margin({ left: 3, right: 3, top: 2, bottom: 2 }).backgroundColor((this.selHand === DB_ELEPHANT || this.hintKind === DB_ELEPHANT) ? this.chipActiveBg() : this.skSurface()).border({ width: (this.selHand === DB_ELEPHANT || this.hintKind === DB_ELEPHANT) ? 2 : 1, color: (this.selHand === DB_ELEPHANT || this.hintKind === DB_ELEPHANT) ? this.selColor() : Skin.def().line }).borderRadius(12).onClick(() => { this.onHand(DB_ELEPHANT); })
              }
              if (this.handMe[DB_CHICK] > 0) {
                Text(TG('小鸡') + ' ×' + String(this.handMe[DB_CHICK])).fontSize(FontSize.xxs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(1).padding({ top: 4, bottom: 4, left: 10, right: 10 }).margin({ left: 3, right: 3, top: 2, bottom: 2 }).backgroundColor((this.selHand === DB_CHICK || this.hintKind === DB_CHICK) ? this.chipActiveBg() : this.skSurface()).border({ width: (this.selHand === DB_CHICK || this.hintKind === DB_CHICK) ? 2 : 1, color: (this.selHand === DB_CHICK || this.hintKind === DB_CHICK) ? this.selColor() : Skin.def().line }).borderRadius(12).onClick(() => { this.onHand(DB_CHICK); })
              }
              if (this.handMe[DB_GIRAFFE] + this.handMe[DB_ELEPHANT] + this.handMe[DB_CHICK] === 0) {
                Text('—').fontSize(FontSize.xxs).fontColor(this.skSoft()).maxLines(1).margin({ left: 3, right: 3, top: 2, bottom: 2 })
              }
            }
            .width('100%')

            Text(this.aiHandLine()).fontSize(FontSize.xxs).fontColor(this.skSoft()).textAlign(TextAlign.Center).maxLines(2).width('100%')

            Text(this.currentMsg()).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.skInk()).textAlign(TextAlign.Center).maxLines(3).width('100%')
            if (this.whyKey.length > 0) {
              Text(TG4(this.whyKey, this.whyA, this.whyB, this.whyC)).fontSize(FontSize.xs).fontColor(this.skSoft()).textAlign(TextAlign.Center).maxLines(5).width('100%')
            }

            Row({ space: Space.sm }) {
              Button(TG('提示')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).backgroundColor(this.skSurface()).borderRadius(19).border({ width: 1, color: Skin.def().line }).height(34).padding({ left: 2, right: 2 }).layoutWeight(1)
                .enabled(this.hintUsable()).opacity(this.hintUsable() ? 1 : 0.45).onClick(() => { this.hint(); })
              Button(TG('重开')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).backgroundColor(this.skSurface()).borderRadius(19).border({ width: 1, color: Skin.def().line }).height(34).padding({ left: 2, right: 2 }).layoutWeight(1)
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
