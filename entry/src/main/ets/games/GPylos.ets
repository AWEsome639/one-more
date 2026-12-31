/**
 * #453 层叠棋 Pylos（双人抽象棋，原创 ArkTS 实现）
 *
 * 规则（本应用明确边界）：
 *   · 棋盘 30 位分 4 层：L0 底层 4×4(0..15)、L1 3×3(16..24)、L2 2×2(25..28)、L3 塔顶 29。
 *     位置 (L,r,c) 的支撑为 L-1 层的 (r,c),(r,c+1),(r+1,c),(r+1,c+1)；上层位置需四支撑均有球才可放。
 *   · 双方各 15 颗球：你=浅色(1)、电脑=深色(2)。Pylos 后手占优（2025 强解证后手必胜），本应用让电脑先行（turn=1），你执后手；三档 AI：简单随机/普通贪心/困难 3 层搜索，玩家后手均有争胜空间。
 *   · 每回合二选一：放球（储备-1，放到可放空位）或 抬升（己方某球在该层属于己方同色 2×2 方块、该球未被上层球压住、该 2×2 正上方为空 → 抬到正上方一层；
 *     若落点再与三颗己方球组成己方 2×2 且再上层为空，可继续抬同一颗球；一次动作可停在任一可达层，到 L3 即胜）。
 *   · 放到或抬到 L3 塔顶立即获胜；轮到一方无球可放且无合法抬升 → 该方判负（nomove）。
 *   · 提示 3/2/1 次；撤销每步快照；胜 = max(20, 100 − 5×提示 − 10×撤销)，负 = 20。
 *   · AI：0 简单随机；1 普通一步贪心（静态评估）；2 困难 alpha-beta 3 层 + 节点上限 6000。仅用公开信息。
 *   · 日志 PYL_START/PLACE/LIFT/UNDO/HINT/END、PYLTEST。自测 t1..t8 轻量，不做整局模拟（pylPlayAiGame 仅供离线镜像）。
 */
import { FontSize, Space, Palette, Theme } from '../core/Design';
import { Skin } from '../core/Skin';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';

const PYL_CELLS: number = 30;
const PYL_TOP: number = 29;
const PYL_RESERVE: number = 15;
const PYL_WIN: number = 100000000;
const PYL_INF: number = 1000000000;
const PYL_NODE_CAP: number = 6000;

function pylSize(level: number): number { return 4 - level; }
function pylBase(level: number): number { return level === 0 ? 0 : (level === 1 ? 16 : (level === 2 ? 25 : 29)); }
function pylLevelOf(cell: number): number { return cell < 16 ? 0 : (cell < 25 ? 1 : (cell < 29 ? 2 : 3)); }
function pylIdx(level: number, r: number, c: number): number { return pylBase(level) + r * pylSize(level) + c; }
function pylRowOf(cell: number): number { const l: number = pylLevelOf(cell); return Math.floor((cell - pylBase(l)) / pylSize(l)); }
function pylColOf(cell: number): number { const l: number = pylLevelOf(cell); return (cell - pylBase(l)) % pylSize(l); }
function pylHintsOf(diff: number): number { return diff <= 0 ? 3 : (diff === 1 ? 2 : 1); }

interface PylMove { kind: number; from: number; to: number; }
interface PylState { cells: number[]; reserve: number[]; turn: number; winner: number; reason: number; moves: number; }
interface PylSim { winner: number; reason: number; moves: number; you: number; ai: number; }

function pylCopy(st: PylState): PylState { return { cells: st.cells.slice(), reserve: [st.reserve[0], st.reserve[1]], turn: st.turn, winner: st.winner, reason: st.reason, moves: st.moves }; }
function pylInitial(): PylState { const cells: number[] = []; for (let i = 0; i < PYL_CELLS; i++) { cells.push(0); } return { cells: cells, reserve: [PYL_RESERVE, PYL_RESERVE], turn: 1, winner: -1, reason: 0, moves: 0 }; }
function pylColorOf(turn: number): number { return turn === 0 ? 1 : 2; }
function pylIn(arr: number[], x: number): boolean { for (let i = 0; i < arr.length; i++) { if (arr[i] === x) { return true; } } return false; }

/** 位置是否可放球（空 且 L0 或四支撑均有球） */
function pylCanPlace(cells: number[], cell: number): boolean {
  if (cells[cell] !== 0) { return false; }
  const L: number = pylLevelOf(cell);
  if (L === 0) { return true; }
  const r: number = pylRowOf(cell); const c: number = pylColOf(cell);
  const s: number = pylSize(L - 1);
  const a: number = pylIdx(L - 1, r, c); const b: number = pylIdx(L - 1, r, c + 1);
  const d: number = pylIdx(L - 1, r + 1, c); const e: number = pylIdx(L - 1, r + 1, c + 1);
  return cells[a] !== 0 && cells[b] !== 0 && cells[d] !== 0 && cells[e] !== 0;
}

