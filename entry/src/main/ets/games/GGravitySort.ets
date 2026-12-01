/**
 * 重力排序 —— 点列让整列重力塌落，同色叠在一起就消掉
 * 胜负：22 步内清空棋盘 ⇒ 通关｜进度：已消 / 总数 + 剩余步数
 */
import { Hint, HintResult } from '../ai/Hint';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell, Accent } from '../core/Design';
import { Demo } from '../core/Demo';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { TG, TG2, TG4 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Tv } from '../core/Tv';

const ROWS: number = 5;
const COLS: number = 5;
const MAX_MOVES: number = 22;
const COLORS: string[] = [Palette.rose, Palette.sky, Palette.amber, Palette.emerald, Palette.violet];
const EMOJI: string[] = ['🍒', '🫐', '🍋', '🥝', '🍇'];
const R5: number[] = [0, 1, 2, 3, 4];

@Component
export struct GGravitySort {
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（lives）：MAX_MOVES 按难度换算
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
  @State private diffTotal: number = GameDiff.livesNow(MAX_MOVES);
  @State private pulse: number = 1;   // ★ 2026-10-16 得分跳动
  onFinish: (r: GameResult) => void = () => {};

  @State grid: number[] = [];
  @State moves: number = 0; @State score: number = 0; @State msg: string = '';
  @State over: boolean = false; @State won: boolean = false;
  private startAt: number = 0; private done: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = Date.now(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GGravitySort')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.livesNow(MAX_MOVES);
     this.reset(); }

  private reset(): void {
    const g: number[] = [];
    for (let i = 0; i < ROWS * COLS; i++) { g.push(Math.floor(Math.random() * COLORS.length)); }
    this.grid = g; this.moves = 0; this.score = 0;
    this.msg = TG(TG(TG('点任意一列，它顶端那种颜色会被吸走')));
    this.over = false; this.won = false; this.done = false; this.startAt = Date.now();
  }

  private idx(r: number, c: number): number { return r * COLS + c; }

  private remain(): number {
    let n: number = 0;
    for (let i = 0; i < this.grid.length; i++) { if (this.grid[i] >= 0) { n++; } }
    return n;
  }

