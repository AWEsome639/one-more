/**
 * #454 彩塔棋 Kamisado（双人抽象棋，原创 ArkTS 实现）
 *
 * 规则（本应用明确边界）：
 *   · 8×8 棋盘，cell = row*8 + col（row 0 顶、row 7 底）；颜色 color(row,col) = (row+col)%8，
 *     色序 0 棕 1 绿 2 红 3 黄 4 粉 5 紫 6 蓝 7 橙（每行每列 8 色各出现一次）。
 *   · 双方各 8 座塔、每色一座：玩家=金顶塔（owner 0）初始在 row 7 各列（塔 id 0..7，颜色 (7+col)%8）；
 *     电脑=黑顶塔（owner 1）初始在 row 0 各列（塔 id 8..15，颜色 col%8）。
 *   · 官方规则黑塔先手：本应用电脑先行（turn=1, forced=-1 自由），第一手可任选己方塔；
 *     之后每次必须移动与对手上一步落点格颜色相同的那座己方塔（forced=0..7）。
 *   · 移动：玩家塔向前（row 减 1）方向 {(-1,-1),(-1,0),(-1,1)}，电脑塔向前（row 加 1）{(1,-1),(1,0),(1,1)}，
 *     沿直线移动任意格，不能穿过或停在别的塔上。
 *   · 到达对方底线（玩家到 row 0 / 电脑到 row 7）立即获胜（reason=1 goal）；
 *     若新行动方被强制颜色的塔没有任何合法移动，该方立即判负（reason=2 blocked）。
 *     势能 Φ=Σ玩家(7−row)+Σ电脑(row) 每步严格增加 ≥1 且上限 112 → 无和棋、必然终止。
 *   · 提示 3/2/1 次（每用 −5 分）；撤销为逐手快照（每撤销一步 −10 分）；胜 = max(20, 100 − 5×提示 − 10×撤销)，负 = 20。
 *   · AI：0 简单随机；1 普通一步贪心（评估 + 防对手下一步到达底线）；2 困难 alpha-beta 深度 5（根 + 4 层）+ 节点上限 12000。仅用公开信息。
 *   · 日志 KAM_START/MOVE/HINT/UNDO/END、KAMTEST。自测 t1..t8 轻量，不做整局模拟（kamPlayAiGame 仅供离线镜像）。
 */
import { FontSize, Space, Palette, Theme } from '../core/Design';
import { Skin } from '../core/Skin';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';

const KAM_CELLS: number = 64;
const KAM_TOWERS: number = 16;
const KAM_WIN: number = 100000000;
const KAM_INF: number = 1000000000;
const KAM_NODE_CAP: number = 12000;
const KAM_CELL_VP: number = 42;
const KAM_TOWER_VP: number = 32;
const KAM_COL: string[] = ['#8D6E63', '#66BB6A', '#EF5350', '#FDD835', '#F48FB1', '#AB47BC', '#42A5F5', '#FB8C00'];
const KAM_CNAME: string[] = ['彩塔棋·棕', '彩塔棋·绿', '彩塔棋·红', '彩塔棋·黄', '彩塔棋·粉', '彩塔棋·紫', '彩塔棋·蓝', '彩塔棋·橙'];

interface KamMove { id: number; from: number; to: number; }
interface KamState { pos: number[]; turn: number; forced: number; winner: number; reason: number; moves: number; }
interface KamSim { winner: number; reason: number; moves: number; }

function kamRow(cell: number): number { return Math.floor(cell / 8); }
function kamCol(cell: number): number { return cell % 8; }
function kamColorOfCell(cell: number): number { return (kamRow(cell) + kamCol(cell)) % 8; }
function kamTowerColor(id: number): number { return id < 8 ? (7 + id) % 8 : (id - 8) % 8; }
function kamOwner(id: number): number { return id < 8 ? 0 : 1; }
function kamTowerOfColor(owner: number, color: number): number { return owner === 0 ? (color + 1) % 8 : 8 + color; }
function kamHintsOf(diff: number): number { return diff <= 0 ? 3 : (diff === 1 ? 2 : 1); }

