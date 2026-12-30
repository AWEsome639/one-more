/**
 * #447 尚布 SHŌBU（4 块 4×4 棋盘的双人抽象棋，原创原生实现）
 *
 * 规则（依据候选调研 out/artscale/candidate_games.md §07 / UltraBoardGames 官方规则，本应用明确边界）：
 *   · 4 块 4×4 棋盘排成 2×2：b=0 左上、1 右上、2 左下、3 右下；每块 16 格（格 idx=r*4+c，r 0 上→3 下，c 0 左→3 右）；
 *     整盘 64 长数组 grid：index=b*16+r*4+c；0 空、1 黑（你）、2 白（电脑）。初始每块 r=0 行 4 白、r=3 行 4 黑。
 *   · 黑的本阵=下方两块 (2,3)，白的本阵=上方两块 (0,1)。黑先。
 *   · 每回合必须两步：① 被动步——在己方任一本阵选己子沿 8 方向直线走 1 或 2 格：路径与落点都须在盘内且为空（不越子、不落子、不推）；
 *     ② 主动步——在对方任一本阵用己子走与被动步同方向、同距离：中间格须空；落点空→走；落点敌子→推一格（被推格出界=吃掉；
 *     被推格在盘内且空=推；被推格被占/落点己子→非法）；主动步不能越子。找不到合法主动步的被动步无效（自动取消并提示）。
 *   · 胜：完成主动步后，对方任意一块棋盘上对方棋子数为 0 → 立即胜。轮到一方无任何合法完整回合 → 该方判负。
 *   · 和：同一局面（64 格 + 行棋方）第三次出现；连续 40 回合（双方各 40 步 = 80 步）无吃子；总步数 200 保险。
 *   · 难度（GameDiff.of('shobu')；只读公开棋盘，不作弊）：简单=立即胜优先否则随机合法回合；普通=固定 2 层根搜索；
 *     困难=迭代加深至 3 层（900ms）；提示 = 3 层 500ms 确定性。胜 100 / 和 40 / 负 20，每提示 −5 最低 20。
 *   · 日志：SHO_START / SHO_SELECT / SHO_NULL / SHO_PASSIVE / SHO_MOVE / SHO_AI / SHO_AI_MS / SHO_HINT / SHO_END / SHTEST。
 *   · 自测：SHTEST t1..t8（t8 异步）。参考原型 out/verify/rc792/sh_ref.cjs。
 */
