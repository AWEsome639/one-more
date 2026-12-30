/**
 * #448 播种归仓 Tchoukaillon（单人播棋数学益智，原创原生实现）
 *
 * 规则（依据 The Quiet Board / Tangente 数学科普与 OEIS A002491 系列，本应用明确边界）：
 *   · 状态 = 仓 store + 坑 pits[1..p]（第 i 号坑 0 ≤ pits[i] ≤ i）；总种子数 n = store + Σ pits[i] 守恒。
 *   · 开局：从 store=n、pits 全 0 反复逆播——每次找最小下标 i 使 pits[i]==0（此时 1..i-1 号坑皆 ≥1），
 *     置 pits[i]=i、pits[1..i-1] 各 −1、store −1，直到 store=0；得到的即该 n 的唯一可解初始布局。
 *   · 一步：只有 pits[i]==i 的坑（可收的坑）能点；点 i → pits[i]=0，pits[1..i-1] 各 +1，store +1。
 *   · 胜：所有坑为 0（store==n）。还有种子在外但无任何可收的坑 → 死局（界面提示撤销/重开，不判负）。
 *   · 提示：总是编号最小（离仓最近）的可收坑；撤销不限次数。
 *   · 计分：胜 = max(20, 100 − 5×提示次数 − 10×撤销次数)；提示次数 3/2/1（随难度）；难度只影响种子数：简单 6 / 普通 10 / 困难 14。
 *   · 日志：TK_START / TK_MOVE / TK_BAD / TK_UNDO / TK_HINT / TK_END / TKTEST。自测 TKTEST t1..t8（同步、极轻）。
 *   · 参考原型 out/verify/rc793/tk_ref.cjs。
 */
