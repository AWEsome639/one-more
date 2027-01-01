/**
 * #459 六子棋 Connect6（双人抽象棋，原创 ArkTS 实现）
 *
 * 规则（本应用明确边界）：
 *   · 棋盘 13×13（手机快棋版；原版 Connect6 为 19×19，2005 年吴毅成提出）。你执黑先行，电脑执白。
 *   · 黑方第 1 手只放 1 颗黑子；之后双方轮流，每回合各放 2 颗己方棋子：先放第 1 颗，再放第 2 颗
 *     （第 1 颗落下若已达成六连，立即获胜，不再放第 2 颗）。
 *   · 横、竖、斜（两个斜向）任意方向连续同色 ≥6 颗即胜；棋盘下满 169 格仍无人连六为和棋。
 *   · 计分：胜 = max(20, 100 − 5×提示次数 − 10×撤销次数)，负或和 = 20。提示次数：简单 3 / 普通 2 / 困难 1。
 *   · AI 三档（只用公开棋盘，不偷看/不作弊）：0 简单 = 候选区内带盐随机；1 普通 = 一步棋形评分（我方攻势 + 0.9×对手威胁）；
 *     2 困难 = 普通候选取前 14 个、各再看一步对手最强反击（扣 0.95×反击分）后择优。
 *     候选区 = 已有棋子切比雪夫距离 ≤2 的空点；空盘用天元。提示（1~2 颗）给出推荐落点与一句「为什么」。
 *   · 撤销：回退到上一个你的回合开始（连电脑的应手一并回退），每撤销一次 −10 分。
 *   · 日志 C6_START / C6_PLACE / C6_AI / C6_HINT / C6_UNDO / C6_END / C6TEST。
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

const C6_N: number = 13;
const C6_CELLS: number = 169;
const C6_WIN: number = 100000;
const C6_DIRS: number[][] = [[1, 0], [0, 1], [1, 1], [1, -1]];
/** 星位：5 个（索引 r*13+c）：(3,3)(3,9)(9,3)(9,9)(6,6) */
const C6_STARS: number[] = [42, 48, 120, 126, 84];
const C6_LANG_KEYS: string[] = ['ja', 'ko', 'es', 'fr', 'de', 'pt', 'ru', 'it', 'ar', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr'];

interface C6Snap { cells: number[]; moves: number; left: number; }
interface C6Hint { kind: string; cells: number[]; }
interface C6Cand { cell: number; base: number; }

function c6Idx(r: number, c: number): number { return r * C6_N + c; }
function c6Row(i: number): number { return Math.floor(i / C6_N); }
function c6Col(i: number): number { return i % C6_N; }

/** idx 处落 color 子后是否连成 ≥6（四方向） */
function c6WinAt(cells: number[], idx: number, color: number): boolean {
  const r0: number = c6Row(idx);
  const c0: number = c6Col(idx);
  for (let d = 0; d < 4; d++) {
    const dr: number = C6_DIRS[d][0];
    const dc: number = C6_DIRS[d][1];
    let cnt: number = 1;
    let k: number = 1;
    while (true) {
      const r: number = r0 + dr * k;
      const c: number = c0 + dc * k;
      if (r < 0 || r >= C6_N || c < 0 || c >= C6_N) { break; }
      if (cells[c6Idx(r, c)] !== color) { break; }
      cnt++; k++;
    }
    k = 1;
    while (true) {
      const r: number = r0 - dr * k;
      const c: number = c0 - dc * k;
      if (r < 0 || r >= C6_N || c < 0 || c >= C6_N) { break; }
      if (cells[c6Idx(r, c)] !== color) { break; }
      cnt++; k++;
    }
    if (cnt >= 6) { return true; }
  }
  return false;
}

/** 单方向棋形分：total = 落子后这段连子数，open = 两端还空的端数 */
function c6Shape(total: number, open: number): number {
  if (total >= 5) {
    return open >= 2 ? 12000 : (open === 1 ? 3400 : 420);
  }
  if (total === 4) {
    return open >= 2 ? 1400 : (open === 1 ? 260 : 30);
  }
  if (total === 3) {
    return open >= 2 ? 220 : (open === 1 ? 30 : 4);
  }
  if (total === 2) {
    return open >= 2 ? 24 : (open === 1 ? 4 : 1);
  }
  return open >= 2 ? 3 : 1;
}

/** 在空点 idx 落 color 子后的棋形分（只看公开棋盘；≥ C6_WIN = 成六） */
function c6PointScore(cells: number[], idx: number, color: number): number {
  const r0: number = c6Row(idx);
  const c0: number = c6Col(idx);
  let sum: number = 0;
  for (let d = 0; d < 4; d++) {
    const dr: number = C6_DIRS[d][0];
    const dc: number = C6_DIRS[d][1];
    let a: number = 0;
    let b: number = 0;
    let k: number = 1;
    while (true) {
      const r: number = r0 + dr * k;
      const c: number = c0 + dc * k;
      if (r < 0 || r >= C6_N || c < 0 || c >= C6_N) { break; }
      if (cells[c6Idx(r, c)] !== color) { break; }
      a++; k++;
    }
    let open: number = 0;
    const ra: number = r0 + dr * (a + 1);
    const ca: number = c0 + dc * (a + 1);
    if (ra >= 0 && ra < C6_N && ca >= 0 && ca < C6_N && cells[c6Idx(ra, ca)] === 0) { open++; }
    k = 1;
    while (true) {
      const r: number = r0 - dr * k;
      const c: number = c0 - dc * k;
      if (r < 0 || r >= C6_N || c < 0 || c >= C6_N) { break; }
      if (cells[c6Idx(r, c)] !== color) { break; }
      b++; k++;
    }
    const rb: number = r0 - dr * (b + 1);
    const cb: number = c0 - dc * (b + 1);
    if (rb >= 0 && rb < C6_N && cb >= 0 && cb < C6_N && cells[c6Idx(rb, cb)] === 0) { open++; }
    const total: number = 1 + a + b;
    if (total >= 6) { return C6_WIN; }
    sum += c6Shape(total, open);
  }
  const dr0: number = Math.abs(r0 - 6);
  const dc0: number = Math.abs(c0 - 6);
  sum += (6 - (dr0 > dc0 ? dr0 : dc0)) * 2;
  return sum;
}

/** 候选空点：距任一棋子切比雪夫距离 ≤2；空盘用天元 */
function c6Candidates(cells: number[]): number[] {
  const out: number[] = [];
  let any: boolean = false;
  for (let i = 0; i < C6_CELLS; i++) {
    if (cells[i] !== 0) { any = true; break; }
  }
  if (!any) { out.push(c6Idx(6, 6)); return out; }
  for (let i = 0; i < C6_CELLS; i++) {
    if (cells[i] !== 0) { continue; }
    const r: number = c6Row(i);
    const c: number = c6Col(i);
    let near: boolean = false;
    for (let rr = r - 2; rr <= r + 2 && !near; rr++) {
      if (rr < 0 || rr >= C6_N) { continue; }
      for (let cc = c - 2; cc <= c + 2; cc++) {
        if (cc < 0 || cc >= C6_N) { continue; }
        if (cells[c6Idx(rr, cc)] !== 0) { near = true; break; }
      }
    }
    if (near) { out.push(i); }
  }
  if (out.length === 0) {
    for (let i = 0; i < C6_CELLS; i++) {
      if (cells[i] === 0) { out.push(i); }
    }
  }
  return out;
}

/** AI 选点（只用传入棋盘）；返回合法空点（无空点返回 -1） */
function c6Pick(cells: number[], me: number, diff: number, salt: number): number {
  const opp: number = me === 1 ? 2 : 1;
  const cands: number[] = c6Candidates(cells);
  if (cands.length === 0) { return -1; }
  // ① 我能立刻成六 → 直接赢
  for (let i = 0; i < cands.length; i++) {
    if (c6PointScore(cells, cands[i], me) >= C6_WIN) { return cands[i]; }
  }
  // ② 对手下一手就能成六 → 必堵
  let blk: number = -1;
  let blkVal: number = 0;
  for (let i = 0; i < cands.length; i++) {
    const s: number = c6PointScore(cells, cands[i], opp);
    if (s >= C6_WIN && s > blkVal) { blkVal = s; blk = cands[i]; }
  }
  if (blk >= 0) { return blk; }
  if (diff <= 0) {
    const pick: number = Math.abs(Math.floor(salt * 2654435761)) % cands.length;
    return cands[pick];
  }
  const list: C6Cand[] = [];
  for (let i = 0; i < cands.length; i++) {
    const c: number = cands[i];
    const base: number = c6PointScore(cells, c, me) + 0.9 * c6PointScore(cells, c, opp);
    list.push({ cell: c, base: base });
  }
  if (diff === 1) {
    let best: C6Cand = list[0];
    for (let i = 1; i < list.length; i++) {
      if (list[i].base > best.base) { best = list[i]; }
    }
    return best.cell;
  }
  list.sort((a: C6Cand, b: C6Cand): number => { return b.base - a.base; });
  const top: C6Cand[] = [];
  for (let i = 0; i < list.length && i < 14; i++) { top.push(list[i]); }
  let bestCell: number = top[0].cell;
  let bestNet: number = -1e9;
  for (let i = 0; i < top.length; i++) {
    const a: number = top[i].cell;
    const mine: number = c6PointScore(cells, a, me);
    const deny: number = c6PointScore(cells, a, opp);
    cells[a] = me;
    const c2: number[] = c6Candidates(cells);
    let reply: number = 0;
    for (let j = 0; j < c2.length; j++) {
      const s: number = c6PointScore(cells, c2[j], opp);
      if (s > reply) { reply = s; }
    }
    cells[a] = 0;
    const net: number = mine + 0.85 * deny - 0.95 * reply;
    if (net > bestNet) { bestNet = net; bestCell = a; }
  }
  return bestCell;
}

/** 提示：给出 1~2 颗推荐落点 + 一句理由类别（win/block/open4/open3/link） */
function c6HintFor(cells: number[], left: number, diff: number): C6Hint {
  const first: number = c6Pick(cells, 1, diff, 1);
  const out: number[] = [];
  if (first < 0) { return { kind: 'none', cells: out }; }
  const s1: number = c6PointScore(cells, first, 1);
  const o1: number = c6PointScore(cells, first, 2);
  out.push(first);
  let kind: string = 'link';
  if (s1 >= C6_WIN) { kind = 'win'; }
  else if (o1 >= C6_WIN) { kind = 'block'; }
  else if (s1 >= 12000) { kind = 'open4'; }
  else if (s1 >= 220) { kind = 'open3'; }
  if (kind !== 'win' && left > 1) {
    const tmp: number[] = cells.slice();
    tmp[first] = 1;
    const second: number = c6Pick(tmp, 1, diff, 2);
    if (second >= 0) {
      out.push(second);
      if (c6PointScore(tmp, second, 1) >= C6_WIN) { kind = 'win'; }
    }
  }
  return { kind: kind, cells: out };
}

@Component
export struct GConnect6 {
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  @StorageProp('lang') langCode: string = 'zh';
  onFinish: (r: GameResult) => void = () => {};

  @State private cells: number[] = [];
  @State private turn: number = 1;        // 1 = 你（黑） 2 = 电脑（白）
  @State private left: number = 1;        // 本回合还可落几颗
  @State private over: boolean = false;
  @State private winner: number = -1;     // 0 你 / 1 电脑 / 2 和棋
  @State private msg: string = '';
  @State private lastCell: number = -1;
  @State private hintCells: number[] = [];
  @State private hintsLeft: number = 2;
  @State private hintsUsed: number = 0;
  @State private undos: number = 0;
  @State private canUndo: boolean = false;
  @State private showHelp: boolean = false;
  @State private tickN: number = 0;

  private diff: number = 1;
  private moves: number = 0;
  private startedAt: number = 0;
  private testing: boolean = false;
  private aiSalt: number = 1;
  private aiTimer: number = -1;
  private turnStack: C6Snap[] = [];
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
    for (let i = 0; i < C6_CELLS; i++) { a.push(0); }
    return a;
  }

  private range(n: number): number[] {
    const a: number[] = [];
    for (let i = 0; i < n; i++) { a.push(i); }
    return a;
  }

  private emptyCount(cells: number[]): number {
    let n: number = 0;
    for (let i = 0; i < cells.length; i++) {
      if (cells[i] === 0) { n++; }
    }
    return n;
  }

  private reset(): void {
    this.clearTimer();
    LanRace.noteStart();
    this.diff = GameDiff.of('connect6');
    this.hintsLeft = this.diff <= 0 ? 3 : (this.diff === 1 ? 2 : 1);
    this.hintsUsed = 0;
    this.undos = 0;
    this.moves = 0;
    this.turnStack = [];
    this.turnTook = false;
    this.canUndo = false;
    this.aiSalt = (Date.now() % 100000) + 1;
    this.startedAt = Date.now();
    this.cells = this.fresh();
    this.turn = 1;
    this.left = 1;
    this.over = false;
    this.winner = -1;
    this.lastCell = -1;
    this.hintCells = [];
    this.showHelp = false;
    this.msg = TG('请点空位落子');
    this.tickN = this.tickN + 1;
    console.info('C6_START diff=' + String(this.diff) + ' hints=' + String(this.hintsLeft) + ' starter=you');
  }

  private cnt(color: number): number {
    let n: number = 0;
    for (let i = 0; i < this.cells.length; i++) {
      if (this.cells[i] === color) { n++; }
    }
    return n;
  }

  private countsText(): string {
    return TG2('你 {0} 子 · 电脑 {1} 子', String(this.cnt(1)), String(this.cnt(2)));
  }

  private statusText(): string {
    if (this.over) { return TG('已结束'); }
    return this.turn === 1 ? TG('轮到你了') : TG('电脑思考中…');
  }

  private isStar(idx: number): boolean {
    for (let i = 0; i < C6_STARS.length; i++) {
      if (C6_STARS[i] === idx) { return true; }
    }
    return false;
  }

  private isHint(idx: number): boolean {
    for (let i = 0; i < this.hintCells.length; i++) {
      if (this.hintCells[i] === idx) { return true; }
    }
    return false;
  }

  private boardBg(): string { return this.theme.isDark ? '#2A3344' : '#E9D6AE'; }
  private gridColor(): string { return this.theme.isDark ? '#56627A' : '#B6966A'; }
  private stoneDark(): string { return '#1B1F2A'; }
  private stoneDarkEdge(): string { return this.theme.isDark ? '#8793A8' : '#0B0D12'; }
  private stoneLight(): string { return '#F7F4EC'; }
  private stoneLightEdge(): string { return this.theme.isDark ? '#AEB8C8' : '#9AA4B4'; }
  private skInk(): string { return Skin.inkColor(this.theme.ink); }
  private skSoft(): string { return Skin.inkSoftColor(Skin.inkSoftColor(this.theme.inkSoft)); }
  private accentInk(): string { return Skin.inkSoftColor(Palette.primary); }

  private onCellTap(idx: number): void {
    if (this.over || this.turn !== 1 || this.cells[idx] !== 0) { return; }
    if (!this.turnTook) {
      if (this.turnStack.length >= 80) { this.turnStack.shift(); }
      const snap: C6Snap = { cells: this.cells.slice(), moves: this.moves, left: this.left };
      this.turnStack.push(snap);
      this.turnTook = true;
      this.canUndo = false;
    }
    const next: number[] = this.cells.slice();
    next[idx] = 1;
    this.cells = next;
    this.moves = this.moves + 1;
    this.lastCell = idx;
    this.hintCells = [];
    this.tickN = this.tickN + 1;
    Haptics.tap();
    console.info('C6_PLACE who=you cell=' + String(idx) + ' r=' + String(c6Row(idx)) + ' c=' + String(c6Col(idx)) + ' left=' + String(this.left - 1));
    if (c6WinAt(next, idx, 1)) { this.finish(0, 'six'); return; }
    if (this.emptyCount(next) === 0) { this.finish(2, 'full'); return; }
    const rest: number = this.left - 1;
    if (rest > 0) {
      this.left = rest;
      this.msg = TG('再放一颗子');
      return;
    }
    this.turn = 2;
    this.left = 2;
    this.startAi();
  }

  private startAi(): void {
    if (this.over) { return; }
    this.msg = TG('电脑思考中…');
    this.tickN = this.tickN + 1;
    this.clearTimer();
    this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiOne(); }, 360);
  }

  private aiOne(): void {
    if (this.over || this.turn !== 2) { return; }
    this.aiSalt = this.aiSalt + 1;
    const pick: number = c6Pick(this.cells, 2, this.diff, this.aiSalt);
    if (pick < 0) { this.finish(2, 'full'); return; }
    const next: number[] = this.cells.slice();
    next[pick] = 2;
    this.cells = next;
    this.moves = this.moves + 1;
    this.lastCell = pick;
    this.tickN = this.tickN + 1;
    console.info('C6_AI cell=' + String(pick) + ' r=' + String(c6Row(pick)) + ' c=' + String(c6Col(pick)) + ' left=' + String(this.left - 1));
    Haptics.tick();
    if (c6WinAt(next, pick, 2)) { this.finish(1, 'six'); return; }
    if (this.emptyCount(next) === 0) { this.finish(2, 'full'); return; }
    const rest: number = this.left - 1;
    if (rest > 0) {
      this.left = rest;
      this.clearTimer();
      this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiOne(); }, 360);
      return;
    }
    this.turn = 1;
    this.left = 2;
    this.turnTook = false;
    this.canUndo = this.turnStack.length > 0;
    this.msg = TG('请点空位落子');
    this.tickN = this.tickN + 1;
  }

  private finish(w: number, reason: string): void {
    this.clearTimer();
    this.over = true;
    this.winner = w;
    this.turn = 1;
    this.hintCells = [];
    this.msg = w === 0 ? TG('你赢了') : (w === 1 ? TG('你输了') : TG('平局'));
    this.tickN = this.tickN + 1;
    console.info('C6_END winner=' + (w === 0 ? 'you' : (w === 1 ? 'ai' : 'draw')) + ' reason=' + reason + ' moves=' + String(this.moves) + ' hints=' + String(this.hintsUsed) + ' undos=' + String(this.undos));
    LanRace.noteDone();
    if (!this.testing) {
      const score: number = w === 0 ? Math.max(20, 100 - 5 * this.hintsUsed - 10 * this.undos) : 20;
      this.onFinish({ gameId: 'connect6', solved: w === 0, score: score, durationMs: Date.now() - this.startedAt });
    }
  }

  private undo(): void {
    if (this.over || this.turn !== 1 || !this.canUndo || this.turnStack.length === 0) { return; }
    const snap: C6Snap = this.turnStack.pop() as C6Snap;
    this.cells = snap.cells.slice();
    this.moves = snap.moves;
    this.left = snap.left;
    this.turn = 1;
    this.turnTook = false;
    this.undos = this.undos + 1;
    this.canUndo = this.turnStack.length > 0;
    this.lastCell = -1;
    this.hintCells = [];
    this.msg = TG('已撤销');
    this.tickN = this.tickN + 1;
    Haptics.tick();
    console.info('C6_UNDO undos=' + String(this.undos) + ' left=' + String(this.turnStack.length));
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
    const h: C6Hint = c6HintFor(this.cells, this.left, this.diff);
    this.hintCells = h.cells;
    if (h.kind === 'win') { this.msg = TG('这里放能连成六子，直接赢！'); }
    else if (h.kind === 'block') { this.msg = TG('对手下一手就成六了，先堵这里。'); }
    else if (h.kind === 'open4') { this.msg = TG('这里能做出活四，两头都能成六。'); }
    else if (h.kind === 'open3') { this.msg = TG('这里能连出三子留两头，占住先机。'); }
    else { this.msg = TG('这里能连两子，又顺手卡住对手。'); }
    this.tickN = this.tickN + 1;
    console.info('C6_HINT kind=' + h.kind + ' cells=' + h.cells.join(',') + ' hintsLeft=' + String(this.hintsLeft));
    Haptics.tick();
  }

  private helpLines(): string[] {
    const h: HowTo | null = howToOf('connect6');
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
      if (ok) { pass = pass + 1; } else { console.info('C6TEST FAIL ' + tag); }
    };
    const a: number[] = this.fresh();
    for (let c = 0; c < 6; c++) { a[c6Idx(3, c)] = 1; }
    chk(c6WinAt(a, c6Idx(3, 5), 1), 'h6');
    chk(c6WinAt(a, c6Idx(3, 0), 1), 'h6b');
    const b5: number[] = this.fresh();
    for (let c = 0; c < 5; c++) { b5[c6Idx(4, c)] = 1; }
    chk(!c6WinAt(b5, c6Idx(4, 4), 1), 'five');
    const v: number[] = this.fresh();
    for (let r = 0; r < 6; r++) { v[c6Idx(r, 2)] = 2; }
    chk(c6WinAt(v, c6Idx(5, 2), 2), 'v6');
    const d1: number[] = this.fresh();
    for (let k = 0; k < 6; k++) { d1[c6Idx(k, k)] = 1; }
    chk(c6WinAt(d1, c6Idx(4, 4), 1), 'diag1');
    const d2: number[] = this.fresh();
    for (let k = 0; k < 6; k++) { d2[c6Idx(k, 5 - k)] = 2; }
    chk(c6WinAt(d2, c6Idx(2, 3), 2), 'diag2');
    const g: number[] = this.fresh();
    for (let c = 0; c < 6; c++) { g[c6Idx(1, c)] = 1; }
    g[c6Idx(1, 3)] = 2;
    chk(!c6WinAt(g, c6Idx(1, 2), 1), 'blocked');
    const s: number[] = this.fresh();
    for (let c = 0; c < 5; c++) { s[c6Idx(7, c)] = 1; }
    chk(c6PointScore(s, c6Idx(7, 5), 1) >= C6_WIN, 'scorewin');
    chk(c6PointScore(s, c6Idx(7, 6), 1) < C6_WIN, 'score5');
    // 白 5 连右端出界 → 只剩列 7 一个口，黑必堵
    const w5: number[] = this.fresh();
    for (let c = 8; c < 13; c++) { w5[c6Idx(9, c)] = 2; }
    const blk: number = c6Pick(w5, 1, 1, 7);
    chk(blk === c6Idx(9, 7), 'block');
    // 自己能赢优先于堵
    const both: number[] = this.fresh();
    for (let c = 3; c < 8; c++) { both[c6Idx(4, c)] = 1; }
    for (let c = 8; c < 13; c++) { both[c6Idx(9, c)] = 2; }
    const winPick: number = c6Pick(both, 1, 2, 3);
    chk(c6PointScore(both, winPick, 1) >= C6_WIN, 'takewin');
    // 确定性
    chk(c6Pick(both, 2, 1, 5) === c6Pick(both, 2, 1, 5), 'deterministic');
    // 空盘候选 = 天元
    const cc: number[] = c6Candidates(this.fresh());
    chk(cc.length === 1 && cc[0] === c6Idx(6, 6), 'center');
    // 提示：堵 vs 赢
    const hb: C6Hint = c6HintFor(w5, 2, 1);
    chk(hb.kind === 'block' && hb.cells.length >= 1 && hb.cells[0] === c6Idx(9, 7), 'hintblock');
    const hw2: C6Hint = c6HintFor(s, 2, 1);
    chk(hw2.kind === 'win', 'hintwin');
    // 随机棋盘合法性（三档各 60 盘）
    let seed: number = 12345;
    let bad: number = 0;
    for (let t = 0; t < 60; t++) {
      const rc: number[] = this.fresh();
      for (let k = 0; k < 26; k++) {
        seed = (seed * 1103515245 + 12345) & 0x7fffffff;
        const idx: number = seed % C6_CELLS;
        if (rc[idx] === 0) { rc[idx] = (k % 2) + 1; }
      }
      for (let df = 0; df < 3; df++) {
        const mv: number = c6Pick(rc, 2, df, t + 1);
        if (mv < 0 || mv >= C6_CELLS || rc[mv] !== 0) { bad++; }
      }
    }
    chk(bad === 0, 'legal');
    console.info('C6TEST ' + (pass === total ? 'PASS ' : 'FAIL ') + String(pass) + '/' + String(total));
    this.testing = false;
  }

  build() {
    Stack() {
      Scroll() {
        Column({ space: Space.xs }) {
          Row({ space: Space.xs }) {
            Image($r('app.media.gico_connect6')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
            Text(TG('六子棋')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(1)
          }.width('100%').justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)

          Text(TG('黑先单子，之后每手两子，先连成六子者胜！')).fontSize(FontSize.sm).fontColor(this.accentInk()).textAlign(TextAlign.Center).width('100%').maxLines(2)

          Row({ space: 6 }) {
            Text(this.statusText()).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.accentInk()).maxLines(1)
            Text('·').fontSize(FontSize.xs).fontColor(this.skSoft()).maxLines(1)
            Text(this.countsText()).fontSize(FontSize.xs).fontColor(this.skSoft()).maxLines(1)
          }.width('100%').justifyContent(FlexAlign.Center)

          Text(this.msg).fontSize(FontSize.sm).fontColor(this.skInk()).maxLines(2).textAlign(TextAlign.Center).width('100%').height(40)

          // RC816 真机（en 窄屏）抓到：四个等宽按钮里「How to play ▾」被截成「How to ...」⇒
          // 字号统一降到 xxs（长语言如 el/uk/fi 也放得下），并给「怎么玩」更宽的权重 1.25。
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
            ForEach(this.range(C6_N), (r: number) => {
              Row({ space: 0 }) {
                ForEach(this.range(C6_N), (c: number) => {
                  Stack() {
                    if (this.cells[c6Idx(r, c)] === 0) {
                      if (this.isStar(c6Idx(r, c))) {
                        Column().width(4).height(4).borderRadius(2).backgroundColor(this.gridColor())
                      }
                      if (this.isHint(c6Idx(r, c))) {
                        Column().width('40%').height('40%').borderRadius(999)
                          .border({ width: 2, color: Palette.amber })
                      }
                    } else {
                      Column()
                        .width('78%').height('78%').borderRadius(999)
                        .backgroundColor(this.cells[c6Idx(r, c)] === 1 ? this.stoneDark() : this.stoneLight())
                        .border({ width: 1, color: this.cells[c6Idx(r, c)] === 1 ? this.stoneDarkEdge() : this.stoneLightEdge() })
                      if (this.lastCell === c6Idx(r, c)) {
                        Column().width('26%').height('26%').borderRadius(999)
                          .backgroundColor(this.cells[c6Idx(r, c)] === 1 ? '#FFD166' : '#4F46E5')
                      }
                    }
                  }
                  .layoutWeight(1)
                  .aspectRatio(1)
                  .backgroundColor(this.boardBg())
                  .borderWidth({ right: 0.6, bottom: 0.6 })
                  .borderColor(this.gridColor())
                  .onClick(() => { this.onCellTap(c6Idx(r, c)); })
                  .id('c6_' + String(r) + '_' + String(c))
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
