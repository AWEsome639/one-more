/**
 * #439 苏拉卡尔塔棋 Surakarta（印度尼西亚爪哇传统抽象棋）
 *
 * 棋盘：6×6 共 36 个交叉点；四角各画内、外两条同心圆环道（全盘 8 条）。
 *   · 内环（半径 1 格）：圆心在角点，与「第 2 条内列」的上下端点、与「第 2 条内行」的左右端点相切；
 *   · 外环（半径 2 格）：圆心在角点，与「第 3 条内列」的上下端点、与「第 3 条内行」的左右端点相切。
 *   每个切点（共 16 个）既是直线上的点，也是环道上的点；直线与环道只在这些点相切。
 * 棋子：双方各 12 枚。电脑（AI）占上方两行，玩家（你）占下方两行，中间两行空；玩家先手。
 * 走法：
 *   · 普通走法：一枚己子向横、竖、斜 8 方向走到相邻空点（不能吃子）；
 *   · 吃子走法：己子沿直线滑行；在切线切点处可顺切向切入环道，沿圆弧绕到另一侧切点出环并接回直线；
 *     同一条路线可连续经过一条或多条环道；全程只能经过空点（己子阻挡、敌子被吃前不可越过），
 *     且至少经过一条环道，最后落在敌子上将其吃掉。吃子非强制；每次只吃落点上的那一枚敌子。
 *     （滑动途中离开的起点视为空点，同一空点可经过多次。）
 * 终局：吃光对方 12 子者胜；轮到某方却无任何合法走法（不能走一步也不能吃子）则判负；
 *   同一局面（含行棋方）第三次出现判和；连续 40 轮（双方各 40 步 = 80 半回合）无吃子时，
 *   子多者胜、子数相同判和。
 * 难度：只影响电脑搜索与提示次数，电脑只从合法走法里选，不作弊。
 *   简单：只看一步（静态评估）并在接近最优的几步中随机；普通：搜索 2 层；困难：迭代加深至 4 层（限时）。
 * 提示：用与电脑同源的搜索为玩家找最佳合法步，并给出「为什么」的可复算理由（子数、搜索深度）。
 * 计分：胜 100 / 和 40 / 负 20，每用一次提示 -5，最低 20。
 * 规则 / 搜索 / 绘制 / 提示 / 自测均为原创原生实现；条款依据公开规则（Cyningstan、Wikipedia Surakarta (game)）。
 */