function kamOcc(pos: number[], cell: number): number {
  for (let i = 0; i < KAM_TOWERS; i++) { if (pos[i] === cell) { return i; } }
  return -1;
}

function kamInitial(): KamState {
  const pos: number[] = [];
  for (let i = 0; i < 8; i++) { pos.push(56 + i); }
  for (let i = 0; i < 8; i++) { pos.push(i); }
  return { pos: pos, turn: 1, forced: -1, winner: -1, reason: 0, moves: 0 };
}

function kamCopy(st: KamState): KamState {
  return { pos: st.pos.slice(), turn: st.turn, forced: st.forced, winner: st.winner, reason: st.reason, moves: st.moves };
}

function kamLegalMoves(st: KamState): KamMove[] {
  const out: KamMove[] = [];
  if (st.winner >= 0) { return out; }
  const owner: number = st.turn;
  const ids: number[] = [];
  if (st.forced >= 0) { ids.push(kamTowerOfColor(owner, st.forced)); }
  else { for (let i = 0; i < 8; i++) { ids.push(owner === 0 ? i : 8 + i); } }
  const dr: number = owner === 0 ? -1 : 1;
  for (let k = 0; k < ids.length; k++) {
    const id: number = ids[k];
    const from: number = st.pos[id];
    const r0: number = kamRow(from);
    const c0: number = kamCol(from);
    for (let d = -1; d <= 1; d++) {
      let r: number = r0 + dr;
      let c: number = c0 + d;
      while (r >= 0 && r < 8 && c >= 0 && c < 8) {
        const cell: number = r * 8 + c;
        if (kamOcc(st.pos, cell) >= 0) { break; }
        out.push({ id: id, from: from, to: cell });
        r += dr;
        c += d;
      }
    }
  }
  return out;
}

function kamApply(st: KamState, mv: KamMove): KamState {
  const ns: KamState = kamCopy(st);
  ns.pos[mv.id] = mv.to;
  ns.moves = st.moves + 1;
  const owner: number = kamOwner(mv.id);
  const goalRow: number = owner === 0 ? 0 : 7;
  ns.turn = 1 - owner;
  ns.forced = kamColorOfCell(mv.to);
  if (kamRow(mv.to) === goalRow) { ns.winner = owner; ns.reason = 1; return ns; }
  const nxt: KamMove[] = kamLegalMoves(ns);
  if (nxt.length === 0) { ns.winner = owner; ns.reason = 2; return ns; }
  return ns;
}

function kamEval(pos: number[], whoMax: number): number {
  let p0: number = 0; let p1: number = 0; let best0: number = 0; let best1: number = 0;
  for (let i = 0; i < 8; i++) {
    const a0: number = 7 - kamRow(pos[i]);
    p0 += a0; if (a0 > best0) { best0 = a0; }
    const a1: number = kamRow(pos[8 + i]);
    p1 += a1; if (a1 > best1) { best1 = a1; }
  }
  let s: number = (p0 - p1) * 10 + (best0 - best1) * 26;
  if (best0 === 6) { s += 40; }
  if (best1 === 6) { s -= 40; }
  return whoMax === 0 ? s : -s;
}

function kamHasGoalMove(ns: KamState): boolean {
  const om: KamMove[] = kamLegalMoves(ns);
  const goalRow: number = ns.turn === 0 ? 0 : 7;
  for (let i = 0; i < om.length; i++) { if (kamRow(om[i].to) === goalRow) { return true; } }
  return false;
}

function kamGreedyScore(st: KamState, mv: KamMove): number {
  const ns: KamState = kamApply(st, mv);
  if (ns.winner >= 0) { return ns.winner === st.turn ? (KAM_WIN - (400 - ns.moves)) : -(KAM_WIN - (400 - ns.moves)); }
  let s: number = kamEval(ns.pos, st.turn);
  if (kamHasGoalMove(ns)) { s -= (KAM_WIN - 600); }
  return s;
}