/** 该球是否被上层已放的球压住（任一以它为支撑的上层位置非空） */
function pylCovered(cells: number[], cell: number): boolean {
  const L: number = pylLevelOf(cell);
  if (L >= 3) { return false; }
  const r: number = pylRowOf(cell); const c: number = pylColOf(cell);
  const up: number = pylSize(L + 1);
  for (let rr = r - 1; rr <= r; rr++) {
    for (let cc = c - 1; cc <= c; cc++) {
      if (rr < 0 || cc < 0 || rr >= up || cc >= up) { continue; }
      if (cells[pylIdx(L + 1, rr, cc)] !== 0) { return true; }
    }
  }
  return false;
}

function pylLiftDfs(cells: number[], cur: number, who: number, L: number, acc: number[]): void {
  const r: number = pylRowOf(cur); const c: number = pylColOf(cur);
  const lim: number = pylSize(L) - 2;
  for (let sr = r - 1; sr <= r; sr++) {
    for (let sc = c - 1; sc <= c; sc++) {
      if (sr < 0 || sc < 0 || sr > lim || sc > lim) { continue; }
      const a: number = pylIdx(L, sr, sc); const b: number = pylIdx(L, sr, sc + 1);
      const d: number = pylIdx(L, sr + 1, sc); const e: number = pylIdx(L, sr + 1, sc + 1);
      if (cells[a] !== who || cells[b] !== who || cells[d] !== who || cells[e] !== who) { continue; }
      const t: number = pylIdx(L + 1, sr, sc);
      if (cells[t] !== 0) { continue; }
      const nx: number[] = cells.slice(); nx[cur] = 0; nx[t] = who;
      if (!pylIn(acc, t)) { acc.push(t); }
      if (L + 1 < 3 && !pylCovered(nx, t)) { pylLiftDfs(nx, t, who, L + 1, acc); }
    }
  }
}

/** 该球可抬升到的目标格（按可达顺序 L+1 起，含连抬到 L3）；不可抬则空数组 */
function pylLiftDests(cells: number[], cell: number, who: number): number[] {
  const out: number[] = [];
  if (cells[cell] !== who) { return out; }
  const L: number = pylLevelOf(cell);
  if (L > 2 || pylCovered(cells, cell)) { return out; }
  pylLiftDfs(cells, cell, who, L, out);
  return out;
}

function pylLegalMoves(st: PylState): PylMove[] {
  const out: PylMove[] = [];
  if (st.winner >= 0) { return out; }
  const color: number = pylColorOf(st.turn);
  if (st.reserve[st.turn] > 0) {
    for (let cell = 0; cell < PYL_CELLS; cell++) { if (pylCanPlace(st.cells, cell)) { out.push({ kind: 0, from: -1, to: cell }); } }
  }
  for (let cell = 0; cell < PYL_CELLS; cell++) {
    if (st.cells[cell] !== color) { continue; }
    const ds: number[] = pylLiftDests(st.cells, cell, color);
    for (let i = 0; i < ds.length; i++) { out.push({ kind: 1, from: cell, to: ds[i] }); }
  }
  return out;
}

function pylApply(st: PylState, mv: PylMove): PylState {
  if (st.winner >= 0) { return st; }
  const color: number = pylColorOf(st.turn);
  const ns: PylState = pylCopy(st);
  if (mv.kind === 0) {
    if (st.reserve[st.turn] <= 0 || !pylCanPlace(st.cells, mv.to)) { return st; }
    ns.cells[mv.to] = color; ns.reserve[st.turn] = st.reserve[st.turn] - 1;
  } else {
    if (st.cells[mv.from] !== color) { return st; }
    if (!pylIn(pylLiftDests(st.cells, mv.from, color), mv.to)) { return st; }
    ns.cells[mv.from] = 0; ns.cells[mv.to] = color;
  }
  ns.moves = st.moves + 1;
  if (mv.to === PYL_TOP) { ns.winner = st.turn; ns.reason = 1; return ns; }
  ns.turn = 1 - st.turn;
  if (pylLegalMoves(ns).length === 0) { ns.winner = 1 - ns.turn; ns.reason = 2; }
  return ns;
}

