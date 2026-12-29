/**
 * #440 达拉棋 Dara（西非传统对齐棋：尼日利亚 / 尼日尔等地，又称 dili / doki / derrah）
 *
 * 规则（依据 Wikipedia「Dara (game)」与 Behind the Glass 存档教学页，本应用在此基础上明确边界）：
 *   · 棋盘：5 行 × 6 列 = 30 个方格（格点 idx = r*6 + c）；开局全空；双方各 12 子（你执琥珀金、电脑执靛蓝）；你先手。
 *   · 阶段 1「落子」：轮流把己子放到任意空格；共 24 手（双方 12 子全部落完）后进入阶段 2。落子阶段成三不吃子。
 *   · 阶段 2「走子」：每回合把一枚己子向上/下/左/右移到相邻空格（不可斜走、不可越子）。
 *   · 四连禁令（两阶段都适用）：任何时候己方不得在同行或同列出现 4 枚及以上连续己子；会造成己方 4+ 连的落子或走子均不合法。
 *   · 成三吃子（仅阶段 2）：走子后「刚落到的格子」所在的最大连续己子段恰为 3（行或列；4+ 已非法，故只会是 3）→ 必须吃掉对方 1 子；
 *     可吃目标是「不处于对方三连中的敌子」；一步同时成两个三连也只吃 1 子；对方全部棋子都在三连中时本回合不吃子。
 *     吃子必须立即执行：玩家在红圈标出的可吃敌子中点选一枚。
 *   · 胜负：一方棋子不足 3 枚（无法再成三）立即判负；轮到某方却无任何合法落子/走子，该方判负。
 *   · 和棋（本应用约定）：同一局面（含阶段与行棋方）第三次出现；或阶段 2 连续 40 轮（双方各 40 步 = 80 半回合）无吃子。
 *   · 难度（只影响电脑搜索与提示次数，AI 只从合法走法里选，不作弊）：简单 = 1 层静态评估前三随机（60/25/15 权重），提示 3 次；
 *     普通 = αβ 迭代加深至 2 层（限时 800ms），提示 2 次；困难 = 迭代加深至 4 层（限时 1500ms），提示 1 次；提示搜索 2/3 层（限时 700ms）。
 *   · 计分：胜 100 / 和 40 / 负 20，每提示 −5，最低 20。
 * 规则 / 搜索 / 绘制 / 提示 / 自测均为原创原生实现（Python 原型 out/verify/rc776/dara_ref.py 先行校验）。
 */