function kamBetter(x: KamMove, y: KamMove, owner: number): boolean {
  const rx: number = kamRow(x.to); const ry: number = kamRow(y.to);
  return owner === 0 ? rx < ry : rx > ry;
}

function kamSortMoves(moves: KamMove[], owner: number): KamMove[] {
  const a: KamMove[] = moves.slice();
  for (let i = 1; i < a.length; i++) {
    const x: KamMove = a[i]; let j: number = i - 1;
    while (j >= 0 && kamBetter(x, a[j], owner)) { a[j + 1] = a[j]; j--; }
    a[j + 1] = x;
  }
  return a;
}

function kamSearch(pos: number[], turn: number, forced: number, whoMax: number, depth: number, alpha: number, beta: number, nodes: number[]): number {
  nodes[0] = nodes[0] + 1;
  const tmp: KamState = { pos: pos, turn: turn, forced: forced, winner: -1, reason: 0, moves: 0 };
  const moves: KamMove[] = kamLegalMoves(tmp);
  if (moves.length === 0) { return turn === whoMax ? -KAM_WIN : KAM_WIN; }
  if (nodes[0] > KAM_NODE_CAP) { return kamEval(pos, whoMax); }
  const ordered: KamMove[] = kamSortMoves(moves, turn);
  let best: number = turn === whoMax ? -KAM_INF : KAM_INF;
  let al: number = alpha; let be: number = beta;
  for (let i = 0; i < ordered.length; i++) {
    const ns: KamState = kamApply(tmp, ordered[i]);
    let sc: number = 0;
    if (ns.winner >= 0) { sc = ns.winner === whoMax ? (KAM_WIN - (400 - ns.moves)) : -(KAM_WIN - (400 - ns.moves)); }
    else if (depth <= 1) { sc = kamEval(ns.pos, whoMax); }
    else { sc = kamSearch(ns.pos, ns.turn, ns.forced, whoMax, depth - 1, al, be, nodes); }
    if (turn === whoMax) { if (sc > best) { best = sc; } if (best > al) { al = best; } }
    else { if (sc < best) { best = sc; } if (best < be) { be = best; } }
    if (al >= be) { break; }
  }
  return best;
}

function kamAiMove(st: KamState, diff: number, salt: number): KamMove {
  const moves: KamMove[] = kamLegalMoves(st);
  if (moves.length === 0) { return { id: -1, from: -1, to: -1 }; }
  if (diff <= 0) {
    const idx: number = ((salt * 7 + 3) % moves.length + moves.length) % moves.length;
    return moves[idx];
  }
  const owner: number = st.turn;
  const ordered: KamMove[] = kamSortMoves(moves, owner);
  if (diff === 1) {
    let best: number = -KAM_INF - 1; let bm: KamMove = ordered[0];
    for (let i = 0; i < ordered.length; i++) {
      const sc: number = kamGreedyScore(st, ordered[i]);
      if (sc > best) { best = sc; bm = ordered[i]; }
    }
    return bm;
  }
  const nodes: number[] = [0];
  let best: number = -KAM_INF - 1; let bm: KamMove = ordered[0];
  let al: number = -KAM_INF;
  for (let i = 0; i < ordered.length; i++) {
    const ns: KamState = kamApply(st, ordered[i]);
    let sc: number = 0;
    if (ns.winner >= 0) { sc = ns.winner === owner ? (KAM_WIN - (400 - ns.moves)) : -(KAM_WIN - (400 - ns.moves)); }
    else { sc = kamSearch(ns.pos, ns.turn, ns.forced, owner, 4, al, KAM_INF, nodes); }
    if (sc > best) { best = sc; bm = ordered[i]; }
    if (best > al) { al = best; }
  }
  return bm;
}

function kamHint(st: KamState, diff: number): KamMove {
  if (diff <= 0) { return kamAiMove(st, 1, 1); }
  return kamAiMove(st, diff, 1);
}

