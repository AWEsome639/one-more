/**
 * #445 行动线 Lines of Action（经典 2 人连接棋，原创原生实现）
 *
 * 规则（依据 Wikipedia Lines of Action / BoardSpace LOA 规则，本应用明确边界）：
 *   · 8×8 棋盘。黑方（你）占上、下两行除四角外的 6 格（共 12 子）；白方（电脑）占左、右两列除四角外的 6 格（共 12 子）；四角为空。黑先。
 *   · 每步沿横/竖/斜直线移动一子：步数 = 该整条线上全部棋子数（敌我皆计，含该子自身），必须走满，可在线上任一方向走。
 *     可以越过己子；不可越过敌子；不能落在己子上；落到敌子上即吃掉它。
 *   · 目标：己方所有棋子连成一个整体（横、竖、斜 8 邻接皆算连通）即胜；只剩 1 子也算连通（即胜）。
 *   · 一步若使双方同时连通：按现代比赛惯例（含 Mind Sports Olympiad）判和。
 *   · 轮到一方时无合法着法判负；同一局面（棋盘 + 行棋方）第三次出现判和；连续 50 回合（双方各 50 步 = 100 步）无吃子判和。
 *   · 难度（GameDiff.of('lines_of_action')；只影响电脑棋力与提示次数，AI 只读棋盘公开信息，不作弊）：
 *     简单 = 随机合法走法（能一步胜则走），提示 3 次；普通 = 固定 2 层搜索（同分随机），提示 2 次；困难 = 迭代加深至 3 层（时限 900ms），提示 1 次。提示 = 3 层搜索。
 *   · 得分：胜 100 / 和 40 / 负 20，每提示 −5，最低 20。
 *   · 日志：LOA_START / LOA_MOVE / LOA_AI / LOA_NOMOVE / LOA_HINT / LOA_END / LOATEST。
 *   · 自测：LOATEST t1..t8。参考原型 out/verify/rc790/loa_ref.py。
 */
