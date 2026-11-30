/**
 * 多联骨牌 🃏
 * 规则：挑一块骨牌，点棋盘放下（点已铺的格子能拿起来）；灰格是墙，放不了。
 * 胜负：把所有空格铺满 ⇒ 通关；步数用尽还没铺满 ⇒ 失败。　进度：已铺格数 / 剩余步数
 */
import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell, Accent } from '../core/Design';
import { Demo } from '../core/Demo';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { TG, TG2 } from '../core/GameI18n';
import { Hint, HintResult } from '../ai/Hint';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Tv } from '../core/Tv';

const N: number = 5; const LIMIT: number = 26;
const IDXN: number[] = [0, 1, 2, 3, 4];
const IDXS: number[] = [0, 1, 2, 3, 4, 5];

interface Shape { name: string; dr: number[]; dc: number[] }

const SHAPES: Shape[] = [
  { name: '▬', dr: [0, 0, 0], dc: [0, 1, 2] },
  { name: '▟', dr: [0, 1, 2], dc: [0, 0, 1] },
  { name: '◼', dr: [0, 0, 1, 1], dc: [0, 1, 0, 1] },
  { name: '∿', dr: [0, 0, 1, 1], dc: [0, 1, 1, 2] },
  { name: '⊤', dr: [0, 0, 0, 1], dc: [0, 1, 2, 1] },
  { name: '▪', dr: [0], dc: [0] }
];
/**
 * 棋盘值：0 空（要铺）、1 墙、2 已铺；以 start 为锚点能不能放下
 *
 * ★ 2026-10-23：加 n 参数。
 *   棋盘按 diffTotal 生成（4/5/6），但这里用模块常量 N=5 换算坐标与边界
 *   ⇒ 4×4 时可能越界读到盘外，6×6 时右下那圈永远"放不下"。
 */
function fits(board: number[], s: Shape, start: number, n: number): boolean {
  const r0: number = Math.floor(start / n); const c0: number = start % n;
  for (let t = 0; t < s.dr.length; t++) {
    const r: number = r0 + s.dr[t]; const c: number = c0 + s.dc[t];
    if (r < 0 || r >= n || c < 0 || c >= n) { return false; }
    if (board[r * n + c] !== 0) { return false; }
  }
  return true;
}
function countOf(a: number[], v: number): number {
  let n: number = 0;
  for (let i = 0; i < a.length; i++) { if (a[i] === v) { n = n + 1; } }
  return n;
}

@Component
export struct GPolyominoTiling {
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法：棋盘边长（原 N=5）
  //   ⚠️ 原本 ForEach(IDXN, …) 是常量数组，已改成按尺寸生成
  /** 代打计时器（-1 = 未运行）。必须 @State */
  /** ★ 第 1161 轮：焦点框自绘用的当前聚焦元素 id
   *   （`.focusBox()` 从不渲染 ⇒ 改用 `.outline()` 自己画）*/
  @State private tvFocus: string = '';
  @State private autoId: number = -1;
  /** 演示动画（项目 C）：-1 = 未运行 */
  @State private demoId: number = -1;
  @State private demoLeft: number = 0;
  // ★ 2026-11-01 演示三拍（共用组件 DemoBar 承载展示）
  @State private demoMsg: string = '';
  @State private demoPhase: number = 0;
  @State private demoRound: number = 0;
  private demoHintText: string = '';   // 演示第 1 轮算出的提示，后续复用
  @State private diffTotal: number = GameDiff.sizeNow(5);
  /** ★ 2026-10-16 通关庆祝 */
  @State private winK: number = 1;

