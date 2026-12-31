/**
 * #451 金字塔接龙 Pyramid Solitaire（单人纸牌，原创 ArkTS 实现）
 *
 * 规则（本应用明确边界）：
 *   · 52 张牌 card=suit*13+(rank-1)，suit 0=♣ 1=♦ 2=♥ 3=♠；rank 1..13（A=1,J=11,Q=12,K=13）；标签=花色符+点数。
 *   · 28 张金字塔（cell(r,c)=r*(r+1)/2+c，r=0..6 上行 1 张到底行 7 张）+ 其余 24 张为牌堆（末尾为顶）；废牌堆初始空。
 *   · 明牌：pyr[cell] 未拿走且（r==6 或 下方紧邻 cell(r+1,c)、cell(r+1,c+1) 均已拿走）；废牌堆顶也是明牌来源（编号 28）。
 *   · 走法：单独 K（任一明牌来源 rank 13）；配对：两个不同明牌来源 rank 和 13（废牌只能顶牌参与）。
 *     走法顺序：K（来源升序 0..27 再 28）→ 废牌配对（a=28,b=升序格）→ 金字塔内配对（i<j 升序）。
 *   · 翻牌：stock 顶→waste 顶；stock 空且 waste 非空则 waste 反转回 stock（recycled）再翻；都空无事。
 *   · 移除前压快照入撤销栈；撤销恢复快照（翻牌不入栈）；胜：28 格全拿走。提示 3/2/1 次取走法[0]。
 *   · 计分：胜 = max(20, 100 − 5×提示次数 − 10×撤销次数)。日志 PY_START/DRAW/KING/PAIR/HINT/UNDO/END/PYTEST。自测 PYTEST t1..t8。
 */