/** 离线整场自对弈（仅镜像用；自测不调用） */
function kamPlayAiGame(d0: number, d1: number, seed: number): KamSim {
  let st: KamState = kamInitial();
  let salt: number = seed;
  let guard: number = 0;
  while (st.winner < 0 && guard < 300) {
    guard++;
    salt = (salt * 1103515245 + 12345) % 2147483647;
    const mv: KamMove = kamAiMove(st, st.turn === 0 ? d0 : d1, salt + guard);
    if (mv.id < 0) { break; }
    st = kamApply(st, mv);
  }
  return { winner: st.winner, reason: st.reason, moves: st.moves };
}

@Component
export struct GKamisado {
  @StorageProp('lang') langCode: string = 'zh';
  @StorageProp('skin') private skinRev: string = 'classic';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private pos: number[] = [];
  @State private turnV: number = 0;
  @State private forcedV: number = -1;
  @State private winnerV: number = -1;
  @State private over: boolean = false;
  @State private sel: number = -1;
  @State private dests: number[] = [];
  @State private hintFrom: number = -1;
  @State private hintTo: number = -1;
  @State private hintsLeft: number = 2;
  @State private hintsUsed: number = 0;
  @State private undos: number = 0;
  @State private undoCount: number = 0;
  @State private movesDone: number = 0;
  @State private msg: string = '';
  @State private showHelp: boolean = false;
  @State private tickN: number = 0;

  private st: KamState = kamInitial();
  private undoStack: KamState[] = [];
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
  private fill(t: string, a0: string): string { return t.split('{0}').join(a0); }
  private colorName(c: number): string { return TG(KAM_CNAME[c]); }
  private playerPrompt(): string {
    if (this.forcedV < 0) { return TG('请点击你想移动的塔。'); }
    return this.fill(TG('请移动{0}塔。'), this.colorName(this.forcedV));
  }
  private sync(): void {
    this.pos = this.st.pos.slice();
    this.turnV = this.st.turn; this.forcedV = this.st.forced;
    this.winnerV = this.st.winner; this.over = this.st.winner >= 0;
    this.movesDone = this.st.moves;
    this.tickN += 1;
  }
  private applyState(ns: KamState): void { this.st = ns; this.sync(); }
  private statusText(): string {
    if (this.over) { return this.winnerV === 0 ? TG('你赢了！') : TG('你输了'); }
    if (this.turnV === 1) { return TG('电脑思考中…'); }
    if (this.forcedV < 0) { return TG('轮到你：任选一座塔'); }
    return this.fill(TG('轮到你：移动{0}塔'), this.colorName(this.forcedV));
  }
  private countsText(): string { return this.fill(TG('彩塔棋·步数 {0}'), String(this.movesDone)); }
  private occAt(cell: number): number { return kamOcc(this.pos, cell); }
  private isDest(cell: number): boolean { return this.dests.indexOf(cell) >= 0; }
  private cellHi(cell: number): boolean {
    if (this.sel >= 0 && this.pos[this.sel] === cell) { return true; }
    if (this.isDest(cell)) { return true; }
    if (this.hintTo === cell) { return true; }
    return false;
  }
  private twX(id: number): number { return kamCol(this.pos[id]) * KAM_CELL_VP + (KAM_CELL_VP - KAM_TOWER_VP) / 2; }
  private twY(id: number): number { return kamRow(this.pos[id]) * KAM_CELL_VP + (KAM_CELL_VP - KAM_TOWER_VP) / 2; }
  private towerStroke(id: number): string { return kamOwner(id) === 0 ? '#F59E0B' : '#111827'; }
  private towerDot(id: number): string { return kamOwner(id) === 0 ? '#FFFFFF' : '#0B1220'; }

  private clearSel(): void { this.sel = -1; this.dests = []; }
  private clearHint(): void { this.hintFrom = -1; this.hintTo = -1; }

  private reset(): void {
    this.diff = GameDiff.of('kamisado');
    this.hintsLeft = kamHintsOf(this.diff); this.hintsUsed = 0; this.undos = 0;
    this.clearSel(); this.clearHint();
    this.showHelp = false; this.undoStack = []; this.undoCount = 0;
    this.aiSalt = (Date.now() % 100000) + 1;
    this.startedAt = Date.now();
    this.applyState(kamInitial());
    this.msg = TG('电脑思考中…');
    console.info('KAM_START diff=' + String(this.diff) + ' hints=' + String(this.hintsLeft) + ' starter=ai');
    if (this.st.turn === 1) { this.aiTurn(); }
  }