import { FontSize, Space, Palette, Theme } from '../core/Design';
import { Skin } from '../core/Skin';
import { Haptics } from '../core/Haptics';
import { TG, TG2 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';

const TK_MAXP: number = 12;

interface TkState { store: number; pits: number[]; }

function tkSeedCount(diff: number): number { return diff <= 0 ? 6 : (diff === 1 ? 10 : 14); }
function tkHintsOf(diff: number): number { return diff <= 0 ? 3 : (diff === 1 ? 2 : 1); }
function tkScoreOf(hintsUsed: number, undos: number): number {
  const s: number = 100 - 5 * hintsUsed - 10 * undos;
  return s < 20 ? 20 : s;
}

function tkZeroPits(): number[] {
  const pits: number[] = [];
  for (let i = 0; i <= TK_MAXP; i++) { pits.push(0); }
  return pits;
}

/** 逆播构造 n 颗种子的唯一可解初始布局 */
function tkBuildStart(n: number): TkState {
  const pits: number[] = tkZeroPits();
  let store: number = n;
  let guard: number = 0;
  while (store > 0 && guard < 2000) {
    guard += 1;
    let k: number = -1;
    for (let i = 1; i <= TK_MAXP; i++) { if (pits[i] === 0) { k = i; break; } }
    if (k < 0) { break; }
    pits[k] = k;
    for (let j = 1; j < k; j++) { pits[j] -= 1; }
    store -= 1;
  }
  return { store: store, pits: pits };
}

function tkTotal(st: TkState): number {
  let t: number = st.store;
  for (let i = 1; i <= TK_MAXP; i++) { t += st.pits[i]; }
  return t;
}

function tkCanMove(st: TkState, i: number): boolean {
  return i >= 1 && i <= TK_MAXP && st.pits[i] === i;
}

function tkApply(st: TkState, i: number): TkState {
  const pits: number[] = st.pits.slice();
  pits[i] = 0;
  for (let j = 1; j < i; j++) { pits[j] += 1; }
  return { store: st.store + 1, pits: pits };
}

function tkSolved(st: TkState): boolean {
  for (let i = 1; i <= TK_MAXP; i++) { if (st.pits[i] !== 0) { return false; } }
  return true;
}

/** 贪心提示：编号最小（离仓最近）的可收坑；没有返回 -1 */
function tkNearest(st: TkState): number {
  for (let i = 1; i <= TK_MAXP; i++) { if (st.pits[i] === i) { return i; } }
  return -1;
}

function tkMaxPit(st: TkState): number {
  for (let i = TK_MAXP; i >= 1; i--) { if (st.pits[i] > 0) { return i; } }
  return 1;
}

function tkGreedySteps(n: number): number {
  let st: TkState = tkBuildStart(n);
  let steps: number = 0;
  while (!tkSolved(st) && steps < 4000) {
    const k: number = tkNearest(st);
    if (k < 0) { return -1; }
    st = tkApply(st, k);
    steps += 1;
  }
  return tkSolved(st) ? steps : -1;
}

@Component
export struct GTchoukaillon {
  @StorageProp('lang') langCode: string = 'zh';
  @StorageProp('skin') private skinRev: string = 'classic';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private store: number = 0;
  @State private pits: number[] = [];
  @State private pitCount: number = 5;
  @State private total: number = 10;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private hintsMax: number = 2;
  @State private hintsLeft: number = 2;
  @State private hintPit: number = -1;
  @State private undos: number = 0;
  @State private hintUsed: number = 0;
  @State private movesMade: number = 0;
  @State private tickN: number = 0;
  @State private showHelp: boolean = false;

  private diff: number = 1;
  private startedAt: number = 0;
  private testing: boolean = false;
  @State private undoCount: number = 0;
  private undoStack: TkState[] = [];

  aboutToAppear(): void {
    LanRace.noteStart();
    this.reset();
    setTimeout(() => { this.runSelfTest(); }, 80);
  }

  onRestart(): void { this.reset(); }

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

  private reset(): void {
    this.diff = GameDiff.of('tchoukaillon');
    this.total = tkSeedCount(this.diff);
    this.hintsMax = tkHintsOf(this.diff);
    this.hintsLeft = this.hintsMax;
    const st: TkState = tkBuildStart(this.total);
    this.store = st.store;
    this.pits = st.pits;
    this.pitCount = tkMaxPit(st);
    this.over = false;
    this.hintPit = -1;
    this.undos = 0;
    this.hintUsed = 0;
    this.movesMade = 0;
    this.undoStack = [];
    this.undoCount = 0;
    this.startedAt = Date.now();
    this.msg = TG('只能点种子数等于编号的坑（可收的坑）。');
    this.tickN++;
    console.info('TK_START diff=' + String(this.diff) + ' seeds=' + String(this.total) + ' pits=' + String(this.pitCount) + ' hints=' + String(this.hintsMax));
  }

  private statusLine(): string {
    if (this.over) { return TG('你赢了！'); }
    return TG('把全部种子收进仓里即胜');
  }

  private stateNow(): TkState { return { store: this.store, pits: this.pits.slice() }; }

  private onPit(i: number): void {
    if (this.over) { return; }
    const st: TkState = this.stateNow();
    if (!tkCanMove(st, i)) {
      this.msg = TG('只能点种子数等于编号的坑（可收的坑）。');
      this.tickN++;
      Haptics.tick();
      console.info('TK_BAD pit=' + String(i) + ' seeds=' + String(st.pits[i]));
      return;
    }
    this.undoStack.push(st);
    this.undoCount = this.undoStack.length;
    const ns: TkState = tkApply(st, i);
    this.store = ns.store;
    this.pits = ns.pits;
    this.movesMade += 1;
    this.hintPit = -1;
    this.tickN++;
    Haptics.tap();
    console.info('TK_MOVE pit=' + String(i) + ' store=' + String(ns.store) + ' moves=' + String(this.movesMade));
    if (tkSolved(ns)) { this.finish(); return; }
    if (tkNearest(ns) < 0) {
      this.msg = TG('没有可收的坑了，撤销一步或重开吧。');
      this.tickN++;
    }
  }

  private undo(): void {
    if (this.over) { return; }
    if (this.undoStack.length === 0) { return; }
    const prev: TkState = this.undoStack.pop() as TkState;
    this.undoCount = this.undoStack.length;
    this.store = prev.store;
    this.pits = prev.pits;
    this.undos += 1;
    this.hintPit = -1;
    this.msg = TG('已撤销一步。');
    this.tickN++;
    Haptics.tick();
    console.info('TK_UNDO undos=' + String(this.undos) + ' store=' + String(prev.store));
  }

  private hint(): void {
    if (this.over) { return; }
    if (this.hintsLeft <= 0) {
      this.msg = TG('提示次数用完了，靠你自己啦！');
      this.tickN++;
      console.info('TK_HINT none hintsLeft=0');
      return;
    }
    const k: number = tkNearest(this.stateNow());
    if (k < 0) {
      this.msg = TG('没有可收的坑了，撤销一步或重开吧。');
      this.tickN++;
      return;
    }
    this.hintsLeft -= 1;
    this.hintUsed += 1;
    this.hintPit = k;
    this.msg = TG2('提示：点第 {0} 号坑。', String(k));
    this.tickN++;
    Haptics.tap();
    console.info('TK_HINT pit=' + String(k) + ' hintsLeft=' + String(this.hintsLeft));
  }

  private finish(): void {
    if (this.over) { return; }
    this.over = true;
    this.hintPit = -1;
    const score: number = tkScoreOf(this.hintUsed, this.undos);
    this.msg = TG('你赢了！所有种子都回仓啦！🎉');
    this.tickN++;
    console.info('TK_END score=' + String(score) + ' hintsUsed=' + String(this.hintUsed) + ' undos=' + String(this.undos) + ' moves=' + String(this.movesMade) + ' diff=' + String(this.diff));
    if (this.testing) { return; }
    LanRace.noteDone();
    const res: GameResult = { gameId: 'tchoukaillon', solved: true, score: score, durationMs: Date.now() - this.startedAt };
    this.onFinish(res);
  }

  // ───────── 自测 ─────────

  private runSelfTest(): void {
    this.testing = true;
    let t1: boolean = true;
    const exp0: number[] = [0, 1];
    const exp1: number[] = [0, 0, 2];
    const exp2: number[] = [0, 1, 2];
    const exp3: number[] = [0, 0, 1, 3];
    const exp4: number[] = [0, 1, 1, 3];
    const exps: number[][] = [exp0, exp1, exp2, exp3, exp4];
    for (let n = 1; n <= 5; n++) {
      const st: TkState = tkBuildStart(n);
      for (let i = 0; i < exps[n - 1].length; i++) { if (st.pits[i] !== exps[n - 1][i]) { t1 = false; } }
    }
    // t2 构造性质 n=1..30
    let t2: boolean = true;
    for (let n = 1; n <= 30; n++) {
      const st: TkState = tkBuildStart(n);
      if (st.store !== 0 || tkTotal(st) !== n) { t2 = false; }
      for (let i = 1; i <= TK_MAXP; i++) { if (st.pits[i] < 0 || st.pits[i] > i) { t2 = false; } }
    }
    // t3 步进：n=3 [1,2] -> 3 步入仓
    let st3: TkState = tkBuildStart(3);
    const can1: boolean = tkCanMove(st3, 1) && tkCanMove(st3, 2) && !tkCanMove(st3, 3);
    st3 = tkApply(st3, 1);
    const stepA: boolean = st3.store === 1 && st3.pits[1] === 0 && st3.pits[2] === 2;
    st3 = tkApply(st3, 2);
    const stepB: boolean = st3.store === 2 && st3.pits[1] === 1 && st3.pits[2] === 0;
    st3 = tkApply(st3, 1);
    const t3: boolean = can1 && stepA && stepB && tkSolved(st3) && st3.store === 3;
    // t4 非法/守恒
    const st4: TkState = tkBuildStart(10);
    let t4: boolean = tkTotal(st4) === 10 && !tkCanMove(st4, 1) && !tkCanMove(st4, TK_MAXP);
    const t4a: TkState = tkBuildStart(5);
    if (!tkCanMove(t4a, 3) || tkCanMove(t4a, 2)) { t4 = false; }
    // t5 贪心对 n=1..30 全部可解 + t6 死局
    let t5: boolean = true;
    let maxSteps: number = 0;
    for (let n = 1; n <= 30; n++) {
      const g: number = tkGreedySteps(n);
      if (g <= 0) { t5 = false; }
      if (g > maxSteps) { maxSteps = g; }
    }
    const g5: number = tkGreedySteps(5);
    let st6: TkState = tkBuildStart(5);
    st6 = tkApply(st6, 3);
    const afterBad: boolean = st6.store === 1 && st6.pits[1] === 2 && st6.pits[2] === 2 && st6.pits[3] === 0;
    st6 = tkApply(st6, 2);
    const dead: boolean = tkNearest(st6) < 0 && !tkSolved(st6);
    const t6: boolean = g5 === 5 && afterBad && dead && tkNearest(tkBuildStart(5)) === 1;
    // t7 计分/次数/种子数
    const t7: boolean = tkSeedCount(0) === 6 && tkSeedCount(1) === 10 && tkSeedCount(2) === 14
      && tkHintsOf(0) === 3 && tkHintsOf(1) === 2 && tkHintsOf(2) === 1
      && tkScoreOf(0, 0) === 100 && tkScoreOf(1, 0) === 95 && tkScoreOf(0, 1) === 90
      && tkScoreOf(3, 5) === 35 && tkScoreOf(5, 10) === 20 && tkScoreOf(9, 9) === 20;
    // t8 撤销栈模拟 + 步数界
    let cur: TkState = tkBuildStart(5);
    const stack: TkState[] = [];
    stack.push(cur);
    cur = tkApply(cur, 3);
    const midStore: number = cur.store;
    const back: TkState = stack.pop() as TkState;
    const t8a: boolean = midStore === 1 && back.store === 0 && back.pits[1] === 1 && back.pits[3] === 3 && tkNearest(back) === 1;
    const t8: boolean = t8a && maxSteps <= 80;
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8;
    console.info('TKTEST self=' + (all ? 'PASS' : 'FAIL') + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4) + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8) + ' maxSteps30=' + String(maxSteps));
    this.testing = false;
  }

  private pitBg(i: number): string {
    if (this.hintPit === i) { return '#93C5FD'; }
    if (this.pits[i] === i) { return '#FDE68A'; }
    return this.theme.surfaceAlt;
  }

  private pitInk(i: number): string {
    if (this.hintPit === i || this.pits[i] === i) { return '#1F2937'; }
    return this.skInk();
}

  private pitBorderC(i: number): string {
    if (this.hintPit === i) { return '#2563EB'; }
    if (this.pits[i] === i) { return '#D97706'; }
    return '#00000022';
}

  private pitBorderW(i: number): number {
    if (this.hintPit === i || this.pits[i] === i) { return 2; }
    return 1;
}

  build() {
    Stack() {
      Scroll() {
        Column({ space: Space.xs }) {
          Row({ space: Space.xs }) {
            Image($r('app.media.gico_tchoukaillon')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
            Text(TG('播种归仓')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(1)
            Text(TG2('{0} 颗种子', String(this.total))).fontSize(FontSize.xs).fontColor(this.skSoft()).maxLines(1)
          }
          .width('100%').justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)

          Text(TG('拿起可收的坑，把种子一颗颗播回仓里！')).fontSize(FontSize.sm).fontColor(this.accentInk()).textAlign(TextAlign.Center).width('100%').maxLines(2)

          Text(this.statusLine()).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.accentInk()).textAlign(TextAlign.Center).maxLines(1).width('100%')
          Text(this.msg).fontSize(FontSize.sm).fontColor(this.skInk()).maxLines(2).textAlign(TextAlign.Center).width('100%').height(44)

          Row({ space: 6 }) {
            Column({ space: 2 }) {
              Text(TG('仓')).fontSize(FontSize.xxs).fontColor(this.skSoft()).maxLines(1)
              Text(String(this.store)).fontSize(22).fontWeight(FontWeight.Bold).fontColor(this.accentInk()).maxLines(1)
            }
            .width(54).height(64).justifyContent(FlexAlign.Center).backgroundColor(this.theme.surfaceAlt).borderRadius(12)
            .border({ width: 2, color: '#D97706' })

            ForEach(this.range(this.pitCount), (k: number) => {
              Column({ space: 2 }) {
                Button(String(this.pits[k + 1])).fontSize(FontSize.md).fontWeight(FontWeight.Bold)
                  .fontColor(this.pitInk(k + 1)).backgroundColor(this.pitBg(k + 1))
                  .border({ width: this.pitBorderW(k + 1), color: this.pitBorderC(k + 1) })
                  .width(42).height(42).padding(0).borderRadius(21)
                  .enabled(!this.over)
                  .onClick(() => { this.onPit(k + 1); })
                Text(String(k + 1)).fontSize(FontSize.xxs).fontColor(this.skSoft()).maxLines(1)
              }
            }, (k: number) => 'pt' + String(k) + '_' + String(this.tickN))
          }
          .direction(Direction.Ltr)
          .padding({ left: 6, right: 6, top: 6, bottom: 6 })
          .backgroundColor(this.theme.surface)
          .borderRadius(14)

          Row({ space: Space.xs }) {
            Button(TG('提示') + ' (' + String(this.hintsLeft) + ')').fontSize(FontSize.sm).fontWeight(FontWeight.Bold).padding({ left: 2, right: 2 })
              .backgroundColor(this.theme.surfaceAlt).fontColor(this.skInk()).height(36).layoutWeight(1)
              .enabled(!this.over && this.hintsLeft > 0)
              .onClick(() => { this.hint(); })
            Button(TG('撤销')).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).backgroundColor(this.theme.surfaceAlt).fontColor(this.skInk()).height(36).layoutWeight(1)
              .enabled(!this.over && this.undoCount > 0)
              .onClick(() => { this.undo(); })
            Button(TG('重开')).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).backgroundColor(this.theme.surfaceAlt).fontColor(this.skInk()).height(36).layoutWeight(1)
              .onClick(() => { Haptics.tap(); this.reset(); })
          }
          .width('100%')

          Button(TG('怎么玩') + (this.showHelp ? ' ▴' : ' ▾')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF').backgroundColor(Palette.violet).height(28).padding({ left: 10, right: 10 })
            .onClick(() => { Haptics.tick(); this.showHelp = !this.showHelp; })

          if (this.showHelp) {
            Text(TG('规则：坑从仓向外依次编号 1、2、3……。只有当坑里的种子数正好等于它的编号时才能收（可收的坑）。点一个可收的坑，拿起其中全部种子，朝仓的方向逐坑各播 1 颗，最后一颗落入仓里，该坑清空。把全部种子收进仓里即获胜；若没有可收的坑而还有种子在外，就撤销一步或重开。提示会指出离仓最近的可收坑；每用一次提示 −5 分，每撤销一步 −10 分，最低 20 分。'))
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