  /** 0..diffTotal-1（读 @State 建依赖） */
  private rowIdx(): number[] {
    const n2: number = this.diffTotal > 1 ? this.diffTotal : 2;
    const a2: number[] = [];
    for (let i2 = 0; i2 < n2; i2++) { a2.push(i2); }
    return a2;
  }
  onFinish: (r: GameResult) => void = () => {};
  @State private board: number[] = []; @State private sel: number = 0; @State private moves: number = 0;
  @State private over: boolean = false; @State private won: boolean = false; @State private msg: string = '';
  private startAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = Date.now(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GPolyominoTiling')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(5);
     this.reset(); }
  private reset(): void {
    this.board = this.makeBoard();
    this.sel = 0; this.moves = 0; this.over = false; this.won = false;
    this.msg = TG('挑一块，点棋盘放下');
    this.startAt = Date.now();
  }
  /** 先用骨牌随机铺一块区域 ⇒ 这块区域一定能被铺满，剩下的就是墙 */
  private makeBoard(): number[] {
    const cover: number[] = new Array<number>(this.diffTotal * this.diffTotal).fill(0);
    for (let k = 0; k < 8; k++) {
      if (countOf(cover, 1) >= 15) { break; }
      const spots: number[] = []; const which: number[] = [];
      for (let s = 0; s < SHAPES.length; s++) {
        for (let i = 0; i < this.diffTotal * this.diffTotal; i++) {
          if (fits(cover, SHAPES[s], i, this.diffTotal)) { spots.push(i); which.push(s); }
        }
      }
      if (spots.length === 0) { break; }
      const j: number = Math.floor(Math.random() * spots.length);
      const s: Shape = SHAPES[which[j]];
      const r0: number = Math.floor(spots[j] / this.diffTotal); const c0: number = spots[j] % this.diffTotal;
      for (let t = 0; t < s.dr.length; t++) { cover[(r0 + s.dr[t]) * this.diffTotal + (c0 + s.dc[t])] = 1; }
    }
    const board: number[] = [];
    for (let i = 0; i < this.diffTotal * this.diffTotal; i++) { board.push(cover[i] === 0 ? 1 : 0); }
    return board;
  }
  private left(): number { return countOf(this.board, 0); }
  private total(): number { return this.diffTotal * this.diffTotal - countOf(this.board, 1); }
  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // 没有"答案字段"—— 现找一块放得下的骨牌（fits 就是游戏自己的判据）
  /** 返回 s * 1000 + 落点，-1 = 放不下（每格都能用单格骨牌补，所以总能补完） */
  private aiFindSpot(): number {
    const cells: number = this.diffTotal * this.diffTotal;
    for (let s = 0; s < SHAPES.length; s++) {
      for (let i = 0; i < cells; i++) {
        if (fits(this.board, SHAPES[s], i, this.diffTotal)) {
          return s * 1000 + i;
        }
      }
    }
    return -1;
  }

  // ═══════════ 演示动画（项目 C）═══════════
  // 沙盒规则：跑 Hint.DEMO_STEPS 步或一旦 over 就立刻停，然后 reset()
  //   ⇒ 演完就是干净开局，成绩/记录不可能被污染
  // ═══════════ 演示动画 · 三拍（2026-11-01 批量铺）
  // ★ 为什么改：旧版是 `demoStep()` 里一个 tick 直接 `autoStep()`，
  //   匀速连发 ⇒ 玩家看到的是"格子自己在变"，不知道在演什么。
  //   新版分三拍：引导(720ms) → 执行(280ms) → 结果(1150ms)，3 轮 ≈ 6.5 秒。
  // ★ 不计分：演示前快照，结束或一碰屏幕时原样恢复。
  private demoBeat(): number {
    if (this.demoId < 0) { return -1; }

    if (this.demoPhase === 0) {
      if (this.demoRound >= 3) { this.demoFinish(); return -1; }
      // ★★ 2026-11-01：演示文案改用**游戏自己算出来的提示**（computeHint 的 zh）。
      //   原来这里写的是通用的「看清楚：这是第 N 步」，等于什么都没说；
      //   而每款游戏本来就知道"这一步该指哪里"，它的 zh 就是最好的演示文案。
      //   算不出来（预算超时/无解）时才退回通用文案。
      // ★★ 2026-11-01：`computeHint()` 在部分游戏里很贵（数独要回溯求解）。
      //   演示 3 轮各调一次 = 3 次昂贵计算，可能把主线程拖到 ANR
      //   （真机上抓到过一次 THREAD_BLOCK_6S）。
      //   ⇒ **只在第 1 轮算一次**，后续轮次复用同一句；算不出来才退回通用文案。
      if (this.demoRound === 0) {
        const hr: HintResult = this.computeHint();
        this.demoHintText = (hr.ok && hr.zh.length > 0) ? hr.zh : '';
      }
      if (this.demoHintText.length > 0) {
        this.demoMsg = TG2('看这里：{0}', this.demoHintText);
      } else {
        this.demoMsg = TG2('看清楚：这是第 {0} 步', String(this.demoRound + 1));
      }
      Haptics.tick();
      this.demoPhase = 1;
      return Demo.GUIDE_MS;
    }

    if (this.demoPhase === 1) {
      const more: boolean = this.autoStep();
      if (!more) { this.demoFinish(); return -1; }
      Haptics.tap();
      this.demoPhase = 2;
      return Demo.ACT_MS;
    }

    this.demoRound = this.demoRound + 1;
    this.demoMsg = this.demoRound >= 3
      ? TG('就是这样玩。碰一下屏幕，换你来')
      : TG('看到了吗？再看一遍');
    this.demoPhase = 0;
    if (this.demoRound >= 3) { this.demoFinish(); }
    return Demo.RESULT_MS;
  }