  private onCellTap(cell: number): void {
    if (this.over || this.turnV !== 0) { return; }
    const occ: number = this.occAt(cell);
    if (this.sel >= 0) {
      if (this.isDest(cell)) { this.doMove(this.sel, cell); return; }
      if (occ === this.sel) { this.clearSel(); this.clearHint(); this.msg = this.playerPrompt(); return; }
      if (occ >= 0 && kamOwner(occ) === 0) {
        if (this.forcedV >= 0 && kamTowerColor(occ) !== this.forcedV) { this.msg = TG('这枚塔现在不能移动。'); Haptics.tick(); return; }
        const ds: number[] = this.destsOf(occ);
        if (ds.length === 0) { this.msg = TG('这枚塔现在不能移动。'); Haptics.tick(); return; }
        this.clearHint(); this.sel = occ; this.dests = ds; this.msg = TG('请点击高亮的落点。'); Haptics.tick(); return;
      }
      this.msg = occ >= 0 ? TG('这枚塔现在不能移动。') : TG('这里不能落脚。');
      Haptics.tick();
      return;
    }
    if (occ < 0) { this.msg = this.playerPrompt(); return; }
    if (kamOwner(occ) !== 0) { this.msg = TG('这枚塔现在不能移动。'); Haptics.tick(); return; }
    if (this.forcedV >= 0 && kamTowerColor(occ) !== this.forcedV) { this.msg = TG('这枚塔现在不能移动。'); Haptics.tick(); return; }
    const ds: number[] = this.destsOf(occ);
    if (ds.length === 0) { this.msg = TG('这枚塔现在不能移动。'); Haptics.tick(); return; }
    this.clearHint(); this.sel = occ; this.dests = ds; this.msg = TG('请点击高亮的落点。'); Haptics.tick();
  }

  private destsOf(id: number): number[] {
    const ms: KamMove[] = kamLegalMoves(this.st);
    const ds: number[] = [];
    for (let i = 0; i < ms.length; i++) { if (ms[i].id === id) { ds.push(ms[i].to); } }
    return ds;
  }

  private doMove(id: number, to: number): void {
    if (this.over || this.turnV !== 0) { return; }
    const from: number = this.st.pos[id];
    this.undoStack.push(kamCopy(this.st));
    this.undoCount = this.undoStack.length;
    const ns: KamState = kamApply(this.st, { id: id, from: from, to: to });
    this.clearSel(); this.clearHint();
    this.applyState(ns);
    console.info('KAM_MOVE who=you from=' + String(from) + ' to=' + String(to) + ' color=' + String(kamColorOfCell(to)) + ' turn=' + String(ns.turn) + ' forced=' + String(ns.forced));
    this.msg = TG('走了一步。');
    Haptics.tick();
    if (this.st.winner >= 0) { this.finish(); return; }
    this.aiTurn();
  }

  private aiTurn(): void {
    this.msg = TG('电脑思考中…');
    setTimeout(() => { if (!this.over && this.st.turn === 1) { this.aiStep(); } }, 420);
  }

  private aiStep(): void {
    const mv: KamMove = kamAiMove(this.st, this.diff, this.aiSalt + this.st.moves * 13 + 1);
    if (mv.id < 0) { return; }
    const from: number = this.st.pos[mv.id];
    const ns: KamState = kamApply(this.st, mv);
    this.clearSel(); this.clearHint();
    this.applyState(ns);
    console.info('KAM_MOVE who=ai from=' + String(from) + ' to=' + String(mv.to) + ' color=' + String(kamColorOfCell(mv.to)) + ' turn=' + String(ns.turn) + ' forced=' + String(ns.forced));
    if (this.st.winner >= 0) { this.finish(); return; }
    this.msg = this.playerPrompt();
  }