  /** 点一列：取该列最上面那块的颜色，同色全吸走，其余向下塌实 */
  /** 代打：哪一列最值得点（该列最上面那种颜色出现最多的一列） */
  private autoCol(): number {
    let best: number = 0;
    let bestN: number = -1;
    for (let c = 0; c < COLS; c++) {
      let top: number = -1;
      for (let r = 0; r < ROWS; r++) {
        const v: number = this.grid[this.idx(r, c)];
        if (v >= 0) {
          top = v;
          break;
        }
      }
      if (top < 0) {
        continue;
      }
      let cnt: number = 0;
      for (let r = 0; r < ROWS; r++) {
        if (this.grid[this.idx(r, c)] === top) {
          cnt++;
        }
      }
      if (cnt > bestN) {
        bestN = cnt;
        best = c;
      }
    }
    return best;
  }
  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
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
    this.drop(this.autoCol());
    return !this.over;
  }

  // 点列 = 吸走该列最上面那种颜色 ⇒ 挑同色最多的一列报出来
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    const c: number = this.autoCol();
    let top: number = -1;
    let cnt: number = 0;
    for (let r = 0; r < ROWS; r++) {
      const v: number = this.grid[this.idx(r, c)];
      if (v >= 0) {
        top = v;
        break;
      }
    }
    for (let r = 0; r < ROWS; r++) {
      if (this.grid[this.idx(r, c)] === top) {
        cnt++;
      }
    }
    if (top < 0) {
      return Hint.none('none');
    }
    return Hint.make([], TG4('点第 {0} 列，一次吸走 {1} 块同色（还剩 {2} 块）', c + 1, cnt, this.remain(), ''),
      'Tap column ' + String(c + 1) + ' to remove ' + String(cnt) + ' blocks', t0);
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

  private drop(c: number): void {
    if (this.over) { return; }
    const live: number[] = [];
    for (let r = 0; r < ROWS; r++) {
      const v: number = this.grid[this.idx(r, c)];
      if (v >= 0) { live.push(v); }
    }
    if (live.length === 0) { return; }
    const keep: number[] = live.filter((v: number) => v !== live[0]);
    const gone: number = live.length - keep.length;
    const ng: number[] = this.grid.slice();
    for (let r = 0; r < ROWS; r++) {
      const row: number = ROWS - 1 - r;
      ng[this.idx(row, c)] = r < keep.length ? keep[keep.length - 1 - r] : -1;
    }
    this.grid = ng;
    this.moves = this.moves + 1; this.pulse = 1.045; setTimeout(() => { this.pulse = 1; }, 110);
    this.score = this.score + gone * 10 + (gone > 1 ? 20 : 0);
    const left: number = this.remain();
    if (left === 0) {
      this.over = true; this.won = true;
      this.msg = TG2('🎉 全部归位！用了 {0} 步', String(this.moves));
      this.finish(true);
      return;
    }
    if (this.moves >= this.diffTotal) {
      this.over = true;
      this.msg = TG2('💤 步数用尽，还剩 {0} 块', String(left));
      this.finish(false);
      return;
    }
    this.msg = gone > 1 ? TG2('吸走 {0} 块同色（连消 +20）', gone) : TG2('吸走 {0} 块同色', gone);
  }

  private finish(solved: boolean): void {
    if (this.done) { return; }
    this.done = true;
    const r: GameResult = { gameId: 'gravity_sort', solved: solved, score: this.score,
      durationMs: Date.now() - this.startAt, levelReached: this.diffTotal - this.moves };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }

  build() {
    Column({ space: Bp.isShort() ? Space.sm : Space.md }) {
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
      // ★ 2026-11-07（剩余提示缺口 C 类）：步数上限原来完全不可见 —— 玩家看不到还剩几步，突然「步数用尽」
      Text(TG2('步数 {0}/{1}', this.moves, this.diffTotal)).fontSize(FontSize.sm)
        .fontColor(this.moves >= this.diffTotal - 3 ? Palette.rose : this.theme.inkSoft)
        .visibility(Bp.tinyScreen() || Bp.isWatch() ? Visibility.None : Visibility.Visible)
      Text(TG2("已消 {0}/{1}", (ROWS * COLS - this.remain()), (ROWS * COLS)))
        .fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(Accent.textOn(this.theme.isDark, Palette.teal))
        .width('100%').textAlign(TextAlign.Center).padding(Space.sm)
        .backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      Column({ space: Space.xs }) {
        ForEach(R5, (r: number) => {
          Row({ space: Space.xs }) {
            ForEach(R5, (c: number) => { this.cell(r, c) }, (c: number) => 'c' + c)
          }.width('100%')
        }, (r: number) => 'r' + r)
      }
      .width('100%').aspectRatio(1).padding(Space.sm)
      // ★ 2026-10-31 真机（横屏 853×533）：宽驱动 aspectRatio 无上限 ⇒ 棋盘撑到 813vp 高，
      //   而游戏区可用只有 377vp（屏高 533 − 顶栏 156）⇒ 下方按钮与说明整体在窗外。限高让 aspectRatio 反推宽度。
      // ★ 2026-11-19（判据 3034）：**竖屏 `390` 给多了** —— 上面那条注释只验了横屏。
      //   实测（`onemore_fold` 741×832vp）：`lowest='重开'` 的 `y2=2496` = 屏幕最底边、
      //   `blk=2/48px`、`blkh=109px` ⇒ 出屏 `8vp`；截图确认「重开」按钮圆角被切。
      //   横屏 `533−360=173vp` ✅ 当时修好了；竖屏 `832−390=442vp` ❌ 太宽 ⇒ 溢出 `48px`。
      //   ⇒ 非矮屏分支 `390 → 410`（多留 `20vp=60px` > 需 `48px`）。
      //   代价：手机 `780` 与平板（均 `isShort()=false`）棋盘小 `20vp`（仍远大于下限 `140`）。
      .constraintSize({ maxHeight: Math.max(140, Bp.height - (Bp.isShort() ? 360 : 410)) })
      .backgroundColor(this.theme.isDark ? '#141414' : '#EEF2F7').borderRadius(Radius.lg)
      Row({ space: Space.xs }) {
        ForEach(R5, (c: number) => {
          Text('⬇').fontSize(FontSize.lg).textAlign(TextAlign.Center).fontColor(Accent.textOn(this.theme.isDark, Palette.teal)).scale({ x: this.pulse, y: this.pulse }).animation({ duration: Motion.fast, curve: Motion.snap() })
            .accessibilityLevel('no')
            .layoutWeight(1).height(Cell.of(40)).backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.sm)
            .focusable(Tv.on())
            .onFocus(() => { this.tvFocus = 'L326'; })
            .onBlur(() => { if (this.tvFocus === 'L326') { this.tvFocus = ''; } })
            .outline(Tv.focusOutline(this.tvFocus === 'L326', Radius.sm))
            .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.drop(c); }); })
            .onClick(() => { Haptics.tick(); this.drop(c); })
        }, (c: number) => 'd' + c)
      }.width('100%')
      Row({ space: Space.md }) {
        Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).layoutWeight(1).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Palette.primaryInk).backgroundColor(Palette.primary)
          .borderRadius(Radius.md).width(96).height(Cell.tap(44)).focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L335'; })
          .onBlur(() => { if (this.tvFocus === 'L335') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L335')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); }).onClick(() => { Haptics.tap(); this.reset(); })
      }.width('100%')
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width('100%').height('100%').justifyContent(FlexAlign.Start)
  }

  @Builder
  cell(r: number, c: number) {
    Stack() {
      Text(this.grid[this.idx(r, c)] >= 0 ? EMOJI[this.grid[this.idx(r, c)]] : '').fontSize(FontSize.xl)
    }
    .layoutWeight(1).aspectRatio(1)
    .backgroundColor(this.grid[this.idx(r, c)] >= 0 ? COLORS[this.grid[this.idx(r, c)]] : this.theme.line)
    .borderRadius(Radius.sm).animation({ duration: Motion.fast, curve: Motion.snap() })
    .focusable(Tv.on())
    .onFocus(() => { this.tvFocus = 'L354'; })
    .onBlur(() => { if (this.tvFocus === 'L354') { this.tvFocus = ''; } })
    .outline(Tv.focusOutline(this.tvFocus === 'L354', Radius.sm))
    .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.drop(c); }); })
    .onClick(() => { Haptics.tick(); this.drop(c); })
  }
}