import { FontSize, Space, Palette, Theme } from '../core/Design';
import { Skin } from '../core/Skin';
import { Haptics } from '../core/Haptics';
import { TG, TG2 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';

const PY_CELLS: number = 28;
const PY_ROWS: number = 7;
const PY_WASTE: number = 28;
const PY_NONE: number = -2;
const PY_DECK: number = 52;

interface PyPick { a: number; b: number; }
interface PyState { pyr: number[]; stock: number[]; waste: number[]; }
interface PyDrawResult { stock: number[]; waste: number[]; drew: boolean; recycled: boolean; card: number; }
interface PySnap { pyr: number[]; stock: number[]; waste: number[]; }
interface PySolveResult { won: boolean; moves: number; draws: number; remaining: number; }

function pyHintsOf(diff: number): number { return diff <= 0 ? 3 : (diff === 1 ? 2 : 1); }
function pySuit(card: number): number { return Math.floor(card / 13); }
function pyRank(card: number): number { return card % 13 + 1; }
function pySuitSym(s: number): string { return s === 0 ? '♣' : (s === 1 ? '♦' : (s === 2 ? '♥' : '♠')); }
function pyRankLabel(r: number): string { return r === 1 ? 'A' : (r === 11 ? 'J' : (r === 12 ? 'Q' : (r === 13 ? 'K' : String(r)))); }
function pyLabel(card: number): string { return pySuitSym(pySuit(card)) + pyRankLabel(pyRank(card)); }
function pyIsRed(card: number): boolean { const s: number = pySuit(card); return s === 1 || s === 2; }
function pyScore(hintsUsed: number, undos: number): number { const s: number = 100 - 5 * hintsUsed - 10 * undos; return s < 20 ? 20 : s; }

class PyRng {
  seed: number = 1;
  constructor(seed: number) {
    let s: number = seed % 4294967296;
    if (s < 0) { s += 4294967296; }
    if (s === 0) { s = 1; }
    this.seed = s;
  }
  next(): number { this.seed = (this.seed * 1664525 + 1013904223) % 4294967296; return this.seed; }
  pick(n: number): number { const k: number = Math.floor(this.next() / 4294967296 * n); return k < 0 ? 0 : (k >= n ? n - 1 : k); }
}

function pyCell(r: number, c: number): number { return r * (r + 1) / 2 + c; }
function pyRowOf(cell: number): number { let r: number = 0; while (r < 6 && cell >= (r + 1) * (r + 2) / 2) { r += 1; } return r; }
function pyColOf(cell: number): number { const r: number = pyRowOf(cell); return cell - r * (r + 1) / 2; }

function pyShuffle(seed: number): number[] {
  const rng: PyRng = new PyRng(seed);
  const cards: number[] = [];
  for (let i = 0; i < PY_DECK; i++) { cards.push(i); }
  for (let i = PY_DECK - 1; i > 0; i--) {
    const j: number = rng.pick(i + 1);
    const t: number = cards[i]; cards[i] = cards[j]; cards[j] = t;
  }
  return cards;
}

function pyNewState(seed: number): PyState {
  const cards: number[] = pyShuffle(seed);
  const pyr: number[] = [];
  for (let i = 0; i < PY_CELLS; i++) { pyr.push(cards[i]); }
  const stock: number[] = [];
  for (let i = PY_CELLS; i < PY_DECK; i++) { stock.push(cards[i]); }
  const waste: number[] = [];
  return { pyr: pyr, stock: stock, waste: waste };
}
function pyCopyState(st: PyState): PyState { return { pyr: st.pyr.slice(), stock: st.stock.slice(), waste: st.waste.slice() }; }
function pyIsAvailable(st: PyState, cell: number): boolean {
  if (cell < 0 || cell >= PY_CELLS) { return false; }
  if (st.pyr[cell] < 0) { return false; }
  const r: number = pyRowOf(cell);
  if (r === 6) { return true; }
  const c: number = pyColOf(cell);
  return st.pyr[pyCell(r + 1, c)] < 0 && st.pyr[pyCell(r + 1, c + 1)] < 0;
}
function pyAvailableSources(st: PyState): number[] {
  const out: number[] = [];
  for (let cell = 0; cell < PY_CELLS; cell++) { if (pyIsAvailable(st, cell)) { out.push(cell); } }
  if (st.waste.length > 0) { out.push(PY_WASTE); }
  return out;
}
function pyRankAt(st: PyState, src: number): number {
  if (src === PY_WASTE) { return pyRank(st.waste[st.waste.length - 1]); }
  return pyRank(st.pyr[src]);
}
function pyLabelAt(st: PyState, src: number): string {
  if (src === PY_WASTE) { return pyLabel(st.waste[st.waste.length - 1]); }
  return pyLabel(st.pyr[src]);
}
function pyLegalMoves(st: PyState): PyPick[] {
  const srcs: number[] = pyAvailableSources(st);
  const out: PyPick[] = [];
  for (let i = 0; i < srcs.length; i++) {
    if (pyRankAt(st, srcs[i]) === 13) { const k: PyPick = { a: srcs[i], b: -1 }; out.push(k); }
  }
  if (st.waste.length > 0) {
    const wr: number = pyRank(st.waste[st.waste.length - 1]);
    for (let i = 0; i < srcs.length; i++) {
      const s: number = srcs[i];
      if (s === PY_WASTE) { continue; }
      if (pyRank(st.pyr[s]) + wr === 13) { const m: PyPick = { a: PY_WASTE, b: s }; out.push(m); }
    }
  }
  const ps: number[] = [];
  for (let i = 0; i < srcs.length; i++) { if (srcs[i] !== PY_WASTE) { ps.push(srcs[i]); } }
  for (let i = 0; i < ps.length; i++) {
    for (let j = i + 1; j < ps.length; j++) {
      if (pyRank(st.pyr[ps[i]]) + pyRank(st.pyr[ps[j]]) === 13) { const m: PyPick = { a: ps[i], b: ps[j] }; out.push(m); }
    }
  }
  return out;
}
function pyApply(st: PyState, mv: PyPick): PyState {
  const ns: PyState = pyCopyState(st);
  const srcs: number[] = [mv.a];
  if (mv.b >= 0) { srcs.push(mv.b); }
  for (let i = 0; i < srcs.length; i++) {
    const s: number = srcs[i];
    if (s === PY_WASTE) { if (ns.waste.length > 0) { ns.waste.pop(); } }
    else if (s >= 0 && s < PY_CELLS) { ns.pyr[s] = -1; }
  }
  return ns;
}
function pyDraw(st: PyState): PyDrawResult {
  let stock: number[] = st.stock.slice();
  let waste: number[] = st.waste.slice();
  let recycled: boolean = false;
  if (stock.length === 0) {
    if (waste.length === 0) { return { stock: stock, waste: waste, drew: false, recycled: false, card: -1 }; }
    stock = waste.slice().reverse();
    waste = [];
    recycled = true;
  }
  const n: number = stock.length;
  const card: number = stock[n - 1];
  stock.pop();
  waste.push(card);
  return { stock: stock, waste: waste, drew: true, recycled: recycled, card: card };
}
function pyRemaining(st: PyState): number {
  let n: number = 0;
  for (let i = 0; i < PY_CELLS; i++) { if (st.pyr[i] >= 0) { n += 1; } }
  return n;
}
function pySolved(st: PyState): boolean { return pyRemaining(st) === 0; }

function pySolve(seed: number): PySolveResult {
  let st: PyState = pyNewState(seed);
  let moves: number = 0; let draws: number = 0;
  for (let step = 0; step < 500; step++) {
    if (pySolved(st)) { break; }
    const ms: PyPick[] = pyLegalMoves(st);
    if (ms.length > 0) { st = pyApply(st, ms[0]); moves += 1; continue; }
    if (st.stock.length === 0 && st.waste.length === 0) { break; }
    const dr: PyDrawResult = pyDraw(st);
    st.stock = dr.stock; st.waste = dr.waste; draws += 1;
  }
  const rem: number = pyRemaining(st);
  return { won: rem === 0, moves: moves, draws: draws, remaining: rem };
}

@Component
export struct GPyramid {
  @StorageProp('lang') langCode: string = 'zh';
  @StorageProp('skin') private skinRev: string = 'classic';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private pyr: number[] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
  @State private stock: number[] = [];
  @State private waste: number[] = [];
  @State private sel: number = -2;
  @State private hintA: number = -1;
  @State private hintB: number = -1;
  @State private hintsLeft: number = 2;
  @State private hintsUsed: number = 0;
  @State private undos: number = 0;
  @State private undoCount: number = 0;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private showHelp: boolean = false;
  @State private tickN: number = 0;

  private diff: number = 1;
  private seed: number = 1;
  private undoStack: PySnap[] = [];
  private movesMade: number = 0;
  private startedAt: number = 0;
  private testing: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart();
    this.reset();
    setTimeout(() => { this.runSelfTest(); }, 80);
  }

  onRestart(): void { this.reset(); }

  private skInk(): string { return Skin.inkColor(this.theme.ink); }
  private skSoft(): string { return Skin.inkSoftColor(this.theme.inkSoft); }
  private cardsDark(): boolean { return Skin.isDarkBg(Skin.surfaceBg(this.theme.surface)); }
  private accentInk(): string { return this.cardsDark() ? '#FDBA74' : '#B45309'; }
  private range(n: number): number[] { const out: number[] = []; for (let i = 0; i < n; i++) { out.push(i); } return out; }
  private curState(): PyState { return { pyr: this.pyr.slice(), stock: this.stock.slice(), waste: this.waste.slice() }; }
  private setState(ns: PyState): void { this.pyr = ns.pyr.slice(); this.stock = ns.stock.slice(); this.waste = ns.waste.slice(); this.tickN += 1; }
  private remaining(): number { let n: number = 0; for (let i = 0; i < PY_CELLS; i++) { if (this.pyr[i] >= 0) { n += 1; } } return n; }

  private reset(): void {
    this.diff = GameDiff.of('pyramid');
    let sd: number = Date.now() % 2147483647;
    if (sd <= 0) { sd += 2147483647; }
    this.seed = sd;
    const st: PyState = pyNewState(sd);
    this.setState(st);
    this.sel = PY_NONE; this.hintA = -1; this.hintB = -1;
    this.over = false; this.msg = TG('请点选两张明牌，或点一张 K 直接拿走。');
    this.hintsLeft = pyHintsOf(this.diff); this.hintsUsed = 0; this.undos = 0; this.movesMade = 0;
    this.undoStack = []; this.undoCount = 0; this.showHelp = false;
    this.startedAt = Date.now(); this.tickN += 1;
    console.info('PY_START diff=' + String(this.diff) + ' seed=' + String(sd) + ' hints=' + String(this.hintsLeft));
  }

  private statusLine(): string {
    if (this.over) { return TG('你赢了！'); }
    return TG2('剩余 {0} 张', String(this.remaining()));
  }

  private pushUndo(): void {
    const snap: PySnap = { pyr: this.pyr.slice(), stock: this.stock.slice(), waste: this.waste.slice() };
    this.undoStack.push(snap);
    this.undoCount = this.undoStack.length;
  }

  private tapCard(src: number): void {
    if (this.over) { return; }
    const st: PyState = this.curState();
    if (src === PY_WASTE) { if (st.waste.length === 0) { return; } }
    else { if (!pyIsAvailable(st, src)) { return; } }
    const rk: number = pyRankAt(st, src);
    if (src === this.sel) { this.sel = PY_NONE; this.tickN += 1; return; }
    if (rk === 13) {
      this.pushUndo();
      const lab: string = pyLabelAt(st, src);
      const mv: PyPick = { a: src, b: -1 };
      const ns: PyState = pyApply(st, mv);
      this.setState(ns); this.sel = PY_NONE; this.hintA = -1; this.hintB = -1; this.movesMade += 1;
      this.msg = TG('拿走一张 K！'); Haptics.tap();
      console.info('PY_KING src=' + String(src) + ' card=' + lab);
      if (pySolved(ns)) { this.finish(); }
      return;
    }
    if (this.sel === PY_NONE) { this.sel = src; this.tickN += 1; return; }
    const rs: number = pyRankAt(st, this.sel);
    if (rs + rk === 13) {
      const a: number = this.sel;
      const la: string = pyLabelAt(st, a);
      const lb: string = pyLabelAt(st, src);
      this.pushUndo();
      const mv: PyPick = { a: a, b: src };
      const ns: PyState = pyApply(st, mv);
      this.setState(ns); this.sel = PY_NONE; this.hintA = -1; this.hintB = -1; this.movesMade += 1;
      this.msg = TG('拿走了一对！'); Haptics.tap();
      console.info('PY_PAIR a=' + la + ' b=' + lb);
      if (pySolved(ns)) { this.finish(); }
      return;
    }
    this.sel = src; this.tickN += 1;
  }

  private draw(): void {
    if (this.over) { return; }
    const st: PyState = this.curState();
    if (st.stock.length === 0 && st.waste.length === 0) { return; }
    const dr: PyDrawResult = pyDraw(st);
    this.stock = dr.stock; this.waste = dr.waste;
    this.sel = PY_NONE; this.hintA = -1; this.hintB = -1; this.tickN += 1;
    console.info('PY_DRAW card=' + pyLabel(dr.card) + ' stock=' + String(dr.stock.length) + ' waste=' + String(dr.waste.length) + ' recycled=' + (dr.recycled ? '1' : '0'));
  }

  private undo(): void {
    if (this.over) { return; }
    if (this.undoStack.length === 0) { return; }
    const prev: PySnap = this.undoStack.pop() as PySnap;
    this.pyr = prev.pyr.slice(); this.stock = prev.stock.slice(); this.waste = prev.waste.slice();
    this.undoCount = this.undoStack.length; this.undos += 1;
    this.sel = PY_NONE; this.hintA = -1; this.hintB = -1;
    this.msg = TG('已撤销一步。'); this.tickN += 1; Haptics.tick();
    console.info('PY_UNDO undos=' + String(this.undos) + ' left=' + String(this.remaining()));
  }

  private hint(): void {
    if (this.over) { return; }
    if (this.hintsLeft <= 0) { this.msg = TG('提示次数用完了，靠你自己啦！'); this.tickN += 1; console.info('PY_HINT none hintsLeft=0'); return; }
    const st: PyState = this.curState();
    const ms: PyPick[] = pyLegalMoves(st);
    if (ms.length === 0) { this.msg = TG('没有可配的牌了，撤销一步或重开吧。'); this.tickN += 1; console.info('PY_HINT none nomove=1'); return; }
    const mv: PyPick = ms[0];
    const la: string = pyLabelAt(st, mv.a);
    const lb: string = mv.b >= 0 ? pyLabelAt(st, mv.b) : '';
    this.hintsLeft -= 1; this.hintsUsed += 1;
    this.hintA = mv.a; this.hintB = mv.b; this.sel = PY_NONE;
    if (mv.b < 0) {
      const raw: string = TG('建议：拿走 {0}');
      this.msg = raw.split('{0}').join(la);
    } else {
      const raw2: string = TG('建议：{0} + {1}');
      this.msg = raw2.split('{0}').join(la).split('{1}').join(lb);
    }
    this.tickN += 1; Haptics.tap();
    console.info('PY_HINT a=' + la + ' b=' + (mv.b >= 0 ? lb : '-') + ' hintsLeft=' + String(this.hintsLeft));
  }

  private finish(): void {
    if (this.over) { return; }
    this.over = true;
    const score: number = pyScore(this.hintsUsed, this.undos);
    this.msg = TG('金字塔清空啦！🎉');
    this.tickN += 1;
    console.info('PY_END score=' + String(score) + ' hints=' + String(this.hintsUsed) + ' undos=' + String(this.undos) + ' moves=' + String(this.movesMade) + ' diff=' + String(this.diff));
    if (this.testing) { return; }
    LanRace.noteDone();
    const res: GameResult = { gameId: 'pyramid', solved: true, score: score, durationMs: Date.now() - this.startedAt };
    this.onFinish(res);
  }

  private cellBg(cell: number): string {
    if (!pyIsAvailable(this.curState(), cell)) { return '#D5D1C6'; }
    return '#FFF7E6';
  }
  private cellBorder(cell: number): string {
    if (this.sel === cell) { return '#F59E0B'; }
    if (this.hintA === cell || this.hintB === cell) { return '#2563EB'; }
    return '#00000033';
  }
  private wasteBorder(): string {
    if (this.sel === PY_WASTE) { return '#F59E0B'; }
    if (this.hintA === PY_WASTE || this.hintB === PY_WASTE) { return '#2563EB'; }
    return '#00000033';
  }

  build() {
    Stack() {
      Scroll() {
        Column({ space: Space.xs }) {
          Row({ space: Space.xs }) {
            Image($r('app.media.gico_pyramid')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
            Text(TG('金字塔接龙')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(1)
          }.width('100%').justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)

          Text(TG('凑 13 拿牌！两张明牌点数相加等于 13 就能一起拿走，K 可单独拿走；清空金字塔获胜。')).fontSize(FontSize.sm).fontColor(this.accentInk()).textAlign(TextAlign.Center).width('100%').maxLines(2)

          Row({ space: 6 }) {
            Text(this.statusLine()).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.accentInk()).maxLines(1)
            Text('·').fontSize(FontSize.xs).fontColor(this.skSoft()).maxLines(1)
            Text(TG2('牌堆 {0} · 废牌 {1}', String(this.stock.length), String(this.waste.length))).fontSize(FontSize.xs).fontColor(this.skSoft()).maxLines(1)
          }.width('100%').justifyContent(FlexAlign.Center)

          Text(this.msg).fontSize(FontSize.sm).fontColor(this.skInk()).maxLines(2).textAlign(TextAlign.Center).width('100%').height(44)

          Row({ space: 4 }) {
            Button(TG('提示') + ' (' + String(this.hintsLeft) + ')').fontSize(FontSize.xs).fontWeight(FontWeight.Bold).padding({ left: 0, right: 0 })
              .backgroundColor(this.theme.surfaceAlt).fontColor(this.skInk()).height(34).layoutWeight(1)
              .enabled(!this.over).onClick(() => { this.hint(); })
            Button(TG('撤销')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).padding({ left: 0, right: 0 })
              .backgroundColor(this.theme.surfaceAlt).fontColor(this.skInk()).height(34).layoutWeight(1)
              .enabled(!this.over && this.undoCount > 0).onClick(() => { this.undo(); })
            Button(TG('重开')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).padding({ left: 0, right: 0 })
              .backgroundColor(this.theme.surfaceAlt).fontColor(this.skInk()).height(34).layoutWeight(1)
              .onClick(() => { Haptics.tap(); this.reset(); })
            Button(TG('怎么玩') + (this.showHelp ? ' ▴' : ' ▾')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).padding({ left: 0, right: 0 })
              .fontColor('#FFFFFF').backgroundColor(Palette.violet).height(34).layoutWeight(1)
              .onClick(() => { Haptics.tick(); this.showHelp = !this.showHelp; })
          }.width('100%')

          Column({ space: 4 }) {
            ForEach(this.range(PY_ROWS), (row: number) => {
              Row({ space: 4 }) {
                ForEach(this.range(row + 1), (col: number) => {
                  Column() {
                    if (this.pyr[row * (row + 1) / 2 + col] >= 0) {
                      Button(pyLabel(this.pyr[row * (row + 1) / 2 + col]))
                        .fontSize(10).fontWeight(FontWeight.Bold).padding(0).height(44).width(42).borderRadius(6)
                        .fontColor(pyIsRed(this.pyr[row * (row + 1) / 2 + col]) ? '#DC2626' : '#1F2937')
                        .backgroundColor(this.cellBg(row * (row + 1) / 2 + col))
                        .border({ width: 2, color: this.cellBorder(row * (row + 1) / 2 + col) })
                        .enabled(!this.over && pyIsAvailable(this.curState(), row * (row + 1) / 2 + col))
                        .onClick(() => { this.tapCard(row * (row + 1) / 2 + col); })
                    } else {
                      Row().width(42).height(44)
                    }
                  }
                }, (col: number) => 'c' + String(row) + '_' + String(col) + '_' + String(this.tickN))
              }.justifyContent(FlexAlign.Center).direction(Direction.Ltr)
            }, (row: number) => 'r' + String(row) + '_' + String(this.tickN))
          }.width('100%').padding({ top: 6, bottom: 6 }).backgroundColor(this.theme.surface).borderRadius(12)

          Row({ space: 8 }) {
            Column() {
              if (this.waste.length > 0) {
                Button(pyLabel(this.waste[this.waste.length - 1])).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).padding(0).height(46).width(46).borderRadius(8)
                  .fontColor(pyIsRed(this.waste[this.waste.length - 1]) ? '#DC2626' : '#1F2937').backgroundColor('#FFF7E6')
                  .border({ width: 2, color: this.wasteBorder() })
                  .enabled(!this.over && this.waste.length > 0)
                  .onClick(() => { this.tapCard(PY_WASTE); })
              } else {
                Row().width(46).height(46).borderRadius(8).backgroundColor(this.theme.surfaceAlt).border({ width: 1, color: '#00000022' })
              }
            }
            Button(TG('翻一张牌')).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor('#FFFFFF').backgroundColor('#2563EB').height(46).layoutWeight(1)
              .enabled(!this.over && (this.stock.length > 0 || this.waste.length > 0))
              .onClick(() => { this.draw(); })
          }.width('100%').justifyContent(FlexAlign.Center).direction(Direction.Ltr)

          if (this.showHelp) {
            Text(TG('规则：28 张牌摆成 7 行金字塔（从上到下每行 1 到 7 张），其余 24 张为牌堆。一张牌只有在它下方紧邻的两张牌都被拿走后才是明牌；最底行始终是明牌。A 算 1 点，J 算 11 点，Q 算 12 点，K 算 13 点。点选两张明牌（或废牌堆顶牌）且点数之和为 13，就能把两张一起拿走；K 可以单独拿走。点「翻一张牌」把牌堆顶一张翻到废牌堆，只有废牌堆顶牌能参与配对；牌堆翻完可把废牌堆重新翻回牌堆继续翻（不限次数）。金字塔上的 28 张牌全部拿走即获胜，废牌堆与牌堆不需要清空。提示会给出可行的配对或单独的 K，每用一次提示 −5 分，每撤销一步 −10 分，最低 20 分；没有可配的牌时可撤销一步或重开。'))
              .fontSize(FontSize.xxs).fontColor(this.skSoft()).textAlign(TextAlign.Center).maxLines(18)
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

  // ───────── 自测 ─────────

  private runSelfTest(): void {
    this.testing = true;
    const t0: number = Date.now();
    // t1 牌编码/标签/格子映射
    let t1: boolean = pyLabel(0) === '♣A' && pyLabel(12) === '♣K' && pyLabel(22) === '♦10' && pyLabel(37) === '♥Q' && pyLabel(39) === '♠A' && pyLabel(51) === '♠K';
    let uniqCard: number = 0;
    for (let c = 0; c < 52; c++) { let dup: boolean = false; for (let d = 0; d < c; d++) { if (pyLabel(d) === pyLabel(c)) { dup = true; } } if (!dup) { uniqCard += 1; } }
    if (uniqCard !== 52) { t1 = false; }
    if (pyCell(0, 0) !== 0 || pyCell(6, 0) !== 21 || pyCell(6, 6) !== 27 || pyRowOf(20) !== 5 || pyColOf(20) !== 5 || pyRowOf(27) !== 6) { t1 = false; }
    for (let r = 0; r < 7; r++) { let cnt: number = 0; for (let cell = 0; cell < 28; cell++) { if (pyRowOf(cell) === r) { cnt += 1; } } if (cnt !== r + 1) { t1 = false; } }
    // t2 明牌遮挡
    const s2: PyState = pyNewState(12345);
    const av0: number[] = pyAvailableSources(s2);
    let t2: boolean = av0.length === 7 && av0[0] === 21 && av0[6] === 27;
    for (let i = 0; i < av0.length; i++) { if (av0[i] !== 21 + i) { t2 = false; } }
    const s2b: PyState = pyNewState(12345);
    for (let i = 0; i < 28; i++) { s2b.pyr[i] = -1; }
    s2b.pyr[15] = 0; s2b.pyr[21] = 1; s2b.pyr[22] = 2;
    if (pyIsAvailable(s2b, 15)) { t2 = false; }
    s2b.pyr[21] = -1;
    if (pyIsAvailable(s2b, 15)) { t2 = false; }
    s2b.pyr[22] = -1;
    if (!pyIsAvailable(s2b, 15)) { t2 = false; }
    const s2c: PyState = { pyr: [], stock: [], waste: [] };
    for (let i = 0; i < 28; i++) { s2c.pyr.push(-1); }
    s2c.pyr[0] = 5;
    if (!pyIsAvailable(s2c, 0)) { t2 = false; }
    s2c.pyr[1] = 6;
    if (pyIsAvailable(s2c, 0)) { t2 = false; }
    // t3 配对与 K
    const s3: PyState = { pyr: [], stock: [], waste: [] };
    for (let i = 0; i < 28; i++) { s3.pyr.push(-1); }
    s3.pyr[21] = 37; s3.pyr[22] = 39; s3.pyr[23] = 25; s3.pyr[24] = 4; s3.pyr[25] = 17; s3.pyr[26] = 27; s3.pyr[27] = 12;
    s3.waste.push(38);
    const m3: PyPick[] = pyLegalMoves(s3);
    let t3: boolean = m3.length === 4 && m3[0].a === 23 && m3[0].b === -1 && m3[1].a === 27 && m3[1].b === -1 && m3[2].a === 28 && m3[2].b === -1 && m3[3].a === 21 && m3[3].b === 22;
    const s3b: PyState = pyCopyState(s3);
    s3b.waste = [];
    s3b.waste.push(13 * 3 + 7);
    const m3b: PyPick[] = pyLegalMoves(s3b);
    // waste top = ♠8(rank8): 与 5(24)、5(25) 配 → 2 个废牌配对在前；K 3 个；金字塔对 21+22 1 个
    let t3b: boolean = m3b.length === 5 && m3b[2].a === 28 && m3b[2].b === 24 && m3b[3].a === 28 && m3b[3].b === 25 && m3b[4].a === 21 && m3b[4].b === 22;
    // 被压住的 K 不可单拿
    const s3c: PyState = { pyr: [], stock: [], waste: [] };
    for (let i = 0; i < 28; i++) { s3c.pyr.push(-1); }
    s3c.pyr[20] = 12; s3c.pyr[26] = 8; s3c.pyr[27] = 9;
    if (pyLegalMoves(s3c).length !== 0) { t3b = false; }
    // t4 应用/快照
    const s4: PyState = pyApply(s3, m3[3]);
    let t4: boolean = s4.pyr[21] === -1 && s4.pyr[22] === -1 && s4.pyr[23] === 25 && s4.waste.length === 1;
    const s4b: PyState = pyApply(s3, m3[0]);
    if (!(s4b.pyr[23] === -1 && s4b.pyr[27] === 12 && s4b.waste.length === 1 && s4b.pyr[21] === 37)) { t4 = false; }
    const s4c: PyState = pyApply(s3b, m3b[2]);
    if (!(s4c.waste.length === 0 && s4c.pyr[24] === -1 && s4c.pyr[25] === 17 && s4c.pyr[23] === 25)) { t4 = false; }
    // t5 翻牌/回收
    const s5: PyState = { pyr: [], stock: [1, 2, 3], waste: [] };
    for (let i = 0; i < 28; i++) { s5.pyr.push(-1); }
    const d1: PyDrawResult = pyDraw(s5);
    let t5: boolean = d1.drew && d1.card === 3 && d1.stock.length === 2 && d1.stock[0] === 1 && d1.waste.length === 1 && d1.waste[0] === 3 && !d1.recycled;
    const s5b: PyState = { pyr: s5.pyr.slice(), stock: d1.stock, waste: d1.waste };
    const d2: PyDrawResult = pyDraw(s5b);
    if (!(d2.card === 2 && d2.waste.length === 2 && d2.waste[1] === 2 && d2.stock.length === 1 && !d2.recycled)) { t5 = false; }
    const s5c: PyState = { pyr: s5.pyr.slice(), stock: d2.stock, waste: d2.waste };
    const d3: PyDrawResult = pyDraw(s5c);
    if (!(d3.card === 1 && d3.stock.length === 0 && d3.waste.length === 3 && !d3.recycled)) { t5 = false; }
    const s5d: PyState = { pyr: s5.pyr.slice(), stock: d3.stock, waste: d3.waste };
    const d4: PyDrawResult = pyDraw(s5d);
    if (!(d4.recycled && d4.card === 3 && d4.stock.length === 2 && d4.waste.length === 1 && d4.waste[0] === 3)) { t5 = false; }
    const s5e: PyState = { pyr: s5.pyr.slice(), stock: [], waste: [] };
    const d5: PyDrawResult = pyDraw(s5e);
    if (d5.drew || d5.card !== -1) { t5 = false; }
    // t6 种子发牌
    const s6: PyState = pyNewState(12345);
    const sh6: number[] = pyShuffle(12345);
    let row6: string = '';
    for (let i = 21; i <= 27; i++) { row6 = row6 + (i > 21 ? ',' : '') + pyLabel(s6.pyr[i]); }
    const t6: boolean = row6 === '♣7,♦7,♠A,♣4,♥J,♣Q,♣9' && pyLabel(s6.stock[s6.stock.length - 1]) === '♣2' && pyLabel(sh6[0]) === '♣8' && pyLabel(sh6[1]) === '♦3' && pyLabel(sh6[2]) === '♦J';
    // t7 提示优先级/无走法
    const h3: PyPick = m3[0];
    let t7: boolean = h3.a === 23 && h3.b === -1;
    if (m3b.length === 0 || m3b[0].b !== -1) { t7 = false; }
    // 无走法状态：仅剩 cell21 ♣5，waste 顶 ♥7 → 无 K 无配对
    const s7: PyState = { pyr: [], stock: [], waste: [] };
    for (let i = 0; i < 28; i++) { s7.pyr.push(-1); }
    s7.pyr[21] = 4; s7.waste.push(13 * 2 + 6);
    if (pyLegalMoves(s7).length !== 0) { t7 = false; }
    // t8 贪心整局（固定种子）
    const g1: PySolveResult = pySolve(12345);
    const g2: PySolveResult = pySolve(2024);
    const g3: PySolveResult = pySolve(777);
    let t8: boolean = g1.won === true && g1.moves === 25 && g1.draws === 41 && g1.remaining === 0 && g2.won === false && g2.moves === 15 && g2.draws === 485 && g2.remaining === 9 && g3.won === false && g3.moves === 18 && g3.draws === 482 && g3.remaining === 9;
    const solvedAll: PyState = { pyr: [], stock: [], waste: [] };
    for (let i = 0; i < 28; i++) { solvedAll.pyr.push(-1); }
    if (!pySolved(solvedAll) || pySolved(s6)) { t8 = false; }
    console.info('PYTEST sims g1=' + String(g1.won) + '/' + String(g1.moves) + '/' + String(g1.draws) + '/' + String(g1.remaining) + ' g2=' + String(g2.won) + '/' + String(g2.moves) + '/' + String(g2.draws) + '/' + String(g2.remaining) + ' g3=' + String(g3.won) + '/' + String(g3.moves) + '/' + String(g3.draws) + '/' + String(g3.remaining));
    const all: boolean = t1 && t2 && t3 && t3b && t4 && t5 && t6 && t7 && t8;
    console.info('PYTEST self=' + (all ? 'PASS' : 'FAIL') + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t3b=' + String(t3b) + ' t4=' + String(t4) + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8) + ' ms=' + String(Date.now() - t0));
    this.testing = false;
  }
}