/** 静态评估（AI=颜色 2 视角）：2×2 方块分层加权（含 3 缺 1）+ 上层占位 + 储备差 */
function pylEval(cells: number[], reserve: number[]): number {
  let sc: number = 0;
  for (let L = 0; L <= 2; L++) {
    const w: number = L === 0 ? 14 : (L === 1 ? 34 : 90);
    const lim: number = pylSize(L) - 1;
    for (let sr = 0; sr < lim; sr++) {
      for (let sc2 = 0; sc2 < lim; sc2++) {
        const a: number = pylIdx(L, sr, sc2); const b: number = pylIdx(L, sr, sc2 + 1);
        const d: number = pylIdx(L, sr + 1, sc2); const e: number = pylIdx(L, sr + 1, sc2 + 1);
        let o2: number = 0; let o1: number = 0;
        o2 = (cells[a] === 2 ? 1 : 0) + (cells[b] === 2 ? 1 : 0) + (cells[d] === 2 ? 1 : 0) + (cells[e] === 2 ? 1 : 0);
        o1 = (cells[a] === 1 ? 1 : 0) + (cells[b] === 1 ? 1 : 0) + (cells[d] === 1 ? 1 : 0) + (cells[e] === 1 ? 1 : 0);
        if (o2 === 4) { sc += w; } else if (o2 === 3) { sc += Math.floor(w / 5); }
        if (o1 === 4) { sc -= w; } else if (o1 === 3) { sc -= Math.floor(w / 5); }
      }
    }
  }
  for (let i = 16; i < 29; i++) {
    if (cells[i] === 2) { sc += (i < 25 ? 10 : 28); } else if (cells[i] === 1) { sc -= (i < 25 ? 10 : 28); }
  }
  const cw: number[] = [0, 1, 1, 0, 1, 3, 3, 1, 1, 3, 3, 1, 0, 1, 1, 0];
  for (let i = 0; i < 16; i++) { if (cells[i] === 2) { sc += cw[i]; } else if (cells[i] === 1) { sc -= cw[i]; } }
  sc += (reserve[1] - reserve[0]) * 14;
  return sc;
}

function pylEvalFor(cells: number[], reserve: number[], whoMax: number): number {
  const e: number = pylEval(cells, reserve);
  return whoMax === 1 ? e : -e;
}

function pylSearch(cells: number[], reserve: number[], turn: number, whoMax: number, depth: number, alpha: number, beta: number, nodes: number[]): number {
  nodes[0] = nodes[0] + 1;
  const tmp: PylState = { cells: cells, reserve: [reserve[0], reserve[1]], turn: turn, winner: -1, reason: 0, moves: 0 };
  const moves: PylMove[] = pylLegalMoves(tmp);
  if (moves.length === 0) { return turn === whoMax ? -PYL_WIN : PYL_WIN; }
  if (nodes[0] > PYL_NODE_CAP) { return pylEvalFor(cells, reserve, whoMax); }
  if (turn === whoMax) {
    let best: number = -PYL_INF; let al: number = alpha;
    for (let i = 0; i < moves.length; i++) {
      const ns: PylState = pylApply(tmp, moves[i]);
      let s: number = 0;
      if (ns.winner >= 0) { s = ns.winner === whoMax ? (PYL_WIN - 100) : -(PYL_WIN - 100); }
      else if (depth <= 1) { s = pylEvalFor(ns.cells, ns.reserve, whoMax); }
      else { s = pylSearch(ns.cells, ns.reserve, ns.turn, whoMax, depth - 1, al, beta, nodes); }
      if (s > best) { best = s; }
      if (best > al) { al = best; }
      if (beta <= al) { break; }
    }
    return best;
  }
  let worst: number = PYL_INF; let bt: number = beta;
  for (let i = 0; i < moves.length; i++) {
    const ns2: PylState = pylApply(tmp, moves[i]);
    let s2: number = 0;
    if (ns2.winner >= 0) { s2 = ns2.winner === whoMax ? (PYL_WIN - 100) : -(PYL_WIN - 100); }
    else if (depth <= 1) { s2 = pylEvalFor(ns2.cells, ns2.reserve, whoMax); }
    else { s2 = pylSearch(ns2.cells, ns2.reserve, ns2.turn, whoMax, depth - 1, alpha, bt, nodes); }
    if (s2 < worst) { worst = s2; }
    if (worst < bt) { bt = worst; }
    if (bt <= alpha) { break; }
  }
  return worst;
}

function pylAiMove(st: PylState, diff: number, salt: number): PylMove {
  const moves: PylMove[] = pylLegalMoves(st);
  if (moves.length === 0) { return { kind: -1, from: -1, to: -1 }; }
  if (diff <= 0) { return moves[(salt * 7 + 3) % moves.length]; }
  const whoMax: number = st.turn;
  let bestMove: PylMove = moves[0]; let bestScore: number = -PYL_INF - 1;
  for (let i = 0; i < moves.length; i++) {
    const ns: PylState = pylApply(st, moves[i]);
    let s: number = 0;
    if (ns.winner >= 0) { s = ns.winner === whoMax ? (PYL_WIN + 50) : -(PYL_WIN + 50); }
    else if (diff === 1) { s = pylEvalFor(ns.cells, ns.reserve, whoMax); if (ns.reserve[ns.turn] > 0 && pylCanPlace(ns.cells, 29)) { s -= (PYL_WIN - 200); } }
    else { const nodes: number[] = [0]; s = pylSearch(ns.cells, ns.reserve, ns.turn, whoMax, 2, -PYL_INF, PYL_INF, nodes); }
    if (s > bestScore) { bestScore = s; bestMove = moves[i]; }
  }
  return bestMove;
}