import { FontSize, Space, Theme } from '../core/Design';
import { Skin } from '../core/Skin';
import { Haptics } from '../core/Haptics';
import { TG, TG2, TG4 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';

const DR_ROWS: number = 5;
const DR_COLS: number = 6;
const DR_N: number = 30;
const DR_ME: number = 1;
const DR_AI: number = 2;
const DR_MATE: number = 100000;
const DR_INF: number = 1000000000;
const DR_MAXPLY: number = 80;
const DR_W: number = 312;
const DR_H: number = 268;
const DR_M: number = 24;
const DR_CELL: number = 44;

interface DrMove { from: number; to: number; cap: number; }

function drInitBoard(): number[] {
  const b: number[] = [];
  for (let i = 0; i < DR_N; i++) { b.push(0); }
  return b;
}

function drCount(b: number[], who: number): number {
  let n: number = 0;
  for (let i = 0; i < DR_N; i++) { if (b[i] === who) { n += 1; } }
  return n;
}

/** 从 idx 出发沿 (dr,dc) 两方向的最大连续同色段长度（含 idx 本身） */
function drRunLen(b: number[], who: number, idx: number, dr: number, dc: number): number {
  const r: number = Math.floor(idx / DR_COLS);
  const c: number = idx % DR_COLS;
  let n: number = 1;
  let rr: number = r + dr;
  let cc: number = c + dc;
  while (rr >= 0 && rr < DR_ROWS && cc >= 0 && cc < DR_COLS && b[rr * DR_COLS + cc] === who) { n += 1; rr += dr; cc += dc; }
  rr = r - dr;
  cc = c - dc;
  while (rr >= 0 && rr < DR_ROWS && cc >= 0 && cc < DR_COLS && b[rr * DR_COLS + cc] === who) { n += 1; rr -= dr; cc -= dc; }
  return n;
}

function drRunsH(b: number[], who: number, idx: number): number { return drRunLen(b, who, idx, 0, 1); }
function drRunsV(b: number[], who: number, idx: number): number { return drRunLen(b, who, idx, 1, 0); }

/** 该子是否处在自己的三连中（横向或纵向最大连续段恰为 3） */
function drInThree(b: number[], who: number, idx: number): boolean {
  if (b[idx] !== who) { return false; }
  return drRunsH(b, who, idx) === 3 || drRunsV(b, who, idx) === 3;
}

/** 可被吃掉的敌方棋子：不在对方三连中的敌子 */
function drEligible(b: number[], opp: number): number[] {
  const out: number[] = [];
  for (let i = 0; i < DR_N; i++) {
    if (b[i] === opp && !drInThree(b, opp, i)) { out.push(i); }
  }
  return out;
}

function drMove(from: number, to: number, cap: number): DrMove { return { from: from, to: to, cap: cap }; }
function drNone(): DrMove { return { from: -2, to: -2, cap: -2 }; }

function drAddSlide(out: DrMove[], b: number[], who: number, s: number, t: number): void {
  const opp: number = 3 - who;
  const nb: number[] = b.slice();
  nb[t] = who;
  nb[s] = 0;
  const h: number = drRunsH(nb, who, t);
  const v: number = drRunsV(nb, who, t);
  if (h >= 4 || v >= 4) { return; }
  if (h === 3 || v === 3) {
    const tgs: number[] = drEligible(nb, opp);
    if (tgs.length > 0) {
      for (let k = 0; k < tgs.length; k++) { out.push(drMove(s, t, tgs[k])); }
      return;
    }
  }
  out.push(drMove(s, t, -1));
}

/** 全部合法走法：阶段 0（落子：from=-1，不吃子）；阶段 1（走子：成三时按每个可吃目标各展开一条完整走法） */
function drMoves(b: number[], who: number, phase: number): DrMove[] {
  const out: DrMove[] = [];
  if (phase === 0) {
    for (let i = 0; i < DR_N; i++) {
      if (b[i] !== 0) { continue; }
      const nb: number[] = b.slice();
      nb[i] = who;
      const h: number = drRunsH(nb, who, i);
      const v: number = drRunsV(nb, who, i);
      if (h <= 3 && v <= 3) { out.push(drMove(-1, i, -1)); }
    }
    return out;
  }
  for (let s = 0; s < DR_N; s++) {
    if (b[s] !== who) { continue; }
    const r: number = Math.floor(s / DR_COLS);
    const c: number = s % DR_COLS;
    if (r > 0 && b[s - DR_COLS] === 0) { drAddSlide(out, b, who, s, s - DR_COLS); }
    if (r < DR_ROWS - 1 && b[s + DR_COLS] === 0) { drAddSlide(out, b, who, s, s + DR_COLS); }
    if (c > 0 && b[s - 1] === 0) { drAddSlide(out, b, who, s, s - 1); }
    if (c < DR_COLS - 1 && b[s + 1] === 0) { drAddSlide(out, b, who, s, s + 1); }
  }
  return out;
}

function drApply(b: number[], who: number, m: DrMove): number[] {
  const nb: number[] = b.slice();
  if (m.from >= 0) { nb[m.from] = 0; }
  nb[m.to] = who;
  if (m.cap >= 0) { nb[m.cap] = 0; }
  return nb;
}

function drNextPhase(b: number[], phase: number): number {
  if (phase === 0 && drCount(b, DR_ME) + drCount(b, DR_AI) === 24) { return 1; }
  return phase;
}

function drBuildPairs(): number[][] {
  const out: number[][] = [];
  for (let i = 0; i < DR_N; i++) {
    const r: number = Math.floor(i / DR_COLS);
    const c: number = i % DR_COLS;
    if (c < DR_COLS - 1) { out.push([i, i + 1]); }
    if (r < DR_ROWS - 1) { out.push([i, i + DR_COLS]); }
  }
  return out;
}
const DR_PAIRS: number[][] = drBuildPairs();

/** 叶子静态评估（行棋方视角）：子力差 ×100 + 相邻己方对子数差 ×2 */
function drEvalLeaf(b: number[], who: number): number {
  const opp: number = 3 - who;
  const mat: number = drCount(b, who) - drCount(b, opp);
  let wp: number = 0;
  let op: number = 0;
  for (let i = 0; i < DR_PAIRS.length; i++) {
    const a: number = DR_PAIRS[i][0];
    const c: number = DR_PAIRS[i][1];
    const va: number = b[a];
    const vc: number = b[c];
    if (va === who && vc === who) { wp += 1; }
    else if (va === opp && vc === opp) { op += 1; }
  }
  return mat * 100 + (wp - op) * 2;
}

interface DrSearchCtx { nodes: number; t0: number; limit: number; aborted: boolean; }

function drNegamax(b: number[], who: number, phase: number, depth: number, alphaIn: number, betaIn: number, sc: DrSearchCtx): number {
  sc.nodes += 1;
  if ((sc.nodes & 127) === 0 && Date.now() - sc.t0 > sc.limit) { sc.aborted = true; }
  if (sc.aborted) { return alphaIn; }
  const opp: number = 3 - who;
  if (phase === 1) {
    if (drCount(b, opp) < 3) { return DR_MATE + depth; }
    if (drCount(b, who) < 3) { return -(DR_MATE + depth); }
  }
  if (depth <= 0) { return drEvalLeaf(b, who); }
  const ms: DrMove[] = drMoves(b, who, phase);
  if (ms.length === 0) { return -(DR_MATE + depth); }
  let alpha: number = alphaIn;
  let beta: number = betaIn;
  let best: number = -DR_INF;
  for (let i = 0; i < ms.length; i++) {
    const nb: number[] = drApply(b, who, ms[i]);
    const np: number = drNextPhase(nb, phase);
    const v: number = -drNegamax(nb, opp, np, depth - 1, -beta, -alpha, sc);
    if (sc.aborted) { return alpha; }
    if (v > best) { best = v; }
    if (best > alpha) { alpha = best; }
    if (alpha >= beta) { break; }
  }
  return best;
}

interface DrPick { move: DrMove; value: number; nodes: number; depth: number; }

function drPick(move: DrMove, value: number, nodes: number, depth: number): DrPick {
  return { move: move, value: value, nodes: nodes, depth: depth };
}

function drOrderFirst(moves: DrMove[], orderFirst: DrMove): DrMove[] {
  const out: DrMove[] = [];
  if (orderFirst.from !== -2) { out.push(orderFirst); }
  for (let i = 0; i < moves.length; i++) {
    const m: DrMove = moves[i];
    if (orderFirst.from !== -2 && m.from === orderFirst.from && m.to === orderFirst.to && m.cap === orderFirst.cap) { continue; }
    out.push(m);
  }
  return out;
}

/** 迭代加深 αβ：depthMax 层、limitMs 限时；超时丢弃未完成层并取上一层最优合法步 */
// RC781：AI 档的重复局面规避（与 RC780 动物将棋同一机制）。aiTurn 选步前把已出现过的局面键（posSeen）暂存到模块级表；
// 根节点对「走完后局面将第 2 次 / 第 3 次重现」的着法施加和棋惩罚（第 3 次即判和 → 重罚；第 2 次 → 轻罚），让 AI 档优先求变。提示档与简单档不读该表。
let drRepKeys: string[] = [];

function drPosKey(b: number[], phase: number, turn: number): string {
  return b.join('') + '|' + String(phase) + '|' + String(turn);
}

function drIterDeep(b: number[], who: number, phase: number, depthMax: number, limitMs: number): DrPick {
  const moves: DrMove[] = drMoves(b, who, phase);
  if (moves.length === 0) { return drPick(drNone(), -DR_MATE, 0, 0); }
  const sc: DrSearchCtx = { nodes: 0, t0: Date.now(), limit: limitMs, aborted: false };
  let best: DrMove = moves[0];
  let bestV: number = 0;
  let reached: number = 0;
  for (let d = 1; d <= depthMax; d++) {
    // RC777/RC779：AI 档（普通 800ms / 困难 1500ms）根节点对同分最优步随机选取并打乱非首选顺序；RC779 起该档根节点用全窗口求精确值（只有真同分才随机，避免收窄窗口上界被误当同分）；提示（700ms）保持确定性窄窗。
    const jitterTie: boolean = limitMs > 700;
    const ordered: DrMove[] = drOrderFirst(moves, reached > 0 ? best : drNone());
    if (jitterTie) {
      for (let k = ordered.length - 1; k > 1; k--) {
        const j: number = 1 + Math.floor(Math.random() * k);
        const tmp: DrMove = ordered[k];
        ordered[k] = ordered[j];
        ordered[j] = tmp;
      }
    }
    let alpha: number = -DR_INF;
    let localBest: DrMove = ordered[0];
    let localV: number = -DR_INF;
    let complete: boolean = true;
    for (let i = 0; i < ordered.length; i++) {
      const nb: number[] = drApply(b, who, ordered[i]);
      const np: number = drNextPhase(nb, phase);
      let v: number = -drNegamax(nb, 3 - who, np, d - 1, -DR_INF, jitterTie ? DR_INF : -alpha, sc);
      if (sc.aborted) { complete = false; break; }
      // RC781：AI 档重复局面规避（只罚非胜分着法；提示 700ms 的 jitterTie=false 路径不进入）。
      if (jitterTie && drRepKeys.length > 0 && v < DR_MATE - 1000) {
        const childKey: string = drPosKey(nb, np, 3 - who);
        let seen: number = 0;
        for (let q = 0; q < drRepKeys.length; q++) { if (drRepKeys[q] === childKey) { seen += 1; } }
        if (seen >= 2) { v = -250; } else if (seen === 1) { v = v - 50; }
      }
      if (v > localV || (jitterTie && v === localV && v > -DR_INF && Math.random() < 0.5)) { localV = v; localBest = ordered[i]; }
      if (v > alpha) { alpha = v; }
    }
    if (complete) { best = localBest; bestV = localV; reached = d; }
    else { break; }
  }
  return drPick(best, bestV, sc.nodes, reached);
}

/** 简单档：1 层静态评估（吃子步额外 −12 保守惩罚）；在接近最优的前三名里按 60/25/15 随机 */
function drEasyPick(b: number[], who: number, phase: number): DrPick {
  const moves: DrMove[] = drMoves(b, who, phase);
  if (moves.length === 0) { return drPick(drNone(), -DR_MATE, 0, 0); }
  const idx: number[] = [];
  const vals: number[] = [];
  for (let i = 0; i < moves.length; i++) {
    const nb: number[] = drApply(b, who, moves[i]);
    let v: number = -drEvalLeaf(nb, 3 - who);
    if (moves[i].cap >= 0) { v -= 12; }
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
  return drPick(moves[idx[slot]], vals[slot], moves.length, 1);
}

function drChooseAi(b: number[], who: number, phase: number, level: number): DrPick {
  if (level <= 0) { return drEasyPick(b, who, phase); }
  if (level === 1) { return drIterDeep(b, who, phase, 2, 800); }
  return drIterDeep(b, who, phase, 4, 1500);
}

function drHint(b: number[], who: number, phase: number, depth: number): DrPick {
  return drIterDeep(b, who, phase, depth, 700);
}

@Component
export struct GDara {
  @StorageProp('lang') langCode: string = 'zh';
  @StorageProp('skin') private skinRev: string = 'classic';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private board: number[] = drInitBoard();
  @State private phase: number = 0;
  @State private turn: number = DR_ME;
  @State private selected: number = -1;
  @State private pendingCap: boolean = false;
  @State private hintFrom: number = -1;
  @State private hintTo: number = -1;
  @State private hintCapIdx: number = -1;
  @State private hintsMax: number = 2;
  @State private hintsLeft: number = 2;
  @State private over: boolean = false;
  @State private outcome: number = 0;
  @State private msgKey: string = '';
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
  private myCount(): number { return drCount(this.board, DR_ME); }
  private aiCount(): number { return drCount(this.board, DR_AI); }

  // ───────── 皮肤取色 ─────────

  private skSurface(): string { return Skin.surfaceBg(this.theme.surface); }
  private skPanel(): string { return Skin.altBg(this.theme.surfaceAlt); }
  private cardsDark(): boolean { return Skin.isDarkBg(this.skSurface()); }
  private skInk(): string { return Skin.inkColor(this.theme.ink); }
  private skSoft(): string { return Skin.inkSoftColor(this.theme.inkSoft); }
  private accentInk(): string { return this.cardsDark() ? '#C4B5FD' : '#6D28D9'; }
  private youColor(): string { return this.cardsDark() ? '#FBBF24' : '#B45309'; }
  private youInner(): string { return this.cardsDark() ? '#FDE68A' : '#FFF7E6'; }
  private aiColor(): string { return this.cardsDark() ? '#C4B5FD' : '#4338CA'; }
  private aiInner(): string { return this.cardsDark() ? '#EDE9FE' : '#E0E7FF'; }
  private selColor(): string { return this.cardsDark() ? '#34D399' : '#059669'; }
  private stepColor(): string { return this.cardsDark() ? '#38BDF8' : '#0284C7'; }
  private capColor(): string { return this.cardsDark() ? '#FB7185' : '#E11D48'; }
  private hintFromColor(): string { return this.cardsDark() ? '#22D3EE' : '#0891B2'; }
  private cellColor(): string { return this.cardsDark() ? '#20283A' : '#FFFFFF'; }
  private cellLine(): string { return this.cardsDark() ? '#3A4763' : '#D9DEE8'; }

  // ───────── 文案（只存语义 key，build 时实时本地化） ─────────

  private say(key: string): void { this.msgKey = key; this.clearWhy(); }
  private clearWhy(): void { this.whyKey = ''; this.whyA = 0; this.whyB = 0; this.whyC = 0; }
  private clearHint(): void { this.hintFrom = -1; this.hintTo = -1; this.hintCapIdx = -1; }
  private hintUsable(): boolean { return !this.over && !this.testing && this.turn === DR_ME && this.hintsLeft > 0 && !this.pendingCap; }
  private phaseLabel(): string { return this.phase === 0 ? TG('落子阶段') : TG('走子阶段'); }
  private statusText(): string {
    if (this.over) { return TG('对局结束'); }
    if (this.turn === DR_AI) { return TG('电脑思考中…'); }
    return TG('你的回合');
  }

  // ───────── 生命周期 / 回合 ─────────

  private reset(): void {
    this.diff = this.testing ? 1 : GameDiff.of('dara');
    this.hintsMax = this.hintsOf(this.diff);
    this.hintsLeft = this.hintsMax;
    this.board = drInitBoard();
    this.phase = 0;
    this.turn = DR_ME;
    this.selected = -1;
    this.pendingCap = false;
    this.hintFrom = -1;
    this.hintTo = -1;
    this.hintCapIdx = -1;
    this.over = false;
    this.outcome = 0;
    this.msgKey = '点空格落子。';
    this.clearWhy();
    this.movesPlayed = 0;
    this.posSeen = [];
    this.noCap = 0;
    this.startedAt = Date.now();
    this.seq += 1;
    this.drawBoard();
    if (!this.testing) {
      console.info('DARA_START diff=' + String(this.diff) + ' hints=' + String(this.hintsMax) + ' phase=drop turn=me');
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

  /** 人类一回合彻底结束（含落子/走子/吃子）后的统一收尾：判胜负、记局面、交给电脑 */
  private endHumanTurn(): void {
    if (this.over) { return; }
    if (this.phase === 1 && this.aiCount() < 3) { this.finish(1, 'few'); return; }
    if (drMoves(this.board, DR_AI, this.phase).length === 0) { this.finish(1, 'stuck_ai'); return; }
    this.turn = DR_AI;
    this.pendingCap = false;
    if (this.recordDraw()) { return; }
    this.seq += 1;
    this.drawBoard();
    if (!this.testing) { this.scheduleAi(); }
  }

  private aiTurn(s: number): void {
    if (s !== this.seq || this.testing || this.over || this.turn !== DR_AI || this.pendingCap) { return; }
    const t0: number = Date.now();
    drRepKeys = this.posSeen.slice();
    const p: DrPick = drChooseAi(this.board, DR_AI, this.phase, this.diff);
    drRepKeys = [];
    if (p.move.from === -2) { this.finish(1, 'stuck_ai'); return; }
    const wasPhase: number = this.phase;
    this.board = drApply(this.board, DR_AI, p.move);
    this.phase = drNextPhase(this.board, this.phase);
    this.movesPlayed += 1;
    const isCap: boolean = p.move.cap >= 0;
    const isDrop: boolean = p.move.from < 0;
    const kindTxt: string = isDrop ? 'drop' : (isCap ? 'capture' : 'move');
    if (this.phase === 1) {
      if (wasPhase === 0) { this.noCap = 0; }
      else { this.noCap = isCap ? 0 : this.noCap + 1; }
    }
    this.turn = DR_ME;
    this.selected = -1;
    if (isDrop) { this.msgKey = '电脑落下一子。'; }
    else if (isCap) { this.msgKey = '电脑成三，吃掉了你的 1 子。'; }
    else { this.msgKey = '电脑走了一步。'; }
    this.clearWhy();
    if (!this.testing) {
      console.info('DARA_AI kind=' + kindTxt + ' from=' + String(p.move.from) + ' to=' + String(p.move.to) + ' cap=' + String(p.move.cap) + ' depth=' + String(p.depth) + ' nodes=' + String(p.nodes) + ' ms=' + String(Date.now() - t0) + ' value=' + String(p.value) + ' my=' + String(this.myCount()) + ' ai=' + String(this.aiCount()) + ' phase=' + (this.phase === 0 ? 'drop' : 'move') + ' noCap=' + String(this.noCap));
    }
    if (this.phase === 1 && this.myCount() < 3) { this.finish(-1, 'few'); return; }
    if (drMoves(this.board, DR_ME, this.phase).length === 0) { this.finish(-1, 'stuck_me'); return; }
    if (this.recordDraw()) { return; }
    this.drawBoard();
  }

  /** 记录当前局面（棋盘 + 阶段 + 行棋方）：三次重现判和；阶段 2 连续 80 半回合无吃子判和 */
  private recordDraw(): boolean {
    const key: string = drPosKey(this.board, this.phase, this.turn);
    let c: number = 1;
    for (let i = 0; i < this.posSeen.length; i++) { if (this.posSeen[i] === key) { c += 1; } }
    this.posSeen.push(key);
    if (c >= 3) { this.finish(0, 'repeat'); return true; }
    if (this.phase === 1 && this.noCap >= DR_MAXPLY) { this.finish(0, 'draw50'); return true; }
    return false;
  }

  private finish(outcome: number, reason: string): void {
    if (this.over) { return; }
    this.over = true;
    this.outcome = outcome;
    this.selected = -1;
    this.pendingCap = false;
    this.clearHint();
    this.clearWhy();
    this.seq += 1;
    const hintsUsed: number = this.hintsMax - this.hintsLeft;
    const sc: number = this.scoreFor(outcome, hintsUsed);
    if (outcome === 1) {
      this.msgKey = reason === 'few' ? '对手只剩 2 子，你赢了！' : '电脑无子可走，你赢了！';
    } else if (outcome === 0) {
      this.msgKey = reason === 'repeat' ? '三次重复局面：和棋。' : '连续 40 轮无吃子：和棋。';
    } else {
      this.msgKey = reason === 'few' ? '你只剩 2 子，输了。' : '你无子可走，输了。';
    }
    if (!this.testing) {
      console.info('DARA_END outcome=' + (outcome === 1 ? 'win' : (outcome === 0 ? 'draw' : 'lose')) + ' reason=' + reason + ' score=' + String(sc) + ' my=' + String(this.myCount()) + ' ai=' + String(this.aiCount()) + ' hintsUsed=' + String(hintsUsed) + ' moves=' + String(this.movesPlayed) + ' noCap=' + String(this.noCap) + ' phase=' + (this.phase === 0 ? 'drop' : 'move'));
      Haptics.tap();
      LanRace.noteDone();
      const r: GameResult = { gameId: 'dara', solved: outcome === 1, score: sc, durationMs: Date.now() - this.startedAt };
      this.onFinish(r);
    }
    this.drawBoard();
  }

  // ───────── 交互 ─────────

  private onPoint(idx: number): void {
    if (this.over || this.testing || this.turn !== DR_ME || idx < 0 || idx >= DR_N) { return; }
    // 1) 待吃子：必须点红圈里的可吃敌子
    if (this.pendingCap) {
      const elig: number[] = drEligible(this.board, DR_AI);
      if (this.board[idx] === DR_AI && elig.indexOf(idx) >= 0) {
        this.board[idx] = 0;
        this.board = this.board.slice();
        this.pendingCap = false;
        this.selected = -1;
        this.clearHint();
        this.msgKey = '吃掉 1 子！';
        this.clearWhy();
        this.movesPlayed += 1;
        if (this.phase === 1) { this.noCap = 0; }
        if (!this.testing) {
          Haptics.tap();
          console.info('DARA_MOVE who=me kind=capture cap=' + String(idx) + ' my=' + String(this.myCount()) + ' ai=' + String(this.aiCount()) + ' phase=move noCap=' + String(this.noCap));
        }
        this.endHumanTurn();
      } else {
        this.msgKey = '成三！点红圈里的敌子吃掉。';
        this.drawBoard();
      }
      return;
    }
    // 2) 落子阶段：点任意空格落子
    if (this.phase === 0) {
      if (this.board[idx] !== 0) { this.msgKey = '这里不能走。'; this.clearWhy(); this.drawBoard(); return; }
      const ms0: DrMove[] = drMoves(this.board, DR_ME, 0);
      let okDrop: boolean = false;
      for (let i = 0; i < ms0.length; i++) { if (ms0[i].to === idx) { okDrop = true; break; } }
      if (!okDrop) { this.msgKey = '这里不能走。'; this.clearWhy(); this.drawBoard(); return; }
      this.board[idx] = DR_ME;
      this.board = this.board.slice();
      this.phase = drNextPhase(this.board, this.phase);
      this.movesPlayed += 1;
      this.selected = -1;
      this.clearHint();
      this.msgKey = '落下一子。';
      this.clearWhy();
      if (!this.testing) {
        Haptics.tap();
        console.info('DARA_MOVE who=me kind=drop from=-1 to=' + String(idx) + ' my=' + String(this.myCount()) + ' ai=' + String(this.aiCount()) + ' phase=' + (this.phase === 0 ? 'drop' : 'move'));
      }
      this.endHumanTurn();
      return;
    }
    // 3) 走子阶段：先选己子，再点高亮落点
    if (this.board[idx] === DR_ME) {
      this.selected = this.selected === idx ? -1 : idx;
      this.clearHint();
      this.say(this.selected >= 0 ? '已选中，点天蓝圈走一步。' : '点自己的棋子，再点高亮空格。');
      this.drawBoard();
      return;
    }
    if (this.selected < 0) { this.say('先点自己的棋子。'); this.drawBoard(); return; }
    const ms: DrMove[] = drMoves(this.board, DR_ME, 1);
    let anyStep: boolean = false;
    let mustCap: boolean = false;
    for (let i = 0; i < ms.length; i++) {
      if (ms[i].from === this.selected && ms[i].to === idx) { anyStep = true; if (ms[i].cap >= 0) { mustCap = true; } }
    }
    if (!anyStep) { this.msgKey = '这里不能走。'; this.clearWhy(); this.drawBoard(); return; }
    const fromCell: number = this.selected;
    const nb: number[] = drApply(this.board, DR_ME, drMove(fromCell, idx, -1));
    this.board = nb;
    this.selected = -1;
    this.clearHint();
    this.clearWhy();
    if (!this.testing) {
      Haptics.tap();
      console.info('DARA_MOVE who=me kind=' + (mustCap ? 'three' : 'move') + ' from=' + String(fromCell) + ' to=' + String(idx) + ' my=' + String(this.myCount()) + ' ai=' + String(this.aiCount()) + ' phase=move');
    }
    if (mustCap) {
      this.pendingCap = true;
      this.movesPlayed += 1;
      this.msgKey = '成三！点红圈里的敌子吃掉。';
      this.drawBoard();
      return;
    }
    this.movesPlayed += 1;
    this.noCap += 1;
    this.msgKey = '走了一步。';
    this.endHumanTurn();
  }

  private hint(): void {
    if (this.over || this.testing || this.turn !== DR_ME || this.pendingCap) { return; }
    if (this.hintsLeft <= 0) { this.msgKey = '提示已用完'; this.clearWhy(); this.clearHint(); this.drawBoard(); return; }
    const t0: number = Date.now();
    const depth: number = this.hintDepth();
    const p: DrPick = drHint(this.board, DR_ME, this.phase, depth);
    if (p.move.from === -2) { return; }
    this.hintsLeft -= 1;
    this.selected = -1;
    this.hintFrom = p.move.from;
    this.hintTo = p.move.to;
    this.hintCapIdx = p.move.cap;
    const nb: number[] = drApply(this.board, DR_ME, p.move);
    const myAfter: number = drCount(nb, DR_ME);
    const aiAfter: number = drCount(nb, DR_AI);
    const isDrop: boolean = p.move.from < 0;
    const isCap: boolean = p.move.cap >= 0;
    this.whyA = p.depth;
    this.whyB = myAfter;
    this.whyC = aiAfter;
    if (isCap) {
      this.msgKey = '提示：这步能成三吃子，红圈是要吃的敌子。';
      this.whyKey = '为什么：这步成三吃掉对方 1 子，吃后你 {0} 子、电脑 {1} 子。';
      this.whyA = myAfter;
      this.whyB = aiAfter;
      this.whyC = 0;
    } else if (isDrop) {
      this.msgKey = '提示：把棋子放到绿圈。';
      this.whyKey = '为什么：往后看 {0} 层，这步最稳；走完你 {1} 子、电脑 {2} 子。';
    } else {
      this.msgKey = '提示：按青圈与绿圈行动。';
      this.whyKey = '为什么：往后看 {0} 层，这步最稳；走完你 {1} 子、电脑 {2} 子。';
    }
    if (!this.testing) {
      Haptics.tap();
      console.info('DARA_HINT kind=' + (isDrop ? 'drop' : (isCap ? 'capture' : 'move')) + ' from=' + String(p.move.from) + ' to=' + String(p.move.to) + ' cap=' + String(p.move.cap) + ' depth=' + String(p.depth) + ' nodes=' + String(p.nodes) + ' ms=' + String(Date.now() - t0) + ' value=' + String(p.value) + ' hintsLeft=' + String(this.hintsLeft) + ' my=' + String(myAfter) + ' ai=' + String(aiAfter) + ' score=' + String(this.scoreNow()));
    }
    this.drawBoard();
  }

  // ───────── 自测（aboutToAppear 后 80ms 运行；纯函数，不改存档/对局） ─────────

  private runSelfTest(): void {
    this.testing = true;
    const t0: number = Date.now();
    // t1 基础：空盘 30 格；落子 30 种；三连/四连段长判定
    const e0: number[] = drInitBoard();
    const m0: DrMove[] = drMoves(e0, DR_ME, 0);
    let b1: number[] = drInitBoard();
    b1[0] = DR_ME; b1[1] = DR_ME; b1[2] = DR_ME;
    b1[3] = DR_ME;
    const t1: boolean = e0.length === 30 && drCount(e0, DR_ME) === 0 && m0.length === 30 && m0[0].from === -1 && m0[0].cap === -1 &&
      drRunsH(b1, DR_ME, 0) === 4 && drRunsH(b1, DR_ME, 1) === 4 && drInThree(b1, DR_ME, 0) === false &&
      drInThree(b1, DR_ME, 4) === false;
    // t1b 恰好三连（0,1,2 ME；3 为空）→ 段长 3、inThree=true
    let b1b: number[] = drInitBoard();
    b1b[0] = DR_ME; b1b[1] = DR_ME; b1b[2] = DR_ME; b1b[7] = DR_AI; b1b[8] = DR_AI; b1b[9] = DR_AI;
    const t1b: boolean = drRunsH(b1b, DR_ME, 1) === 3 && drInThree(b1b, DR_ME, 1) === true && drInThree(b1b, DR_AI, 8) === true && drInThree(b1b, DR_AI, 0) === false;
    // t2 落子阶段四连非法：ME 0,1,2；AI 6,7,8；空格 24 个，其中 3 号格落子会成 4 连 → 合法落子 23 种，且 3 不在其中、4 在
    let b2: number[] = drInitBoard();
    b2[0] = DR_ME; b2[1] = DR_ME; b2[2] = DR_ME; b2[6] = DR_AI; b2[7] = DR_AI; b2[8] = DR_AI;
    const m2: DrMove[] = drMoves(b2, DR_ME, 0);
    let has3: boolean = false; let has4: boolean = false;
    for (let i = 0; i < m2.length; i++) { if (m2[i].to === 3) { has3 = true; } if (m2[i].to === 4) { has4 = true; } }
    const t2: boolean = m2.length === 23 && has3 === false && has4 === true;
    // t3 成三吃子与可吃目标：ME 12,13,8；AI 三连 0,1,2 与 20,21,22（不可吃），散子 6,10,17,28（可吃）；ME 走 8→14 成横三 → 4 个变体，目标恰为 {6,10,17,28}
    let b3: number[] = drInitBoard();
    b3[0] = DR_AI; b3[1] = DR_AI; b3[2] = DR_AI; b3[20] = DR_AI; b3[21] = DR_AI; b3[22] = DR_AI;
    b3[6] = DR_AI; b3[10] = DR_AI; b3[17] = DR_AI; b3[28] = DR_AI;
    b3[12] = DR_ME; b3[13] = DR_ME; b3[8] = DR_ME;
    const m3: DrMove[] = drMoves(b3, DR_ME, 1);
    let v3: number = 0; let t3: boolean = true;
    for (let i = 0; i < m3.length; i++) {
      if (m3[i].from === 8 && m3[i].to === 14) {
        v3 += 1;
        if (m3[i].cap !== 6 && m3[i].cap !== 10 && m3[i].cap !== 17 && m3[i].cap !== 28) { t3 = false; }
      }
    }
    const t3ok: boolean = t3 && v3 === 4;
    // t4 纵向三连：ME 0,6,13；AI 三连 20,21,22 + 散子 28,29；ME 走 13→12 成竖三 → 2 个变体，目标恰为 {28,29}
    let b4: number[] = drInitBoard();
    b4[0] = DR_ME; b4[6] = DR_ME; b4[13] = DR_ME; b4[20] = DR_AI; b4[21] = DR_AI; b4[22] = DR_AI; b4[28] = DR_AI; b4[29] = DR_AI;
    const m4: DrMove[] = drMoves(b4, DR_ME, 1);
    let v4: number = 0; let t4: boolean = true;
    for (let i = 0; i < m4.length; i++) {
      if (m4[i].from === 13 && m4[i].to === 12) {
        v4 += 1;
        if (m4[i].cap !== 28 && m4[i].cap !== 29) { t4 = false; }
      }
    }
    const t4ok: boolean = t4 && v4 === 2;
    // t5 走子阶段四连非法：ME 0,1,2 与 9；AI 20,21,27；ME 9→3 会成行 0..3 四连 → 不合法；9→8/10/15 合法（3 个变体内不出现 to=3）
    let b5: number[] = drInitBoard();
    b5[0] = DR_ME; b5[1] = DR_ME; b5[2] = DR_ME; b5[9] = DR_ME; b5[20] = DR_AI; b5[21] = DR_AI; b5[27] = DR_AI;
    const m5: DrMove[] = drMoves(b5, DR_ME, 1);
    let to3: boolean = false; let to8: boolean = false; let to10: boolean = false; let to15: boolean = false;
    for (let i = 0; i < m5.length; i++) {
      if (m5[i].from === 9) {
        if (m5[i].to === 3) { to3 = true; }
        if (m5[i].to === 8) { to8 = true; }
        if (m5[i].to === 10) { to10 = true; }
        if (m5[i].to === 15) { to15 = true; }
      }
    }
    const t5: boolean = to3 === false && to8 === true && to10 === true && to15 === true;
    // t6 落子阶段成三不吃子：ME 12,13 + 空格 14 落子可成三（允许，≤3）且 from=-1 cap=-1；所有落子 cap 均为 -1
    let b6: number[] = drInitBoard();
    b6[12] = DR_ME; b6[13] = DR_ME; b6[0] = DR_AI; b6[1] = DR_AI; b6[2] = DR_AI;
    const m6: DrMove[] = drMoves(b6, DR_ME, 0);
    let drop14: boolean = false; let anyCap6: boolean = false;
    for (let i = 0; i < m6.length; i++) { if (m6[i].to === 14) { drop14 = true; if (m6[i].from !== -1 || m6[i].cap !== -1) { anyCap6 = true; } } if (m6[i].cap !== -1) { anyCap6 = true; } }
    const t6: boolean = drop14 === true && anyCap6 === false && m6.length === 25;
    // t7 吃子落盘：b3 上执行 (8,14,10) → ME 到 14、8 空、AI 少 1 子（6 仍在、10 被吃）
    const p7: number[] = drApply(b3, DR_ME, drMove(8, 14, 10));
    const t7: boolean = p7[8] === 0 && p7[14] === DR_ME && p7[10] === 0 && p7[6] === DR_AI && drCount(p7, DR_ME) === 3 && drCount(p7, DR_AI) === 9;
    // t8 阶段切换：23 子（ME 12 + AI 11）仍落子；AI 补第 24 子后 → 阶段 1
    let b8: number[] = drInitBoard();
    for (let i = 0; i < 23; i++) { b8[i] = i < 12 ? DR_ME : DR_AI; }
    const ph8a: number = drNextPhase(b8, 0);
    const p8: number[] = drApply(b8, DR_AI, drMove(-1, 24, -1));
    const ph8b: number = drNextPhase(p8, 0);
    const t8: boolean = ph8a === 0 && ph8b === 1 && drCount(p8, DR_ME) === 12 && drCount(p8, DR_AI) === 12;
    // t9 AI 三档与提示冒烟：初始落子盘 合法（easy/normal/hard(限时 500ms) / hint），走子盘（b3）合法且节点数 >0
    const am9: DrMove[] = drMoves(e0, DR_AI, 0);
    const e9: DrPick = drEasyPick(e0, DR_AI, 0);
    const n9: DrPick = drIterDeep(e0, DR_AI, 0, 2, 800);
    const h9: DrPick = drIterDeep(e0, DR_AI, 0, 4, 500);
    const hi9: DrPick = drHint(e0, DR_ME, 0, 2);
    const n9b: DrPick = drIterDeep(b3, DR_AI, 1, 2, 800);
    const mb9: DrMove[] = drMoves(b3, DR_AI, 1);
    const isLegal = (ms: DrMove[], m: DrMove): boolean => {
      for (let i = 0; i < ms.length; i++) { if (ms[i].from === m.from && ms[i].to === m.to && ms[i].cap === m.cap) { return true; } }
      return false;
    };
    const t9: boolean = isLegal(am9, e9.move) && isLegal(am9, n9.move) && isLegal(am9, h9.move) && isLegal(am9, hi9.move) && isLegal(mb9, n9b.move) &&
      e9.nodes > 0 && n9.nodes > 0 && h9.nodes > 0 && n9.depth === 2 && h9.depth >= 1 && hi9.nodes > 0 && hi9.depth >= 1 && n9b.nodes > 0 && n9b.depth >= 1;
    // t10 计分：胜 100 / 和 40 / 负 20，每提示 -5，下限 20
    const t10: boolean = this.scoreFor(1, 0) === 100 && this.scoreFor(0, 0) === 40 && this.scoreFor(-1, 0) === 20 && this.scoreFor(1, 2) === 90 && this.scoreFor(1, 20) === 20;
    const ok: boolean = t1 && t1b && t2 && t3ok && t4ok && t5 && t6 && t7 && t8 && t9 && t10;
    this.testing = false;
    console.info('DARATEST ' + (ok ? 'PASS' : 'FAIL') + ' t1=' + String(t1) + ' t1b=' + String(t1b) + ' t2=' + String(t2) + ' t3=' + String(t3ok) + ' t4=' + String(t4ok) + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8) + ' t9=' + String(t9) + ' t10=' + String(t10) + ' ms=' + String(Date.now() - t0) + ' nodes=' + String(e9.nodes + n9.nodes + h9.nodes + hi9.nodes + n9b.nodes) + ' hintDepth=' + String(hi9.depth) + ' hardDepth=' + String(h9.depth));
    this.reset();
  }

  // ───────── 绘制 ─────────

  private cx(c: number): number { return DR_M + c * DR_CELL + DR_CELL / 2; }
  private cy(r: number): number { return DR_M + r * DR_CELL + DR_CELL / 2; }

  private drawRing(ctx: CanvasRenderingContext2D, x: number, y: number, rad: number, color: string, lw: number): void {
    ctx.beginPath();
    ctx.arc(x, y, rad, 0, Math.PI * 2);
    ctx.lineWidth = lw;
    ctx.strokeStyle = color;
    ctx.stroke();
  }

  private cellPath(ctx: CanvasRenderingContext2D, x0: number, y0: number, w: number, h: number, rad: number): void {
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

  private drawBoard(): void {
    if (!this.ready) { return; }
    const ctx: CanvasRenderingContext2D = this.ctx;
    ctx.clearRect(0, 0, DR_W, DR_H);
    // 圆角棋盘底板（皮肤 altBg）
    this.cellPath(ctx, 0, 0, DR_W, DR_H, 18);
    ctx.fillStyle = this.skPanel();
    ctx.fill();
    // 30 个方格
    for (let r = 0; r < DR_ROWS; r++) {
      for (let c = 0; c < DR_COLS; c++) {
        const x0: number = DR_M + c * DR_CELL + 1.5;
        const y0: number = DR_M + r * DR_CELL + 1.5;
        this.cellPath(ctx, x0, y0, DR_CELL - 3, DR_CELL - 3, 7);
        ctx.fillStyle = this.cellColor();
        ctx.fill();
        ctx.lineWidth = 1;
        ctx.strokeStyle = this.cellLine();
        ctx.stroke();
      }
    }
    // 待吃子：红圈标出所有可吃敌子；否则选中子时：天蓝圈=可走空位、玫红圈=能成三吃子的落点
    if (this.pendingCap && !this.over) {
      const elig: number[] = drEligible(this.board, DR_AI);
      for (let i = 0; i < elig.length; i++) {
        this.drawRing(ctx, this.cx(elig[i] % DR_COLS), this.cy(Math.floor(elig[i] / DR_COLS)), 18.8, this.capColor(), 3.0);
      }
    } else if (this.selected >= 0 && this.phase === 1 && this.turn === DR_ME && !this.over) {
      const ms: DrMove[] = drMoves(this.board, DR_ME, 1);
      const drawnStep: boolean[] = [];
      for (let i = 0; i < DR_N; i++) { drawnStep.push(false); }
      const drawnCap: boolean[] = [];
      for (let i = 0; i < DR_N; i++) { drawnCap.push(false); }
      for (let i = 0; i < ms.length; i++) {
        const m: DrMove = ms[i];
        if (m.from !== this.selected) { continue; }
        if (m.cap >= 0) {
          if (!drawnCap[m.to]) { drawnCap[m.to] = true; this.drawRing(ctx, this.cx(m.to % DR_COLS), this.cy(Math.floor(m.to / DR_COLS)), 18.8, this.capColor(), 2.8); }
        } else if (!drawnStep[m.to]) {
          drawnStep[m.to] = true;
          this.drawRing(ctx, this.cx(m.to % DR_COLS), this.cy(Math.floor(m.to / DR_COLS)), 18.0, this.stepColor(), 2.4);
        }
      }
    }
    // 提示圈：起点青圈（仅在走子步有起点）；落点：绿圈（普通）/玫红圈（成三吃子）；吃子目标玫红圈
    if (this.hintFrom >= 0) { this.drawRing(ctx, this.cx(this.hintFrom % DR_COLS), this.cy(Math.floor(this.hintFrom / DR_COLS)), 18.8, this.hintFromColor(), 3.2); }
    if (this.hintTo >= 0) {
      if (this.hintCapIdx >= 0) { this.drawRing(ctx, this.cx(this.hintTo % DR_COLS), this.cy(Math.floor(this.hintTo / DR_COLS)), 18.8, this.capColor(), 3.4); }
      else { this.drawRing(ctx, this.cx(this.hintTo % DR_COLS), this.cy(Math.floor(this.hintTo / DR_COLS)), 18.4, this.selColor(), 3.4); }
    }
    if (this.hintCapIdx >= 0) { this.drawRing(ctx, this.cx(this.hintCapIdx % DR_COLS), this.cy(Math.floor(this.hintCapIdx / DR_COLS)), 19.2, this.capColor(), 3.4); }
    // 棋子：你=琥珀金环碟；电脑=靛蓝环碟
    for (let i = 0; i < DR_N; i++) {
      const v: number = this.board[i];
      if (v === 0) { continue; }
      const x: number = this.cx(i % DR_COLS);
      const y: number = this.cy(Math.floor(i / DR_COLS));
      if (v === DR_ME) {
        ctx.beginPath(); ctx.arc(x, y, 15.2, 0, Math.PI * 2); ctx.fillStyle = this.youColor(); ctx.fill();
        ctx.beginPath(); ctx.arc(x, y, 9.2, 0, Math.PI * 2); ctx.fillStyle = this.youInner(); ctx.fill();
        ctx.beginPath(); ctx.arc(x, y, 3.6, 0, Math.PI * 2); ctx.fillStyle = this.youColor(); ctx.fill();
      } else {
        ctx.beginPath(); ctx.arc(x, y, 15.2, 0, Math.PI * 2); ctx.fillStyle = this.aiColor(); ctx.fill();
        ctx.beginPath(); ctx.arc(x, y, 9.2, 0, Math.PI * 2); ctx.fillStyle = this.aiInner(); ctx.fill();
        ctx.beginPath(); ctx.arc(x, y, 3.6, 0, Math.PI * 2); ctx.fillStyle = this.aiColor(); ctx.fill();
      }
    }
    // 选中圈（画在棋子上方）
    if (this.selected >= 0 && this.board[this.selected] === DR_ME) {
      this.drawRing(ctx, this.cx(this.selected % DR_COLS), this.cy(Math.floor(this.selected / DR_COLS)), 19.0, this.selColor(), 3.2);
    }
  }

  // ───────── 界面 ─────────

  build() {
    Stack() {
      Scroll() {
        Column() {
          Column({ space: 8 }) {
            Row({ space: Space.xs }) {
              Image($r('app.media.gico_dara')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
              Text(TG('达拉棋')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(1)
            }
            .width('100%').justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)

            Text(TG('成三吃子，把对手吃到只剩两子！')).fontSize(FontSize.sm).fontColor(this.accentInk()).textAlign(TextAlign.Center).width('100%').maxLines(2)

            Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center, alignItems: ItemAlign.Center }) {
              Text(TG2('你 {0} 子', this.myCount())).fontSize(FontSize.xxs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).textAlign(TextAlign.Center).maxLines(1).padding({ top: 4, bottom: 4, left: 10, right: 10 }).margin({ left: 3, right: 3, top: 2, bottom: 2 }).backgroundColor(this.skSurface()).border({ width: 1, color: Skin.def().line }).borderRadius(12)
              Text(TG2('电脑 {0} 子', this.aiCount())).fontSize(FontSize.xxs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).textAlign(TextAlign.Center).maxLines(1).padding({ top: 4, bottom: 4, left: 10, right: 10 }).margin({ left: 3, right: 3, top: 2, bottom: 2 }).backgroundColor(this.skSurface()).border({ width: 1, color: Skin.def().line }).borderRadius(12)
              Text(TG2('提示 {0}/{1}', this.hintsLeft, this.hintsMax)).fontSize(FontSize.xxs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).textAlign(TextAlign.Center).maxLines(1).padding({ top: 4, bottom: 4, left: 10, right: 10 }).margin({ left: 3, right: 3, top: 2, bottom: 2 }).backgroundColor(this.skSurface()).border({ width: 1, color: Skin.def().line }).borderRadius(12)
            }
            .width('100%')

            Row({ space: Space.xs }) {
              Text(this.statusText()).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.skInk()).layoutWeight(1).maxLines(1)
              Text(this.phaseLabel()).fontSize(FontSize.xs).fontColor(this.skSoft()).maxLines(1)
            }
            .width('100%')

            Canvas(this.ctx)
              .width(DR_W)
              .height(DR_H)
              .onReady(() => { this.ready = true; this.drawBoard(); })
              .onTouch((e: TouchEvent) => {
                if (e.type !== TouchType.Down || this.over || this.testing || this.turn !== DR_ME) { return; }
                const x: number = e.touches[0].x;
                const y: number = e.touches[0].y;
                const c: number = Math.floor((x - DR_M) / DR_CELL);
                const r: number = Math.floor((y - DR_M) / DR_CELL);
                if (c < 0 || c > 5 || r < 0 || r > 4) { return; }
                const dx: number = x - this.cx(c);
                const dy: number = y - this.cy(r);
                if (dx * dx + dy * dy > 21 * 21) { return; }
                this.onPoint(r * DR_COLS + c);
              })

            Text(TG(this.msgKey)).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.skInk()).textAlign(TextAlign.Center).maxLines(3).width('100%')
            if (this.whyKey.length > 0) {
              Text(TG4(this.whyKey, this.whyA, this.whyB, this.whyC)).fontSize(FontSize.xs).fontColor(this.skSoft()).textAlign(TextAlign.Center).maxLines(5).width('100%')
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