  private demoFinish(): void {
    this.demoPhase = 0;
    this.demoRound = 0;
    this.demoMsg = '';
    if (this.demoId >= 0) {
      Demo.stop(this.demoId);
      this.demoId = -1;
    }
    // ★★ 2026-11-01 修回归：演示**自然结束**时也必须 reset。
    //   否则棋盘停在"演示玩过的状态"、分数是演示加的分 —— 玩家一进来就是残局。
    //   （第一版模板漏了这一句，333 款全部中招；真机"步数 1/25"就是它。）
    this.reset();
  }

  private demoStop(): void {
    if (this.demoId >= 0) {
      Demo.stop(this.demoId);
      this.demoId = -1;
    }
    this.demoFinish();   // 里面已 reset，不再重复
  }

  private demoStart(): void {
    if (this.demoId >= 0) { return; }
    this.demoPhase = 0;
    this.demoRound = 0;
    this.demoMsg = TG('看清楚：接下来演示给你看');
    this.demoId = Demo.run((_p: number) => this.demoBeat());
  }

  private autoStep(): boolean {
    if (this.over) {
      return false;
    }
    const m: number = this.aiFindSpot();
    if (m < 0) {
      return false;
    }
    this.sel = Math.floor(m / 1000);
    this.place(m % 1000);
    return !this.over;
  }