function pylHint(st: PylState, diff: number): PylMove {
  if (diff <= 0) { return pylAiMove(st, 1, 1); }
  return pylAiMove(st, diff, 1);
}

/** 离线整场自对弈（仅供 JS 镜像调参；不在设备自测里调用） */
function pylPlayAiGame(d0: number, d1: number, seed: number): PylSim {
  let st: PylState = pylInitial();
  let salt: number = seed;
  let guard: number = 0;
  while (st.winner < 0 && guard < 600) {
    guard += 1;
    salt = (salt * 1103515245 + 12345) % 2147483647;
    const mv: PylMove = pylAiMove(st, st.turn === 0 ? d0 : d1, salt + guard);
    if (mv.kind < 0) { break; }
    st = pylApply(st, mv);
  }
  return { winner: st.winner, reason: st.reason, moves: st.moves, you: st.reserve[0], ai: st.reserve[1] };
}

@Component
export struct GPylos {
  @StorageProp('lang') langCode: string = 'zh';
  @StorageProp('skin') private skinRev: string = 'classic';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private cells: number[] = [];
  @State private resYou: number = 15;
  @State private resAi: number = 15;
  @State private turnV: number = 0;
  @State private winnerV: number = -1;
  @State private over: boolean = false;
  @State private sel: number = -1;
  @State private dests: number[] = [];
  @State private hintCell: number = -1;
  @State private hintDest: number = -1;
  @State private hintsLeft: number = 2;
  @State private hintsUsed: number = 0;
  @State private undos: number = 0;
  @State private undoCount: number = 0;
  @State private msg: string = '';
  @State private showHelp: boolean = false;
  @State private tickN: number = 0;

  private st: PylState = pylInitial();
  private undoStack: PylState[] = [];
  private diff: number = 1;
  private aiSalt: number = 1;
  private startedAt: number = 0;
  private testing: boolean = false;

  aboutToAppear(): void { LanRace.noteStart(); this.reset(); setTimeout(() => { this.runSelfTest(); }, 80); }
  onRestart(): void { this.reset(); }

  private skInk(): string { return Skin.inkColor(this.theme.ink); }
  private skSoft(): string { return Skin.inkSoftColor(this.theme.inkSoft); }
  private cardsDark(): boolean { return Skin.isDarkBg(Skin.surfaceBg(this.theme.surface)); }
  private accentInk(): string { return this.cardsDark() ? '#FDBA74' : '#B45309'; }
  private range(n: number): number[] { const out: number[] = []; for (let i = 0; i < n; i++) { out.push(i); } return out; }
  private fill(t: string, a0: string, a1: string): string { return t.split('{0}').join(a0).split('{1}').join(a1); }
  private sync(): void {
    this.cells = this.st.cells.slice();
    this.resYou = this.st.reserve[0]; this.resAi = this.st.reserve[1];
    this.turnV = this.st.turn; this.winnerV = this.st.winner;
    this.over = this.st.winner >= 0;
    this.tickN += 1;
  }
  private applyState(ns: PylState): void { this.st = ns; this.sync(); }