import { FontSize, Space, Palette, Theme } from '../core/Design';
import { Skin } from '../core/Skin';
import { Haptics } from '../core/Haptics';
import { TG, TG2 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';

const SH_EMPTY: number = 0;
const SH_BLACK: number = 1;
const SH_WHITE: number = 2;
const SH_DRAW: number = 3;
const SH_NOCAP_DRAW: number = 80;
const SH_MAX_PLY: number = 200;
const SH_MATE: number = 90000;
const SH_FILES: string = 'abcd';
const SH_DIRS_R: number[] = [-1, -1, 0, 1, 1, 1, 0, -1];
const SH_DIRS_C: number[] = [0, 1, 1, 1, 0, -1, -1, -1];
const SH_BLACK_HOME: number[] = [2, 3];
const SH_WHITE_HOME: number[] = [0, 1];

interface ShTurn { pb: number; pf: number; pt: number; ab: number; af: number; at: number; kind: number; }
interface ShSc { nodes: number; t0: number; limit: number; abort: boolean; }
interface ShPick { turn: ShTurn; value: number; depth: number; nodes: number; found: boolean; }
interface ShSim { winner: number; plies: number; captures: number; ok: boolean; }
interface ShAudit { illegal: number; moves: number; }

class LtRng {
  private s: number = 1;
  constructor(seed: number) {
    let v: number = Math.floor(Math.abs(seed)) % 4294967296;
    if (v === 0) { v = 1; }
    this.s = v;
  }
  next(): number {
    let x: number = this.s | 0;
    x = x ^ (x << 13);
    x = x ^ (x >>> 17);
    x = x ^ (x << 5);
    const u: number = x >>> 0;
    this.s = u === 0 ? 1 : u;
    return (this.s % 100000) / 100000;
  }
  int(n: number): number {
    const v: number = Math.floor(this.next() * n);
    return v >= n ? n - 1 : v;
  }
}

function shHintsOf(diff: number): number { return diff <= 0 ? 3 : (diff === 1 ? 2 : 1); }
function shScoreOf(outcome: number, hintsUsed: number): number {
  let base: number = 20;
  if (outcome === 1) { base = 100; } else if (outcome === 3) { base = 40; }
  const s: number = base - 5 * hintsUsed;
  return s < 20 ? 20 : s;
}
function shNoTurn(): ShTurn { return { pb: -1, pf: -1, pt: -1, ab: -1, af: -1, at: -1, kind: -1 }; }
function shCoord(cell: number): string { return SH_FILES.charAt(cell & 3) + String((cell >> 2) + 1); }

function shInit(): number[] {
  const g: number[] = [];
  for (let i = 0; i < 64; i++) { g.push(0); }
  for (let b = 0; b < 4; b++) {
    for (let c = 0; c < 4; c++) {
      g[b * 16 + c] = SH_WHITE;
      g[b * 16 + 12 + c] = SH_BLACK;
    }
  }
  return g;
}

function shCount(g: number[], b: number, val: number): number {
  let n: number = 0;
  const base: number = b * 16;
  for (let i = 0; i < 16; i++) { if (g[base + i] === val) { n++; } }
  return n;
}

/** who 刚走完主动步：对方任一棋盘被清空则 who 已胜 */
function shBoardCleared(g: number[], who: number): boolean {
  const opp: number = 3 - who;
  for (let b = 0; b < 4; b++) { if (shCount(g, b, opp) === 0) { return true; } }
  return false;
}

/** 终局判定（从 who 视角）：0 未终局；1 who 已负（某盘 who 0 子）；2 who 已胜（某盘对手 0 子） */
function shTerminal(g: number[], who: number): number {
  const opp: number = 3 - who;
  let lost: boolean = false;
  let won: boolean = false;
  for (let b = 0; b < 4; b++) {
    if (shCount(g, b, who) === 0) { lost = true; }
    if (shCount(g, b, opp) === 0) { won = true; }
  }
  if (lost) { return 1; }
  if (won) { return 2; }
  return 0;
}

/** 被动步可达格（本盘内 0..15）：8 方向 × 距离 1..2，路径与落点全空 */
function shPassiveTargets(g: number[], b: number, from: number, who: number): number[] {
  const out: number[] = [];
  const r: number = from >> 2;
  const c: number = from & 3;
  const base: number = b * 16;
  for (let d = 0; d < 8; d++) {
    const dr: number = SH_DIRS_R[d];
    const dc: number = SH_DIRS_C[d];
    for (let dist = 1; dist <= 2; dist++) {
      let ok: boolean = true;
      for (let k = 1; k <= dist; k++) {
        const nr: number = r + dr * k;
        const nc: number = c + dc * k;
        if (nr < 0 || nr >= 4 || nc < 0 || nc >= 4 || g[base + nr * 4 + nc] !== 0) { ok = false; break; }
      }
      if (ok) { out.push((r + dr * dist) * 4 + (c + dc * dist)); }
    }
  }
  return out;
}

/** 主动步判定：-1 非法；0 走空格；1 推子；2 推出盘外吃掉 */
function shAggKind(g: number[], ab: number, af: number, stepR: number, stepC: number, dist: number, who: number): number {
  const fr: number = af >> 2;
  const fc: number = af & 3;
  const base: number = ab * 16;
  for (let k = 1; k < dist; k++) {
    const nr: number = fr + stepR * k;
    const nc: number = fc + stepC * k;
    if (nr < 0 || nr >= 4 || nc < 0 || nc >= 4) { return -1; }
    if (g[base + nr * 4 + nc] !== 0) { return -1; }
  }
  const tr: number = fr + stepR * dist;
  const tc: number = fc + stepC * dist;
  if (tr < 0 || tr >= 4 || tc < 0 || tc >= 4) { return -1; }
  const dest: number = g[base + tr * 4 + tc];
  if (dest === 0) { return 0; }
  if (dest === who) { return -1; }
  const pr: number = tr + stepR;
  const pc: number = tc + stepC;
  if (pr < 0 || pr >= 4 || pc < 0 || pc >= 4) { return 2; }
  if (g[base + pr * 4 + pc] !== 0) { return -1; }
  return 1;
}

/** 枚举 who 的全部合法完整回合（被动步 × 同向同距的合法主动步） */
function shTurns(g: number[], who: number): ShTurn[] {
  const out: ShTurn[] = [];
  const home: number[] = who === SH_BLACK ? SH_BLACK_HOME : SH_WHITE_HOME;
  const oppHome: number[] = who === SH_BLACK ? SH_WHITE_HOME : SH_BLACK_HOME;
  for (let hi = 0; hi < 2; hi++) {
    const pb: number = home[hi];
    const pbase: number = pb * 16;
    for (let pf = 0; pf < 16; pf++) {
      if (g[pbase + pf] !== who) { continue; }
      const fr: number = pf >> 2;
      const fc: number = pf & 3;
      for (let d = 0; d < 8; d++) {
        const dr: number = SH_DIRS_R[d];
        const dc: number = SH_DIRS_C[d];
        for (let dist = 1; dist <= 2; dist++) {
          let pok: boolean = true;
          for (let k = 1; k <= dist; k++) {
            const nr: number = fr + dr * k;
            const nc: number = fc + dc * k;
            if (nr < 0 || nr >= 4 || nc < 0 || nc >= 4 || g[pbase + nr * 4 + nc] !== 0) { pok = false; break; }
          }
          if (!pok) { continue; }
          const pt: number = (fr + dr * dist) * 4 + (fc + dc * dist);
          for (let ai = 0; ai < 2; ai++) {
            const ab: number = oppHome[ai];
            const abase: number = ab * 16;
            for (let af = 0; af < 16; af++) {
              if (g[abase + af] !== who) { continue; }
              const kind: number = shAggKind(g, ab, af, dr, dc, dist, who);
              if (kind < 0) { continue; }
              const at: number = ((af >> 2) + dr * dist) * 4 + ((af & 3) + dc * dist);
              out.push({ pb: pb, pf: pf, pt: pt, ab: ab, af: af, at: at, kind: kind });
            }
          }
        }
      }
    }
  }
  return out;
}

function shApply(g: number[], who: number, t: ShTurn): number[] {
  const ng: number[] = g.slice();
  ng[t.pb * 16 + t.pf] = 0;
  ng[t.pb * 16 + t.pt] = who;
  ng[t.ab * 16 + t.af] = 0;
  const abase: number = t.ab * 16;
  const dest: number = ng[abase + t.at];
  if (dest === 0) {
    ng[abase + t.at] = who;
  } else {
    ng[abase + t.at] = who;
    if (t.kind === 1) {
      const ar: number = t.at >> 2;
      const ac: number = t.at & 3;
      const afr: number = t.af >> 2;
      const afc: number = t.af & 3;
      const sr: number = ar === afr ? 0 : (ar > afr ? 1 : -1);
      const sc: number = ac === afc ? 0 : (ac > afc ? 1 : -1);
      ng[abase + (ar + sr) * 4 + (ac + sc)] = 3 - who;
    }
  }
  return ng;
}

function shEval(g: number[], me: number): number {
  const opp: number = 3 - me;
  let total: number = 0;
  for (let b = 0; b < 4; b++) {
    const mc: number = shCount(g, b, me);
    const oc: number = shCount(g, b, opp);
    if (oc === 0) { return 50000; }
    if (mc === 0) { return -50000; }
    total += (mc - oc) * 10;
    if (oc === 1) { total += 6 * mc; }
    if (mc === 1) { total -= 6 * oc; }
  }
  return total;
}

function shMoveScore(t: ShTurn): number { return t.kind === 2 ? 2 : (t.kind === 1 ? 1 : 0); }

/** 立即获胜回合：吃子（kind=2）且对方该盘仅剩 1 子（执行后该盘清空） */
function shWinTurns(g: number[], who: number, moves: ShTurn[]): ShTurn[] {
  const out: ShTurn[] = [];
  const opp: number = 3 - who;
  for (let i = 0; i < moves.length; i++) {
    const m: ShTurn = moves[i];
    if (m.kind === 2 && shCount(g, m.ab, opp) === 1) { out.push(m); }
  }
  return out;
}

function shNegamax(g: number[], who: number, depth: number, alphaIn: number, betaIn: number, sc: ShSc): number {
  sc.nodes += 1;
  if ((sc.nodes & 63) === 0 && Date.now() - sc.t0 > sc.limit) { sc.abort = true; return 0; }
  const term: number = shTerminal(g, who);
  if (term === 1) { return -SH_MATE; }
  if (term === 2) { return SH_MATE; }
  if (depth <= 0) { return shEval(g, who); }
  const moves: ShTurn[] = shTurns(g, who);
  if (moves.length === 0) { return -SH_MATE; }
  const ordered: ShTurn[] = [];
  for (let k = 2; k >= 0; k--) {
    for (let i = 0; i < moves.length; i++) { if (shMoveScore(moves[i]) === k) { ordered.push(moves[i]); } }
  }
  let alpha: number = alphaIn;
  const beta: number = betaIn;
  let best: number = -SH_MATE - 1;
  for (let i = 0; i < ordered.length; i++) {
    const ng: number[] = shApply(g, who, ordered[i]);
    const v: number = -shNegamax(ng, 3 - who, depth - 1, -beta, -alpha, sc);
    if (sc.abort) { return 0; }
    if (v > best) { best = v; }
    if (best > alpha) { alpha = best; }
    if (alpha >= beta) { break; }
  }
  return best;
}

function shRoot(g: number[], who: number, maxd: number, limitMs: number, rng: LtRng): ShPick {
  const moves: ShTurn[] = shTurns(g, who);
  if (moves.length === 0) { return { turn: shNoTurn(), value: 0, depth: 0, nodes: 0, found: false }; }
  const wins: ShTurn[] = shWinTurns(g, who, moves);
  if (wins.length > 0) {
    return { turn: wins[rng.int(wins.length)], value: SH_MATE, depth: 1, nodes: moves.length, found: true };
  }
  const ordered: ShTurn[] = [];
  for (let k = 2; k >= 0; k--) {
    for (let i = 0; i < moves.length; i++) { if (shMoveScore(moves[i]) === k) { ordered.push(moves[i]); } }
  }
  for (let i = ordered.length - 1; i > 0; i--) {
    const j: number = rng.int(i + 1);
    const tmp: ShTurn = ordered[i];
    ordered[i] = ordered[j];
    ordered[j] = tmp;
  }
  const sc: ShSc = { nodes: 0, t0: Date.now(), limit: limitMs, abort: false };
  let bestTurn: ShTurn = ordered[0];
  let bestVal: number = 0;
  let doneDepth: number = 0;
  for (let d = 1; d <= maxd; d++) {
    let alpha: number = -SH_MATE - 2;
    let curBest: ShTurn = bestTurn;
    let curVal: number = -SH_MATE - 3;
    let aborted: boolean = false;
    for (let i = 0; i < ordered.length; i++) {
      const ng: number[] = shApply(g, who, ordered[i]);
      const v: number = -shNegamax(ng, 3 - who, d - 1, -SH_MATE - 2, -alpha, sc);
      if (sc.abort) { aborted = true; break; }
      if (v > curVal) { curVal = v; curBest = ordered[i]; if (v > alpha) { alpha = v; } }
    }
    if (aborted) { break; }
    bestTurn = curBest;
    bestVal = curVal;
    doneDepth = d;
  }
  return { turn: bestTurn, value: bestVal, depth: doneDepth, nodes: sc.nodes, found: true };
}

function shChoose(g: number[], who: number, level: number, rng: LtRng): ShTurn {
  const moves: ShTurn[] = shTurns(g, who);
  if (moves.length === 0) { return shNoTurn(); }
  if (level <= 0) {
    const wins: ShTurn[] = shWinTurns(g, who, moves);
    if (wins.length > 0) { return wins[rng.int(wins.length)]; }
    return moves[rng.int(moves.length)];
  }
  const pk: ShPick = shRoot(g, who, level >= 2 ? 3 : 2, level >= 2 ? 900 : 600, rng);
  if (!pk.found) { return shNoTurn(); }
  return pk.turn;
}

function shSimMatch(seed: number, lvB: number, lvW: number, maxPlies: number): ShSim {
  const rng: LtRng = new LtRng(seed);
  let g: number[] = shInit();
  let turn: number = 0;
  let plies: number = 0;
  let noCap: number = 0;
  let captures: number = 0;
  while (plies < maxPlies) {
    const who: number = turn === 0 ? SH_BLACK : SH_WHITE;
    const lv: number = turn === 0 ? lvB : lvW;
    const t: ShTurn = shChoose(g, who, lv, rng);
    if (t.pb < 0) { return { winner: turn === 0 ? 1 : 0, plies: plies, captures: captures, ok: true }; }
    g = shApply(g, who, t);
    plies += 1;
    if (t.kind === 2) { captures += 1; noCap = 0; } else { noCap += 1; }
    if (shBoardCleared(g, who)) { return { winner: turn, plies: plies, captures: captures, ok: true }; }
    if (noCap >= SH_NOCAP_DRAW) { return { winner: 3, plies: plies, captures: captures, ok: true }; }
    turn = 1 - turn;
  }
  return { winner: 3, plies: plies, captures: captures, ok: plies >= maxPlies };
}

function shAuditSim(seed: number, lvB: number, lvW: number, maxPlies: number): ShAudit {
  const rng: LtRng = new LtRng(seed);
  let g: number[] = shInit();
  let turn: number = 0;
  let illegal: number = 0;
  let moves: number = 0;
  while (moves < maxPlies) {
    const who: number = turn === 0 ? SH_BLACK : SH_WHITE;
    const lv: number = turn === 0 ? lvB : lvW;
    const legal: ShTurn[] = shTurns(g, who);
    const t: ShTurn = shChoose(g, who, lv, rng);
    let found: boolean = false;
    for (let i = 0; i < legal.length; i++) {
      const m: ShTurn = legal[i];
      if (m.pb === t.pb && m.pf === t.pf && m.pt === t.pt && m.ab === t.ab && m.af === t.af && m.at === t.at) { found = true; break; }
    }
    if (!found) { illegal += 1; return { illegal: illegal, moves: moves }; }
    g = shApply(g, who, t);
    moves += 1;
    if (shBoardCleared(g, who)) { break; }
    turn = 1 - turn;
  }
  return { illegal: illegal, moves: moves };
}

function shSameTurn(a: ShTurn, b: ShTurn): boolean {
  return a.pb === b.pb && a.pf === b.pf && a.pt === b.pt && a.ab === b.ab && a.af === b.af && a.at === b.at;
}

@Component
export struct GShobu {
  @StorageProp('lang') langCode: string = 'zh';
  @StorageProp('skin') private skinRev: string = 'classic';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private grid: number[] = [];
  @State private turn: number = 0;
  @State private phase: number = 0;
  @State private selFrom: number = -1;
  @State private selPt: number = -1;
  @State private targets: number[] = [];
  @State private aggroTargets: number[] = [];
  @State private over: boolean = false;
  @State private outcome: number = 0;
  @State private movesMade: number = 0;
  @State private msg: string = '';
  @State private hintsMax: number = 2;
  @State private hintsLeft: number = 2;
  @State private hintPf: number = -1;
  @State private hintPt: number = -1;
  @State private tickN: number = 0;
  @State private showHelp: boolean = false;

  private selPb: number = -1;
  private selPf: number = -1;
  private pendingAggs: ShTurn[] = [];
  private diff: number = 1;
  private seed: number = 1;
  private rng: LtRng = new LtRng(1);
  private startedAt: number = 0;
  private testing: boolean = false;
  private testStart: number = 0;
  private aiTimer: number = 0;
  private noCap: number = 0;
  private posSeen: string[] = [];

  aboutToAppear(): void {
    LanRace.noteStart();
    this.reset();
    setTimeout(() => { this.runSelfTest(); }, 80);
  }

  aboutToDisappear(): void { this.aiTimer += 1; }

  onRestart(): void { this.aiTimer += 1; this.reset(); }

  private skSurface(): string { return Skin.surfaceBg(this.theme.surface); }
  private cardsDark(): boolean { return Skin.isDarkBg(this.skSurface()); }
  private skInk(): string { return Skin.inkColor(this.theme.ink); }
  private skSoft(): string { return Skin.inkSoftColor(this.theme.inkSoft); }
  private accentInk(): string { return this.cardsDark() ? '#FDBA74' : '#C2410C'; }

  private range(n: number): number[] {
    const out: number[] = [];
    for (let i = 0; i < n; i++) { out.push(i); }
    return out;
  }

  private totalOf(val: number): number {
    let n: number = 0;
    for (let i = 0; i < 64; i++) { if (this.grid[i] === val) { n++; } }
    return n;
  }

  private posKey(g: number[], turn: number): string {
    let s: string = String(turn) + ':';
    for (let i = 0; i < 64; i++) { s += String(g[i]); }
    return s;
  }

  private reset(): void {
    this.aiTimer += 1;
    this.diff = GameDiff.of('shobu');
    this.hintsMax = shHintsOf(this.diff);
    this.hintsLeft = this.hintsMax;
    const seed: number = Math.floor(Math.random() * 4294967295) + 1;
    this.seed = seed;
    this.rng = new LtRng(seed);
    this.grid = shInit();
    this.turn = 0;
    this.phase = 0;
    this.selFrom = -1; this.selPt = -1; this.selPb = -1; this.selPf = -1;
    this.targets = []; this.aggroTargets = []; this.pendingAggs = [];
    this.over = false; this.outcome = 0; this.movesMade = 0; this.noCap = 0;
    this.hintPf = -1; this.hintPt = -1;
    this.posSeen = [this.posKey(this.grid, 0)];
    this.startedAt = Date.now();
    this.msg = TG('选一枚己子：先在下方己方本阵走被动步。');
    this.tickN++;
    console.info('SHO_START diff=' + String(this.diff) + ' hints=' + String(this.hintsMax) + ' seed=' + String(seed));
  }

  private statusLine(): string {
    if (this.over) {
      if (this.outcome === 1) { return TG('你赢了！'); }
      if (this.outcome === 3) { return TG('和棋'); }
      return TG('电脑赢了');
    }
    if (this.turn === 0) { return TG('轮到你走棋'); }
    return TG('电脑正在思考…');
  }

  private onCell(gidx: number): void {
    if (this.over || this.turn !== 0) { return; }
    if (this.phase === 0) {
      if (this.targets.indexOf(gidx) >= 0) {
        this.choosePassive(this.selPb, this.selPf, gidx & 15);
        return;
      }
      const b: number = gidx >> 4;
      if ((b === 2 || b === 3) && this.grid[gidx] === SH_BLACK) {
        const tg: number[] = shPassiveTargets(this.grid, b, gidx & 15, SH_BLACK);
        const abs: number[] = [];
        for (let i = 0; i < tg.length; i++) { abs.push(b * 16 + tg[i]); }
        this.selFrom = gidx; this.selPb = b; this.selPf = gidx & 15;
        this.selPt = -1; this.targets = abs; this.aggroTargets = []; this.pendingAggs = [];
        this.hintPf = -1; this.hintPt = -1;
        Haptics.tap();
        if (abs.length === 0) {
          this.msg = TG('这枚棋子走不动，换一枚试试。');
        } else {
          this.msg = TG2('已选中 {0}：点高亮格落子。', shCoord(gidx & 15));
        }
        this.tickN++;
        console.info('SHO_SELECT pb=' + String(b) + ' from=' + shCoord(gidx & 15) + ' targets=' + String(abs.length));
      }
      return;
    }
    if (this.aggroTargets.indexOf(gidx) >= 0) {
      let chosen: ShTurn = shNoTurn();
      for (let i = 0; i < this.pendingAggs.length; i++) {
        const t: ShTurn = this.pendingAggs[i];
        if (t.ab * 16 + t.at === gidx) { chosen = t; break; }
      }
      if (chosen.pb >= 0) { this.execTurn(chosen, SH_BLACK); }
    }
  }

  private choosePassive(pb: number, pf: number, pt: number): void {
    const aggs: ShTurn[] = [];
    const all: ShTurn[] = shTurns(this.grid, SH_BLACK);
    for (let i = 0; i < all.length; i++) {
      const t: ShTurn = all[i];
      if (t.pb === pb && t.pf === pf && t.pt === pt) { aggs.push(t); }
    }
    if (aggs.length === 0) {
      this.msg = TG('这个被动步找不到合法主动步，换一个被动步。');
      this.phase = 0; this.selFrom = -1; this.selPt = -1; this.selPb = -1; this.selPf = -1;
      this.targets = []; this.aggroTargets = []; this.pendingAggs = [];
      this.tickN++;
      Haptics.tick();
      console.info('SHO_NULL from=' + shCoord(pf) + ' to=' + shCoord(pt));
      return;
    }
    const ats: number[] = [];
    for (let i = 0; i < aggs.length; i++) { ats.push(aggs[i].ab * 16 + aggs[i].at); }
    this.phase = 1;
    this.selPt = pt;
    this.targets = [];
    this.aggroTargets = ats;
    this.pendingAggs = aggs;
    this.hintPf = -1; this.hintPt = -1;
    this.msg = TG('已选被动步：请在上方对方本阵走同方向、同距离的主动步。');
    this.tickN++;
    Haptics.tap();
    console.info('SHO_PASSIVE pb=' + String(pb) + ' from=' + shCoord(pf) + ' to=' + shCoord(pt) + ' aggs=' + String(aggs.length));
  }

  private scheduleAi(): void {
    if (this.over || this.turn !== 1) { return; }
    this.aiTimer += 1;
    const tk: number = this.aiTimer;
    setTimeout(() => {
      if (tk === this.aiTimer && !this.over && this.turn === 1) { this.aiAct(); }
    }, 420);
  }

  private aiAct(): void {
    if (this.over || this.turn !== 1) { return; }
    const t0: number = Date.now();
    const t: ShTurn = shChoose(this.grid, SH_WHITE, this.diff, this.rng);
    console.info('SHO_AI_MS ms=' + String(Date.now() - t0) + ' diff=' + String(this.diff));
    if (t.pb < 0) { this.finish(1); return; }
    this.execTurn(t, SH_WHITE);
  }

  private execTurn(t: ShTurn, who: number): void {
    const ng: number[] = shApply(this.grid, who, t);
    this.grid = ng;
    this.movesMade += 1;
    this.phase = 0; this.selFrom = -1; this.selPt = -1; this.selPb = -1; this.selPf = -1;
    this.targets = []; this.aggroTargets = []; this.pendingAggs = [];
    this.hintPf = -1; this.hintPt = -1;
    if (t.kind === 2) { this.noCap = 0; } else { this.noCap += 1; }
    if (who === SH_BLACK) {
      this.msg = TG2('你走 {0}→{1}', shCoord(t.pt), shCoord(t.at)) + (t.kind === 2 ? ' · ' + TG('吃子') : '');
      console.info('SHO_MOVE who=0 pass=' + shCoord(t.pf) + '>' + shCoord(t.pt) + ' agg=' + String(t.ab) + ':' + shCoord(t.af) + '>' + shCoord(t.at) + ' kind=' + String(t.kind) + ' cap=' + (t.kind === 2 ? '1' : '0'));
    } else {
      this.msg = TG2('电脑走主动步 {0}→{1}', shCoord(t.af), shCoord(t.at)) + (t.kind === 2 ? ' · ' + TG('吃子') : '');
      console.info('SHO_AI pass=' + shCoord(t.pf) + '>' + shCoord(t.pt) + ' agg=' + String(t.ab) + ':' + shCoord(t.af) + '>' + shCoord(t.at) + ' kind=' + String(t.kind));
    }
    this.tickN++;
    if (shBoardCleared(ng, who)) {
      this.finish(who === SH_BLACK ? 1 : 2);
      return;
    }
    const nextTurn: number = who === SH_BLACK ? 1 : 0;
    const key: string = this.posKey(ng, nextTurn);
    this.posSeen.push(key);
    let cnt: number = 0;
    for (let i = 0; i < this.posSeen.length; i++) { if (this.posSeen[i] === key) { cnt++; } }
    if (cnt >= 3) { this.finish(SH_DRAW); return; }
    if (this.noCap >= SH_NOCAP_DRAW || this.movesMade * 2 >= SH_MAX_PLY) { this.finish(SH_DRAW); return; }
    this.turn = nextTurn;
    this.tickN++;
    if (nextTurn === 1) {
      this.msg = TG('电脑正在思考…');
      this.scheduleAi();
    } else {
      const my: ShTurn[] = shTurns(this.grid, SH_BLACK);
      if (my.length === 0) { this.finish(2); return; }
    }
  }

  private finish(outcome: number): void {
    if (this.over) { return; }
    this.aiTimer += 1;
    this.over = true;
    this.outcome = outcome;
    this.turn = -1;
    this.phase = 0;
    this.selFrom = -1; this.selPt = -1; this.targets = []; this.aggroTargets = []; this.pendingAggs = [];
    const hintsUsed: number = this.hintsMax - this.hintsLeft;
    const score: number = shScoreOf(outcome, hintsUsed);
    if (outcome === 1) { this.msg = TG('你赢了本局！清空对方一块棋盘！🎉'); }
    else if (outcome === 3) { this.msg = TG('和棋，再来一局试试？'); }
    else { this.msg = TG('电脑赢了本局'); }
    this.tickN++;
    console.info('SHO_END outcome=' + String(outcome) + ' score=' + String(score) + ' hintsUsed=' + String(hintsUsed) + ' moves=' + String(this.movesMade) + ' diff=' + String(this.diff));
    if (this.testing) { return; }
    LanRace.noteDone();
    const res: GameResult = { gameId: 'shobu', solved: outcome === 1, score: score, durationMs: Date.now() - this.startedAt };
    this.onFinish(res);
  }

  private hintTapEnabled(): boolean {
    return !this.over && this.turn === 0 && this.phase === 0 && this.hintsLeft > 0;
  }

  private hint(): void {
    if (this.over || this.turn !== 0 || this.phase !== 0) { return; }
    if (this.hintsLeft <= 0) {
      this.msg = TG('提示次数用完了，靠你自己啦！');
      this.tickN++;
      console.info('SHO_HINT none hintsLeft=0');
      return;
    }
    const pk: ShPick = shRoot(this.grid, SH_BLACK, 3, 500, new LtRng(7));
    if (!pk.found) { return; }
    Haptics.tap();
    this.hintsLeft -= 1;
    const t: ShTurn = pk.turn;
    this.hintPf = t.pb * 16 + t.pf;
    this.hintPt = t.pb * 16 + t.pt;
    this.phase = 0; this.selFrom = -1; this.selPt = -1; this.targets = []; this.aggroTargets = []; this.pendingAggs = [];
    this.msg = TG2('提示：先在本阵把 {0} 走到 {1}，再用同方向同距离的主动步。', shCoord(t.pf), shCoord(t.pt)) + ' ' + TG('这样走最容易清空对方一块棋盘。');
    this.tickN++;
    console.info('SHO_HINT pass=' + shCoord(t.pf) + '>' + shCoord(t.pt) + ' agg=' + String(t.ab) + ':' + shCoord(t.af) + '>' + shCoord(t.at) + ' value=' + String(pk.value) + ' depth=' + String(pk.depth) + ' nodes=' + String(pk.nodes) + ' hintsLeft=' + String(this.hintsLeft));
  }

  // ───────── 棋盘辅助 ─────────

  private cellGlyph(gidx: number): string {
    const v: number = this.grid[gidx];
    if (v === SH_BLACK) { return '●'; }
    if (v === SH_WHITE) { return '○'; }
    return '';
  }

  private cellBaseBg(gidx: number): string {
    const b: number = gidx >> 4;
    return (b === 0 || b === 3) ? '#EFE2C8' : '#D3BD98';
  }

  private cellBg(gidx: number): string {
    if (this.aggroTargets.indexOf(gidx) >= 0) { return '#FDBA74'; }
    if (this.targets.indexOf(gidx) >= 0) { return '#86EFAC'; }
    if (gidx === this.hintPf || gidx === this.hintPt) { return '#93C5FD'; }
    return this.cellBaseBg(gidx);
  }

  private isSelPassiveCell(gidx: number): boolean {
    if (gidx === this.selFrom) { return true; }
    if (this.phase === 1 && (gidx >> 4) === this.selPb && (gidx & 15) === this.selPt) { return true; }
    return false;
}

  private cellBorderW(gidx: number): number {
    if (this.isSelPassiveCell(gidx)) { return 3; }
    if (gidx === this.hintPf || gidx === this.hintPt) { return 3; }
    return 1;
}

  private cellBorderC(gidx: number): string {
    if (this.isSelPassiveCell(gidx)) { return '#EA580C'; }
    if (gidx === this.hintPf || gidx === this.hintPt) { return '#2563EB'; }
    return '#00000022';
}

  // ───────── 自测 ─────────

  private shSet(g: number[], b: number, cell: number, val: number): void { g[b * 16 + cell] = val; }
  private shClear(): number[] { const g: number[] = []; for (let i = 0; i < 64; i++) { g.push(0); } return g; }

  private runSelfTest(): void {
    this.testing = true;
    this.testStart = Date.now();
    // t1 初始
    const g0: number[] = shInit();
    let t1: boolean = true;
    for (let b = 0; b < 4; b++) {
      if (shCount(g0, b, SH_WHITE) !== 4 || shCount(g0, b, SH_BLACK) !== 4) { t1 = false; }
      for (let c = 0; c < 4; c++) {
        if (g0[b * 16 + c] !== SH_WHITE) { t1 = false; }
        if (g0[b * 16 + 12 + c] !== SH_BLACK) { t1 = false; }
      }
    }
    const initTurnsB: ShTurn[] = shTurns(g0, SH_BLACK);
    const initTurnsW: ShTurn[] = shTurns(g0, SH_WHITE);
    if (initTurnsB.length === 0 || initTurnsW.length === 0) { t1 = false; }
    // t2 被动步可达格
    const ga: number[] = this.shClear();
    this.shSet(ga, 2, 2 * 4 + 1, SH_BLACK);     // 本阵 2 号盘 (2,1)
    this.shSet(ga, 2, 1 * 4 + 2, SH_WHITE);     // (1,2) 敌子挡路
    const tgA: number[] = shPassiveTargets(ga, 2, 9, SH_BLACK);
    const tgAexp: number[] = [1, 4, 5, 8, 10, 11, 12, 13, 14];  // (0,1)(1,0)(1,1)(2,0)(2,2)(2,3)(3,0)(3,1)(3,2)
    let t2: boolean = tgA.length === tgAexp.length;
    for (let i = 0; i < tgAexp.length; i++) { if (tgA.indexOf(tgAexp[i]) < 0) { t2 = false; } }
    const gb2: number[] = this.shClear();
    this.shSet(gb2, 2, 9, SH_BLACK);
    this.shSet(gb2, 2, 11, SH_BLACK); // (2,3) 己子挡 dist2
    const tgB: number[] = shPassiveTargets(gb2, 2, 9, SH_BLACK);
    if (tgB.indexOf(10) < 0 || tgB.indexOf(11) >= 0) { t2 = false; }
    // t3 主动步 quiet / push / capture / 非法
    const g3: number[] = this.shClear();
    this.shSet(g3, 0, 10, SH_BLACK);            // 盘 0 (2,2)
    const kQuiet: number = shAggKind(g3, 0, 10, 0, 1, 1, SH_BLACK); // (2,2)->(2,3) 空
    this.shSet(g3, 0, 11, SH_WHITE);            // (2,3) 白子，再右出界
    const kCap: number = shAggKind(g3, 0, 10, 0, 1, 1, SH_BLACK);  // 推出界 -> 2
    const g3b: number[] = this.shClear();
    this.shSet(g3b, 0, 0, SH_BLACK);            // (0,0)
    this.shSet(g3b, 0, 2, SH_WHITE);            // (0,2) 白
    const kPush: number = shAggKind(g3b, 0, 0, 0, 1, 2, SH_BLACK); // 右 2：落点白 (0,2)，被推 (0,3) 空 -> 1
    const g3c: number[] = this.shClear();
    this.shSet(g3c, 0, 2, SH_WHITE);            // (0,2) 白
    this.shSet(g3c, 0, 3, SH_WHITE);            // (0,3) 白（被推格被占）
    const kBlocked: number = shAggKind(g3c, 0, 0, 0, 1, 2, SH_BLACK); // 落点 (0,2) 白，被推 (0,3) 占 -> -1
    const g3d: number[] = this.shClear();
    this.shSet(g3d, 0, 0, SH_BLACK);
    this.shSet(g3d, 0, 1, SH_WHITE); // 中间格有子（dist2 越子）
    const kJump: number = shAggKind(g3d, 0, 0, 0, 1, 2, SH_BLACK);  // -1
    const g3e: number[] = this.shClear();
    this.shSet(g3e, 0, 0, SH_BLACK);
    this.shSet(g3e, 0, 1, SH_BLACK); // 落点己子
    const kOwn: number = shAggKind(g3e, 0, 0, 0, 1, 1, SH_BLACK);   // -1
    let t3: boolean = kQuiet === 0 && kCap === 2 && kPush === 1 && kBlocked === -1 && kJump === -1 && kOwn === -1;
    // t3b push 执行结果
    const trPush: ShTurn = { pb: 2, pf: 9, pt: 5, ab: 0, af: 0, at: 2, kind: 1 };
    const gAf: number[] = this.shClear();
    this.shSet(gAf, 2, 9, SH_BLACK); this.shSet(gAf, 2, 5, 0);
    this.shSet(gAf, 0, 0, SH_BLACK); this.shSet(gAf, 0, 2, SH_WHITE);
    const gAfterPush: number[] = shApply(gAf, SH_BLACK, trPush);
    if (gAfterPush[0] !== 0 || gAfterPush[2] !== SH_BLACK || gAfterPush[3] !== SH_WHITE || gAfterPush[2 * 16 + 9] !== 0 || gAfterPush[2 * 16 + 5] !== SH_BLACK) { t3 = false; }
    // t4 配对：无匹配主动步的被动步被剔除
    const g4: number[] = this.shClear();
    this.shSet(g4, 2, 0, SH_BLACK);              // 本阵 2 盘 (0,0)
    this.shSet(g4, 0, 15, SH_BLACK);             // 对方本阵 0 盘 (3,3)
    const turns4a: ShTurn[] = shTurns(g4, SH_BLACK);
    let t4: boolean = turns4a.length === 0;      // (0,0) 的被动步在 (3,3) 没有任何同向主动步
    this.shSet(g4, 0, 0, SH_BLACK);              // 加 (0,0) 黑子（盘 0）后出现配对
    const turns4b: ShTurn[] = shTurns(g4, SH_BLACK);
    let hasPair: boolean = false;
    for (let i = 0; i < turns4b.length; i++) {
      const t: ShTurn = turns4b[i];
      if (t.pb === 2 && t.pf === 0 && t.pt === 1 && t.ab === 0 && t.af === 0 && t.at === 1) { hasPair = true; }
    }
    if (!hasPair) { t4 = false; }
    // t5 apply + 胜负判定
    const g5: number[] = this.shClear();
    this.shSet(g5, 0, 3, SH_WHITE);              // 盘 0 只有 1 枚白子 (0,3)
    this.shSet(g5, 0, 7, SH_BLACK);              // 盘 0 (1,3) 黑子
    this.shSet(g5, 2, 9, SH_BLACK);              // 本阵 2 盘 (2,1)
    const turns5: ShTurn[] = shTurns(g5, SH_BLACK);
    let winTurn: ShTurn = shNoTurn();
    for (let i = 0; i < turns5.length; i++) {
      const t: ShTurn = turns5[i];
      if (t.pb === 2 && t.pf === 9 && t.pt === 5 && t.ab === 0 && t.af === 7 && t.at === 3 && t.kind === 2) { winTurn = t; break; }
    }
    let t5: boolean = winTurn.pb >= 0;
    if (t5) {
      const gAfter: number[] = shApply(g5, SH_BLACK, winTurn);
      if (shCount(gAfter, 0, SH_WHITE) !== 0) { t5 = false; }
      if (!shBoardCleared(gAfter, SH_BLACK)) { t5 = false; }
    }
    // t5b 无合法回合
    const g5b: number[] = this.shClear();
    if (shTurns(g5b, SH_BLACK).length !== 0) { t5 = false; }
    // t6 AI：立即胜必选 / 合法 / 决定性（深度 1）
    const wb: ShTurn = shChoose(g5, SH_BLACK, 0, new LtRng(5));
    const wn: ShTurn = shChoose(g5, SH_BLACK, 1, new LtRng(5));
    const wh: ShTurn = shChoose(g5, SH_BLACK, 2, new LtRng(5));
    let t6: boolean = wb.pb >= 0 && wn.pb >= 0 && wh.pb >= 0;
    if (t6) {
      if (!shBoardCleared(shApply(g5, SH_BLACK, wb), SH_BLACK)) { t6 = false; }
      if (!shBoardCleared(shApply(g5, SH_BLACK, wn), SH_BLACK)) { t6 = false; }
      if (!shBoardCleared(shApply(g5, SH_BLACK, wh), SH_BLACK)) { t6 = false; }
    }
    const p1: ShPick = shRoot(g0, SH_BLACK, 1, 5000, new LtRng(77));
    const p2: ShPick = shRoot(g0, SH_BLACK, 1, 5000, new LtRng(77));
    if (!p1.found || !shSameTurn(p1.turn, p2.turn)) { t6 = false; }
    // t7 规则常量与计分
    const t7: boolean = SH_NOCAP_DRAW === 80 && SH_MAX_PLY === 200 && SH_MATE === 90000
      && shHintsOf(0) === 3 && shHintsOf(1) === 2 && shHintsOf(2) === 1
      && shScoreOf(1, 0) === 100 && shScoreOf(1, 2) === 90 && shScoreOf(3, 0) === 40
      && shScoreOf(2, 0) === 20 && shScoreOf(2, 5) === 20
      && shEval(g0, SH_BLACK) === 0 && shEval(g0, SH_WHITE) === 0;
    console.info('SHTEST part1 t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4) + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' initTurns=' + String(initTurnsB.length) + '/' + String(initTurnsW.length));
    setTimeout(() => { this.runSelfTest2(t1 && t2 && t3 && t4 && t5 && t6 && t7); }, 80);
  }

  private runSelfTest2(prev: boolean): void {
    // t8a: 轻量整场模拟（简单×简单，40 拍上限）+ 可复现（分段异步，单段远小于 6s）
    const s1: ShSim = shSimMatch(11, 0, 0, 40);
    const s2: ShSim = shSimMatch(11, 0, 0, 40);
    const t8a: boolean = s1.ok && s1.plies > 0 && s1.winner === s2.winner && s1.plies === s2.plies;
    console.info('SHTEST part2 t8a=' + String(t8a) + ' ms=' + String(Date.now() - this.testStart));
    setTimeout(() => { this.runSelfTest3(prev && t8a, s1); }, 80);
  }

  private runSelfTest3(prev: boolean, s1: ShSim): void {
    const s3: ShSim = shSimMatch(12, 0, 0, 40);
    const au: ShAudit = shAuditSim(21, 0, 0, 10);
    const t8: boolean = prev && s3.ok && au.illegal === 0 && au.moves > 0;
    console.info('SHTEST self=' + (t8 ? 'PASS' : 'FAIL') + ' t1..t8=' + String(t8) + ' ms=' + String(Date.now() - this.testStart) + ' sims=w' + String(s1.winner) + '/' + String(s1.plies) + 'p,w' + String(s3.winner) + '/' + String(s3.plies) + 'p audit=' + String(au.moves) + 'm/' + String(au.illegal) + 'bad');
    this.testing = false;
  }

  build() {
    Stack() {
      Scroll() {
        Column({ space: Space.xs }) {
          Row({ space: Space.xs }) {
            Image($r('app.media.gico_shobu')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
            Text(TG('尚布')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(1)
            Text(TG2('第 {0} 步', this.movesMade + 1)).fontSize(FontSize.xs).fontColor(this.skSoft()).maxLines(1)
          }
          .width('100%').justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)

          Text(TG('四盘联动，同向一步，推子出局！')).fontSize(FontSize.sm).fontColor(this.accentInk()).textAlign(TextAlign.Center).width('100%').maxLines(1)

          Row({ space: Space.xs }) {
            Text(TG('你') + ' ' + String(this.totalOf(SH_BLACK))).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.skInk()).layoutWeight(1).maxLines(1)
            Text(TG('清空对方任一棋盘即胜')).fontSize(FontSize.xxs).fontColor(this.skSoft()).layoutWeight(1).textAlign(TextAlign.Center).maxLines(1)
            Text(TG('电脑') + ' ' + String(this.totalOf(SH_WHITE))).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.skInk()).layoutWeight(1).textAlign(TextAlign.End).maxLines(1)
          }
          .width('100%')

          Text(this.statusLine()).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.accentInk()).textAlign(TextAlign.Center).maxLines(1).width('100%')
          Text(this.msg).fontSize(FontSize.sm).fontColor(this.skInk()).maxLines(2).textAlign(TextAlign.Center).width('100%').height(44)

          Text(TG('电脑的本阵')).fontSize(FontSize.xxs).fontColor(this.skSoft()).maxLines(1)
          Row({ space: 10 }) {
            ForEach(this.range(2), (k: number) => {
              Column({ space: 2 }) {
                ForEach(this.range(4), (r: number) => {
                  Row({ space: 2 }) {
                    ForEach(this.range(4), (c: number) => {
                      Button(this.cellGlyph((0 * 2 + k) * 16 + r * 4 + c))
                        .fontSize(16).fontWeight(FontWeight.Bold)
                        .fontColor('#1F2937')
                        .backgroundColor(this.cellBg((0 * 2 + k) * 16 + r * 4 + c))
                        .border({ width: this.cellBorderW((0 * 2 + k) * 16 + r * 4 + c), color: this.cellBorderC((0 * 2 + k) * 16 + r * 4 + c) })
                        .width(30).height(30).padding(0).borderRadius(5)
                        .enabled(!this.over && this.turn === 0)
                        .onClick(() => { this.onCell((0 * 2 + k) * 16 + r * 4 + c); })
                    }, (c: number) => 't' + String(k) + '_' + String(r) + '_' + String(c) + '_' + String(this.tickN))
                  }
                  .direction(Direction.Ltr)
                }, (r: number) => 'tr' + String(k) + '_' + String(r) + '_' + String(this.tickN))
              }
              .padding(3).backgroundColor('#7C5F45').borderRadius(8)
            }, (k: number) => 'tb' + String(k) + '_' + String(this.tickN))
          }.direction(Direction.Ltr)

          Row({ space: 10 }) {
            ForEach(this.range(2), (k: number) => {
              Column({ space: 2 }) {
                ForEach(this.range(4), (r: number) => {
                  Row({ space: 2 }) {
                    ForEach(this.range(4), (c: number) => {
                      Button(this.cellGlyph((1 * 2 + k) * 16 + r * 4 + c))
                        .fontSize(16).fontWeight(FontWeight.Bold)
                        .fontColor('#1F2937')
                        .backgroundColor(this.cellBg((1 * 2 + k) * 16 + r * 4 + c))
                        .border({ width: this.cellBorderW((1 * 2 + k) * 16 + r * 4 + c), color: this.cellBorderC((1 * 2 + k) * 16 + r * 4 + c) })
                        .width(30).height(30).padding(0).borderRadius(5)
                        .enabled(!this.over && this.turn === 0)
                        .onClick(() => { this.onCell((1 * 2 + k) * 16 + r * 4 + c); })
                    }, (c: number) => 'b' + String(k) + '_' + String(r) + '_' + String(c) + '_' + String(this.tickN))
                  }
                  .direction(Direction.Ltr)
                }, (r: number) => 'br' + String(k) + '_' + String(r) + '_' + String(this.tickN))
              }
              .padding(3).backgroundColor('#7C5F45').borderRadius(8)
            }, (k: number) => 'bb' + String(k) + '_' + String(this.tickN))
          }.direction(Direction.Ltr)

          Text(TG('你的本阵')).fontSize(FontSize.xxs).fontColor(this.skSoft()).maxLines(1)

          Row({ space: Space.xs }) {
            Button(TG('提示') + ' (' + String(this.hintsLeft) + ')').fontSize(FontSize.sm).fontWeight(FontWeight.Bold).padding({ left: 2, right: 2 })
              .backgroundColor(this.theme.surfaceAlt).fontColor(this.skInk()).height(36).layoutWeight(1)
              .enabled(this.hintTapEnabled())
              .onClick(() => { this.hint(); })
            Button(TG('重开')).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).backgroundColor(this.theme.surfaceAlt).fontColor(this.skInk()).height(36).layoutWeight(1)
              .onClick(() => { Haptics.tap(); this.aiTimer += 1; this.reset(); })
          }
          .width('100%')

          Button(TG('怎么玩') + (this.showHelp ? ' ▴' : ' ▾')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF').backgroundColor(Palette.violet).height(28).padding({ left: 10, right: 10 })
            .onClick(() => { Haptics.tick(); this.showHelp = !this.showHelp; })

          if (this.showHelp) {
            Text(TG('规则：4 块 4×4 棋盘排成 2×2。下方两块是你的本阵（你执黑子 ●），上方两块是电脑的本阵（电脑执白子 ○）；黑先。每回合必须走两步：① 被动步——在己方任一本阵选一枚己子，沿横/竖/斜直线走 1 或 2 格（不能越子，不能落在己子或敌子上，不能推子）；② 主动步——在对方任一本阵用己子沿同方向、同距离走一次（不能越子；落点为空则可走；落点为敌子时可把它沿同方向推一格：被推到的格为空或盘外才合法，盘外即吃掉；不能推己子，也不能一次推两枚）。若某个被动步找不到合法主动步，该被动步无效，须另选。把对方任意一块棋盘上的 4 枚棋子全部清出该盘即胜。轮到一方无合法回合判负；同一局面（棋盘+行棋方）第三次出现、或连续 40 回合（双方各 40 步=80 步）无吃子判和。'))
              .fontSize(FontSize.xxs).fontColor(this.skSoft()).textAlign(TextAlign.Center).maxLines(14)
          }
        }
        .width('100%')
        .constraintSize({ maxWidth: 430 })
        .padding({ left: Space.md, right: Space.md, top: Space.xs, bottom: Space.sm })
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