  private undo(): void {
    if (this.over || this.turnV !== 0 || this.undoStack.length === 0) { return; }
    const prev: KamState = this.undoStack.pop() as KamState;
    this.undoCount = this.undoStack.length;
    this.undos += 1;
    this.clearSel(); this.clearHint();
    this.applyState(kamCopy(prev));
    this.msg = this.playerPrompt();
    console.info('KAM_UNDO undos=' + String(this.undos) + ' left=' + String(this.undoStack.length));
    Haptics.tick();
  }

  private hintNow(): void {
    if (this.over || this.turnV !== 0) { return; }
    if (this.hintsLeft <= 0) { this.msg = TG('提示次数用完了，靠你自己啦！'); this.tickN += 1; Haptics.tick(); return; }
    const mv: KamMove = kamHint(this.st, this.diff);
    if (mv.id < 0) { return; }
    this.hintsLeft -= 1; this.hintsUsed += 1;
    this.sel = mv.id; this.dests = [mv.to]; this.hintFrom = mv.from; this.hintTo = mv.to;
    this.msg = this.fill(TG('建议：把{0}塔走到高亮格。'), this.colorName(kamTowerColor(mv.id)));
    console.info('KAM_HINT from=' + String(mv.from) + ' to=' + String(mv.to) + ' tower=' + String(kamTowerColor(mv.id)) + ' hintsLeft=' + String(this.hintsLeft));
    Haptics.tick();
  }

  private finish(): void {
    const w: number = this.st.winner; const r: number = this.st.reason;
    let m: string = '';
    if (r === 1) { m = w === 0 ? TG('你的塔到达了对面底线，赢了！') : TG('电脑的塔到达了对面底线。'); }
    else if (w === 0) { m = this.fill(TG('电脑被强制走{0}塔，却无路可走，你赢了！'), this.colorName(this.st.forced)); }
    else { m = this.fill(TG('你被强制走{0}塔，却无路可走，输了。'), this.colorName(this.st.forced)); }
    this.msg = m + ' ' + TG('已到终局，点击「重开」再来一局。');
    console.info('KAM_END winner=' + (w === 0 ? 'you' : 'ai') + ' reason=' + (r === 1 ? 'goal' : 'blocked') + ' moves=' + String(this.st.moves) + ' hints=' + String(this.hintsUsed) + ' undos=' + String(this.undos));
    LanRace.noteDone();
    if (!this.testing) {
      const score: number = w === 0 ? Math.max(20, 100 - 5 * this.hintsUsed - 10 * this.undos) : 20;
      this.onFinish({ gameId: 'kamisado', solved: w === 0, score: score, durationMs: Date.now() - this.startedAt });
    }
  }