import { FontSize, Space, Palette, Theme } from '../core/Design';
import { Skin } from '../core/Skin';
import { Haptics } from '../core/Haptics';
import { TG, TG2 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';

const LA_ME: number = 1;
const LA_AI: number = 2;
const LA_MATE: number = 100000;
const LA_INF: number = 1000000000;
const LA_MAXPLY: number = 300;
const LA_NOCAP_DRAW: number = 100;
const LA_FILES: string = 'abcdefgh';
const LA_DIRS: number[] = [0, 1, 1, 0, 1, 1, 1, -1];

interface LaMove { from: number; to: number; cap: number; }
interface LaSc { nodes: number; t0: number; limit: number; aborted: boolean; }
interface LaPick { move: LaMove; value: number; depth: number; nodes: number; }
interface LaSim { plies: number; winner: number; ok: boolean; }

function laRow(i: number): number { return Math.floor(i / 8); }
function laCol(i: number): number { return i % 8; }
function laIdx(r: number, c: number): number { return r * 8 + c; }
function laOn(r: number, c: number): boolean { return r >= 0 && r < 8 && c >= 0 && c < 8; }
function laName(i: number): string { return LA_FILES.charAt(i % 8) + String(Math.floor(i / 8) + 1); }
function laHintsOf(diff: number): number { return diff <= 0 ? 3 : (diff === 1 ? 2 : 1); }
function laScoreOf(outcome: number, hintsUsed: number): number {
  const base: number = outcome === 1 ? 100 : (outcome === 3 ? 40 : 20);
  const s: number = base - 5 * hintsUsed;
  return s < 20 ? 20 : s;
}

/** 初始棋盘：你（黑）上下两行除四角；电脑（白）左右两列除四角；四角为空 */
function laInit(): number[] {
  const b: number[] = [];
  for (let i = 0; i < 64; i++) { b.push(0); }
  for (let c = 1; c <= 6; c++) { b[laIdx(0, c)] = LA_ME; b[laIdx(7, c)] = LA_ME; }
  for (let r = 1; r <= 6; r++) { b[laIdx(r, 0)] = LA_AI; b[laIdx(r, 7)] = LA_AI; }
  return b;
}

/** 整条线（沿 (dr,dc) 方向）上的棋子数 */
function laLineCount(b: number[], i: number, dr: number, dc: number): number {
  let rr: number = laRow(i) - dr; let cc: number = laCol(i) - dc;
  while (laOn(rr, cc)) { rr -= dr; cc -= dc; }
  rr += dr; cc += dc;
  let n: number = 0;
  while (laOn(rr, cc)) { if (b[laIdx(rr, cc)] !== 0) { n += 1; } rr += dr; cc += dc; }
  return n;
}

/** 单子的全部合法走法 */
function laMovesFrom(b: number[], who: number, frm: number): LaMove[] {
  const opp: number = 3 - who;
  const r: number = laRow(frm); const c: number = laCol(frm);
  const out: LaMove[] = [];
  for (let k = 0; k < 4; k++) {
    const dr: number = LA_DIRS[k * 2]; const dc: number = LA_DIRS[k * 2 + 1];
    const n: number = laLineCount(b, frm, dr, dc);
    for (let sg = 0; sg < 2; sg++) {
      const s: number = sg === 0 ? 1 : -1;
      const tr: number = r + s * dr * n; const tc: number = c + s * dc * n;
      if (!laOn(tr, tc)) { continue; }
      let blocked: boolean = false;
      for (let kk = 1; kk < n; kk++) {
        const mr: number = r + s * dr * kk; const mc: number = c + s * dc * kk;
        if (b[laIdx(mr, mc)] === opp) { blocked = true; break; }
      }
      if (blocked) { continue; }
      const to: number = laIdx(tr, tc);
      if (b[to] === who) { continue; }
      out.push({ from: frm, to: to, cap: b[to] === opp ? 1 : 0 });
    }
  }
  return out;
}

function laAllMoves(b: number[], who: number): LaMove[] {
  const out: LaMove[] = [];
  for (let i = 0; i < 64; i++) {
    if (b[i] === who) {
      const ms: LaMove[] = laMovesFrom(b, who, i);
      for (let j = 0; j < ms.length; j++) { out.push(ms[j]); }
    }
  }
  return out;
}

function laApply(b: number[], mv: LaMove): number[] {
  const nb: number[] = b.slice();
  nb[mv.to] = nb[mv.from];
  nb[mv.from] = 0;
  return nb;
}

/** 8 邻接连通分量（返回每组的格子号数组） */
function laGroups(b: number[], who: number): number[][] {
  const seen: boolean[] = [];
  for (let i = 0; i < 64; i++) { seen.push(false); }
  const gs: number[][] = [];
  for (let i = 0; i < 64; i++) {
    if (b[i] !== who || seen[i]) { continue; }
    const q: number[] = [i];
    let qi: number = 0;
    seen[i] = true;
    const g: number[] = [];
    while (qi < q.length) {
      const x: number = q[qi]; qi += 1; g.push(x);
      const rx: number = laRow(x); const cx: number = laCol(x);
      for (let dr = -1; dr <= 1; dr++) {
        for (let dc = -1; dc <= 1; dc++) {
          if (dr === 0 && dc === 0) { continue; }
          const rr: number = rx + dr; const cc: number = cx + dc;
          if (laOn(rr, cc)) {
            const j: number = laIdx(rr, cc);
            if (b[j] === who && !seen[j]) { seen[j] = true; q.push(j); }
          }
        }
      }
    }
    gs.push(g);
  }
  return gs;
}

function laConnected(b: number[], who: number): boolean {
  return laGroups(b, who).length === 1;
}

/** 走一步后的结果（对走子方而言）：1 胜、0 和、-1 负、2 继续 */
function laAfter(b: number[], who: number, mv: LaMove): number {
  const nb: number[] = laApply(b, mv);
  const wm: boolean = laConnected(nb, who);
  const wo: boolean = laConnected(nb, 3 - who);
  if (wm && wo) { return 0; }
  if (wm) { return 1; }
  if (wo) { return -1; }
  return 2;
}

function laKey(b: number[], turn: number): string {
  let s: string = '';
  for (let i = 0; i < 64; i++) { s = s + (b[i] === 0 ? '.' : (b[i] === LA_ME ? 'x' : 'o')); }
  return s + (turn === 0 ? 'm' : 'a');
}

/** 评估：把每个非最大连通块到最大块的切比雪夫间距相加（越小越好） */
function laCost(b: number[], who: number): number {
  const gs: number[][] = laGroups(b, who);
  if (gs.length <= 1) { return -10000; }
  let main: number = 0;
  for (let i = 1; i < gs.length; i++) { if (gs[i].length > gs[main].length) { main = i; } }
  const mg: number[] = gs[main];
  let gap: number = 0;
  for (let i = 0; i < gs.length; i++) {
    if (i === main) { continue; }
    const gg: number[] = gs[i];
    let d: number = 99;
    for (let a = 0; a < gg.length; a++) {
      const x: number = gg[a]; const rx: number = laRow(x); const cx: number = laCol(x);
      for (let j = 0; j < mg.length; j++) {
        const y: number = mg[j];
        const dd: number = Math.max(Math.abs(rx - laRow(y)), Math.abs(cx - laCol(y)));
        if (dd < d) { d = dd; }
      }
    }
    gap += d - 1;
  }
  return (gs.length - 1) * 20 + gap * 2;
}

function laEval(b: number[], who: number): number {
  const opp: number = 3 - who;
  const s: number = laCost(b, opp) - laCost(b, who);
  let mc: number = 0;
  for (let i = 0; i < 64; i++) { if (b[i] === who) { mc += 1; } else if (b[i] === opp) { mc -= 1; } }
  return s + mc * 2;
}

function laSort(b: number[], who: number, moves: LaMove[]): LaMove[] {
  const caps: LaMove[] = [];
  const rest: LaMove[] = [];
  for (let i = 0; i < moves.length; i++) {
    if (moves[i].cap === 1) { caps.push(moves[i]); } else { rest.push(moves[i]); }
  }
  for (let i = 0; i < rest.length; i++) { caps.push(rest[i]); }
  return caps;
}

function laNegamax(b: number[], who: number, depth: number, alphaIn: number, betaIn: number, sc: LaSc): number {
  sc.nodes += 1;
  if ((sc.nodes & 15) === 0 && Date.now() - sc.t0 > sc.limit) { sc.aborted = true; }
  if (sc.aborted) { return 0; }
  const moves: LaMove[] = laAllMoves(b, who);
  if (moves.length === 0) { return -(LA_MATE - depth); }
  if (depth <= 0) { return laEval(b, who); }
  let alpha: number = alphaIn;
  let best: number = -LA_INF;
  const ordered: LaMove[] = laSort(b, who, moves);
  for (let i = 0; i < ordered.length; i++) {
    const mv: LaMove = ordered[i];
    const nb: number[] = laApply(b, mv);
    const wm: boolean = laConnected(nb, who);
    const wo: boolean = laConnected(nb, 3 - who);
    let v: number = 0;
    if (wm && wo) { v = 0; }
    else if (wm) { v = LA_MATE - depth; }
    else if (wo) { v = -(LA_MATE - depth); }
    else { v = -laNegamax(nb, 3 - who, depth - 1, -LA_INF, -alpha, sc); }
    if (v > best) { best = v; }
    if (best > alpha) { alpha = best; }
    if (alpha >= betaIn) { break; }
    if (sc.aborted) { break; }
  }
  return best;
}

/** 迭代加深根搜索（确定性；用于困难档与提示） */
function laRootSearch(b: number[], who: number, maxd: number, limitMs: number): LaPick {
  const moves: LaMove[] = laAllMoves(b, who);
  if (moves.length === 0) { return { move: { from: -1, to: -1, cap: 0 }, value: -LA_MATE, depth: 0, nodes: 0 }; }
  const sc: LaSc = { nodes: 0, t0: Date.now(), limit: limitMs, aborted: false };
  const ordered: LaMove[] = laSort(b, who, moves);
  let bestMv: LaMove = ordered[0];
  let bestVal: number = -LA_INF;
  let bestD: number = 0;
  for (let d = 1; d <= maxd; d++) {
    let alpha: number = -LA_INF;
    let lv: number = -LA_INF;
    let lm: LaMove = ordered[0];
    for (let i = 0; i < ordered.length; i++) {
      const mv: LaMove = ordered[i];
      const nb: number[] = laApply(b, mv);
      const wm: boolean = laConnected(nb, who);
      const wo: boolean = laConnected(nb, 3 - who);
      let v: number = 0;
      if (wm && wo) { v = 0; }
      else if (wm) { v = LA_MATE - d; }
      else if (wo) { v = -(LA_MATE - d); }
      else { v = -laNegamax(nb, 3 - who, d - 1, -LA_INF, -alpha, sc); }
      if (v > lv) { lv = v; lm = mv; }
      if (v > alpha) { alpha = v; }
      if (sc.aborted) { break; }
    }
    if (!sc.aborted && lv > -LA_INF) { bestMv = lm; bestVal = lv; bestD = d; }
    if (sc.aborted) { break; }
    if (bestVal >= LA_MATE - 100) { break; }
  }
  return { move: bestMv, value: bestVal, depth: bestD, nodes: sc.nodes };
}

class LaRng {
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

/** 电脑选步：简单=随机（能一步胜则走）；普通=2 层固定（同分随机）；困难=迭代加深至 3 层/900ms */
function laChoose(b: number[], who: number, level: number, rng: LaRng): LaMove {
  const moves: LaMove[] = laAllMoves(b, who);
  if (moves.length === 0) { return { from: -1, to: -1, cap: 0 }; }
  for (let i = 0; i < moves.length; i++) {
    if (laAfter(b, who, moves[i]) === 1) { return moves[i]; }
  }
  if (level <= 0) { return moves[Math.floor(rng.next() * moves.length)]; }
  const ordered: LaMove[] = laSort(b, who, moves);
  if (level === 1) {
    const sc: LaSc = { nodes: 0, t0: Date.now(), limit: 100000, aborted: false };
    const vals: number[] = [];
    let best: number = -LA_INF;
    for (let i = 0; i < ordered.length; i++) {
      const mv: LaMove = ordered[i];
      const nb: number[] = laApply(b, mv);
      const wm: boolean = laConnected(nb, who);
      const wo: boolean = laConnected(nb, 3 - who);
      let v: number = 0;
      if (wm && wo) { v = 0; }
      else if (wm) { v = LA_MATE; }
      else if (wo) { v = -LA_MATE; }
      else { v = -laNegamax(nb, 3 - who, 1, -LA_INF, LA_INF, sc); }
      vals.push(v);
      if (v > best) { best = v; }
    }
    const ties: LaMove[] = [];
    for (let i = 0; i < ordered.length; i++) { if (vals[i] === best) { ties.push(ordered[i]); } }
    return ties[Math.floor(rng.next() * ties.length)];
  }
  const pk: LaPick = laRootSearch(b, who, 3, 900);
  return pk.move;
}

/** 整局模拟（自测用）：返回终局信息 */
function laSimMatch(seed: number, lvlMe: number, lvlAi: number, maxPlies: number): LaSim {
  const rng: LaRng = new LaRng(seed);
  let b: number[] = laInit();
  let turn: number = 0;
  let noCap: number = 0;
  const seen: string[] = [laKey(b, 0)];
  for (let ply = 0; ply < maxPlies; ply++) {
    const who: number = turn === 0 ? LA_ME : LA_AI;
    const moves: LaMove[] = laAllMoves(b, who);
    if (moves.length === 0) { return { plies: ply, winner: 1 - turn, ok: true }; }
    const lvl: number = turn === 0 ? lvlMe : lvlAi;
    const mv: LaMove = laChoose(b, who, lvl, rng);
    const nb: number[] = laApply(b, mv);
    const wm: boolean = laConnected(nb, who);
    const wo: boolean = laConnected(nb, 3 - who);
    if (wm && wo) { return { plies: ply + 1, winner: 2, ok: true }; }
    if (wm) { return { plies: ply + 1, winner: turn, ok: true }; }
    if (wo) { return { plies: ply + 1, winner: 1 - turn, ok: true }; }
    b = nb;
    if (mv.cap === 1) { noCap = 0; } else { noCap += 1; }
    if (noCap >= LA_NOCAP_DRAW) { return { plies: ply + 1, winner: 2, ok: true }; }
    const nt: number = 1 - turn;
    const key: string = laKey(b, nt);
    let cnt: number = 0;
    for (let i = 0; i < seen.length; i++) { if (seen[i] === key) { cnt += 1; } }
    seen.push(key);
    if (cnt + 1 >= 3) { return { plies: ply + 1, winner: 2, ok: true }; }
    turn = nt;
  }
  return { plies: maxPlies, winner: 2, ok: false };
}

@Component
export struct GLinesOfAction {
  @StorageProp('lang') langCode: string = 'zh';
  @StorageProp('skin') private skinRev: string = 'classic';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private board: number[] = [];
  @State private turn: number = 0;
  @State private selected: number = -1;
  @State private targets: number[] = [];
  @State private over: boolean = false;
  @State private outcome: number = 0;
  @State private movesMade: number = 0;
  @State private msg: string = '';
  @State private hintsMax: number = 2;
  @State private hintsLeft: number = 2;
  @State private hintFrom: number = -1;
  @State private hintTo: number = -1;
  @State private tickN: number = 0;
  @State private showHelp: boolean = false;

  private diff: number = 1;
  private seed: number = 1;
  private rng: LaRng = new LaRng(1);
  private startedAt: number = 0;
  private testing: boolean = false;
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

  private myCount(): number { let n: number = 0; for (let i = 0; i < 64; i++) { if (this.board[i] === LA_ME) { n += 1; } } return n; }
  private aiCount(): number { let n: number = 0; for (let i = 0; i < 64; i++) { if (this.board[i] === LA_AI) { n += 1; } } return n; }
  private range(n: number): number[] { const out: number[] = []; for (let i = 0; i < n; i++) { out.push(i); } return out; }

  private reset(): void {
    this.aiTimer += 1;
    this.diff = GameDiff.of('lines_of_action');
    this.hintsMax = laHintsOf(this.diff);
    this.hintsLeft = this.hintsMax;
    const seed: number = Math.floor(Math.random() * 4294967295) + 1;
    this.seed = seed;
    this.rng = new LaRng(seed);
    this.board = laInit();
    this.turn = 0;
    this.selected = -1;
    this.targets = [];
    this.over = false;
    this.outcome = 0;
    this.movesMade = 0;
    this.hintFrom = -1;
    this.hintTo = -1;
    this.noCap = 0;
    this.posSeen = [laKey(this.board, 0)];
    this.startedAt = Date.now();
    this.msg = TG('点选你的棋子走棋。');
    this.tickN++;
    console.info('LOA_START diff=' + String(this.diff) + ' hints=' + String(this.hintsMax) + ' seed=' + String(seed));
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

  private isTarget(cell: number): boolean { return this.targets.indexOf(cell) >= 0; }
  private cellGlyph(cell: number): string {
    if (this.board[cell] !== 0) { return '●'; }
    if (this.isTarget(cell)) { return '○'; }
    return '';
  }
  private cellBg(cell: number): string {
    const v: number = this.board[cell];
    if (v === LA_ME) { return this.cardsDark() ? '#E5E7EB' : '#1F2937'; }
    if (v === LA_AI) { return this.cardsDark() ? '#60A5FA' : '#2563EB'; }
    if (this.isTarget(cell)) { return this.cardsDark() ? '#065F46' : '#BBF7D0'; }
    return this.cardsDark() ? '#1E293B' : '#F1F5F9';
  }
  private cellInk(cell: number): string {
    const v: number = this.board[cell];
    if (v === LA_ME) { return this.cardsDark() ? '#111827' : '#FFFFFF'; }
    if (v === LA_AI) { return '#FFFFFF'; }
    if (this.isTarget(cell)) { return this.cardsDark() ? '#A7F3D0' : '#065F46'; }
    return this.skSoft();
  }
  private cellBorderW(cell: number): number {
    if (cell === this.selected) { return 3; }
    if (cell === this.hintFrom || cell === this.hintTo) { return 3; }
    return 0;
  }
  private cellBorderC(cell: number): string {
    if (cell === this.selected) { return Palette.violet; }
    if (cell === this.hintFrom || cell === this.hintTo) { return this.cardsDark() ? '#22D3EE' : '#0891B2'; }
    return this.cellBg(cell);
  }

  private onCell(cell: number): void {
    if (this.over || this.turn !== 0) { return; }
    if (this.board[cell] === LA_ME) {
      Haptics.tap();
      if (this.selected === cell) {
        this.selected = -1; this.targets = [];
        this.msg = TG('点选你的棋子走棋。');
        this.tickN++;
        return;
      }
      const ms: LaMove[] = laMovesFrom(this.board, LA_ME, cell);
      const tg: number[] = [];
      for (let i = 0; i < ms.length; i++) { tg.push(ms[i].to); }
      this.selected = cell;
      this.targets = tg;
      if (tg.length === 0) { this.msg = TG('这枚棋子走不动，换一枚试试。'); }
      else { this.msg = TG2('已选中 {0}：点高亮格落子。', laName(cell)); }
      this.tickN++;
      return;
    }
    if (this.selected >= 0 && this.targets.indexOf(cell) >= 0) {
      this.applyMove(this.selected, cell);
      return;
    }
    if (this.selected >= 0) {
      this.selected = -1; this.targets = [];
      this.msg = TG('点选你的棋子走棋。');
      this.tickN++;
    }
  }

  private applyMove(from: number, to: number): void {
    if (this.over || this.turn !== 0) { return; }
    if (this.board[from] !== LA_ME) { return; }
    if (this.targets.indexOf(to) < 0) { return; }
    Haptics.tap();
    const cap: number = this.board[to] === LA_AI ? 1 : 0;
    const nb: number[] = this.board.slice();
    nb[to] = LA_ME; nb[from] = 0;
    this.board = nb;
    this.selected = -1; this.targets = [];
    this.hintFrom = -1; this.hintTo = -1;
    this.movesMade += 1;
    if (cap === 1) { this.noCap = 0; } else { this.noCap += 1; }
    this.msg = TG2('你走 {0}→{1}', laName(from), laName(to)) + (cap === 1 ? ' · ' + TG('吃子') : '');
    console.info('LOA_MOVE who=0 from=' + String(from) + ' to=' + String(to) + ' cap=' + String(cap) + ' my=' + String(this.myCount()) + ' ai=' + String(this.aiCount()));
    this.tickN++;
    this.afterMove(0);
  }

  private afterMove(mover: number): void {
    const wm: boolean = laConnected(this.board, LA_ME);
    const wa: boolean = laConnected(this.board, LA_AI);
    if (wm && wa) { this.finish(3); return; }
    if (wm) { this.finish(1); return; }
    if (wa) { this.finish(2); return; }
    const nt: number = 1 - mover;
    this.turn = nt;
    const key: string = laKey(this.board, nt);
    let cnt: number = 0;
    for (let i = 0; i < this.posSeen.length; i++) { if (this.posSeen[i] === key) { cnt += 1; } }
    this.posSeen.push(key);
    if (cnt + 1 >= 3) { this.finish(3); return; }
    if (this.noCap >= LA_NOCAP_DRAW) { this.finish(3); return; }
    const whoN: number = nt === 0 ? LA_ME : LA_AI;
    if (laAllMoves(this.board, whoN).length === 0) {
      console.info('LOA_NOMOVE who=' + String(nt));
      this.finish(nt === 0 ? 2 : 1);
      return;
    }
    if (nt === 1) { this.scheduleAi(); }
    this.tickN++;
  }

  private scheduleAi(): void {
    if (this.over || this.turn !== 1) { return; }
    this.aiTimer += 1;
    const tk: number = this.aiTimer;
    setTimeout(() => {
      if (tk === this.aiTimer && !this.over && this.turn === 1) { this.aiAct(); }
    }, 480);
  }

  private aiAct(): void {
    if (this.over || this.turn !== 1) { return; }
    const t0: number = Date.now();
    const mv: LaMove = laChoose(this.board, LA_AI, this.diff, this.rng);
    if (mv.from < 0) { this.finish(1); return; }
    const cap: number = this.board[mv.to] === LA_ME ? 1 : 0;
    const nb: number[] = this.board.slice();
    nb[mv.to] = LA_AI; nb[mv.from] = 0;
    this.board = nb;
    this.movesMade += 1;
    if (cap === 1) { this.noCap = 0; } else { this.noCap += 1; }
    this.msg = TG2('电脑走 {0}→{1}', laName(mv.from), laName(mv.to)) + (cap === 1 ? ' · ' + TG('吃子') : '');
    console.info('LOA_AI from=' + String(mv.from) + ' to=' + String(mv.to) + ' cap=' + String(cap) + ' ms=' + String(Date.now() - t0) + ' diff=' + String(this.diff));
    this.tickN++;
    this.afterMove(1);
  }

  private finish(outcome: number): void {
    if (this.over) { return; }
    this.aiTimer += 1;
    this.over = true;
    this.outcome = outcome;
    this.turn = -1;
    const hintsUsed: number = this.hintsMax - this.hintsLeft;
    const score: number = laScoreOf(outcome, hintsUsed);
    if (outcome === 1) { this.msg = TG('你赢了！全部棋子连成一片。🎉'); }
    else if (outcome === 3) { this.msg = TG('和棋，再来一局试试？'); }
    else { this.msg = TG('电脑赢了，再来一局试试？'); }
    this.tickN++;
    console.info('LOA_END outcome=' + String(outcome) + ' score=' + String(score) + ' hintsUsed=' + String(hintsUsed) + ' moves=' + String(this.movesMade) + ' diff=' + String(this.diff));
    if (this.testing) { return; }
    LanRace.noteDone();
    const res: GameResult = { gameId: 'lines_of_action', solved: outcome === 1, score: score, durationMs: Date.now() - this.startedAt };
    this.onFinish(res);
  }

  private hintTapEnabled(): boolean {
    return !this.over && this.turn === 0 && this.hintsLeft > 0;
  }

  private hint(): void {
    if (this.over || this.turn !== 0) { return; }
    if (this.hintsLeft <= 0) {
      this.msg = TG('提示次数用完了，靠你自己啦！');
      this.tickN++;
      console.info('LOA_HINT none hintsLeft=0');
      return;
    }
    const pk: LaPick = laRootSearch(this.board, LA_ME, 3, 500);
    if (pk.move.from < 0) { return; }
    Haptics.tap();
    this.hintsLeft -= 1;
    this.hintFrom = pk.move.from;
    this.hintTo = pk.move.to;
    this.selected = -1; this.targets = [];
    this.msg = TG2('提示：把 {0} 移到 {1}', laName(pk.move.from), laName(pk.move.to)) + ' ' + TG('这样走最有利于把棋子连成一片。');
    this.tickN++;
    console.info('LOA_HINT from=' + String(pk.move.from) + ' to=' + String(pk.move.to) + ' value=' + String(pk.value) + ' depth=' + String(pk.depth) + ' nodes=' + String(pk.nodes) + ' hintsLeft=' + String(this.hintsLeft));
  }

  // ───────── 自测 ─────────

  private runSelfTest(): void {
    this.testing = true;
    const ib: number[] = laInit();
    let c1: number = 0; let c2: number = 0;
    for (let i = 0; i < 64; i++) { if (ib[i] === LA_ME) { c1 += 1; } else if (ib[i] === LA_AI) { c2 += 1; } }
    const corners: boolean = ib[0] === 0 && ib[7] === 0 && ib[56] === 0 && ib[63] === 0;
    const im: LaMove[] = laAllMoves(ib, LA_ME);
    const t1: boolean = c1 === 12 && c2 === 12 && corners && laLineCount(ib, laIdx(0, 1), 0, 1) === 6
      && laLineCount(ib, laIdx(0, 1), 1, 0) === 2 && laLineCount(ib, laIdx(0, 1), 1, 1) === 2
      && laLineCount(ib, laIdx(0, 1), 1, -1) === 2 && im.length === 36;
    const m01: LaMove[] = laMovesFrom(ib, LA_ME, laIdx(0, 1));
    let has07: boolean = false; let has21: boolean = false; let has23: boolean = false;
    for (let i = 0; i < m01.length; i++) {
      if (m01[i].to === laIdx(0, 7) && m01[i].cap === 0) { has07 = true; }
      if (m01[i].to === laIdx(2, 1) && m01[i].cap === 0) { has21 = true; }
      if (m01[i].to === laIdx(2, 3) && m01[i].cap === 0) { has23 = true; }
    }
    const bc: number[] = [];
    for (let i = 0; i < 64; i++) { bc.push(0); }
    bc[laIdx(4, 0)] = LA_ME; bc[laIdx(4, 2)] = LA_AI;
    const mc: LaMove[] = laMovesFrom(bc, LA_ME, laIdx(4, 0));
    let capOk: boolean = false;
    for (let i = 0; i < mc.length; i++) { if (mc[i].to === laIdx(4, 2) && mc[i].cap === 1) { capOk = true; } }
    const bj: number[] = [];
    for (let i = 0; i < 64; i++) { bj.push(0); }
    bj[laIdx(2, 0)] = LA_ME; bj[laIdx(2, 2)] = LA_AI; bj[laIdx(2, 4)] = LA_ME;
    const mj: LaMove[] = laMovesFrom(bj, LA_ME, laIdx(2, 0));
    let blockedOk: boolean = true;
    for (let i = 0; i < mj.length; i++) { if (mj[i].to === laIdx(2, 3)) { blockedOk = false; } }
    const bown: number[] = [];
    for (let i = 0; i < 64; i++) { bown.push(0); }
    bown[laIdx(4, 0)] = LA_ME; bown[laIdx(4, 2)] = LA_ME;
    const mown: LaMove[] = laMovesFrom(bown, LA_ME, laIdx(4, 0));
    let ownOk: boolean = true;
    for (let i = 0; i < mown.length; i++) { if (mown[i].to === laIdx(4, 2)) { ownOk = false; } }
    const t2: boolean = m01.length === 3 && has07 && has21 && has23 && capOk && blockedOk && ownOk;
    const cd: number[] = [];
    for (let i = 0; i < 64; i++) { cd.push(0); }
    cd[laIdx(0, 0)] = LA_ME; cd[laIdx(1, 1)] = LA_ME;
    const ck: number[] = [];
    for (let i = 0; i < 64; i++) { ck.push(0); }
    ck[laIdx(0, 0)] = LA_ME; ck[laIdx(2, 1)] = LA_ME;
    const cs: number[] = [];
    for (let i = 0; i < 64; i++) { cs.push(0); }
    cs[laIdx(0, 0)] = LA_ME;
    const t3: boolean = laConnected(cd, LA_ME) && !laConnected(ck, LA_ME) && laConnected(cs, LA_ME) && laGroups(ck, LA_ME).length === 2;
    const bw: number[] = [];
    for (let i = 0; i < 64; i++) { bw.push(0); }
    bw[laIdx(0, 0)] = LA_ME; bw[laIdx(0, 3)] = LA_ME;
    const mw: LaMove[] = laMovesFrom(bw, LA_ME, laIdx(0, 0));
    let winOk: boolean = false;
    for (let i = 0; i < mw.length; i++) { if (laAfter(bw, LA_ME, mw[i]) === 1) { winOk = true; } }
    const bd: number[] = [];
    for (let i = 0; i < 64; i++) { bd.push(0); }
    bd[laIdx(0, 0)] = LA_ME; bd[laIdx(1, 1)] = LA_ME; bd[laIdx(0, 2)] = LA_AI; bd[laIdx(7, 7)] = LA_AI;
    const drawOk: boolean = laAfter(bd, LA_ME, { from: laIdx(0, 0), to: laIdx(0, 2), cap: 1 }) === 0;
    const bl: number[] = [];
    for (let i = 0; i < 64; i++) { bl.push(0); }
    bl[laIdx(0, 0)] = LA_ME; bl[laIdx(7, 0)] = LA_ME; bl[laIdx(0, 2)] = LA_AI; bl[laIdx(7, 7)] = LA_AI;
    const loseOk: boolean = laAfter(bl, LA_ME, { from: laIdx(0, 0), to: laIdx(0, 2), cap: 1 }) === -1;
    const be: number[] = [];
    for (let i = 0; i < 64; i++) { be.push(0); }
    const scE: LaSc = { nodes: 0, t0: Date.now(), limit: 100000, aborted: false };
    const nomoveOk: boolean = laNegamax(be, LA_ME, 1, -LA_INF, LA_INF, scE) <= -(LA_MATE - 10);
    const t4: boolean = winOk && drawOk && loseOk && nomoveOk;
    const t5: boolean = laHintsOf(0) === 3 && laHintsOf(1) === 2 && laHintsOf(2) === 1
      && laScoreOf(1, 0) === 100 && laScoreOf(1, 2) === 90 && laScoreOf(3, 0) === 40
      && laScoreOf(2, 0) === 20 && laScoreOf(2, 5) === 20;
    const aiWin: LaMove = laChoose(bw, LA_ME, 1, new LaRng(1));
    const aiWinOk: boolean = aiWin.from >= 0 && laAfter(bw, LA_ME, aiWin) === 1;
    const tdl: number[] = [];
    for (let i = 0; i < 64; i++) { tdl.push(0); }
    tdl[laIdx(0, 0)] = LA_ME; tdl[laIdx(0, 2)] = LA_ME; tdl[laIdx(7, 7)] = LA_AI; tdl[laIdx(3, 3)] = LA_AI;
    const tdm: LaMove[] = laAllMoves(tdl, LA_ME);
    const aiA: LaMove = laChoose(tdl, LA_ME, 1, new LaRng(7));
    const aiB: LaMove = laChoose(tdl, LA_ME, 1, new LaRng(7));
    let legalA: boolean = aiA.from >= 0;
    let inList: boolean = false;
    for (let i = 0; i < tdm.length; i++) { if (tdm[i].from === aiA.from && tdm[i].to === aiA.to) { inList = true; } }
    const t6: boolean = aiWinOk && legalA && inList && aiA.from === aiB.from && aiA.to === aiB.to;
    const base: boolean = t1 && t2 && t3 && t4 && t5 && t6;
    setTimeout(() => {
      const r22: LaSim = laSimMatch(22, 0, 0, LA_MAXPLY);
      const t7: boolean = r22.ok && r22.plies >= 1;
      const simTxt: string = '22:' + String(r22.winner) + '@' + String(r22.plies) + ' ';
      setTimeout(() => {
        const rA: LaSim = laSimMatch(33, 0, 0, LA_MAXPLY);
        setTimeout(() => {
          const rB: LaSim = laSimMatch(33, 0, 0, LA_MAXPLY);
          const t8: boolean = rA.ok && rB.ok && rA.plies === rB.plies && rA.winner === rB.winner;
          this.testing = false;
          this.reset();
          const all: boolean = base && t7 && t8;
          console.info('LOATEST self=' + (all ? 'PASS' : 'FAIL')
            + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4)
            + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8)
            + ' sims=' + simTxt + '33:' + String(rB.winner) + '@' + String(rB.plies));
        }, 60);
      }, 60);
    }, 60);
  }

  // ───────── 界面 ─────────

  build() {
    Stack() {
      Scroll() {
        Column({ space: Space.xs }) {
          Row({ space: Space.xs }) {
            Image($r('app.media.gico_lines_of_action')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
            Text(TG('行动线')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(1)
            Text(TG2('第 {0} 步', this.movesMade + 1)).fontSize(FontSize.xs).fontColor(this.skSoft()).maxLines(1)
          }
          .width('100%').justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)

          Text(TG('让全部棋子连成一片，先连通者胜！')).fontSize(FontSize.sm).fontColor(this.accentInk()).textAlign(TextAlign.Center).width('100%').maxLines(2)

          Row({ space: Space.xs }) {
            Text(TG('你') + ' ' + String(this.myCount())).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(this.skInk()).layoutWeight(1).maxLines(1)
            Text(TG('连成一片即胜')).fontSize(FontSize.xxs).fontColor(this.skSoft()).layoutWeight(1).textAlign(TextAlign.Center).maxLines(1)
            Text(TG('电脑') + ' ' + String(this.aiCount())).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(this.skInk()).layoutWeight(1).textAlign(TextAlign.End).maxLines(1)
          }
          .width('100%')

          Text(this.statusLine()).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.accentInk()).textAlign(TextAlign.Center).maxLines(2).width('100%')
          Text(this.msg).fontSize(FontSize.sm).fontColor(this.skInk()).maxLines(3).textAlign(TextAlign.Center).width('100%')

          Column({ space: 3 }) {
            ForEach(this.range(8), (r: number) => {
              Row({ space: 3 }) {
                ForEach(this.range(8), (c: number) => {
                  Button(this.cellGlyph(r * 8 + c))
                    .fontSize(FontSize.sm).fontWeight(FontWeight.Bold)
                    .fontColor(this.cellInk(r * 8 + c))
                    .backgroundColor(this.cellBg(r * 8 + c))
                    .border({ width: this.cellBorderW(r * 8 + c), color: this.cellBorderC(r * 8 + c) })
                    .width(40).height(40).padding(0)
                    .enabled(!this.over && (this.turn === 0 || this.board[r * 8 + c] === LA_ME))
                    .onClick(() => { this.onCell(r * 8 + c); })
                }, (c: number) => 'lc' + String(r) + '_' + String(c) + '_' + String(this.tickN))
              }
              .justifyContent(FlexAlign.Center)
            }, (r: number) => 'lr' + String(r) + '_' + String(this.tickN))
          }
          .width('100%')

          Row({ space: Space.xs }) {
            Button(TG('提示') + ' (' + String(this.hintsLeft) + ')').fontSize(FontSize.sm).fontWeight(FontWeight.Bold).padding({ left: 2, right: 2 })
              .backgroundColor(this.theme.surfaceAlt).fontColor(this.skInk()).height(38).layoutWeight(1)
              .enabled(this.hintTapEnabled())
              .onClick(() => { this.hint(); })
            Button(TG('重开')).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).backgroundColor(this.theme.surfaceAlt).fontColor(this.skInk()).height(38).layoutWeight(1)
              .onClick(() => { Haptics.tap(); this.aiTimer += 1; this.reset(); })
          }
          .width('100%')

          Button(TG('怎么玩') + (this.showHelp ? ' ▴' : ' ▾')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF').backgroundColor(Palette.violet).height(30).padding({ left: 10, right: 10 })
            .onClick(() => { Haptics.tick(); this.showHelp = !this.showHelp; })

          if (this.showHelp) {
            Text(TG('规则：8×8 棋盘。你执黑子占上、下两行（各 6 枚，四角为空），电脑执白子占左、右两列（各 6 枚），黑先。每步沿横/竖/斜直线移动一子：步数 = 该整条线上全部棋子数（敌我皆计，含自身），必须走满；可越过己子、不可越过敌子，落到敌子上即吃掉它。谁的棋子先全部 8 邻接连成一片谁胜（只剩 1 子也算连通）；一步使双方同时连通判和。无合法着法判负，三次重复或连续 50 回合无吃子判和。'))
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