  private statusText(): string {
    if (this.over) { return this.winnerV === 0 ? TG('你赢了！') : TG('你输了'); }
    return this.turnV === 0 ? TG('轮到你：放球或抬升') : TG('电脑思考中…');
  }
  private countsText(): string { return this.fill(TG('你 {0} 子 · 电脑 {1} 子'), String(this.resYou), String(this.resAi)); }
  private posX(cell: number): number { const l: number = pylLevelOf(cell); const c: number = pylColOf(cell); return 58 + c * 52 + l * 26; }
  private posY(cell: number): number { const l: number = pylLevelOf(cell); const r: number = pylRowOf(cell); return 16 + r * 52 + l * 26; }
  private isDest(cell: number): boolean { return pylIn(this.dests, cell); }
  private showRing(cell: number): boolean { if (this.over) { return false; } if (this.cells[cell] !== 0) { return false; } return pylCanPlace(this.st.cells, cell); }
  private hiBlue(): string { return this.cardsDark() ? '#60A5FA' : '#2563EB'; }
  private ballBg(cell: number): string {
    if (this.cells[cell] === 1) { return '#F3E3C3'; }
    return this.cardsDark() ? '#8095BA' : '#334155';
  }
  private ballBorder(cell: number): string {
    if (this.sel === cell || this.hintCell === cell) { return this.sel === cell ? '#F59E0B' : this.hiBlue(); }
    if (this.cells[cell] === 1) { return '#9A7B45'; }
    return this.cardsDark() ? '#E5EAF2' : '#0F172A';
  }
  private ballBorderW(cell: number): number { return (this.sel === cell || this.hintCell === cell) ? 3 : 1; }
  private ringHi(cell: number): boolean { return this.hintCell === cell || this.hintDest === cell || this.isDest(cell); }
  private ringBorder(cell: number): string { if (this.ringHi(cell)) { return this.hiBlue(); } return this.cardsDark() ? '#73FFFFFF' : '#44000000'; }
  private ringBorderW(cell: number): number { return this.ringHi(cell) ? 3 : 1; }
  private ringBg(cell: number): string { return this.ringHi(cell) ? (this.cardsDark() ? '#3360A5FA' : '#222563EB') : (this.cardsDark() ? '#14FFFFFF' : '#08000000'); }

  private reset(): void {
    this.diff = GameDiff.of('pylos');
    this.hintsLeft = pylHintsOf(this.diff); this.hintsUsed = 0; this.undos = 0;
    this.sel = -1; this.dests = []; this.hintCell = -1; this.hintDest = -1;
    this.showHelp = false; this.undoStack = []; this.undoCount = 0;
    this.aiSalt = (Date.now() % 100000) + 1;
    this.startedAt = Date.now();
    this.applyState(pylInitial());
    this.msg = TG('请点击空位放球。');
    console.info('PYL_START diff=' + String(this.diff) + ' hints=' + String(this.hintsLeft) + ' starter=ai');
    if (this.st.turn === 1) { this.aiTurn(); }
  }

  private clearSel(): void { this.sel = -1; this.dests = []; }
  private clearHint(): void { this.hintCell = -1; this.hintDest = -1; }

  private onCellTap(cell: number): void {
    if (this.over || this.turnV !== 0) { return; }
    this.clearHint();
    if (this.cells[cell] === 1) {
      if (this.sel === cell) { this.clearSel(); return; }
      const ds: number[] = pylLiftDests(this.st.cells, cell, 1);
      if (ds.length === 0) { this.clearSel(); this.msg = TG('这枚球暂时不能抬升。'); Haptics.tick(); return; }
      this.sel = cell; this.dests = ds; this.msg = TG('选中了这枚球：再点高亮空位抬升。'); Haptics.tick();
      return;
    }
    if (this.cells[cell] === 0) {
      if (this.sel >= 0) {
        if (this.isDest(cell)) { this.doLift(this.sel, cell); }
        else { this.msg = TG('不能放在这里。'); }
        return;
      }
      if (pylCanPlace(this.st.cells, cell)) { this.doPlace(cell); }
    }
  }

  private afterMove(ns: PylState): void {
    if (ns.winner >= 0) { this.finish(ns); return; }
    if (ns.turn === 1) { this.aiTurn(); }
  }

  private doPlace(cell: number): void {
    if (this.undoStack.length >= 200) { this.undoStack.shift(); }
    this.undoStack.push(pylCopy(this.st)); this.undoCount = this.undoStack.length;
    const ns: PylState = pylApply(this.st, { kind: 0, from: -1, to: cell });
    this.clearSel();
    this.applyState(ns);
    console.info('PYL_PLACE who=you cell=' + String(cell) + ' level=' + String(pylLevelOf(cell)) + ' r=' + String(pylRowOf(cell)) + ' c=' + String(pylColOf(cell)) + ' reserve=' + String(ns.reserve[0]));
    this.msg = TG('放好了。');
    Haptics.tap();
    this.afterMove(ns);
  }

  private doLift(from: number, to: number): void {
    if (this.undoStack.length >= 200) { this.undoStack.shift(); }
    this.undoStack.push(pylCopy(this.st)); this.undoCount = this.undoStack.length;
    const ns: PylState = pylApply(this.st, { kind: 1, from: from, to: to });
    this.clearSel();
    this.applyState(ns);
    console.info('PYL_LIFT who=you from=' + String(from) + ' to=' + String(to) + ' levels=' + String(pylLevelOf(to) - pylLevelOf(from)));
    this.msg = TG('抬升了！');
    Haptics.tap();
    this.afterMove(ns);
  }

  private aiTurn(): void {
    if (this.over || this.st.turn !== 1) { return; }
    this.msg = TG('电脑思考中…');
    setTimeout(() => { if (!this.over && this.st.turn === 1) { this.aiStep(); } }, 420);
  }