  build() {
    Stack() {
      Scroll() {
        Column({ space: Space.xs }) {
          Row({ space: Space.xs }) {
            Image($r('app.media.gico_kamisado')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
            Text(TG('彩塔棋')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(1)
          }.width('100%').justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)

          Text(TG('彩色棋盘上，让你的塔抢先走到对面底线！')).fontSize(FontSize.sm).fontColor(this.accentInk()).textAlign(TextAlign.Center).width('100%').maxLines(2)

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
            ForEach(this.range(64), (cell: number) => {
              Button('').type(ButtonType.Normal).width(KAM_CELL_VP).height(KAM_CELL_VP).padding(0).borderRadius(0)
                .backgroundColor(KAM_COL[kamColorOfCell(cell)])
                .border({ width: this.cellHi(cell) ? 4 : 1, color: this.cellHi(cell) ? '#00E5FF' : '#33000000' })
                .position({ x: kamCol(cell) * KAM_CELL_VP, y: kamRow(cell) * KAM_CELL_VP })
                .onClick(() => { this.onCellTap(cell); })
            }, (cell: number) => 'k' + String(cell) + '_' + String(this.tickN))
            ForEach(this.range(16), (id: number) => {
              Stack() {
                Circle().width(KAM_TOWER_VP).height(KAM_TOWER_VP).fill(KAM_COL[kamTowerColor(id)]).stroke(this.towerStroke(id)).strokeWidth(4)
                Circle().width(7).height(7).fill(this.towerDot(id))
              }.width(KAM_TOWER_VP).height(KAM_TOWER_VP).alignContent(Alignment.Center)
                .position({ x: this.twX(id), y: this.twY(id) })
                .hitTestBehavior(HitTestMode.None)
            }, (id: number) => 't' + String(id) + '_' + String(this.pos.length > id ? this.pos[id] : 0) + '_' + String(this.tickN))
          }.width(KAM_CELL_VP * 8).height(KAM_CELL_VP * 8).backgroundColor(this.theme.surface).borderRadius(10).clip(true).direction(Direction.Ltr)

          if (this.over) {
            Button(TG('重开')).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor('#FFFFFF').backgroundColor('#2563EB').height(40).width('100%').borderRadius(12)
              .onClick(() => { Haptics.tap(); this.reset(); })
          }

          if (this.showHelp) {
            Text(TG('规则：彩塔棋在 8×8 的彩色棋盘上对弈，每方 8 座塔，每座塔有自己的一种颜色（共 8 色：棕、绿、红、黄、粉、紫、蓝、橙），棋盘每一行和每一列都恰好出现这 8 种颜色。电脑的黑顶塔先行，第一手可任选一座己方塔；此后轮到谁，谁就必须移动与对手上一步落点格颜色相同的那座己方塔。每次把选中的塔沿正前、左前或右前方向直线移动任意格，不能穿过或停在别的塔上。先把任意一座塔走到对面底线的一方立即获胜；若一方被要求移动的塔没有任何可走的位置，该方立即判负。每用一次提示 −5 分，每撤销一步 −10 分；胜 = max(20, 100 − 5×提示 − 10×撤销)，负 = 20。'))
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
    // t1 颜色拉丁方 / 塔色映射
    const t1: boolean = kamColorOfCell(0) === 0 && kamColorOfCell(7) === 7 && kamColorOfCell(8) === 1 && kamColorOfCell(63) === 6 && kamColorOfCell(56) === 7 && kamRow(63) === 7 && kamCol(63) === 7 && kamTowerColor(0) === 7 && kamTowerColor(7) === 6 && kamTowerColor(8) === 0 && kamTowerColor(15) === 7 && kamTowerOfColor(0, 7) === 0 && kamTowerOfColor(0, 0) === 1 && kamTowerOfColor(1, 0) === 8 && kamTowerOfColor(1, 7) === 15 && kamOwner(3) === 0 && kamOwner(8) === 1;
    // t2 初始局面与自由着法数（8 塔 × 14）
    const st0: KamState = kamInitial();
    const m2: KamMove[] = kamLegalMoves(st0);
    const t2: boolean = st0.turn === 1 && st0.forced === -1 && st0.pos[0] === 56 && st0.pos[7] === 63 && st0.pos[8] === 0 && st0.pos[15] === 7 && m2.length === 102 && m2[0].id === 8 && m2[0].from === 0 && m2[0].to === 8 && kamTowerColor(8) === kamColorOfCell(st0.pos[8]) && kamTowerColor(15) === kamColorOfCell(st0.pos[15]) && kamTowerColor(0) === kamColorOfCell(st0.pos[0]);
    // t3 强制颜色只允许该色塔（玩家红塔 id 3）
    const st3: KamState = { pos: st0.pos.slice(), turn: 0, forced: 2, winner: -1, reason: 0, moves: 0 };
    const m3: KamMove[] = kamLegalMoves(st3);
    let ok3: boolean = m3.length === 13 && m3[0].from === 59 && m3[0].to === 50;
    for (let i = 0; i < m3.length; i++) { if (m3[i].id !== 3) { ok3 = false; } if (m3[i].to === 3) { ok3 = false; } }
    const t3: boolean = ok3;
    // t4 滑动直线/不越子/三方向（塔在 (4,3)=35）
    const pos4: number[] = st0.pos.slice(); pos4[3] = 35;
    const st4: KamState = { pos: pos4, turn: 0, forced: 2, winner: -1, reason: 0, moves: 0 };
    const m4: KamMove[] = kamLegalMoves(st4);
    let ok4: boolean = m4.length === 9 && m4[0].from === 35 && m4[0].to === 26;
    let has8: boolean = false; let has14: boolean = false; let has28: boolean = false;
    for (let i = 0; i < m4.length; i++) {
      if (m4[i].to === 3 || m4[i].to === 7 || m4[i].to === 35) { ok4 = false; }
      if (m4[i].to === 8) { has8 = true; }
      if (m4[i].to === 14) { has14 = true; }
      if (m4[i].to === 28) { has28 = true; }
    }
    const t4: boolean = ok4 && has8 && has14 && has28;
    // t5 落点颜色成为强制色（电脑 id8 0→9，色 (1+1)=2）
    const ns5: KamState = kamApply(st0, { id: 8, from: 0, to: 9 });
    const t5: boolean = ns5.winner === -1 && ns5.reason === 0 && ns5.turn === 0 && ns5.forced === 2 && ns5.pos[8] === 9 && ns5.pos[0] === 56 && ns5.pos[7] === 63 && ns5.moves === 1;
    // t6 到达对面底线立即胜（玩家到 row0；电脑到 row7）
    const pos6a: number[] = st0.pos.slice(); pos6a[0] = 10; pos6a[10] = 50;
    const st6a: KamState = { pos: pos6a, turn: 0, forced: 7, winner: -1, reason: 0, moves: 3 };
    const r6a: KamState = kamApply(st6a, { id: 0, from: 10, to: 2 });
    const pos6b: number[] = st0.pos.slice(); pos6b[8] = 51; pos6b[3] = 27;
    const st6b: KamState = { pos: pos6b, turn: 1, forced: 0, winner: -1, reason: 0, moves: 5 };
    const r6b: KamState = kamApply(st6b, { id: 8, from: 51, to: 59 });
    const t6: boolean = r6a.winner === 0 && r6a.reason === 1 && r6a.pos[0] === 2 && r6a.moves === 4 && r6b.winner === 1 && r6b.reason === 1 && r6b.pos[8] === 59 && r6b.moves === 6;
    // t7 被强制塔无路可走判负（玩家色 7 塔被困 → 电脑走 27→35 落点色 7）
    const pos7: number[] = [12, 50, 51, 52, 53, 54, 55, 63, 3, 4, 5, 27, 9, 10, 11, 13];
    const st7: KamState = { pos: pos7, turn: 0, forced: 7, winner: -1, reason: 0, moves: 4 };
    const m7: KamMove[] = kamLegalMoves(st7);
    const st7b: KamState = { pos: pos7.slice(), turn: 1, forced: 3, winner: -1, reason: 0, moves: 4 };
    const r7: KamState = kamApply(st7b, { id: 11, from: 27, to: 35 });
    const t7: boolean = m7.length === 0 && r7.winner === 1 && r7.reason === 2 && r7.turn === 0 && r7.forced === 7 && r7.moves === 5 && r7.pos[11] === 35;
    // t8 三档 AI 合法/确定 + 困难与普通找到立即达线胜着
    const pos8: number[] = [0, 1, 2, 3, 4, 5, 6, 7, 48, 9, 10, 11, 12, 13, 14, 15];
    const st8: KamState = { pos: pos8, turn: 1, forced: 0, winner: -1, reason: 0, moves: 0 };
    const e8: KamMove = kamAiMove(st8, 0, 1);
    const n8: KamMove = kamAiMove(st8, 1, 1);
    const h8: KamMove = kamAiMove(st8, 2, 1);
    const h8b: KamMove = kamAiMove(st8, 2, 1);
    const w8: KamState = kamApply(st8, h8);
    const t8: boolean = e8.id === 8 && e8.from === 48 && n8.to === 56 && h8.to === 56 && h8b.to === 56 && w8.winner === 1 && w8.reason === 1 && w8.moves === 1;
    const ok: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8;
    console.info('KAMTEST self=' + (ok ? 'PASS' : 'FAIL') + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4) + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8) + ' ms=' + String(Date.now() - t0));
    this.testing = false;
  }
}