  /** 提示：报用哪块骨牌、放在哪一行哪一列 */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    const m: number = this.aiFindSpot();
    if (m < 0) {
      return Hint.none('none');
    }
    const s: number = Math.floor(m / 1000);
    const i: number = m % 1000;
    const r: number = Math.floor(i / this.diffTotal) + 1;
    const c: number = i % this.diffTotal + 1;
    return Hint.make([i], TG2('用「{0}」放在第 {1} 排第 {2} 列', SHAPES[s].name, r, c),
      TG2('Place {0} at row{1} col{2}', SHAPES[s].name, r, c), t0);
  }

  private askAuto(): void {
    Haptics.tap();
    if (this.autoId >= 0) {
      this.stopAuto();
      Hint.toast(TG('已停止代打'));
      return;
    }
    Hint.toast(TG('AI 开始代打…'));
    this.autoId = Hint.autoRun(() => this.autoStep(), () => { this.autoId = -1; });
  }

  private stopAuto(): void {
    if (this.autoId >= 0) {
      Hint.autoStop(this.autoId);
      this.autoId = -1;
    }
  }

  private askHint(): void {
    Haptics.tap();
    const r: HintResult = this.computeHint();
    Hint.toastResult(r, TG('这一步看不出答案'));
  }

  private place(i: number): void {
    if (this.over) { return; }
    const cur: number = this.board[i];
    if (cur === 2) {
      const b: number[] = this.board.slice();
      b[i] = 0; this.board = b;
      // ★★ 2026-11-07（死亡判定巡检 ①）：**拿起 = 撤销，不扣步数**
      //   原来这里是 `this.moves = this.moves + 1` 再判 `>= LIMIT` ⇒
      //   "放一块看看效果、再拿起来"这种拼图里的**免费动作**会吃掉命：
      //   连点同一块 26 次就判负（一次都没铺），正常试错几次也逼近上限。
      //   放置仍然算一步（下面那条），语义变成「步数 = 实际铺了多少次」。
      this.msg = TG2("拿起一块 · 还剩 {0} 步", String(LIMIT - this.moves));
      return;
    }
    if (cur === 1) { this.msg = TG('这是墙，放不了'); return; }
    const s: Shape = SHAPES[this.sel];
    if (!fits(this.board, s, i, this.diffTotal)) { this.msg = TG('这块放不下，换个位置'); return; }
    const b: number[] = this.board.slice();
    const r0: number = Math.floor(i / this.diffTotal); const c0: number = i % this.diffTotal;
    for (let t = 0; t < s.dr.length; t++) { b[(r0 + s.dr[t]) * this.diffTotal + (c0 + s.dc[t])] = 2; }
    this.board = b; this.moves = this.moves + 1;
    if (this.left() === 0) { this.winK = 1.18; setTimeout(() => { this.winK = 1; }, 320); this.finish(true); return; }
    if (this.moves >= LIMIT) { this.finish(false); return; }
    this.msg = TG2("已铺 {0}/{1} 格", String(this.total() - this.left()), String(this.total()));
  }
  private finish(solved: boolean): void {
    this.over = true; this.won = solved;
    this.msg = solved ? TG('🎉 一格不剩，全铺满！') : TG2("😵 步数用尽，还剩 {0} 格", String(this.left()));
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish({
      gameId: 'polyomino_tiling', solved: solved,
      score: solved ? 150 + (LIMIT - this.moves) * 6 : (this.total() - this.left()) * 8,
      durationMs: Date.now() - this.startAt, levelReached: solved ? 2 : 1
    });
  }
  build() {
    Column({ space: Space.sm }) {
      // ★ 演示条（共用组件；未演示时高度为 0，不占位）
      DemoBar({ on: this.demoId >= 0, msg: this.demoMsg })
      HintBar({
        showHint: true,
        onHintTap: () => { this.askHint(); },
        onAutoTap: () => { this.askAuto(); },
        demoOn: false,
        disabled: this.demoId >= 0,
        autoOn: this.autoId >= 0
      })
      Row({ space: Space.sm }) {
        Column({ space: 2 }) {
        Text((TG('已铺'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((String(this.total() - this.left()) + '/' + String(this.total()))).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.md)
        Column({ space: 2 }) {
        Text((TG('步数'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((String(this.moves) + '/' + String(LIMIT))).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.md)
        Column({ space: 2 }) {
        Text((TG('选中'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((SHAPES[this.sel].name)).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.md)
      }.width('100%')
      Column({ space: Space.xs }) {
        ForEach(this.rowIdx(), (r: number) => {
          Row({ space: Space.xs }) {
            ForEach(this.rowIdx(), (c: number) => { Stack() {
            Text(this.board[(r * this.diffTotal + c)] === 2 ? '▩' : '').fontSize(FontSize.lg).fontColor('#FFFFFF')
            }.layoutWeight(1).aspectRatio(1)
            .backgroundColor(this.board[(r * this.diffTotal + c)] === 2 ? Palette.teal
            : (this.board[(r * this.diffTotal + c)] === 1 ? this.theme.line : this.theme.surfaceAlt))
            .borderRadius(Radius.sm)
            .animation({ duration: Motion.fast, curve: Motion.snap() })
            .onClick(() => { Haptics.tick(); this.place((r * this.diffTotal + c)); })
            .focusable(Tv.on())
            .onFocus(() => { this.tvFocus = 'L347'; })
            .onBlur(() => { if (this.tvFocus === 'L347') { this.tvFocus = ''; } })
            .outline(Tv.focusOutline(this.tvFocus === 'L347', Radius.sm))
            .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.place((r * this.diffTotal + c)); }); }) }, (c: number) => 'c' + c)
          }.width('100%')
        }, (r: number) => 'r' + r)
      }.width('86%').aspectRatio(1).padding(Space.xs)
      // 2026-11-13: `%` 宽 + aspectRatio(1) ⇒ 高度被宽度锁死；限高后 aspectRatio 反推宽度
      .constraintSize({ maxHeight: Math.max(120, Bp.height - (Bp.isShort() ? 400 : 412)) })
      .backgroundColor(this.theme.surface).borderRadius(Radius.lg).shadow(Shadow.card)
      Row({ space: Space.xs }) {
        ForEach(IDXS, (s: number) => { Column({ space: 2 }) {
        Text(SHAPES[(s)].name).fontSize(FontSize.lg).fontColor(this.sel === (s) ? '#FFFFFF' : this.theme.ink)
        Text(TG2("{0}格", String(SHAPES[(s)].dr.length))).fontSize(FontSize.xxs)
        .fontColor(this.sel === (s) ? Accent.inkOn(this.sel === (s) ? Palette.teal : this.theme.surface) : this.theme.inkFaint)
        }.layoutWeight(1).padding({ top: Space.xs, bottom: Space.xs })
        .backgroundColor(this.sel === (s) ? Palette.teal : this.theme.surface)
        .borderRadius(Radius.sm).borderWidth(2)
        .borderColor(this.sel === (s) ? Palette.teal : this.theme.line)
        .animation({ duration: Motion.fast, curve: Motion.snap() })
        .onClick(() => { Haptics.tick(); this.sel = (s); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L365'; })
        .onBlur(() => { if (this.tvFocus === 'L365') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L365', Radius.sm))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.sel = (s); }); }) }, (s: number) => 'sh' + s)
      }.width('100%')
      Text(this.msg).fontSize(FontSize.sm)
        // ★ 通关庆祝
        .scale({ x: this.winK, y: this.winK })
        .animation({ duration: Motion.slow, curve: Motion.spring() }).fontColor(this.theme.inkSoft).width('100%').textAlign(TextAlign.Center).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      Button(this.over ? (this.won ? TG('再来一局 🎉') : TG('再试一次')) : TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.md).fontColor(Accent.inkOn(this.won ? Palette.emerald : Palette.primary)).backgroundColor(this.won ? Palette.emerald : Palette.primary)
        .borderRadius(Radius.md).width('100%').height(Cell.of(46)).onClick(() => { Haptics.tap(); this.reset(); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L377'; })
        .onBlur(() => { if (this.tvFocus === 'L377') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L377'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }



}