  private aiStep(): void {
    this.aiSalt = this.aiSalt + 1;
    const mv: PylMove = pylAiMove(this.st, this.diff, this.aiSalt);
    if (mv.kind < 0) { const nsx: PylState = pylCopy(this.st); nsx.winner = 0; nsx.reason = 2; this.applyState(nsx); this.finish(nsx); return; }
    const ns: PylState = pylApply(this.st, mv);
    if (mv.kind === 0) {
      console.info('PYL_PLACE who=ai cell=' + String(mv.to) + ' level=' + String(pylLevelOf(mv.to)) + ' r=' + String(pylRowOf(mv.to)) + ' c=' + String(pylColOf(mv.to)) + ' reserve=' + String(ns.reserve[1]));
    } else {
      console.info('PYL_LIFT who=ai from=' + String(mv.from) + ' to=' + String(mv.to) + ' levels=' + String(pylLevelOf(mv.to) - pylLevelOf(mv.from)));
    }
    this.applyState(ns);
    if (ns.winner >= 0) { this.finish(ns); return; }
    this.msg = TG('请点击空位放球。');
    Haptics.tick();
  }

  private finish(ns: PylState): void {
    const w: number = ns.winner; const r: number = ns.reason;
    let m: string = '';
    if (w === 0) { m = r === 1 ? TG('你抢先占住了塔顶！') : TG('电脑没有可走的步，你赢了！'); }
    else { m = r === 1 ? TG('电脑占住了塔顶。') : TG('没有可走的步，你输了。'); }
    this.msg = m + ' ' + TG('已到终局，点击「重开」再来一局。');
    console.info('PYL_END winner=' + (w === 0 ? 'you' : 'ai') + ' reason=' + (r === 1 ? 'summit' : 'nomove') + ' moves=' + String(ns.moves) + ' hints=' + String(this.hintsUsed) + ' undos=' + String(this.undos));
    LanRace.noteDone();
    if (!this.testing) {
      const score: number = w === 0 ? Math.max(20, 100 - 5 * this.hintsUsed - 10 * this.undos) : 20;
      this.onFinish({ gameId: 'pylos', solved: w === 0, score: score, durationMs: Date.now() - this.startedAt });
    }
  }

  private undo(): void {
    if (this.over || this.turnV !== 0 || this.undoStack.length === 0) { return; }
    const prev: PylState = this.undoStack.pop() as PylState;
    this.undoCount = this.undoStack.length;
    this.undos += 1;
    this.clearSel(); this.clearHint();
    this.applyState(pylCopy(prev));
    this.msg = TG('已撤销一步。');
    console.info('PYL_UNDO undos=' + String(this.undos) + ' left=' + String(this.undoStack.length));
    Haptics.tick();
  }

  private hintNow(): void {
    if (this.over || this.turnV !== 0) { return; }
    if (this.hintsLeft <= 0) { this.msg = TG('提示次数用完了，靠你自己啦！'); this.tickN += 1; Haptics.tick(); return; }
    this.hintsLeft -= 1; this.hintsUsed += 1;
    const mv: PylMove = pylHint(this.st, this.diff);
    this.clearSel();
    if (mv.kind === 0) {
      this.hintCell = mv.to; this.hintDest = -1; this.msg = TG('建议：放这里。');
      console.info('PYL_HINT kind=place cell=' + String(mv.to) + ' hintsLeft=' + String(this.hintsLeft));
    } else {
      this.hintCell = mv.from; this.hintDest = mv.to; this.msg = TG('建议：抬升这枚球。');
      console.info('PYL_HINT kind=lift from=' + String(mv.from) + ' to=' + String(mv.to) + ' hintsLeft=' + String(this.hintsLeft));
    }
    Haptics.tick();
  }