import { FontSize, Space, Theme } from '../core/Design';
import { Skin } from '../core/Skin';
import { Haptics } from '../core/Haptics';
import { TG, TG2, TG4 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';

const SK_N: number = 36;
const SK_ME: number = 1;
const SK_AI: number = 2;
const SK_DR: number[] = [-1, 0, 1, 0];
const SK_DC: number[] = [0, 1, 0, -1];
const SK_OPP: number[] = [2, 3, 0, 1];
const SK_MATE: number = 100000;
const SK_INF: number = 1000000000;
const SK_W: number = 312;
const SK_M: number = 74;
const SK_S: number = 34;
const SK_MAXPLY: number = 80;

interface SkLoop {
  r: number;
  c: number;
  k: number;
  a: number;   // port A：竖线（列线）上的切点
  b: number;   // port B：横线（行线）上的切点
  col: number;
  row: number;
  veA: number; // 在 port A 处角速度 +1 时的运动方向（0=N 1=E 2=S 3=W）
  veB: number; // 在 port B 处角速度 +1 时的运动方向
}

function skBuildLoops(): SkLoop[] {
  const out: SkLoop[] = [];
  for (let ri = 0; ri < 2; ri++) {
    for (let ci = 0; ci < 2; ci++) {
      const r: number = ri === 0 ? 0 : 5;
      const c: number = ci === 0 ? 0 : 5;
      for (let k = 1; k <= 2; k++) {
        const sR: number = r === 0 ? 1 : -1;
        const sC: number = c === 0 ? 1 : -1;
        const a: number = r * 6 + (c + sC * k);
        const b: number = (r + sR * k) * 6 + c;
        out.push({
          r: r, c: c, k: k, a: a, b: b,
          col: c + sC * k, row: r + sR * k,
          veA: sC > 0 ? 2 : 0,
          veB: sR > 0 ? 3 : 1
        });
      }
    }
  }
  return out;
}
const SK_LOOPS: SkLoop[] = skBuildLoops();

function skBuildPortLoop(): number[] {
  const a: number[] = [];
  for (let i = 0; i < SK_N; i++) { a.push(-1); }
  for (let li = 0; li < SK_LOOPS.length; li++) {
    a[SK_LOOPS[li].a] = li;
    a[SK_LOOPS[li].b] = li;
  }
  return a;
}
function skBuildPortSide(): number[] {
  const a: number[] = [];
  for (let i = 0; i < SK_N; i++) { a.push(-1); }
  for (let li = 0; li < SK_LOOPS.length; li++) {
    a[SK_LOOPS[li].a] = 0;
    a[SK_LOOPS[li].b] = 1;
  }
  return a;
}
const SK_PORT_LOOP: number[] = skBuildPortLoop();
const SK_PORT_SIDE: number[] = skBuildPortSide();

function skBuildPos(): number[] {
  const out: number[] = [];
  for (let i = 0; i < SK_N; i++) {
    const r: number = Math.floor(i / 6);
    const c: number = i % 6;
    const rv: number = (r === 2 || r === 3) ? 2 : 1;
    const cv: number = (c === 2 || c === 3) ? 2 : 1;
    out.push(rv + cv);
  }
  return out;
}
const SK_POS: number[] = skBuildPos();

function skInitBoard(): number[] {
  const b: number[] = [];
  for (let i = 0; i < SK_N; i++) {
    const r: number = Math.floor(i / 6);
    b.push(r <= 1 ? SK_AI : (r >= 4 ? SK_ME : 0));
  }
  return b;
}

function skEmptyBoard(): number[] {
  const b: number[] = [];
  for (let i = 0; i < SK_N; i++) { b.push(0); }
  return b;
}

function skCount(b: number[], who: number): number {
  let n: number = 0;
  for (let i = 0; i < SK_N; i++) { if (b[i] === who) { n += 1; } }
  return n;
}

interface SkMove { from: number; to: number; kind: number; }

function skMove(from: number, to: number, kind: number): SkMove { return { from: from, to: to, kind: kind }; }
function skNone(): SkMove { return { from: -1, to: -1, kind: -1 }; }

/** 吃子路径搜索上下文 */
interface SkCapCtx {
  board: number[];
  who: number;
  start: number;
  res: number[];
  lineMask: number[];
  loopMask: number;
}

function skVal(ctx: SkCapCtx, i: number): number {
  return i === ctx.start ? 0 : ctx.board[i];
}

function skAddRes(ctx: SkCapCtx, dot: number): void {
  if (ctx.res.indexOf(dot) < 0) { ctx.res.push(dot); }
}

/** 沿环道到达切点 side（0=A 0，1=B）处，角速度方向 omega（+1 / -1） */
function skLoopArrive(ctx: SkCapCtx, li: number, side: number, omega: number): void {
  const key: number = li * 4 + side * 2 + (omega > 0 ? 0 : 1);
  const bit: number = 1 << key;
  if ((ctx.loopMask & bit) !== 0) { return; }
  ctx.loopMask = ctx.loopMask | bit;
  const L: SkLoop = SK_LOOPS[li];
  const dot: number = side === 0 ? L.a : L.b;
  const vp: number = side === 0 ? L.veA : L.veB;
  const vel: number = omega > 0 ? vp : SK_OPP[vp];
  const v: number = skVal(ctx, dot);
  if (v === ctx.who) { return; }
  if (v !== 0) { skAddRes(ctx, dot); return; }
  // 空切点：a) 切向出环接回该切点所在的直线；b) 继续沿环道绕向另一个切点
  skLine(ctx, dot, vel, true);
  skLoopArrive(ctx, li, 1 - side, omega);
}

/** 沿直线方向 d 从 dot 起滑行；used=此前是否已绕过环道 */
function skLine(ctx: SkCapCtx, dot: number, d: number, used: boolean): void {
  const key: number = (dot * 4 + d) * 2 + (used ? 1 : 0);
  const word: number = key >> 5;
  const bit: number = 1 << (key & 31);
  if ((ctx.lineMask[word] & bit) !== 0) { return; }
  ctx.lineMask[word] = ctx.lineMask[word] | bit;
  let cur: number = dot;
  while (true) {
    const r: number = Math.floor(cur / 6);
    const c: number = cur % 6;
    const nr: number = r + SK_DR[d];
    const nc: number = c + SK_DC[d];
    if (nr < 0 || nr > 5 || nc < 0 || nc > 5) { return; }
    const nxt: number = nr * 6 + nc;
    const v: number = skVal(ctx, nxt);
    if (v === ctx.who) { return; }
    if (v !== 0) {
      if (used) { skAddRes(ctx, nxt); }
      return;
    }
    const li: number = SK_PORT_LOOP[nxt];
    if (li >= 0) {
      const side: number = SK_PORT_SIDE[nxt];
      const L: SkLoop = SK_LOOPS[li];
      const vp: number = side === 0 ? L.veA : L.veB;
      if (d === vp) { skLoopArrive(ctx, li, 1 - side, 1); }
      else if (d === SK_OPP[vp]) { skLoopArrive(ctx, li, 1 - side, -1); }
    }
    cur = nxt;
  }
}

function skSortAsc(a: number[]): void {
  for (let i = 1; i < a.length; i++) {
    const x: number = a[i];
    let j: number = i - 1;
    while (j >= 0 && a[j] > x) { a[j + 1] = a[j]; j -= 1; }
    a[j + 1] = x;
  }
}

/** 从 start 出发的全部吃子落点（升序，已去重） */
function skCapturesFrom(board: number[], who: number, start: number): number[] {
  const lineMask: number[] = [];
  for (let i = 0; i < 9; i++) { lineMask.push(0); }
  const ctx: SkCapCtx = { board: board, who: who, start: start, res: [], lineMask: lineMask, loopMask: 0 };
  for (let d = 0; d < 4; d++) { skLine(ctx, start, d, false); }
  const pl: number = SK_PORT_LOOP[start];
  if (pl >= 0) {
    const side: number = SK_PORT_SIDE[start];
    skLoopArrive(ctx, pl, 1 - side, 1);
    skLoopArrive(ctx, pl, 1 - side, -1);
  }
  skSortAsc(ctx.res);
  return ctx.res;
}

/** 一枚棋子的普通走法（8 邻域空点） */
function skStepsFrom(board: number[], who: number, from: number): number[] {
  const out: number[] = [];
  if (board[from] !== who) { return out; }
  const r: number = Math.floor(from / 6);
  const c: number = from % 6;
  for (let dr = -1; dr <= 1; dr++) {
    for (let dc = -1; dc <= 1; dc++) {
      if (dr === 0 && dc === 0) { continue; }
      const nr: number = r + dr;
      const nc: number = c + dc;
      if (nr < 0 || nr > 5 || nc < 0 || nc > 5) { continue; }
      if (board[nr * 6 + nc] === 0) { out.push(nr * 6 + nc); }
    }
  }
  skSortAsc(out);
  return out;
}

/** 全部合法走法：吃子在前（利于 αβ 排序），普通走法在后 */
function skAllMoves(board: number[], who: number): SkMove[] {
  const caps: SkMove[] = [];
  for (let i = 0; i < SK_N; i++) {
    if (board[i] !== who) { continue; }
    const ds: number[] = skCapturesFrom(board, who, i);
    for (let k = 0; k < ds.length; k++) { caps.push(skMove(i, ds[k], 1)); }
  }
  const steps: SkMove[] = [];
  for (let i = 0; i < SK_N; i++) {
    if (board[i] !== who) { continue; }
    const ds: number[] = skStepsFrom(board, who, i);
    for (let k = 0; k < ds.length; k++) { steps.push(skMove(i, ds[k], 0)); }
  }
  return caps.concat(steps);
}

function skApplyMove(board: number[], m: SkMove): number[] {
  const nb: number[] = board.slice();
  nb[m.from] = 0;
  nb[m.to] = board[m.from];
  return nb;
}

/** 无吃子终局比较：>0 玩家子多，<0 电脑子多，0 相同 */
function skNoCapOutcome(my: number, ai: number): number {
  if (my > ai) { return 1; }
  if (ai > my) { return -1; }
  return 0;
}

/** 叶子静态评估（不再生成走法，省去前沿层全部走法生成）：子力差 ×100 + 位置分差 ×2 */
function skEvalLeaf(board: number[], who: number): number {
  const opp: number = 3 - who;
  let mine: number = 0;
  let theirs: number = 0;
  let mcnt: number = 0;
  let ocnt: number = 0;
  for (let i = 0; i < SK_N; i++) {
    const v: number = board[i];
    if (v === who) { mcnt += 1; mine += SK_POS[i]; }
    else if (v === opp) { ocnt += 1; theirs += SK_POS[i]; }
  }
  return (mcnt - ocnt) * 100 + (mine - theirs) * 2;
}

/** 一步静态评估（简单档用，行棋方视角）：子力差 ×100 + 位置分差 ×2 + 当前可吃子数 ×36 */
function skStaticEval(board: number[], who: number, caps: number): number {
  const opp: number = 3 - who;
  let mine: number = 0;
  let theirs: number = 0;
  for (let i = 0; i < SK_N; i++) {
    const v: number = board[i];
    if (v === who) { mine += SK_POS[i]; }
    else if (v === opp) { theirs += SK_POS[i]; }
  }
  return (skCount(board, who) - skCount(board, opp)) * 100 + (mine - theirs) * 2 + caps * 36;
}

interface SkSearchCtx { nodes: number; t0: number; limit: number; aborted: boolean; }

function skNegamax(board: number[], who: number, depth: number, alphaIn: number, betaIn: number, sc: SkSearchCtx): number {
  sc.nodes += 1;
  if ((sc.nodes & 127) === 0 && Date.now() - sc.t0 > sc.limit) { sc.aborted = true; }
  if (sc.aborted) { return alphaIn; }
  const opp: number = 3 - who;
  if (skCount(board, opp) === 0) { return SK_MATE + depth; }
  if (depth <= 0) { return skEvalLeaf(board, who); }
  const moves: SkMove[] = skAllMoves(board, who);
  if (moves.length === 0) { return -(SK_MATE + depth); }
  let alpha: number = alphaIn;
  let beta: number = betaIn;
  let best: number = -SK_INF;
  for (let i = 0; i < moves.length; i++) {
    const nb: number[] = skApplyMove(board, moves[i]);
    const v: number = -skNegamax(nb, opp, depth - 1, -beta, -alpha, sc);
    if (sc.aborted) { return alpha; }
    if (v > best) { best = v; }
    if (best > alpha) { alpha = best; }
    if (alpha >= beta) { break; }
  }
  return best;
}

interface SkPick { move: SkMove; value: number; nodes: number; depth: number; }

function skPick(move: SkMove, value: number, nodes: number, depth: number): SkPick {
  return { move: move, value: value, nodes: nodes, depth: depth };
}

/** 将 orderFirst 排到最前，其余保持原顺序 */
function skOrderFirst(moves: SkMove[], orderFirst: SkMove): SkMove[] {
  const out: SkMove[] = [];
  if (orderFirst.kind >= 0) { out.push(orderFirst); }
  for (let i = 0; i < moves.length; i++) {
    const m: SkMove = moves[i];
    if (orderFirst.kind >= 0 && m.from === orderFirst.from && m.to === orderFirst.to && m.kind === orderFirst.kind) { continue; }
    out.push(m);
  }
  return out;
}

/** 迭代加深 αβ 选步：depthMax 层，limitMs 毫秒；超时丢弃未完成的一层，返回上一层最优合法步 */
// RC781：AI 档的重复局面规避（与 RC780 动物将棋同一机制）。aiTurn 选步前把已出现过的局面键（posSeen）暂存到模块级表；
// 根节点对「走完后局面将第 2 次 / 第 3 次重现」的着法施加和棋惩罚（第 3 次即判和 → 重罚；第 2 次 → 轻罚），让 AI 档优先求变。提示档与简单档不读该表。
let skRepKeys: string[] = [];

function skPosKey(b: number[], turn: number): string {
  return b.join('') + '|' + String(turn);
}

function skIterDeep(board: number[], who: number, depthMax: number, limitMs: number): SkPick {
  const moves: SkMove[] = skAllMoves(board, who);
  if (moves.length === 0) { return skPick(skNone(), -SK_MATE, 0, 0); }
  const sc: SkSearchCtx = { nodes: 0, t0: Date.now(), limit: limitMs, aborted: false };
  let best: SkMove = moves[0];
  let bestV: number = 0;
  let reached: number = 0;
  for (let d = 1; d <= depthMax; d++) {
    // RC777/RC779：AI 档（普通 800ms / 困难 1500ms）根节点对同分最优步随机选取并打乱非首选顺序；RC779 起该档根节点用全窗口求精确值（只有真同分才随机，避免收窄窗口上界被误当同分）；提示（700ms）保持确定性窄窗。
    const jitterTie: boolean = limitMs > 700;
    const ordered: SkMove[] = skOrderFirst(moves, reached > 0 ? best : skNone());
    if (jitterTie) {
      for (let k = ordered.length - 1; k > 1; k--) {
        const j: number = 1 + Math.floor(Math.random() * k);
        const tmp: SkMove = ordered[k];
        ordered[k] = ordered[j];
        ordered[j] = tmp;
      }
    }
    let alpha: number = -SK_INF;
    let localBest: SkMove = ordered[0];
    let localV: number = -SK_INF;
    let complete: boolean = true;
    for (let i = 0; i < ordered.length; i++) {
      const nb: number[] = skApplyMove(board, ordered[i]);
      let v: number = -skNegamax(nb, 3 - who, d - 1, -SK_INF, jitterTie ? SK_INF : -alpha, sc);
      if (sc.aborted) { complete = false; break; }
      // RC781：AI 档重复局面规避（只罚非胜分着法；提示 700ms 的 jitterTie=false 路径不进入）。
      if (jitterTie && skRepKeys.length > 0 && v < SK_MATE - 1000) {
        const childKey: string = skPosKey(nb, 3 - who);
        let seen: number = 0;
        for (let q = 0; q < skRepKeys.length; q++) { if (skRepKeys[q] === childKey) { seen += 1; } }
        if (seen >= 2) { v = -250; } else if (seen === 1) { v = v - 50; }
      }
      if (v > localV || (jitterTie && v === localV && v > -SK_INF && Math.random() < 0.5)) { localV = v; localBest = ordered[i]; }
      if (v > alpha) { alpha = v; }
    }
    if (complete) { best = localBest; bestV = localV; reached = d; }
    else { break; }
  }
  return skPick(best, bestV, sc.nodes, reached);
}

/** 简单档：1 层静态评估；在接近最优的前三名里按权重随机（只从合法走法中选） */
function skEasyPick(board: number[], who: number): SkPick {
  const moves: SkMove[] = skAllMoves(board, who);
  if (moves.length === 0) { return skPick(skNone(), -SK_MATE, 0, 0); }
  const idx: number[] = [];
  const vals: number[] = [];
  for (let i = 0; i < moves.length; i++) {
    const nb: number[] = skApplyMove(board, moves[i]);
    const om: SkMove[] = skAllMoves(nb, 3 - who);
    let oc: number = 0;
    for (let k = 0; k < om.length; k++) { if (om[k].kind === 1) { oc += 1; } }
    const v: number = -skStaticEval(nb, 3 - who, oc);
    idx.push(i);
    vals.push(v);
    // 按分值降序插入排序（同分保持原顺序）
    let j = idx.length - 1;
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
  return skPick(moves[idx[slot]], vals[slot], moves.length, 1);
}

/** 电脑选步：0 简单 / 1 普通 / 2 困难 */
function skChooseAi(board: number[], who: number, level: number): SkPick {
  if (level <= 0) { return skEasyPick(board, who); }
  if (level === 1) { return skIterDeep(board, who, 2, 800); }
  return skIterDeep(board, who, 4, 1500);
}

/** 提示：与电脑同源的搜索（玩家视角），深度 2 或 3；返回的必为合法走法 */
function skHint(board: number[], who: number, depth: number): SkPick {
  return skIterDeep(board, who, depth, 700);
}

@Component
export struct GSurakarta {
  @StorageProp('lang') langCode: string = 'zh';
  @StorageProp('skin') private skinRev: string = 'classic';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private board: number[] = skInitBoard();
  @State private turn: number = SK_ME;
  @State private selected: number = -1;
  @State private hintFrom: number = -1;
  @State private hintTo: number = -1;
  @State private hintCap: boolean = false;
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
  private myCount(): number { return skCount(this.board, SK_ME); }
  private aiCount(): number { return skCount(this.board, SK_AI); }

  // ───────── 皮肤取色 ─────────

  private skSurface(): string { return Skin.surfaceBg(this.theme.surface); }
  private skPanel(): string { return Skin.altBg(this.theme.surfaceAlt); }
  private cardsDark(): boolean { return Skin.isDarkBg(this.skSurface()); }
  private skInk(): string { return Skin.inkColor(this.theme.ink); }
  private skSoft(): string { return Skin.inkSoftColor(this.theme.inkSoft); }
  private accentInk(): string { return this.cardsDark() ? '#C4B5FD' : '#6D28D9'; }
  private loopOuter(): string { return this.cardsDark() ? '#60A5FA' : '#2563EB'; }
  private loopInner(): string { return this.cardsDark() ? '#F472B6' : '#DB2777'; }
  private youColor(): string { return this.cardsDark() ? '#FBBF24' : '#B45309'; }
  private youInner(): string { return this.cardsDark() ? '#FDE68A' : '#FFF7E6'; }
  private aiColor(): string { return this.cardsDark() ? '#C4B5FD' : '#4338CA'; }
  private aiInner(): string { return this.cardsDark() ? '#EDE9FE' : '#E0E7FF'; }
  private selColor(): string { return this.cardsDark() ? '#34D399' : '#059669'; }
  private stepColor(): string { return this.cardsDark() ? '#38BDF8' : '#0284C7'; }
  private capColor(): string { return this.cardsDark() ? '#FB7185' : '#E11D48'; }
  private hintFromColor(): string { return this.cardsDark() ? '#22D3EE' : '#0891B2'; }

  // ───────── 文案（只存语义 key，build 时实时本地化） ─────────

  private say(key: string): void { this.msgKey = key; this.clearWhy(); }
  private clearWhy(): void { this.whyKey = ''; this.whyA = 0; this.whyB = 0; this.whyC = 0; }
  private hintUsable(): boolean { return !this.over && !this.testing && this.turn === SK_ME && this.hintsLeft > 0; }
  private statusText(): string {
    if (this.over) { return TG('对局结束'); }
    if (this.turn === SK_AI) { return TG('电脑思考中…'); }
    return TG('你的回合');
  }

  // ───────── 生命周期 / 回合 ─────────

  private reset(): void {
    this.diff = this.testing ? 1 : GameDiff.of('surakarta');
    this.hintsMax = this.hintsOf(this.diff);
    this.hintsLeft = this.hintsMax;
    this.board = skInitBoard();
    this.turn = SK_ME;
    this.selected = -1;
    this.hintFrom = -1;
    this.hintTo = -1;
    this.hintCap = false;
    this.over = false;
    this.outcome = 0;
    this.msgKey = '点自己的棋子，再点高亮处。';
    this.clearWhy();
    this.movesPlayed = 0;
    this.posSeen = [];
    this.noCap = 0;
    this.startedAt = Date.now();
    this.seq += 1;
    this.drawBoard();
    if (!this.testing) {
      console.info('SURA_START diff=' + String(this.diff) + ' hints=' + String(this.hintsMax) + ' turn=me');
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

  private aiTurn(s: number): void {
    if (s !== this.seq || this.testing || this.over || this.turn !== SK_AI) { return; }
    const t0: number = Date.now();
    skRepKeys = this.posSeen.slice();
    const p: SkPick = skChooseAi(this.board, SK_AI, this.diff);
    skRepKeys = [];
    if (p.move.kind < 0) { this.finish(1, 'stuck_ai'); return; }
    const nb: number[] = skApplyMove(this.board, p.move);
    this.board = nb;
    this.movesPlayed += 1;
    const cap: boolean = p.move.kind === 1;
    this.noCap = cap ? 0 : this.noCap + 1;
    this.turn = SK_ME;
    this.selected = -1;
    this.msgKey = cap ? '电脑绕环吃掉了你的 1 子。' : '电脑走了一步。';
    this.clearWhy();
    if (!this.testing) {
      console.info('SURA_AI kind=' + (cap ? 'capture' : 'step') + ' from=' + String(p.move.from) + ' to=' + String(p.move.to) + ' depth=' + String(p.depth) + ' nodes=' + String(p.nodes) + ' ms=' + String(Date.now() - t0) + ' value=' + String(p.value) + ' my=' + String(this.myCount()) + ' ai=' + String(this.aiCount()) + ' noCap=' + String(this.noCap));
    }
    if (this.myCount() === 0) { this.finish(-1, 'last'); return; }
    if (skAllMoves(this.board, SK_ME).length === 0) { this.finish(-1, 'stuck_me'); return; }
    if (this.recordDraw()) { return; }
    this.drawBoard();
  }

  /** 记录当前局面（含行棋方）：三次重现判和；连续 80 半回合（40 轮）无吃子 → 子多者胜 / 相同判和 */
  private recordDraw(): boolean {
    const key: string = skPosKey(this.board, this.turn);
    let c: number = 1;
    for (let i = 0; i < this.posSeen.length; i++) { if (this.posSeen[i] === key) { c += 1; } }
    this.posSeen.push(key);
    if (c >= 3) { this.finish(0, 'repeat'); return true; }
    if (this.noCap >= SK_MAXPLY) {
      const r: number = skNoCapOutcome(this.myCount(), this.aiCount());
      if (r > 0) { this.finish(1, 'more'); }
      else if (r < 0) { this.finish(-1, 'more'); }
      else { this.finish(0, 'equal50'); }
      return true;
    }
    return false;
  }

  private finish(outcome: number, reason: string): void {
    if (this.over) { return; }
    this.over = true;
    this.outcome = outcome;
    this.selected = -1;
    this.hintFrom = -1;
    this.hintTo = -1;
    this.hintCap = false;
    this.clearWhy();
    this.seq += 1;
    const hintsUsed: number = this.hintsMax - this.hintsLeft;
    const sc: number = this.scoreFor(outcome, hintsUsed);
    if (outcome === 1) {
      this.msgKey = reason === 'last' ? '你吃光了电脑的棋子，获胜！' : (reason === 'more' ? '无吃子终局：你的子更多，获胜！' : '电脑无子可动，你赢了！');
    } else if (outcome === 0) {
      this.msgKey = reason === 'repeat' ? '三次重复局面：和棋。' : '无吃子终局，双方子数相同：和棋。';
    } else {
      this.msgKey = reason === 'last' ? '电脑吃光了你的棋子，你输了。' : (reason === 'more' ? '无吃子终局：电脑的子更多，你输了。' : '你无子可动，输了。');
    }
    if (!this.testing) {
      console.info('SURA_END outcome=' + (outcome === 1 ? 'win' : (outcome === 0 ? 'draw' : 'lose')) + ' reason=' + reason + ' score=' + String(sc) + ' my=' + String(this.myCount()) + ' ai=' + String(this.aiCount()) + ' hintsUsed=' + String(hintsUsed) + ' moves=' + String(this.movesPlayed) + ' noCap=' + String(this.noCap));
      Haptics.tap();
      LanRace.noteDone();
      const r: GameResult = { gameId: 'surakarta', solved: outcome === 1, score: sc, durationMs: Date.now() - this.startedAt };
      this.onFinish(r);
    }
    this.drawBoard();
  }

  // ───────── 交互 ─────────

  private onPoint(idx: number): void {
    if (this.over || this.testing || this.turn !== SK_ME || idx < 0 || idx >= SK_N) { return; }
    if (this.board[idx] === SK_ME) {
      this.selected = this.selected === idx ? -1 : idx;
      this.hintFrom = -1;
      this.hintTo = -1;
      this.hintCap = false;
      this.say(this.selected >= 0 ? '已选中，点高亮位置走一步或吃子。' : '点自己的棋子，再点高亮处。');
      this.drawBoard();
      return;
    }
    if (this.selected < 0) { this.say('先点自己的棋子。'); this.drawBoard(); return; }
    const ms: SkMove[] = skAllMoves(this.board, SK_ME);
    let found: SkMove = skNone();
    for (let i = 0; i < ms.length; i++) {
      const m: SkMove = ms[i];
      if (m.from === this.selected && m.to === idx) { found = m; break; }
    }
    if (found.kind < 0) { this.say('这一步不能走。'); this.drawBoard(); return; }
    const cap: boolean = found.kind === 1;
    this.board = skApplyMove(this.board, found);
    this.turn = SK_AI;
    this.selected = -1;
    this.hintFrom = -1;
    this.hintTo = -1;
    this.hintCap = false;
    this.clearWhy();
    this.movesPlayed += 1;
    this.noCap = cap ? 0 : this.noCap + 1;
    this.msgKey = cap ? '绕环滑行，吃掉 1 子！' : '走了一步。';
    if (!this.testing) {
      Haptics.tap();
      console.info('SURA_MOVE who=me kind=' + (cap ? 'capture' : 'step') + ' from=' + String(found.from) + ' to=' + String(found.to) + ' my=' + String(this.myCount()) + ' ai=' + String(this.aiCount()) + ' noCap=' + String(this.noCap));
    }
    if (this.aiCount() === 0) { this.finish(1, 'last'); return; }
    if (skAllMoves(this.board, SK_AI).length === 0) { this.finish(1, 'stuck_ai'); return; }
    if (this.recordDraw()) { return; }
    this.seq += 1;
    this.drawBoard();
    if (!this.testing) { this.scheduleAi(); }
  }

  private hint(): void {
    if (this.over || this.testing || this.turn !== SK_ME) { return; }
    if (this.hintsLeft <= 0) { this.msgKey = '提示已用完'; this.clearWhy(); this.drawBoard(); return; }
    const t0: number = Date.now();
    const depth: number = this.hintDepth();
    const p: SkPick = skHint(this.board, SK_ME, depth);
    if (p.move.kind < 0) { return; }
    this.hintsLeft -= 1;
    this.selected = -1;
    this.hintFrom = p.move.from;
    this.hintTo = p.move.to;
    this.hintCap = p.move.kind === 1;
    const nb: number[] = skApplyMove(this.board, p.move);
    const myAfter: number = skCount(nb, SK_ME);
    const aiAfter: number = skCount(nb, SK_AI);
    this.whyA = myAfter;
    this.whyB = aiAfter;
    this.whyC = 0;
    if (p.move.kind === 1) {
      this.msgKey = '提示：绕环滑行，吃掉红圈里的敌子！';
      this.whyKey = '为什么：这一手用角环滑行吃子，把双方子数变成 你 {0} 比 电脑 {1}；吃光对方就获胜。';
    } else {
      this.msgKey = '提示：把这颗棋子走到绿圈处。';
      this.whyKey = '为什么：往后看 {0} 层，这步胜势最稳；走完你还剩 {1} 子、电脑还剩 {2} 子。';
      this.whyA = p.depth;
      this.whyB = myAfter;
      this.whyC = aiAfter;
    }
    if (!this.testing) {
      Haptics.tap();
      console.info('SURA_HINT kind=' + (p.move.kind === 1 ? 'capture' : 'step') + ' from=' + String(p.move.from) + ' to=' + String(p.move.to) + ' depth=' + String(p.depth) + ' nodes=' + String(p.nodes) + ' ms=' + String(Date.now() - t0) + ' value=' + String(p.value) + ' hintsLeft=' + String(this.hintsLeft) + ' my=' + String(myAfter) + ' ai=' + String(aiAfter) + ' score=' + String(this.scoreNow()));
    }
    this.drawBoard();
  }

  // ───────── 自测（aboutToAppear 触发，只读纯函数 + 纯函数 AI；不改玩家存档/对局） ─────────

  private runSelfTest(): void {
    this.testing = true;
    const t0: number = Date.now();
    // t1 环道几何：8 条环道、16 个切点，关键环 A/B 与方向常数
    const l0: SkLoop = SK_LOOPS[0];
    const l1: SkLoop = SK_LOOPS[1];
    const l2: SkLoop = SK_LOOPS[2];
    const l3: SkLoop = SK_LOOPS[3];
    const l4: SkLoop = SK_LOOPS[4];
    const l5: SkLoop = SK_LOOPS[5];
    const l6: SkLoop = SK_LOOPS[6];
    const l7: SkLoop = SK_LOOPS[7];
    let ports: number = 0;
    for (let i = 0; i < SK_N; i++) { if (SK_PORT_LOOP[i] >= 0) { ports += 1; } }
    const t1: boolean = SK_LOOPS.length === 8 && ports === 16 &&
      l0.a === 1 && l0.b === 6 && l0.veA === 2 && l0.veB === 3 && l1.a === 2 && l1.b === 12 &&
      l2.a === 4 && l2.b === 11 && l2.veA === 0 && l2.veB === 3 && l3.a === 3 && l3.b === 17 &&
      l4.a === 31 && l4.b === 24 && l4.veA === 2 && l4.veB === 1 && l5.a === 32 && l5.b === 18 &&
      l6.a === 34 && l6.b === 29 && l6.veA === 0 && l6.veB === 1 && l7.a === 33 && l7.b === 23 &&
      SK_PORT_LOOP[1] === 0 && SK_PORT_SIDE[1] === 0 && SK_PORT_LOOP[6] === 0 && SK_PORT_SIDE[6] === 1 &&
      SK_PORT_LOOP[12] === 1 && SK_PORT_SIDE[12] === 1 && SK_PORT_LOOP[24] === 4 && SK_PORT_SIDE[24] === 1 &&
      SK_PORT_LOOP[23] === 7 && SK_PORT_SIDE[23] === 1 && SK_PORT_LOOP[33] === 7 && SK_PORT_SIDE[33] === 0;
    // t2 初始局面：各 12 子；玩家 16 步全在 row4→row3，0 吃子；电脑同样 16 步
    const init: number[] = skInitBoard();
    const hm: SkMove[] = skAllMoves(init, SK_ME);
    let hmCaps: number = 0;
    let hmRowOk: boolean = true;
    for (let i = 0; i < hm.length; i++) {
      if (hm[i].kind === 1) { hmCaps += 1; }
      if (Math.floor(hm[i].from / 6) !== 4 || Math.floor(hm[i].to / 6) !== 3) { hmRowOk = false; }
    }
    const am: SkMove[] = skAllMoves(init, SK_AI);
    const t2: boolean = skCount(init, SK_ME) === 12 && skCount(init, SK_AI) === 12 && hm.length === 16 && hmCaps === 0 && hmRowOk && am.length === 16;
    // t3 双环 bobsleigh：r2c1 北上→左上内环→第 2 行→右上内环→c4 南下，吃 r2c4；中途经过 (r1,c4) 两次
    const b3: number[] = skEmptyBoard();
    b3[13] = SK_ME;
    b3[16] = SK_AI;
    const c3a: number[] = skCapturesFrom(b3, SK_ME, 13);
    const b3b: number[] = skEmptyBoard();
    b3b[13] = SK_ME;
    b3b[16] = SK_AI;
    b3b[9] = SK_ME;
    const c3b: number[] = skCapturesFrom(b3b, SK_ME, 13);
    b3b[27] = SK_ME;
    const c3c: number[] = skCapturesFrom(b3b, SK_ME, 13);
    const p3: number[] = skApplyMove(b3, skMove(13, 16, 1));
    const t3: boolean = c3a.length === 1 && c3a[0] === 16 && c3b.length === 1 && c3b[0] === 16 && c3c.length === 0 && p3[13] === 0 && p3[16] === SK_ME && skCount(p3, SK_AI) === 0 && skCount(p3, SK_ME) === 1;
    // t4 外环 bobsleigh：r2c2 北上→左上外环→第 3 行→右上外环→c3 南下，吃 r3c3
    const b4: number[] = skEmptyBoard();
    b4[14] = SK_ME;
    b4[21] = SK_AI;
    const c4: number[] = skCapturesFrom(b4, SK_ME, 14);
    const t4: boolean = c4.length === 1 && c4[0] === 21;
    // t5 不可越子：同一枚棋子 r2c1 两枚敌子在 r1c5（切点）与 r2c4 → 两处都可被吃，但路线在首个阻挡处终止
    const b5: number[] = skEmptyBoard();
    b5[13] = SK_ME;
    b5[11] = SK_AI;
    b5[16] = SK_AI;
    const c5: number[] = skCapturesFrom(b5, SK_ME, 13);
    const t5: boolean = c5.length === 2 && c5[0] === 11 && c5[1] === 16;
    // t6 切点出发完整绕环一周回到原点后沿直线吃子：A=(r0,c1) 绕左上内环一周再沿 c1 南下吃 (r2,c1)
    const b6: number[] = skEmptyBoard();
    b6[1] = SK_ME;
    b6[13] = SK_AI;
    const c6: number[] = skCapturesFrom(b6, SK_ME, 1);
    const t6: boolean = c6.length === 1 && c6[0] === 13;
    // t7 普通走法 8 邻域；稀疏盘无吃子；放一枚相邻敌子后不能走到该格（但可绕环吃它 → 走法生成含吃子）
    const b7: number[] = skEmptyBoard();
    b7[28] = SK_ME;
    const s7: number[] = skStepsFrom(b7, SK_ME, 28);
    const c7: number[] = skCapturesFrom(b7, SK_ME, 28);
    b7[27] = SK_AI;
    const s7b: number[] = skStepsFrom(b7, SK_ME, 28);
    const c7b: number[] = skCapturesFrom(b7, SK_ME, 28);
    const t7: boolean = s7.length === 8 && c7.length === 0 && s7b.length === 7 && s7b.indexOf(27) < 0 && c7b.length === 1 && c7b[0] === 27;
    // t8 无子可动：ME 被堵在角上（邻点 (r0,c1)(r1,c0)(r1,c1) 全是 AI 子），ME 无任何合法走法
    const b8: number[] = skEmptyBoard();
    b8[0] = SK_ME;
    b8[1] = SK_AI;
    b8[6] = SK_AI;
    b8[7] = SK_AI;
    const t8: boolean = skAllMoves(b8, SK_ME).length === 0 && skAllMoves(b8, SK_AI).length > 0;
    // t9 AI 三档与提示冒烟：选步均为合法走法、节点数 > 0；困难档（限时 500ms）迭代至少完成 1 层
    const hmSet: SkMove[] = skAllMoves(init, SK_ME);
    const e9: SkPick = skEasyPick(init, SK_AI);
    const n9: SkPick = skIterDeep(init, SK_AI, 2, 800);
    const h9: SkPick = skIterDeep(init, SK_AI, 4, 500);
    const hint9: SkPick = skHint(init, SK_ME, 2);
    const isLegal = (ms: SkMove[], m: SkMove): boolean => {
      for (let i = 0; i < ms.length; i++) { if (ms[i].from === m.from && ms[i].to === m.to && ms[i].kind === m.kind) { return true; } }
      return false;
    };
    const t9: boolean = isLegal(am, e9.move) && isLegal(am, n9.move) && isLegal(am, h9.move) && isLegal(hmSet, hint9.move) && e9.nodes > 0 && n9.nodes > 0 && h9.nodes > 0 && n9.depth === 2 && h9.depth >= 1 && hint9.nodes > 0 && hint9.depth >= 1;
    // t10 计分：胜 100 / 和 40 / 负 20，每提示 -5，下限 20；无吃子终局比较方向
    const t10: boolean = this.scoreFor(1, 0) === 100 && this.scoreFor(0, 0) === 40 && this.scoreFor(-1, 0) === 20 && this.scoreFor(1, 2) === 90 && this.scoreFor(1, 20) === 20 && skNoCapOutcome(5, 3) === 1 && skNoCapOutcome(3, 5) === -1 && skNoCapOutcome(4, 4) === 0;
    const ok: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8 && t9 && t10;
    this.testing = false;
    console.info('SURAKARTATEST ' + (ok ? 'PASS' : 'FAIL') + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4) + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8) + ' t9=' + String(t9) + ' t10=' + String(t10) + ' ms=' + String(Date.now() - t0) + ' nodes=' + String(e9.nodes + n9.nodes + h9.nodes + hint9.nodes) + ' hintDepth=' + String(hint9.depth) + ' hardDepth=' + String(h9.depth));
    this.reset();
  }

  // ───────── 绘制 ─────────

  private cx(c: number): number { return SK_M + c * SK_S; }
  private cy(r: number): number { return SK_M + r * SK_S; }

  private drawRing(ctx: CanvasRenderingContext2D, x: number, y: number, rad: number, color: string, lw: number): void {
    ctx.beginPath();
    ctx.arc(x, y, rad, 0, Math.PI * 2);
    ctx.lineWidth = lw;
    ctx.strokeStyle = color;
    ctx.stroke();
  }

  private drawBoard(): void {
    if (!this.ready) { return; }
    const ctx: CanvasRenderingContext2D = this.ctx;
    ctx.clearRect(0, 0, SK_W, SK_W);
    // 圆角棋盘衬底（皮肤 altBg）
    const rad: number = 18;
    ctx.beginPath();
    ctx.moveTo(rad, 0);
    ctx.lineTo(SK_W - rad, 0);
    ctx.arc(SK_W - rad, rad, rad, -Math.PI / 2, 0);
    ctx.lineTo(SK_W, SK_W - rad);
    ctx.arc(SK_W - rad, SK_W - rad, rad, 0, Math.PI / 2);
    ctx.lineTo(rad, SK_W);
    ctx.arc(rad, SK_W - rad, rad, Math.PI / 2, Math.PI);
    ctx.lineTo(0, rad);
    ctx.arc(rad, rad, rad, Math.PI, Math.PI * 1.5);
    ctx.closePath();
    ctx.fillStyle = this.skPanel();
    ctx.fill();
    // 八条角环道：圆心为四个角点；外环半径 2 格（蓝）、内环半径 1 格（粉）
    for (let li = 0; li < SK_LOOPS.length; li++) {
      const L: SkLoop = SK_LOOPS[li];
      const x: number = this.cx(L.c);
      const y: number = this.cy(L.r);
      if (L.k === 2) { this.drawRing(ctx, x, y, SK_S * 2, this.loopOuter(), 3.2); }
      else { this.drawRing(ctx, x, y, SK_S, this.loopInner(), 2.6); }
    }
    // 棋盘线：6 横 6 竖（可读的皮肤次墨色）
    ctx.strokeStyle = this.skSoft();
    ctx.lineWidth = 1.2;
    for (let r = 0; r < 6; r++) {
      ctx.beginPath();
      ctx.moveTo(this.cx(0), this.cy(r));
      ctx.lineTo(this.cx(5), this.cy(r));
      ctx.stroke();
    }
    for (let c = 0; c < 6; c++) {
      ctx.beginPath();
      ctx.moveTo(this.cx(c), this.cy(0));
      ctx.lineTo(this.cx(c), this.cy(5));
      ctx.stroke();
    }
    // 36 个交叉点
    for (let i = 0; i < SK_N; i++) {
      const x: number = this.cx(i % 6);
      const y: number = this.cy(Math.floor(i / 6));
      ctx.beginPath();
      ctx.arc(x, y, 4.4, 0, Math.PI * 2);
      ctx.fillStyle = this.skSurface();
      ctx.fill();
      ctx.lineWidth = 1.1;
      ctx.strokeStyle = this.skSoft();
      ctx.stroke();
    }
    // 选中棋子的可选落点：普通一步=天蓝圈；绕环吃子=玫红圈
    if (this.selected >= 0 && this.turn === SK_ME && !this.over) {
      const ms: SkMove[] = skAllMoves(this.board, SK_ME);
      for (let i = 0; i < ms.length; i++) {
        const m: SkMove = ms[i];
        if (m.from !== this.selected) { continue; }
        if (m.kind === 1) { this.drawRing(ctx, this.cx(m.to % 6), this.cy(Math.floor(m.to / 6)), 19.5, this.capColor(), 2.8); }
        else { this.drawRing(ctx, this.cx(m.to % 6), this.cy(Math.floor(m.to / 6)), 18.5, this.stepColor(), 2.2); }
      }
    }
    // 提示圈：起点青圈；落点绿色（走一步）或玫红（吃子）
    if (this.hintFrom >= 0) { this.drawRing(ctx, this.cx(this.hintFrom % 6), this.cy(Math.floor(this.hintFrom / 6)), 19.0, this.hintFromColor(), 3.2); }
    if (this.hintTo >= 0) { this.drawRing(ctx, this.cx(this.hintTo % 6), this.cy(Math.floor(this.hintTo / 6)), 19.5, this.hintCap ? this.capColor() : this.selColor(), 3.4); }
    // 棋子：你=琥珀金环碟；电脑=靛蓝环碟
    for (let i = 0; i < SK_N; i++) {
      const v: number = this.board[i];
      if (v === 0) { continue; }
      const x: number = this.cx(i % 6);
      const y: number = this.cy(Math.floor(i / 6));
      if (v === SK_ME) {
        ctx.beginPath();
        ctx.arc(x, y, 14.0, 0, Math.PI * 2);
        ctx.fillStyle = this.youColor();
        ctx.fill();
        ctx.beginPath();
        ctx.arc(x, y, 8.6, 0, Math.PI * 2);
        ctx.fillStyle = this.youInner();
        ctx.fill();
        ctx.beginPath();
        ctx.arc(x, y, 3.4, 0, Math.PI * 2);
        ctx.fillStyle = this.youColor();
        ctx.fill();
      } else {
        ctx.beginPath();
        ctx.arc(x, y, 14.0, 0, Math.PI * 2);
        ctx.fillStyle = this.aiColor();
        ctx.fill();
        ctx.beginPath();
        ctx.arc(x, y, 8.6, 0, Math.PI * 2);
        ctx.fillStyle = this.aiInner();
        ctx.fill();
        ctx.beginPath();
        ctx.arc(x, y, 3.4, 0, Math.PI * 2);
        ctx.fillStyle = this.aiColor();
        ctx.fill();
      }
    }
    // 选中圈（画在棋子上方，避免被棋子遮住）
    if (this.selected >= 0 && this.board[this.selected] === SK_ME) {
      this.drawRing(ctx, this.cx(this.selected % 6), this.cy(Math.floor(this.selected / 6)), 19.0, this.selColor(), 3.2);
    }
  }

  // ───────── 界面 ─────────

  build() {
    Stack() {
      Scroll() {
        Column() {
          Column({ space: 8 }) {
            Row({ space: Space.xs }) {
              Image($r('app.media.gico_surakarta')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
              Text(TG('苏拉卡尔塔棋')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(1)
            }
            .width('100%').justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)

            Text(TG('绕角环滑行，吃光对手十二子！')).fontSize(FontSize.sm).fontColor(this.accentInk()).textAlign(TextAlign.Center).width('100%').maxLines(2)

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
              .width(SK_W)
              .height(SK_W)
              .onReady(() => { this.ready = true; this.drawBoard(); })
              .onTouch((e: TouchEvent) => {
                if (e.type !== TouchType.Down || this.over || this.testing || this.turn !== SK_ME) { return; }
                const x: number = e.touches[0].x;
                const y: number = e.touches[0].y;
                const c: number = Math.round((x - SK_M) / SK_S);
                const r: number = Math.round((y - SK_M) / SK_S);
                if (c < 0 || c > 5 || r < 0 || r > 5) { return; }
                if (Math.abs(x - this.cx(c)) > 17 || Math.abs(y - this.cy(r)) > 17) { return; }
                this.onPoint(r * 6 + c);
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