  build() {
    Stack() {
      Scroll() {
        Column({ space: Space.xs }) {
          Row({ space: Space.xs }) {
            Image($r('app.media.gico_pylos')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
            Text(TG('层叠棋')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(1)
          }.width('100%').justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)

          Text(TG('把球一层层叠上金字塔，抢先占住塔顶！')).fontSize(FontSize.sm).fontColor(this.accentInk()).textAlign(TextAlign.Center).width('100%').maxLines(2)

          Row({ space: 6 }) {
            Text(this.statusText()).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.accentInk()).maxLines(1)
            Text('·').fontSize(FontSize.xs).fontColor(this.skSoft()).maxLines(1)
            Text(this.countsText()).fontSize(FontSize.xs).fontColor(this.skSoft()).maxLines(1)
          }.width('100%').justifyContent(FlexAlign.Center)

          Text(this.msg).fontSize(FontSize.sm).fontColor(this.skInk()).maxLines(2).textAlign(TextAlign.Center).width('100%').height(44)

          Row({ space: 4 }) {
            Button(TG('提示') + ' (' + String(this.hintsLeft) + ')').fontSize(FontSize.xs).fontWeight(FontWeight.Bold).padding({ left: 0, right: 0 })
              .backgroundColor(this.theme.surfaceAlt).fontColor(this.skInk()).height(34).layoutWeight(1)
              .enabled(!this.over && this.turnV === 0).onClick(() => { this.hintNow(); })
            Button(TG('撤销')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).padding({ left: 0, right: 0 })
              .backgroundColor(this.theme.surfaceAlt).fontColor(this.skInk()).height(34).layoutWeight(1)
              .enabled(!this.over && this.turnV === 0 && this.undoCount > 0).onClick(() => { this.undo(); })
            Button(TG('重开')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).padding({ left: 0, right: 0 })
              .backgroundColor(this.theme.surfaceAlt).fontColor(this.skInk()).height(34).layoutWeight(1)
              .onClick(() => { Haptics.tap(); this.reset(); })
            Button(TG('怎么玩') + (this.showHelp ? ' ▴' : ' ▾')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).padding({ left: 0, right: 0 })
              .fontColor('#FFFFFF').backgroundColor(Palette.violet).height(34).layoutWeight(1)
              .onClick(() => { Haptics.tick(); this.showHelp = !this.showHelp; })
          }.width('100%')

          Stack() {
            ForEach(this.range(PYL_CELLS), (cell: number) => {
              if (this.cells[cell] === 0) {
                if (this.showRing(cell)) {
                  Button('').width(44).height(44).padding(0).borderRadius(22)
                    .backgroundColor(this.ringBg(cell)).border({ width: this.ringBorderW(cell), color: this.ringBorder(cell) })
                    .position({ x: this.posX(cell), y: this.posY(cell) })
                    .onClick(() => { this.onCellTap(cell); })
                }
              } else {
                Button('').width(44).height(44).padding(0).borderRadius(22)
                  .backgroundColor(this.ballBg(cell)).border({ width: this.ballBorderW(cell), color: this.ballBorder(cell) })
                  .position({ x: this.posX(cell), y: this.posY(cell) })
                  .onClick(() => { this.onCellTap(cell); })
              }
            }, (cell: number) => 'c' + String(cell) + '_' + String(this.tickN))
          }.width(316).height(236).backgroundColor(this.cardsDark() ? this.theme.surfaceAlt : this.theme.surface).borderRadius(16).direction(Direction.Ltr)

          if (this.over) {
            Button(TG('重开')).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor('#FFFFFF').backgroundColor('#2563EB').height(40).width('100%').borderRadius(10)
              .onClick(() => { Haptics.tap(); this.reset(); })
          }

          if (this.showHelp) {
            Text(TG('规则：层叠棋在 4 层金字塔上对弈，双方各 15 颗球。每回合二选一：① 从储备放一颗球到空位——上层位置必须由正下方四颗球（2×2）全部支撑才能放；② 抬升——若你在某一层拥有同色 2×2 方块、正上方位置为空，且要抬的球上方没有压着别的球，可把这颗球抬到正上方一层；若落点再与你同色的三颗球组成 2×2 方块且再上一层为空，可继续把同一颗球连抬（每步停在哪层由你决定）。把球放上或抬上塔顶立即获胜；轮到一方既无球可放也无可抬升的球时，该方判负。每用一次提示 −5 分，每撤销一步 −10 分；胜 = max(20, 100 − 5×提示 − 10×撤销)，负 = 20。'))
              .fontSize(FontSize.xxs).fontColor(this.skSoft()).textAlign(TextAlign.Center).maxLines(20)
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

  // ───────── 自测（轻量，不做整局模拟） ─────────
  private runSelfTest(): void {
    this.testing = true;
    const t0: number = Date.now();
    // t1 坐标/层级
    const t1: boolean = pylIdx(0, 0, 0) === 0 && pylIdx(0, 3, 3) === 15 && pylIdx(1, 0, 2) === 18 && pylIdx(1, 2, 2) === 24 && pylIdx(2, 1, 1) === 28 && pylIdx(3, 0, 0) === 29 && pylLevelOf(15) === 0 && pylLevelOf(16) === 1 && pylLevelOf(25) === 2 && pylLevelOf(29) === 3 && pylRowOf(24) === 2 && pylColOf(24) === 2;
    // t2 初始可放 / 支撑
    const st0: PylState = pylInitial();
    const m2: PylMove[] = pylLegalMoves(st0);
    const c2: number[] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
    c2[0] = 1; c2[1] = 1; c2[4] = 1; c2[5] = 1;
    const c2b: number[] = c2.slice(); c2b[5] = 0;
    const t2: boolean = st0.turn === 1 && m2.length === 16 && m2[0].kind === 0 && m2[0].to === 0 && m2[15].to === 15 && pylCanPlace(c2, 16) === true && pylCanPlace(c2b, 16) === false && pylCanaPlaceHelper(c2, 20) === false;
    // t3 抬升基本/压住/异色
    const d3a: number[] = pylLiftDests(c2, 0, 1);
    const c3b: number[] = c2.slice(); c3b[16] = 2;
    const d3b: number[] = pylLiftDests(c3b, 0, 1);
    const c3c: number[] = c2.slice(); c3c[1] = 2;
    const d3c: number[] = pylLiftDests(c3c, 0, 1);
    const c3d: number[] = c2.slice(); c3d[17] = 1;
    const d3d: number[] = pylLiftDests(c3d, 5, 1);
    const d3e: number[] = pylLiftDests(c2, 5, 1);
    const t3: boolean = d3a.length === 1 && d3a[0] === 16 && d3b.length === 0 && d3c.length === 0 && d3d.length === 0 && d3e.length === 1 && d3e[0] === 16;
    // t4 连抬 L0->L1->L2->L3
    const c4: number[] = [];
    for (let i = 0; i < PYL_CELLS; i++) { c4.push(0); }
    c4[0] = 1; c4[1] = 1; c4[4] = 1; c4[5] = 1; c4[17] = 1; c4[19] = 1; c4[20] = 1; c4[26] = 1; c4[27] = 1; c4[28] = 1;
    const d4: number[] = pylLiftDests(c4, 0, 1);
    const t4: boolean = d4.length === 3 && d4[0] === 16 && d4[1] === 25 && d4[2] === 29;
    // t5 放球上塔顶胜
    const c5: number[] = [];
    for (let i = 0; i < PYL_CELLS; i++) { c5.push(i < 29 ? (i % 2 === 0 ? 1 : 2) : 0); }
    const st5: PylState = { cells: c5, reserve: [1, 0], turn: 0, winner: -1, reason: 0, moves: 0 };
    const m5: PylMove[] = pylLegalMoves(st5);
    let placeTop: boolean = false;
    for (let i = 0; i < m5.length; i++) { if (m5[i].kind === 0 && m5[i].to === 29) { placeTop = true; } }
    const r5: PylState = pylApply(st5, { kind: 0, from: -1, to: 29 });
    const t5: boolean = placeTop && r5.winner === 0 && r5.reason === 1 && r5.cells[29] === 1 && r5.reserve[0] === 0;
    // t6 抬球上塔顶胜（回收源位）
    const st6: PylState = { cells: c4, reserve: [0, 0], turn: 0, winner: -1, reason: 0, moves: 0 };
    const r6: PylState = pylApply(st6, { kind: 1, from: 0, to: 29 });
    const t6: boolean = r6.winner === 0 && r6.reason === 1 && r6.cells[29] === 1 && r6.cells[0] === 0 && r6.cells[16] === 0;
    // t7 无步可走判负（AI 放最后一子后玩家无储备无抬升）
    const c7: number[] = [];
    for (let i = 0; i < PYL_CELLS; i++) { c7.push(i < 28 ? (i % 2 === 0 ? 1 : 2) : 0); }
    const st7: PylState = { cells: c7, reserve: [0, 1], turn: 1, winner: -1, reason: 0, moves: 0 };
    const m7: PylMove[] = pylLegalMoves(st7);
    const r7: PylState = pylApply(st7, m7[0]);
    const t7: boolean = m7.length === 1 && m7[0].kind === 0 && m7[0].to === 28 && r7.winner === 1 && r7.reason === 2;
    // t8 AI 三档都能选到唯一制胜放顶（且困难档同输入确定性）
    const ast8: PylState = { cells: c5, reserve: [0, 1], turn: 1, winner: -1, reason: 0, moves: 0 };
    const e8: PylMove = pylAiMove(ast8, 0, 1);
    const n8: PylMove = pylAiMove(ast8, 1, 1);
    const h8: PylMove = pylAiMove(ast8, 2, 1);
    const h8b: PylMove = pylAiMove(ast8, 2, 1);
    const w8: PylState = pylApply(ast8, h8);
    const t8: boolean = e8.kind === 0 && e8.to === 29 && n8.kind === 0 && n8.to === 29 && h8.kind === 0 && h8.to === 29 && h8b.to === h8.to && w8.winner === 1 && w8.reason === 1;
    const ok: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8;
    console.info('PYLTEST self=' + (ok ? 'PASS' : 'FAIL') + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4) + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8) + ' ms=' + String(Date.now() - t0));
    this.testing = false;
  }
}

function pylCanaPlaceHelper(cells: number[], cell: number): boolean { return pylCanPlace(cells, cell); }
